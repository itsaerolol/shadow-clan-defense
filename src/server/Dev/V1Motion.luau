-- UI motion (U2-5): every preset in Config.UI_MOTION converges, looks done on time, and Reduce
-- motion leaves only fades. Spring is shared, so the server can run the real driver.
--   D:Invoke("run", "v1motion")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Spring = require(ReplicatedStorage.Shared.Spring)
local Checks = require(script.Parent.Checks)

local line = Checks.line
local checks = {}

-- ms for 90% of the distance (ui-v2 section 5).
local LOOKS_DONE = { morph = 225, settle = 214, rise = 183, pop = 76, stamp = 101, hop = 133, cheer = 134, gate = 133 }

function checks.v1motion()
	local out = {}
	local names = {}
	for name in Config.UI_MOTION.presets do
		table.insert(names, name)
	end
	table.sort(names)

	-- The maths, at 240 steps a second.
	for _, name in names do
		local p = Config.UI_MOTION.presets[name]
		local d, v, t = -1, 0, 0
		local at90, settled = nil, nil
		while t < 3 do
			d, v = Spring.step(d, v, p.ratio, p.freq, 1 / 240)
			t += 1 / 240
			if not at90 and math.abs(d) <= 0.1 then
				at90 = t * 1000
			end
			if math.abs(d) > 0.001 or math.abs(v) > 0.01 then
				settled = nil
			elseif not settled then
				settled = t
			end
		end
		local want = LOOKS_DONE[name]
		table.insert(out, line(settled ~= nil and settled < 1.5 and at90 ~= nil and want ~= nil and math.abs(at90 - want) <= 25, `v1motion/{name}`,
			`settles {if settled then string.format("%.2f s", settled) else "never"}, 90% at {if at90 then math.floor(at90) else "never"} ms (want {want})`))
	end

	-- The driver: each preset lands exactly, and a new target half way keeps it moving.
	local values = {}
	for _, name in names do
		local value = Instance.new("NumberValue")
		values[name] = value
		local p = Config.UI_MOTION.presets[name]
		Spring.target(value, p.ratio, p.freq, { Value = 1 })
	end
	task.wait(0.05)
	local turned = values.morph
	local before = turned.Value
	Spring.target(turned, 0.82, 2.17, { Value = 0 })
	task.wait()
	local after = turned.Value
	task.wait(2)
	local off = {}
	for name, value in values do
		local goal = if value == turned then 0 else 1
		if value.Value ~= goal then
			table.insert(off, `{name} {value.Value}`)
		end
		value:Destroy()
	end
	table.insert(out, line(#off == 0, "v1motion/driver lands", if #off == 0 then `{#names} presets on target` else table.concat(off, ", ")))
	table.insert(out, line(before > 0 and math.abs(after - before) < 0.3, "v1motion/retarget is smooth", `{string.format("%.3f", before)} then {string.format("%.3f", after)}`))

	-- Reduce motion: transparency fades, everything else is set at once.
	local goals = { Position = UDim2.new(), Scale = 1, Rotation = 0, BackgroundTransparency = 0, TextTransparency = 0 }
	local spring, fade, instant = Spring.split(goals, true)
	table.insert(out, line(next(spring) == nil and fade.BackgroundTransparency == 0 and fade.TextTransparency == 0 and fade.Scale == nil and instant.Scale == 1 and instant.Position ~= nil, "v1motion/reduce motion fades only",
		"nothing springs; only Transparency fades"))
	return out
end

return { checks = checks, order = { "v1motion" } }
