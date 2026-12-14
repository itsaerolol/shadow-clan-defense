-- Studio-only client bridge for MCP checks (m3-spec S0). Creates
-- PlayerScripts.Client.Dev.DevClient (a BindableFunction). execute_luau on the Client
-- runs in a fresh VM, so it calls this to reach the live UI modules:
--
--   local D = game.Players.LocalPlayer.PlayerScripts.Client.Dev.DevClient
--   return D:Invoke("audit")            -- JSON lists from UiAudit
--   D:Invoke("input", "Touch")           -- force Ui.input(): "Touch" | "Mouse" | "auto"
--   D:Invoke("tapWorld", x, z)           -- same handler TouchTapInWorld calls
--   D:Invoke("tapScreen", x, y)          -- a world tap at a screen point
--   D:Invoke("gatePlace", "start")       -- GATE button, then "back", "on", "place", "cancel", "state"
--   D:Invoke("counts")                   -- instance and effect counts (performance)
--   D:Invoke("touch")                    -- probe facts: TouchEnabled, PreferredInput, TouchGui rects
--   D:Invoke("audio", "load")            -- A2: every non-zero id loads; TimeLength per row
--   D:Invoke("audio", "counts")          -- A3: plays per row since "reset"; maxPlaying (A4)
--   D:Invoke("audio", "reset")
--   D:Invoke("audio", "step", "SFX", 0)  -- A5: slider step 0..10, returns the group volume
--   D:Invoke("audio", "play", name)      -- play one row now
--   D:Invoke("fx", "hit", Vector3, "Fire", "strong") -- fire one effect from FxPool.effects (X1)
--   D:Invoke("fxScale", 0.2)             -- slow every effect and emitter (X2 timelines)
--   D:Invoke("oniBars")                  -- every live oni has a bar, an icon and a rim in its element
--   D:Invoke("oniWatch", 20)             -- yields: every oni that spawns in 20 s has them at once
--   D:Invoke("oniPerf", 3)               -- WO1, WO2: yields about 20 s, draw calls with each layer off
--   D:Invoke("vp1", 60)                  -- VP1: draw calls and triangles during DevChecks vp1 (45 for team)
--   D:Invoke("farSweep", { 24, 28 })     -- after farfill: draw calls and triangles by full-look count
--   D:Invoke("triSplit")                 -- WO2: triangles by layer (Art folders, Oni, Towers, Gates)
--   D:Invoke("oniPool", "start", 30)     -- WO4: 64 frames, instance count, bar pass time
--   D:Invoke("oniPool", "report")
--   D:Invoke("remote", "ForgeCraft", "iron_kunai") -- a lobby remote from the client
--   D:Invoke("motion")                   -- WM1: groups, parts, meanMs, p95Ms of the Ambient runner
--   D:Invoke("motion", 3)                -- WM2, WM3: also the CFrame writes made over 3 s (yields)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Stats = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

if not RunService:IsStudio() then
	return
end

local Ui = require(script.Parent.Parent.Core.Ui)
local Audit = require(script.Parent.UiAudit)
local matchFolder = script.Parent.Parent:FindFirstChild("Match") -- absent in the Lobby build
local FxPool = if matchFolder then require(matchFolder:WaitForChild("FxPool")) :: any else nil
local player = Players.LocalPlayer

local function rectOf(g: GuiObject?)
	if not g then
		return nil
	end
	local p, s = g.AbsolutePosition, g.AbsoluteSize
	return { x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y }
end

local api = {}

function api.audit()
	local reserves = nil
	if Ui.input() == "Touch" then
		reserves = { Left = Ui.reserve("Left"), Right = Ui.reserve("Right") }
	end
	local r = Audit.run(reserves)
	r.input = Ui.input()
	r.compact = Ui.compact()
	r.scale = Ui.scale()
	r.viewport = { Ui.viewport().X, Ui.viewport().Y }
	return r
end

