--!native
--!optimize 2
-- The unexplored side of the Clan Map (owner, 2026-12-13). The explored ground is a soft mask held
-- against cloud noise, the way Bad North's CampaignFog works, so the edge has a billowy cloud shape.
-- Opening ground raises the mask round the new islands first, then the shore follows.
--
-- The look is plain (owner, 2026-12-13, after trying Bad North's hatching): a solid line along the
-- edge, a flat fog inside it, and a very faint texture drifting over the fog. The edge holds still
-- except during a reveal.
--
-- Two EditableImages: the edge layer, drawn near screen resolution so the line is crisp and
-- anti-aliased (only the band along the edge is worked out), and the drift layer, drawn coarse and
-- smoothed, which is all that repaints while the map is idle. If the images cannot be made (the
-- experience has Mesh / Image APIs off, or the client is out of image memory), a plain soft-edged
-- mass of frames stands in.
--
-- local fog = MapFog.new(Ui, world)
-- fog.set(points, k, top, bottom, animate, right) -- points: world positions of what is revealed
-- fog.run(on)                                      -- drift while the map is up
-- fog.frontier                                     -- how far the settled fog edge reaches
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local MapFog = {}

local SECONDS = 2.0 -- the reveal; its last stretch lets the shore settle
local EDGE = 70 -- du over which the mask fades; the noise works inside it
local CLOUD = 1.9 -- how far the noise pushes the edge in and out, in EDGE units
local LINE = 2.6 -- the edge line's width, du before k
local WISP = 0.13 -- the drifting texture's strongest alpha: very faint
local EDGE_PX, DRIFT_PX = 1.6, 7 -- du per image pixel for each layer, before k
local IDLE_FPS = 12 -- drift repaint rate
local N = 128 -- the noise tile, texels a side

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- One tileable cloud texture for every map: three octaves of smooth value noise, stretched.
local tile = buffer.create(N * N * 4)
do
	local rng = Random.new(41)
	local sum = table.create(N * N, 0)
	for _, oct in { { 8, 0.55 }, { 16, 0.3 }, { 32, 0.15 } } do
		local period, weight = oct[1], oct[2]
		local grid = table.create(period * period)
		for i = 1, period * period do
			grid[i] = rng:NextNumber()
		end
		for j = 0, N - 1 do
			local fy = j * period / N
			local y0 = math.floor(fy)
			local ty = fy - y0
			ty = ty * ty * (3 - 2 * ty)
			local r0, r1 = y0 % period, (y0 + 1) % period
			for i = 0, N - 1 do
				local fx = i * period / N
				local x0 = math.floor(fx)
				local tx = fx - x0
				tx = tx * tx * (3 - 2 * tx)
				local c0, c1 = x0 % period, (x0 + 1) % period
				local a0, a1 = grid[r0 * period + c0 + 1], grid[r0 * period + c1 + 1]
				local b0, b1 = grid[r1 * period + c0 + 1], grid[r1 * period + c1 + 1]
				local a = a0 + (a1 - a0) * tx
				local b = b0 + (b1 - b0) * tx
				sum[j * N + i + 1] += (a + (b - a) * ty) * weight
			end
		end
	end
	local lo, hi = math.huge, -math.huge
	for _, v in sum do
		lo, hi = math.min(lo, v), math.max(hi, v)
	end
	for i, v in sum do
		buffer.writef32(tile, (i - 1) * 4, (v - lo) / (hi - lo))
	end
end

-- Bilinear, wrapping.
local function sample(u: number, v: number): number
	local iu, iv = math.floor(u), math.floor(v)
	local fu, fv = u - iu, v - iv
	local x0, y0 = iu % N, iv % N
	local x1, y1 = (x0 + 1) % N, (y0 + 1) % N
	local a = buffer.readf32(tile, (y0 * N + x0) * 4)
	local b = buffer.readf32(tile, (y0 * N + x1) * 4)
	local c = buffer.readf32(tile, (y1 * N + x0) * 4)
	local d = buffer.readf32(tile, (y1 * N + x1) * 4)
	local up = a + (b - a) * fu
	return up + (c + (d - c) * fu - up) * fv
end

-- The shore the fog settles on: it bulges round each revealed point and never falls far behind the
-- furthest one.
local function shoreAt(y: number, points: { Vector2 }, k: number, far: number): number
	local base = far - 50 * k
	local x = base
	for _, p in points do
		local d = (y - p.Y) / (260 * k)
		if math.abs(d) < 1 then
			x = math.max(x, base + (p.X + 125 * k - base) * (0.5 + 0.5 * math.cos(math.pi * d)))
		end
	end
	return x
end

local function farOf(points: { Vector2 }): number
	local far = 0
	for _, p in points do
		far = math.max(far, p.X)
	end
	return far
end

local function minOf(list: { number }): number
	local m = math.huge
	for _, v in list do
		m = math.min(m, v)
	end
	return m
end

function MapFog.new(Ui: any, parent: Instance)
	local T = Ui.T.color
	local holder = Ui.new("Frame", { Name = "Fog", BackgroundTransparency = 1, ZIndex = 5, Parent = parent })
	local fog: any = { holder = holder, frontier = 0 }
	local fill, line, wisp = T.MAP_MIST, T.MAP_COAST, T.MAP_MIST_WISP
	local fr, fg, fb = fill.R * 255, fill.G * 255, fill.B * 255
	local lr, lg, lb = line.R * 255, line.G * 255, line.B * 255
	local wr, wg, wb = math.floor(wisp.R * 255), math.floor(wisp.G * 255), math.floor(wisp.B * 255)

	-- Region and state.
	local k = 1
	local top, bottom, left, right, width = 0, 0, 0, 0, 0
	local shore: { number } = {} -- world x per edge-layer row, as now drawn
	local pockets: { any } = {}
	local cloud = CLOUD
	local settled: { Vector2 } = {}
	local lastKey = ""
	local token = 0
	local running = false
	local idle = 0
	local fallback = false
	local rows: { Frame } = {}

	-- A layer: an ImageLabel over the region with its EditableImage and pixel buffer.
	local function layer(name: string, z: number): any
		return { label = Ui.new("ImageLabel", { Name = name, BackgroundTransparency = 1, ZIndex = z, ResampleMode = Enum.ResamplerMode.Default, Parent = holder }), w = 0, h = 0, px = 1 }
	end
	local edgeL, driftL = layer("Mist", 1), layer("Drift", 2)
	local fillRow = buffer.create(0) -- one edge-layer row of plain fill, copied in bulk

	local function fit(L: any, want: number): boolean
		local w = math.clamp(math.ceil(width / want), 8, 1024)
		local h = math.clamp(math.ceil((bottom - top) / want), 8, 1024)
		L.px = math.max(width / w, (bottom - top) / h)
		L.label.Position = UDim2.fromOffset(left, top)
		L.label.Size = UDim2.fromOffset(w * L.px, h * L.px)
		if L.img and L.w == w and L.h == h then
			return true
		end
		if L.img then
			L.img:Destroy()
			L.img = nil
		end
		local ok, made = pcall(function()
			return AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
		end)
		if not ok or not made then
			return false
		end
		L.img, L.w, L.h = made, w, h
		L.buf = buffer.create(w * h * 4)
		L.label.ImageContent = Content.fromObject(made)
		return true
	end

	-- The stand-in: one soft-edged frame per row from the shore to the right edge.
	local function paintFrames()
		local step = (bottom - top) / math.max(1, #shore)
		for i, x in shore do
			local f = rows[i]
			if not f then
				f = Ui.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = fill, Parent = holder })
				Ui.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, 0), NumberSequenceKeypoint.new(1, 0) }), Parent = f })
				rows[i] = f
			end
			f.Visible = true
			f.Position = UDim2.fromOffset(x - EDGE * k * 0.5, top + (i - 1) * step)
			f.Size = UDim2.fromOffset(math.max(0, right - x + EDGE * k * 0.5), step + 1)
		end
		for i = #shore + 1, #rows do
			rows[i].Visible = false
		end
	end

	-- The edge's shape: the shore, the pockets, and fixed cloud noise. Edge-field units.
	local sa, sb = 1, 1
	local function shapeAt(wx: number, wy: number, s: number, near: { any }?): number
		local field = (wx - s) / (EDGE * k)
		if near then
			for _, p in near do
				local dx, dy = wx - p.x, wy - p.y
				local d2 = dx * dx + dy * dy
				if d2 < p.r * p.r then
					field -= (1 - math.sqrt(d2) / p.r) * 3.2 * p.u
				end
			end
		end
		local n = sample(wx * sa, wy * sa) * 0.8 + sample(wx * sb + 37, wy * sb + 11) * 0.2
		return field + (n - 0.5) * cloud
	end
	local function pocketsNear(wy: number): { any }?
		local near: { any }? = nil
		for _, p in pockets do
			if p.u > 0 and math.abs(wy - p.y) < p.r then
				near = near or {}
				table.insert(near :: { any }, p)
			end
		end
		return near
	end
	local function shoreAtY(wy: number): number
		local i = math.clamp(math.floor((wy - top) / edgeL.px) + 1, 1, math.max(1, #shore))
		return shore[i] or 0
	end

	-- The edge layer: paper, a crisp solid line, then flat fog.
	local function paintEdge()
		local L = edgeL
		local buf: buffer = L.buf
		local W, H, px = L.w, L.h, L.px
		local E = EDGE * k
		local pix = px / E
		local lineW = math.max(LINE * k / E, 1.3 * pix)
		sa, sb = 1 / math.max(6.5 * k, 2.4 * px), 1 / math.max(2.9 * k, 1.3 * px)
		if buffer.len(fillRow) ~= W * 4 then
			fillRow = buffer.create(W * 4)
			local packed = math.floor(fr) + math.floor(fg) * 256 + math.floor(fb) * 65536 + 255 * 16777216
			for i = 0, W - 1 do
				buffer.writeu32(fillRow, i * 4, packed)
			end
		end
		local hi = lineW + pix
		local reachL, reachR = (-pix - cloud * 0.5) * E - px, (hi + cloud * 0.5) * E + px
		for py = 0, H - 1 do
			local wy = top + (py + 0.5) * px
			local s = shore[py + 1] or shore[#shore]
			local base = py * W * 4
			-- Only the band along the edge is worked out: paper left of it, plain fog right of it.
			local x0, x1 = s + reachL, s + reachR
			local near = pocketsNear(wy)
			if near then
				for _, p in near do
					x0 = math.min(x0, p.x - p.r + reachL)
					x1 = math.max(x1, p.x + p.r + reachR)
				end
			end
			local qa = math.clamp(math.floor((x0 - left) / px), 0, W)
			local qb = math.clamp(math.ceil((x1 - left) / px), qa, W)
			if qa > 0 then
				buffer.fill(buf, base, 0, qa * 4)
			end
			if qb < W then
				buffer.copy(buf, base + qb * 4, fillRow, qb * 4, (W - qb) * 4)
			end
			for qx = qa, qb - 1 do
				local g = shapeAt(left + (qx + 0.5) * px, wy, s, near)
				local o = base + qx * 4
				if g <= -pix then
					buffer.writeu32(buf, o, 0)
				elseif g >= hi then
					buffer.copy(buf, o, fillRow, 0, 4)
				else
					-- Anti-aliased over one pixel on both sides of the line.
					local a = math.clamp(g / pix + 0.5, 0, 1)
					local m = math.clamp((lineW - g) / pix + 0.5, 0, 1)
					buffer.writeu8(buf, o, fr + (lr - fr) * m)
					buffer.writeu8(buf, o + 1, fg + (lg - fg) * m)
					buffer.writeu8(buf, o + 2, fb + (lb - fb) * m)
					buffer.writeu8(buf, o + 3, a * 255)
				end
			end
		end
		L.img:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
	end

	-- The drift layer: faint light wisps over the fog, kept inside the line.
	local function paintDrift(now: number)
		local L = driftL
		if not L.img then
			return
		end
		local buf: buffer = L.buf
		local W, H, px = L.w, L.h, L.px
		local E = EDGE * k
		local inset = (LINE * k + px * 2) / E -- stays clear of the line, so the line stays crisp
		local ramp = px * 1.5 / E
		local s1, s2 = 1 / (14 * k), 1 / (6 * k)
		local ax, ay, bx, by = now * 2.4, now * 0.9, -now * 1.6, now * 1.2
		for py = 0, H - 1 do
			local wy = top + (py + 0.5) * px
			local s = shoreAtY(wy)
			local near = pocketsNear(wy)
			local base = py * W * 4
			for qx = 0, W - 1 do
				local wx = left + (qx + 0.5) * px
				local o = base + qx * 4
				local field = (wx - s) / E
				if field < -cloud * 0.5 then
					buffer.writeu32(buf, o, 0)
				else
					local g = shapeAt(wx, wy, s, near)
					local inside = math.clamp((g - inset) / ramp, 0, 1)
					if inside <= 0 then
						buffer.writeu32(buf, o, 0)
					else
						local n = sample(wx * s1 + ax, wy * s1 + ay) * 0.65 + sample(wx * s2 + bx, wy * s2 + by) * 0.35
						local a = math.clamp((n - 0.5) * 2.4, 0, 1) * WISP * inside
						buffer.writeu32(buf, o, wr + wg * 256 + wb * 65536 + math.floor(a * 255) * 16777216)
					end
				end
			end
		end
		L.img:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
	end

	local function paint(now: number)
		if fallback then
			paintFrames()
			return
		end
		paintEdge()
		paintDrift(now)
	end

	-- Lay out the region for the shores it must show, then size both layers to it.
	local function region(lo: number, hi: number)
		left = math.floor(lo - EDGE * k * (1.2 + CLOUD) - 20)
		width = math.ceil(math.max(right, hi + 240 * k) - left)
		right = left + width
		if fallback then
			return
		end
		local low = if Ui.motion.lowDetail() then 1.3 else 1
		if not fit(edgeL, EDGE_PX * math.max(k, 0.75) * low) or not fit(driftL, DRIFT_PX * math.max(k, 0.75)) then
			fallback = true
			edgeL.label.Visible, driftL.label.Visible = false, false
		end
	end

	local function rowsFor(points: { Vector2 }, far: number): { number }
		local n = if fallback then math.ceil((bottom - top) / 6) else math.max(edgeL.h, 1)
		local out = table.create(n)
		local step = (bottom - top) / n
		for i = 1, n do
			out[i] = shoreAt(top + (i - 0.5) * step, points, k, far)
		end
		return out
	end

	-- The settled edge, for panning: the noise can push it out by half a cloud.
	local function frontierOf(r: { number }): number
		local m = 0
		for _, x in r do
			m = math.max(m, x)
		end
		return m + EDGE * k * CLOUD * 0.5
	end

	function fog.set(points: { Vector2 }, scale: number, y0: number, y1: number, animate: boolean, minRight: number?)
		local parts = { `{scale}:{y0}:{y1}:{math.floor(minRight or 0)}` }
		for _, p in points do
			table.insert(parts, `{math.floor(p.X)},{math.floor(p.Y)}`)
		end
		local key = table.concat(parts, "|")
		if key == lastKey then
			return
		end
		lastKey = key
		local resized = scale ~= k or y0 ~= top or y1 ~= bottom
		k, top, bottom = scale, y0, y1
		right = minRight or right
		local far = farOf(points)
		-- What is new since the last settled picture breaks open.
		local fresh = {}
		for _, p in points do
			local seen = false
			for _, q in settled do
				if (q - p).Magnitude < 1 then
					seen = true
					break
				end
			end
			if not seen then
				table.insert(fresh, p)
			end
		end
		token += 1
		local before = settled
		settled = table.clone(points)
		if not animate or resized or #before == 0 or #fresh == 0 then
			pockets = {}
			cloud = CLOUD
			-- First pass sizes the region, second fills its rows.
			region(far - 60 * k, far + 140 * k)
			shore = rowsFor(points, far)
			fog.frontier = frontierOf(shore)
			region(minOf(shore), fog.frontier)
			shore = rowsFor(points, far)
			paint(os.clock())
			return
		end
		-- The reveal: the region covers both pictures for the whole animation.
		local farFrom = farOf(before)
		region(math.min(farFrom, far) - 60 * k, far + 140 * k)
		local from = rowsFor(before, farFrom)
		local to = rowsFor(points, far)
		fog.frontier = frontierOf(to)
		region(math.min(minOf(from), minOf(to)), fog.frontier)
		from = rowsFor(before, farFrom)
		to = rowsFor(points, far)
		pockets = {}
		for i, p in fresh do
			table.insert(pockets, { x = p.X, y = p.Y, r = 0, u = 0, j = i - 1 })
		end
		local mine = token
		local seed = (os.clock() * 7) % 50
		local step = (bottom - top) / #to
		local t0 = os.clock()
		shore = table.clone(from)
		task.spawn(function()
			while token == mine do
				local t = (os.clock() - t0) / SECONDS
				-- The islands' pockets open first, a beat apart.
				for _, p in pockets do
					local u = smooth((t - 0.04 - 0.08 * p.j) / 0.42)
					p.r = 170 * k * (0.35 + 0.65 * u)
					p.u = u * (1 - smooth((t - 0.82) / 0.18))
				end
				-- Then the shore runs out to them, unevenly down its length.
				for i = 1, #to do
					local y = top + (i - 0.5) * step
					local delay = 0.18 + 0.28 * math.clamp(math.noise(y / (140 * k), seed) + 0.5, 0, 1)
					shore[i] = from[i] + (to[i] - from[i]) * smooth((t - delay) / 0.5)
				end
				-- The clouds tear more while they move.
				cloud = CLOUD * (1 + 0.45 * math.sin(math.pi * math.clamp(t, 0, 1)))
				if t >= 1 then
					shore = to
					pockets = {}
					cloud = CLOUD
					paint(os.clock())
					break
				end
				paint(os.clock())
				RunService.RenderStepped:Wait()
			end
		end)
	end

	-- The faint texture drifts while the map is up, unless motion is reduced or detail is low.
	local conn: RBXScriptConnection? = nil
	function fog.run(on: boolean)
		running = on
		if on and not conn then
			conn = RunService.RenderStepped:Connect(function(dt)
				if not running or fallback or Ui.reducedMotion() or Ui.motion.lowDetail() or #pockets > 0 then
					return
				end
				idle += dt
				if idle >= 1 / IDLE_FPS then
					idle = 0
					paintDrift(os.clock())
				end
			end)
		elseif not on and conn then
			conn:Disconnect()
			conn = nil
		end
	end

	return fog
end

return MapFog
