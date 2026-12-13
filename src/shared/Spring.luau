-- Damped springs for UI motion (U2-5). Our own small solver with the call shape of Fraktality's
-- `spr` (target(obj, dampingRatio, frequencyHz, goals), stop(obj)), so vendored spr can replace it
-- by changing Motion's one require. A spring keeps its speed when it is given a new target.
-- Handles number, UDim, UDim2, Vector2 and Color3 properties.
local RunService = game:GetService("RunService")

local Spring = {}

-- One exact step. d is the distance from the target, v the speed. Stable for any dt.
function Spring.step(d: number, v: number, ratio: number, frequency: number, dt: number): (number, number)
	local w = 2 * math.pi * frequency
	if ratio >= 1 then -- critical
		local e = math.exp(-w * dt)
		local b = v + w * d
		return e * (d + b * dt), e * (v - w * b * dt)
	end
	local wd = w * math.sqrt(1 - ratio * ratio)
	local e = math.exp(-ratio * w * dt)
	local c, s = math.cos(wd * dt), math.sin(wd * dt)
	return e * (d * c + (v + ratio * w * d) / wd * s), e * (v * c - (w * w * d + ratio * w * v) / wd * s)
end

-- Splits goals for Reduce motion (bubblyui rule 21): transparency still fades, nothing else moves.
-- Returns spring goals, fade goals, goals to set at once.
function Spring.split(goals: { [string]: any }, reduced: boolean): ({ [string]: any }, { [string]: any }, { [string]: any })
	local spring, fade, instant = {}, {}, {}
	for prop, goal in goals do
		if not reduced then
			spring[prop] = goal
		elseif string.find(prop, "Transparency") then
			fade[prop] = goal
		else
			instant[prop] = goal
		end
	end
	return spring, fade, instant
end

local function unpackValue(v: any): ({ number }, string)
	local kind = typeof(v)
	if kind == "number" then
		return { v }, kind
	elseif kind == "UDim2" then
		return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }, kind
	elseif kind == "UDim" then
		return { v.Scale, v.Offset }, kind
	elseif kind == "Vector2" then
		return { v.X, v.Y }, kind
	elseif kind == "Color3" then
		return { v.R, v.G, v.B }, kind
	end
	error(`Spring: cannot move a {kind}`)
end

local function packValue(n: { number }, kind: string): any
	if kind == "number" then
		return n[1]
	elseif kind == "UDim2" then
		return UDim2.new(n[1], n[2], n[3], n[4])
	elseif kind == "UDim" then
		return UDim.new(n[1], n[2])
	elseif kind == "Vector2" then
		return Vector2.new(n[1], n[2])
	end
	return Color3.new(math.clamp(n[1], 0, 1), math.clamp(n[2], 0, 1), math.clamp(n[3], 0, 1))
end

-- How close counts as there, per part: offsets are pixels, everything else is a fraction.
local function eps(kind: string, i: number): number
	if (kind == "UDim2" and i % 2 == 0) or (kind == "UDim" and i == 2) or kind == "Vector2" then
		return 0.3
	end
	return 0.001
end

type Track = { kind: string, goal: { number }, at: { number }, vel: { number }, ratio: number, freq: number }
local tracks: { [Instance]: { [string]: Track } } = {}
local watched = {} :: any -- ordinary, not weak (see Motion); an entry goes with its instance
local conn: RBXScriptConnection? = nil

local function frame(dt: number)
	dt = math.min(dt, 1 / 15) -- a hitch never throws a spring across the screen
	for obj, props in tracks do
		for prop, t in props do
			local done = true
			local out = table.create(#t.goal, 0)
			for i, goal in t.goal do
				local d, v = Spring.step(t.at[i] - goal, t.vel[i], t.ratio, t.freq, dt)
				t.at[i], t.vel[i] = goal + d, v
				out[i] = t.at[i]
				if math.abs(d) > eps(t.kind, i) or math.abs(v) > eps(t.kind, i) * 10 then
					done = false
				end
			end
			if done then
				props[prop] = nil
				(obj :: any)[prop] = packValue(t.goal, t.kind)
			else
				(obj :: any)[prop] = packValue(out, t.kind)
			end
		end
		if next(props) == nil then
			tracks[obj] = nil
		end
	end
	if next(tracks) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

function Spring.target(obj: Instance, ratio: number, frequency: number, goals: { [string]: any })
	local props = tracks[obj]
	if not props then
		props = {}
		tracks[obj] = props
		if not watched[obj] then
			watched[obj] = true
			obj.Destroying:Connect(function()
				tracks[obj], watched[obj] = nil, nil
			end)
		end
	end
	for prop, goal in goals do
		local g, kind = unpackValue(goal)
		local t = props[prop]
		if t then -- already moving: keep where it is and how fast
			t.goal, t.ratio, t.freq = g, ratio, frequency
		else
			local at = unpackValue((obj :: any)[prop])
			props[prop] = { kind = kind, goal = g, at = at, vel = table.create(#g, 0), ratio = ratio, freq = frequency }
		end
	end
	if not conn then
		conn = RunService.Heartbeat:Connect(frame) -- Heartbeat keeps running while minimized
	end
end

function Spring.stop(obj: Instance, prop: string?)
	local props = tracks[obj]
	if not props then
		return
	end
	if prop then
		props[prop] = nil
	else
		tracks[obj] = nil
	end
end

return Spring