-- pixels WxH (M5 review R8): lay the screen out as if it were W x H under touch, then the
-- smallest tappable side in px and every button under 44 px. Sizes are real for that scale;
-- positions are not (the window keeps its own size).
function api.pixels(size: string)
	local Layout = { forceInput = Ui.forceInput, forceViewport = Ui.forceViewport, scale = Ui.scale }
	local w, h = string.match(size, "(%d+)x(%d+)")
	Layout.forceInput("Touch")
	Layout.forceViewport(Vector2.new(tonumber(w) :: number, tonumber(h) :: number))
	task.wait(0.3)
	local r = Audit.run(nil)
	local worst, name = math.huge, ""
	for _, t in r.rects do
		if math.min(t.w, t.h) < worst then
			worst, name = math.min(t.w, t.h), t.name
		end
	end
	local scale = Layout.scale()
	Layout.forceViewport(nil)
	Layout.forceInput(nil)
	return { scale = scale, worst = worst, name = name, small = r.small, taps = #r.rects }
end

function api.input(mode: string)
	Ui.forceInput(if mode == "auto" then nil else mode)
	return Ui.input()
end

function api.tapWorld(x: number, z: number)
	local fn = Ui.hooks.tapWorld
	if not fn then
		return "no tapWorld hook yet"
	end
	return fn(Vector3.new(x, workspace:GetAttribute("GroundY") or 0, z))
end

function api.tapScreen(x: number, y: number)
	local fn = Ui.hooks.tapScreen
	if not fn then
		return "no tapScreen hook yet"
	end
	return fn(Vector2.new(x, y))
end

-- The gate ghost (GatePlace): its spot, reason and button sizes after the step.
function api.gatePlace(op: string?)
	local fn = Ui.hooks.gatePlace
	if not fn then
		return "no gatePlace hook yet"
	end
	return fn(op or "state")
end

function api.touch()
	local pg = player:WaitForChild("PlayerGui")
	local tg = pg:FindFirstChild("TouchGui")
	local frame = tg and tg:FindFirstChild("TouchControlFrame")
	local stick = frame and (frame:FindFirstChild("ThumbstickFrame") or frame:FindFirstChild("DynamicThumbstickFrame"))
	local jump = frame and frame:FindFirstChild("JumpButton")
	local inset = GuiService:GetGuiInset()
	return {
		touchEnabled = UserInputService.TouchEnabled,
		mouseEnabled = UserInputService.MouseEnabled,
		preferred = tostring(UserInputService.PreferredInput),
		lastInput = tostring(UserInputService:GetLastInputType()),
		touchGui = tg ~= nil,
		stick = stick and { name = stick.Name, rect = rectOf(stick) },
		jump = jump and rectOf(jump),
		inset = { inset.X, inset.Y },
		topbarInset = { GuiService.TopbarInset.Min.X, GuiService.TopbarInset.Min.Y, GuiService.TopbarInset.Max.X, GuiService.TopbarInset.Max.Y },
		viewport = { Ui.viewport().X, Ui.viewport().Y },
		camera = { workspace.CurrentCamera.ViewportSize.X, workspace.CurrentCamera.ViewportSize.Y },
		compact = Ui.compact(),
		scale = Ui.scale(),
		reserves = { Left = Ui.reserve("Left"), Right = Ui.reserve("Right") },
		reducedMotion = (pcall(function()
			return GuiService.ReducedMotionEnabled
		end)),
	}
end

-- Counts for the performance budget (m3-spec 7.2). More rows arrive with S8 to S11.
function api.counts()
	local c = { particles = 0, emittersOn = 0, beams = 0, highlights = 0, lights = 0, billboards = 0, soundsPlaying = 0, parts = 0, shadowParts = 0 }
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") then
			c.parts += 1
			if d.CastShadow and d.Transparency < 1 then
				c.shadowParts += 1
			end
		elseif d:IsA("ParticleEmitter") then
			c.particles += 1
			if d.Enabled then
				c.emittersOn += 1
			end
		elseif d:IsA("Beam") then
			c.beams += 1
		elseif d:IsA("Highlight") then
			c.highlights += if d.Enabled then 1 else 0 -- pooled rims wait disabled
		elseif d:IsA("Light") then
			c.lights += 1
		elseif d:IsA("Sound") and d.Playing then
			c.soundsPlaying += 1
		end
	end
	for _, d in player.PlayerGui:GetDescendants() do
		if d:IsA("BillboardGui") then
			c.billboards += 1
		elseif d:IsA("Highlight") then
			c.highlights += 1
		end
	end
	for _, d in game:GetService("SoundService"):GetDescendants() do
		if d:IsA("Sound") and d.Playing then
			c.soundsPlaying += 1
		end
	end
	local ok, stats = pcall(function()
		return {
			frameTime = Stats.FrameTime,
			drawcalls = Stats.SceneDrawcallCount,
			triangles = Stats.SceneTriangleCount,
			shadowDrawcalls = Stats.ShadowsDrawcallCount,
			instances = Stats.InstanceCount,
			memoryMb = Stats:GetTotalMemoryUsageMb(),
		}
	end)
	c.stats = if ok then stats else tostring(stats)
	c.fx = FxPool.stats()
	return c
end

function api.fx(name: string, ...: any)
	local f = FxPool.effects[name]
	assert(f, `no effect {name}`)
	f(...)
	return true
end

-- pref key value: set a session setting (lowDetail, reduceMotion) as the Settings panel would.
local Prefs = require(script.Parent.Parent.Core.Prefs)
function api.pref(key: string, value: any)
	Prefs.set(key, value)
	return Prefs.get(key)
end

-- emitted: particles sent by FxPool.emit so far.
function api.emitted()
	return FxPool.emitted
end

function api.fxScale(s: number)
	FxPool.setTimeScale(s)
	return FxPool.timeScale
end

-- perf start seconds | perf report: RenderStepped dt samples plus the counts.
local samples = {}
local sampling = false
-- Sounds (m3-spec 8.6 A2 to A5).
local ContentProvider = game:GetService("ContentProvider")
local Sounds = require(ReplicatedStorage.Shared.Sounds)
local Audio = Ui.audio
local maxPlaying = 0
local voiceRun: any = { running = false }
local playTimes: { [string]: number } = {} -- last play time per sound name
local placedTimes: { number } = {}
Audio.onPlay = function(name: string)
	maxPlaying = math.max(maxPlaying, Audio.playing())
	playTimes[name] = os.clock()
end
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Placed").OnClientEvent:Connect(function()
	table.insert(placedTimes, os.clock())
end)
function api.audio(op: string, a: any, b: any)
	if op == "load" then
		local out = {}
		local probes = {}
		for name, row in Sounds do
			if row.id ~= "" then
				local snd = Instance.new("Sound")
				snd.Name = name
				snd.SoundId = row.id
				snd.Parent = game:GetService("SoundService")
				probes[name] = snd
			end
		end
		local list = {}
		for _, snd in probes do
			table.insert(list, snd)
		end
		local failed = {}
		ContentProvider:PreloadAsync(list, function(id, status)
			if status ~= Enum.AssetFetchStatus.Success then
				failed[id] = status.Name
			end
		end)
		local t0 = os.clock()
		while os.clock() - t0 < 10 do
			local all = true
			for _, snd in probes do
				if not snd.IsLoaded then
					all = false
				end
			end
			if all then
				break
			end
			task.wait(0.2)
		end
		for name, snd in probes do
			local row = Sounds[name]
			out[name] = { id = row.id, loaded = snd.IsLoaded, length = math.floor(snd.TimeLength * 100) / 100, stop = row.stop, loop = row.loop, tier = row.tier, failed = failed[row.id] }
			snd:Destroy()
		end
		return out
	elseif op == "placeTiming" then
		-- ms from the last Placed event (the place flash starts in the same frame) to the place sound.
		local placed = placedTimes[#placedTimes]
		local snd = playTimes[a or "place"]
		return { placedAgo = placed and (os.clock() - placed) * 1000, soundAfterPlacedMs = (placed and snd) and (snd - placed) * 1000 or nil }
	elseif op == "counts" then
		return { counts = Audio.counts, maxPlaying = maxPlaying, playing = Audio.playing() }
	elseif op == "voices" then
		-- A4 (m3 review M7): every playing Sound anywhere the client can see, split by SoundGroup,
		-- sampled each Heartbeat for `a` seconds. Fails if SFX voices pass the cap or a play made
		-- a Sound outside the pool (SFX instances over the pool size). `voices report` reads it.
		if a == "report" then
			return voiceRun
		end
		local roots = { workspace, game:GetService("SoundService"), Players.LocalPlayer:WaitForChild("PlayerGui"), ReplicatedStorage }
		local sounds: { [Sound]: boolean } = {}
		local conns = {}
		for _, r in roots do
			for _, d in r:GetDescendants() do
				if d:IsA("Sound") then
					sounds[d] = true
				end
			end
			table.insert(conns, r.DescendantAdded:Connect(function(d)
				if d:IsA("Sound") then
					sounds[d] = true
				end
			end))
		end
		voiceRun = { running = true, maxSfx = 0, maxOther = 0, maxTotal = 0, sfxInstances = 0, frames = 0, cap = Audio.MAX_VOICES, pool = 2 * Audio.MAX_VOICES }
		local run = voiceRun
		table.insert(conns, RunService.Heartbeat:Connect(function()
			local sfx, other, sfxInst = 0, 0, 0
			for snd in sounds do
				if snd.Parent == nil then
					sounds[snd] = nil
					continue
				end
				-- One-shot SFX: the 12 pooled voices (a world and a flat Sound each). Loops and music
				-- count as other.
				local isSfx = snd.SoundGroup ~= nil and snd.SoundGroup.Name == "SFX" and not snd.Looped
				if isSfx then
					sfxInst += 1
				end
				if snd.Playing then
					if isSfx then
						sfx += 1
					else
						other += 1
					end
				end
			end
			run.frames += 1
			run.maxSfx = math.max(run.maxSfx, sfx)
			run.maxOther = math.max(run.maxOther, other)
			run.maxTotal = math.max(run.maxTotal, sfx + other)
			run.sfxInstances = math.max(run.sfxInstances, sfxInst)
		end))
		task.delay(a or 30, function()
			for _, c in conns do
				c:Disconnect()
			end
			run.running = false
		end)
		return "sampling"
	elseif op == "reset" then
		table.clear(Audio.counts)
		maxPlaying = 0
		return true
	elseif op == "step" then
		Audio.setStep(a, b)
		local g = Audio.group(a)
		return g and g.Volume
	elseif op == "play" then
		Audio.play(a)
		return Audio.counts[a] or 0
	end
	return "load | counts | reset | step group n | play name"
end

-- P18 (m4-spec 12.2): what the client's ProfileView holds. Top keys only, plus a few values.
function api.profileView()
	local PV = require(script.Parent.Parent.Core.ProfileView)
	local d = PV.data
	if not d then
		return { loaded = false }
	end
	local keys = {}
	for k in d do
		table.insert(keys, k)
	end
	table.sort(keys)
	return { loaded = true, keys = keys, koban = d.wallet and d.wallet.koban, units = d.units and d.units.owned and d.units.owned.u1 ~= nil, ledger = d.ledger ~= nil, receipts = d.shop ~= nil and d.shop.receipts ~= nil, lock = d.lock ~= nil, music = Prefs.get("music") }
end

function api.perf(op: string, seconds: number?)
	if op == "start" then
		table.clear(samples)
		sampling = true
		local conn
		conn = RunService.RenderStepped:Connect(function(dt)
			table.insert(samples, dt * 1000)
		end)
		task.delay(seconds or 30, function()
			conn:Disconnect()
			sampling = false
		end)
		return "sampling"
	end
	local sorted = table.clone(samples)
	table.sort(sorted)
	local sum = 0
	for _, v in sorted do
		sum += v
	end
	local n = #sorted
	local r = api.counts()
	r.sampling = sampling
	r.frames = n
	r.dtMean = if n > 0 then sum / n else 0
	r.dtP95 = if n > 0 then sorted[math.max(1, math.ceil(n * 0.95))] else 0
	r.dtMax = if n > 0 then sorted[n] else 0
	r.fps = if r.dtMean > 0 then 1000 / r.dtMean else 0
	return r
end

-- Oni bars and rims (world-pass 3.7.1, A156, A157). Bars are pooled frames in PlayerGui.OniBars
-- carrying the oni's OniId; rims are pooled Highlights "OniRim" in workspace.OniRims on the nearest
-- oni on screen (A328), or a Part "OniRim" in each oni.
local function liveOni(): { Model }
	local out = {}
	for _, o in CollectionService:GetTagged("Oni") do
		if o:IsA("Model") and not o:GetAttribute("Dying") and not o:GetAttribute("Leaked") then
			table.insert(out, o)
		end
	end
	return out
end

-- OniId to bar frame, for the bars in use.
local function barsInUse(): { [number]: any }
	local out = {}
	local gui = player.PlayerGui:FindFirstChild("OniBars")
	for _, f in (if gui then gui:GetChildren() else {}) do
		local id = f:GetAttribute("OniId")
		if id and id ~= 0 then
			out[id] = f
		end
	end
	return out
end

-- "" when right, else what is wrong with the bar and its icon.
local function barWrong(model: Model, bar: any): string
	if not bar then
		return "no bar"
	end
	local Config = require(ReplicatedStorage.Shared.Config)
	local element = model:GetAttribute("Element")
	local bright = Ui.T.element[element].bright
	if bar.Disc.BackgroundColor3 ~= bright then
		return "icon colour is not " .. element
	end
	for _, glyph in bar.Disc:GetChildren() do
		if glyph:IsA("Frame") and glyph.Visible ~= (glyph.Name == element .. "Mark") then
			return "icon glyph is not " .. element
		end
	end
	local low = (model:GetAttribute("Hp") or 1) / math.max(model:GetAttribute("MaxHp") or 1, 1) < Config.PERF.oniBar.lowHp
	if bar.Back.Fill.BackgroundColor3 ~= (if low then Ui.T.health.critical[1] else bright) then
		return "fill colour"
	end
	if bar.Shell.Visible ~= ((model:GetAttribute("Shield") or 0) > 0) then
		return "shell strip"
	end
	return ""
end

-- The enabled rim on this oni, and how many rims are enabled.
local function rimOf(model: Model?): (Highlight?, number)
	local folder = workspace:FindFirstChild("OniRims")
	local found, on = nil, 0
	for _, hl in (if folder then folder:GetChildren() else {}) do
		if hl:IsA("Highlight") and hl.Enabled then
			on += 1
			if hl.Adornee == model then
				found = hl
			end
		end
	end
	return found, on
end

local function headOnScreen(model: Model): boolean
	local head = model:FindFirstChild("Head") :: BasePart?
	if not head then
		return false
	end
	local _, on = workspace.CurrentCamera:WorldToViewportPoint(head.Position)
	return on
end

-- How many rims the screen should show now (A328).
local function rimsWanted(): number
	if player:GetAttribute("DevNoOniOutlines") == true then
		return 0
	end
	local seen = 0
	for _, o in liveOni() do
		if o:GetAttribute("Boss") or headOnScreen(o) then
			seen += 1
		end
	end
	local near = require(ReplicatedStorage.Shared.Config).PERF.oniRimNear
	return math.min(seen, if Prefs.get("lowDetail") == true then near.low else math.clamp(near.total - seen, near.min, near.max))
end

local function rimWrong(model: Model): string
	local Config = require(ReplicatedStorage.Shared.Config)
	local element = model:GetAttribute("Element")
	local bright = Ui.T.element[element].bright
	local low = Prefs.get("lowDetail") == true
	if Config.PERF.oniRim == "part" then
		local p = model:FindFirstChild("OniRim") :: BasePart?
		if not p then
			return "no rim part"
		end
		return if p.Color ~= bright then "rim is not " .. element elseif not low and p.Transparency >= 1 then "rim is off" else ""
	end
	local hl, on = rimOf(model)
	if hl then
		return if hl.OutlineColor ~= bright then "rim is not " .. element else ""
	end
	-- None is right off screen, or once the nearer oni have used up the rims.
	return if not headOnScreen(model) or on >= rimsWanted() then "" else "no rim"
end

local function oniTitle(model: Model): string
	return `{model.Name} {model:GetAttribute("OniId")}`
end

function api.oniBars()
	local list = liveOni()
	local bars = barsInUse()
	local r = { oni = #list, bars = 0, rims = 0, onScreen = 0, hiddenOnScreen = 0, billboards = 0, elements = {}, bad = {} }
	local cam = workspace.CurrentCamera
	for _, model in list do
		local element = model:GetAttribute("Element")
		r.elements[element] = (r.elements[element] or 0) + 1
		local bar = bars[model:GetAttribute("OniId")]
		local why = barWrong(model, bar)
		if why == "" then
			r.bars += 1
		else
			table.insert(r.bad, `{oniTitle(model)}: {why}`)
		end
		local rim = rimWrong(model)
		if rim == "" then
			r.rims += 1
		else
			table.insert(r.bad, `{oniTitle(model)}: {rim}`)
		end
		local head = model:FindFirstChild("Head") :: BasePart?
		if head and bar then
			local _, on = cam:WorldToViewportPoint(head.Position)
			if on then
				r.onScreen += 1
				if not bar.Visible then
					r.hiddenOnScreen += 1
				end
			end
		end
	end
	for _, root in { workspace, player.PlayerGui } do
		for _, d in root:GetDescendants() do
			if d:IsA("BillboardGui") and d.Name == "OniBar" then
				r.billboards += 1
			end
		end
	end
	if require(ReplicatedStorage.Shared.Config).PERF.oniRim == "highlight" then
		-- `rims` above counts oni whose rim state is right; report the rims really on.
		r.rimsOk = r.rims
		r.rims = select(2, rimOf(nil))
		r.rimsWanted = rimsWanted()
	end
	r.pass = #list > 0 and r.bars == #list and (r.rimsOk or r.rims) == #list and #r.bad == 0 and r.hiddenOnScreen == 0 and r.billboards == 0
	return r
end

-- Watches new oni: a bar two frames after it appears, the rim within 0.5 s.
function api.oniWatch(seconds: number?)
	local r = { added = 0, late = {} :: { string } }
	local conn = CollectionService:GetInstanceAddedSignal("Oni"):Connect(function(model)
		r.added += 1
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		local function gone()
			return not model.Parent or model:GetAttribute("Dying") or model:GetAttribute("Leaked")
		end
		if not gone() and not barsInUse()[model:GetAttribute("OniId")] then
			table.insert(r.late, `{oniTitle(model)}: no bar at spawn`)
		end
		task.wait(0.5)
		local why = if gone() then "" else rimWrong(model)
		if why ~= "" then
			table.insert(r.late, `{oniTitle(model)}: {why}`)
		end
	end)
	task.wait(seconds or 20)
	conn:Disconnect()
	task.wait(0.6)
	return { added = r.added, late = r.late, pass = r.added > 0 and #r.late == 0 }
end

-- WO2 (and WO1 with 20 oni of one element): the evaluation camera (focus 5, 0, -30 plus 0, 38, 46),
-- four layers: everything, no rims, no bars, neither. Run it about 20 s into DevChecks
-- `stressWO2` (60 oni, solo) or `stress` (a team of 4, capped at 45), when the pile is full. Pass
-- line: 40 or more oni, the full scene at or under 900 draw calls and 500k triangles (A148).
function api.oniPerf(seconds: number?)
	local cam = workspace.CurrentCamera
	if cam.ViewportSize.X < 3 then
		return "no viewport: show the Studio window"
	end
	local ground = workspace:GetAttribute("GroundY") or 0
	local focus = Vector3.new(5, ground, -30)
	local at = CFrame.lookAt(focus + Vector3.new(0, 38, 46), focus)
	local oldType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("OniPerfCam", Enum.RenderPriority.Camera.Value, function()
		cam.CFrame = at
	end)
	local function median(t: { number }): number
		table.sort(t)
		return t[math.max(1, math.ceil(#t / 2))]
	end
	local r = { modes = {}, viewport = { cam.ViewportSize.X, cam.ViewportSize.Y } }
	for _, mode in { { "full", false, false }, { "noRims", false, true }, { "noBars", true, false }, { "neither", true, true } } do
		player:SetAttribute("DevNoOniBars", mode[2])
		player:SetAttribute("DevNoOniOutlines", mode[3])
		task.wait(1.5)
		local calls, tris, ui2d, ui3d, dts = {}, {}, {}, {}, {}
		local oni = math.huge
		local t0 = os.clock()
		while os.clock() - t0 < (seconds or 3) do
			table.insert(dts, RunService.RenderStepped:Wait() * 1000)
			table.insert(calls, Stats.SceneDrawcallCount)
			table.insert(tris, Stats.SceneTriangleCount)
			table.insert(ui2d, Stats.UI2DDrawcallCount)
			table.insert(ui3d, Stats.UI3DDrawcallCount)
			oni = math.min(oni, #liveOni())
		end
		local mid = median(calls) -- sorts `calls`
		r.modes[mode[1]] = { oni = oni, rims = select(2, rimOf(nil)), drawCalls = mid, drawCallsMax = calls[#calls], triangles = median(tris), ui2d = median(ui2d), ui3d = median(ui3d), dtMs = median(dts) }
	end
	player:SetAttribute("DevNoOniBars", nil)
	player:SetAttribute("DevNoOniOutlines", nil)
	RunService:UnbindFromRenderStep("OniPerfCam")
	cam.CameraType = oldType
	local full = r.modes.full
	r.pass = full.oni >= 40 and full.drawCallsMax <= 900 and full.triangles <= 500000
	return r
end

-- VP1: run it 20 s into DevChecks `vp1 solo` (wantOni 60) or `vp1 team` (45), with the viewport
-- at 666 x 353. Measures the whole scene from A148's camera and from the map's own. Pass: 900
-- draw calls and 500k triangles or fewer from both, with the pile on screen.
function api.vp1(wantOni: number?, seconds: number?)
	local cam = workspace.CurrentCamera
	if cam.ViewportSize.X < 3 then
		return "no viewport: show the Studio window"
	end
	local Maps = require(game:GetService("ReplicatedStorage").Shared.Maps)
	local ground = workspace:GetAttribute("GroundY") or 0
	local map = Maps.data(workspace:GetAttribute("MapId") or Maps.first).camera
	local views = {
		a148 = { Vector3.new(5, ground, -30), Vector3.new(0, 38, 46) },
		map = { Vector3.new(map.focus.X, ground, map.focus.Z), map.offset },
	}
	local oldType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local want = wantOni or 60
	local r: any = { viewport = { cam.ViewportSize.X, cam.ViewportSize.Y }, views = {}, pass = true }
	for name, view in views do
		local at = CFrame.lookAt(view[1] + view[2], view[1])
		RunService:BindToRenderStep("Vp1Cam", Enum.RenderPriority.Camera.Value, function()
			cam.CFrame = at
		end)
		task.wait(1.5)
		local calls, tris = 0, 0
		local oni = math.huge
		local t0 = os.clock()
		while os.clock() - t0 < (seconds or 3) do
			RunService.RenderStepped:Wait()
			calls = math.max(calls, Stats.SceneDrawcallCount)
			tris = math.max(tris, Stats.SceneTriangleCount)
			oni = math.min(oni, #liveOni())
		end
		RunService:UnbindFromRenderStep("Vp1Cam")
		r.views[name] = { drawCalls = calls, triangles = tris, oni = oni }
		r.pass = r.pass and oni >= want - 5 and calls <= 900 and tris <= 500000
	end
	cam.CameraType = oldType
	return r
end

-- VP1 and gap 2: draw calls and triangles from the evaluation camera, far builds on and then off.
-- Run after DevChecks `farfill`. Pass line: far builds on, 900 draw calls and 500k triangles or fewer,
-- with ninjas really swapped (`swapped` is counted off the models, not read from the FarUnits script).
function api.farPerf(seconds: number?)
	local cam = workspace.CurrentCamera
	if cam.ViewportSize.X < 3 then
		return "no viewport: show the Studio window"
	end
	local ground = workspace:GetAttribute("GroundY") or 0
	local focus = Vector3.new(5, ground, -30)
	local at = CFrame.lookAt(focus + Vector3.new(0, 38, 46), focus)
	local oldType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("FarPerfCam", Enum.RenderPriority.Camera.Value, function()
		cam.CFrame = at
	end)
	local function median(t: { number }): number
		table.sort(t)
		return t[math.max(1, math.ceil(#t / 2))]
	end
	local runner = script.Parent.Parent:FindFirstChild("FarUnits", true)
	local r = { viewport = { cam.ViewportSize.X, cam.ViewportSize.Y }, low = Prefs.get("lowDetail") }
	local function swapped(): (number, number)
		local match = workspace:FindFirstChild("Match")
		local towers = match and match:FindFirstChild("Towers")
		local all, far = 0, 0
		for _, m in (if towers then towers:GetChildren() else {}) do
			all += 1
			if m:GetAttribute("Far") then
				far += 1
			end
		end
		return far, all
	end
	-- farfill's oni arrive over about 11 s. Measuring during that reads their arrival as a saving.
	local last, since, began = -1, os.clock(), os.clock()
	while os.clock() - since < 2 and os.clock() - began < 30 do
		local n = #liveOni()
		if n ~= last then
			last, since = n, os.clock()
		end
		task.wait(0.25)
	end
	-- On, off, on again: if the two "on" rows differ much, the scene moved and the gap means little.
	for _, mode in { { "farOn", false }, { "farOff", true }, { "farOnAgain", false } } do
		player:SetAttribute("DevNoFar", mode[2])
		task.wait(5) -- 120 swaps at maxSwaps a check take under 3 s
		local calls, tris, shadows, dts = {}, {}, {}, {}
		local t0 = os.clock()
		while os.clock() - t0 < (seconds or 3) do
			table.insert(dts, RunService.RenderStepped:Wait() * 1000)
			table.insert(calls, Stats.SceneDrawcallCount)
			table.insert(tris, Stats.SceneTriangleCount)
			table.insert(shadows, Stats.ShadowsDrawcallCount)
		end
		r[mode[1]] = {
			drawCalls = median(calls), drawCallsMax = calls[#calls], triangles = median(tris), shadowDrawCalls = median(shadows), dtMs = median(dts),
			far = runner and runner:GetAttribute("Far"), full = runner and runner:GetAttribute("Full"),
			oni = #liveOni(), seen = runner and runner:GetAttribute("Seen"),
		}
		r[mode[1]].swapped, r[mode[1]].towers = swapped()
	end
	player:SetAttribute("DevNoFar", nil)
	RunService:UnbindFromRenderStep("FarPerfCam")
	cam.CameraType = oldType
	r.loop = {
		found = runner ~= nil,
		watched = runner and runner:GetAttribute("Watched"),
		ready = runner and runner:GetAttribute("Ready"),
		seen = runner and runner:GetAttribute("Seen"),
		error = runner and runner:GetAttribute("Error"),
	}
	r.pass = r.farOn.swapped > 0 and r.farOff.swapped == 0 and r.farOn.drawCallsMax <= 900 and r.farOn.triangles <= 500000
	return r
end

-- The Full-detail budget by count: draw calls and triangles with `caps` ninjas on screen keeping the
-- full look, one row each, from farPerf's camera. Run after DevChecks `farfill`, Low detail off.
-- `ui2d` is the painted HUD's own draw calls; SceneDrawcallCount does not include them.
function api.farSweep(caps: { number }?, seconds: number?)
	local cam = workspace.CurrentCamera
	if cam.ViewportSize.X < 3 then
		return "no viewport: show the Studio window"
	end
	local ground = workspace:GetAttribute("GroundY") or 0
	local focus = Vector3.new(5, ground, -30)
	local at = CFrame.lookAt(focus + Vector3.new(0, 38, 46), focus)
	local oldType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("FarPerfCam", Enum.RenderPriority.Camera.Value, function()
		cam.CFrame = at
	end)
	local function median(t: { number }): number
		table.sort(t)
		return t[math.max(1, math.ceil(#t / 2))]
	end
	local runner = script.Parent.Parent:FindFirstChild("FarUnits", true)
	local last, since, began = -1, os.clock(), os.clock()
	while os.clock() - since < 2 and os.clock() - began < 30 do
		local n = #liveOni()
		if n ~= last then
			last, since = n, os.clock()
		end
		task.wait(0.25)
	end
	local r = { viewport = { cam.ViewportSize.X, cam.ViewportSize.Y }, low = Prefs.get("lowDetail"), rows = {} }
	for _, cap in caps or { 20, 24, 28, 32, 36 } do
		player:SetAttribute("DevFarFull", cap)
		task.wait(5)
		local calls, tris, ui2d = {}, {}, {}
		local t0 = os.clock()
		while os.clock() - t0 < (seconds or 3) do
			RunService.RenderStepped:Wait()
			table.insert(calls, Stats.SceneDrawcallCount)
			table.insert(tris, Stats.SceneTriangleCount)
			table.insert(ui2d, Stats.UI2DDrawcallCount)
		end
		local mid = median(calls) -- sorts `calls`
		table.insert(r.rows, {
			cap = cap, drawCalls = mid, drawCallsMax = calls[#calls], triangles = median(tris), ui2d = median(ui2d),
			fullSeen = runner and runner:GetAttribute("FullSeen"), far = runner and runner:GetAttribute("Far"),
			seen = runner and runner:GetAttribute("Seen"), oni = #liveOni(),
		})
	end
	player:SetAttribute("DevFarFull", nil)
	RunService:UnbindFromRenderStep("FarPerfCam")
	cam.CameraType = oldType
	return r
end

-- WO2 split: where the scene's triangles are. The same evaluation camera as oniPerf. Each layer
-- is hidden on this client only (Transparency 1, put back after), and the drop in
-- SceneTriangleCount is its cost. `rest` is what no layer holds (terrain, sky, effects). Also a
-- count by shape for each layer, so a cut can be priced from the code [world-pass R10]. Run it
-- with the pile full (DevChecks stressWO2, about 20 s in; it lasts 120 s). Yields about 55 s.
-- The pile changes while this runs, so each layer gets its own baseline taken just before it
-- is hidden, Oni goes first, and each layer reports the live oni count at both samples
-- (`oniBefore`, `oniAfter`). A layer whose counts differ is not a clean read.
local TRI = { Block = 12, Wedge = 8, CornerWedge = 8, Cylinder = 100, Ball = 430 }
function api.triSplit(seconds: number?)
	local cam = workspace.CurrentCamera
	if cam.ViewportSize.X < 3 then
		return "no viewport: show the Studio window"
	end
	local ground = workspace:GetAttribute("GroundY") or 0
	local focus = Vector3.new(5, ground, -30)
	local at = CFrame.lookAt(focus + Vector3.new(0, 38, 46), focus)
	local oldType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("TriSplitCam", Enum.RenderPriority.Camera.Value, function()
		cam.CFrame = at
	end)
	local function sample(): number
		task.wait(0.6)
		local t, t0 = {}, os.clock()
		while os.clock() - t0 < (seconds or 1) do
			RunService.RenderStepped:Wait()
			table.insert(t, Stats.SceneTriangleCount)
		end
		table.sort(t)
		return t[math.max(1, math.ceil(#t / 2))]
	end
	local layers: { { name: string, roots: { Instance } } } = {}
	local match = workspace:FindFirstChild("Match")
	local oniRoot = match and match:FindFirstChild("Oni")
	if oniRoot then
		table.insert(layers, { name = "Oni", roots = { oniRoot } })
	end
	if match then
		for _, c in match:GetChildren() do
			if c == oniRoot then
				continue
			end
			if c.Name == "Art" then
				for _, a in c:GetChildren() do
					table.insert(layers, { name = "Art." .. a.Name, roots = { a } })
				end
			else
				table.insert(layers, { name = c.Name, roots = { c } })
			end
		end
	end
	local chars = {}
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(chars, pl.Character)
		end
	end
	table.insert(layers, { name = "Characters", roots = chars })
	local farBlocks = workspace:FindFirstChild("FarUnits") -- the far ninjas' stand-in blocks
	if farBlocks then
		table.insert(layers, { name = "FarBlocks", roots = { farBlocks } })
	end
	local loose = {}
	for _, c in workspace:GetChildren() do
		if c ~= match and c ~= farBlocks and not c:IsA("Terrain") and not c:IsA("Camera") and not Players:GetPlayerFromCharacter(c) then
			table.insert(loose, c)
		end
	end
	table.insert(layers, { name = "WorkspaceOther", roots = loose })

	local full = sample()
	local r = { full = full, viewport = { cam.ViewportSize.X, cam.ViewportSize.Y }, oni = #liveOni(), layers = {} }
	local sum = 0
	for _, layer in layers do
		local before = sample()
		local oniBefore = #liveOni()
		local saved: { [Instance]: number } = {}
		local shapes = { parts = 0, meshParts = 0, specialMeshes = 0, estimate = 0 }
		local function walk(i: Instance)
			if i:IsA("BasePart") then
				saved[i] = i.Transparency
				i.Transparency = 1
				shapes.parts += 1
				if i:IsA("MeshPart") then
					shapes.meshParts += 1
				elseif i:FindFirstChildOfClass("SpecialMesh") then
					shapes.specialMeshes += 1
				else
					local kind = if i:IsA("WedgePart") then "Wedge" elseif i:IsA("CornerWedgePart") then "CornerWedge" elseif i:IsA("Part") then (i :: Part).Shape.Name else "Block"
					shapes[kind] = (shapes[kind] or 0) + 1
					shapes.estimate += TRI[kind] or 12
				end
			elseif i:IsA("Decal") then
				saved[i] = i.Transparency
				i.Transparency = 1
			end
		end
		for _, root in layer.roots do
			walk(root)
			for _, d in root:GetDescendants() do
				walk(d)
			end
		end
		local without = sample()
		for i, v in saved do
			if i.Parent then
				(i :: any).Transparency = v
			end
		end
		local cost = before - without
		sum += cost
		r.layers[layer.name] = { triangles = cost, baseline = before, oniBefore = oniBefore, oniAfter = #liveOni(), shapes = shapes }
	end
	-- `rest` only adds up when the pile held still; compare `fullEnd` with `full`.
	r.fullEnd = sample()
	r.oniEnd = #liveOni()
	r.rest = full - sum
	-- Shadows: if the shadow pass counts in SceneTriangleCount, rigs cost twice. First the
	-- whole scene with GlobalShadows off, then rigs alone with CastShadow off (oni pieces are
	-- off already; their R15 body parts are not).
	local Lighting = game:GetService("Lighting")
	local wasShadows = Lighting.GlobalShadows
	local base = sample()
	Lighting.GlobalShadows = false
	r.shadowsOff = base - sample()
	Lighting.GlobalShadows = wasShadows
	for _, name in { "Oni", "Towers" } do
		local root = match and match:FindFirstChild(name)
		if root then
			local saved: { [BasePart]: boolean } = {}
			for _, d in root:GetDescendants() do
				if d:IsA("BasePart") and d.CastShadow then
					saved[d] = true
					d.CastShadow = false
				end
			end
			r["noShadow" .. name] = base - sample()
			for part in saved do
				if part.Parent then
					part.CastShadow = true
				end
			end
		end
	end
	RunService:UnbindFromRenderStep("TriSplitCam")
	cam.CameraType = oldType
	return r
end

-- WO4: over `seconds`, the 64 frames stay, the OniBars instance count stays flat within 20 and the
-- bar pass averages 0.3 ms or less.
local poolRun: any = { running = false }
function api.oniPool(op: string, seconds: number?)
	if op == "report" then
		return poolRun
	end
	local gui = player.PlayerGui:FindFirstChild("OniBars")
	assert(gui, "no OniBars")
	local function frames(): number
		local n = 0
		for _, f in gui:GetChildren() do
			if f:IsA("Frame") then
				n += 1
			end
		end
		return n
	end
	local run = { running = true, framesBefore = frames(), instancesBefore = #gui:GetDescendants(), passMsSum = 0, samples = 0, maxOni = 0 }
	poolRun = run
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (seconds or 60) do
			task.wait(1)
			run.passMsSum += gui:GetAttribute("PassMs") or 0
			run.samples += 1
			run.maxOni = math.max(run.maxOni, #liveOni())
		end
		run.framesAfter = frames()
		run.instancesAfter = #gui:GetDescendants()
		run.passMs = run.passMsSum / math.max(run.samples, 1)
		run.pass = run.framesBefore == 64 and run.framesAfter == 64 and math.abs(run.instancesAfter - run.instancesBefore) <= 20 and run.passMs <= 0.3
		run.running = false
	end)
	return "sampling"
end

-- D:Invoke("remote", name, ...) calls a lobby RemoteFunction from the real client (m6-spec F6, F7).
function api.remote(name: string, ...)
	local r = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):FindFirstChild(name)
	if not r then
		return `no remote {name}`
	end
	local ok, code, text, data = (r :: RemoteFunction):InvokeServer(...)
	return { ok = ok, code = code, text = text, data = data }
end

-- The Ambient runner publishes its numbers as attributes once a second (world-pass 3.1).
function api.motion(seconds: number?)
	local runner = script.Parent.Parent:FindFirstChild("Ambient", true)
	if not runner then
		return "no Ambient runner"
	end
	local function read()
		return {
			groups = runner:GetAttribute("Groups") or 0,
			parts = runner:GetAttribute("Parts") or 0,
			meanMs = runner:GetAttribute("MeanMs") or 0,
			p95Ms = runner:GetAttribute("P95Ms") or 0,
			moveMs = runner:GetAttribute("MoveMs") or 0, -- of meanMs, the BulkMoveTo call
			chevronMs = runner:GetAttribute("ChevronMs") or 0, -- outside meanMs
			hidden = runner:GetAttribute("Hidden") or 0, -- units in range but out of view
			writes = runner:GetAttribute("Writes") or 0,
			fades = runner:GetAttribute("Fades") or 0,
		}
	end
	local before = read()
	if not seconds then
		return before
	end
	task.wait(seconds)
	local after = read()
	after.writesDuring = after.writes - before.writes
	after.fadesDuring = after.fades - before.fades
	return after
end

local bf = Instance.new("BindableFunction")
bf.Name = "DevClient"
-- Tables come back as JSON text so the MCP result is readable.
bf.OnInvoke = function(cmd: string, ...)
	local fn = api[cmd]
	if not fn then
		return `unknown command {tostring(cmd)}`
	end
	local ok, r = pcall(fn, ...)
	if not ok then
		return `error: {r}`
	end
	if type(r) == "table" then
		return HttpService:JSONEncode(r)
	end
	return r
end
bf.Parent = script.Parent
