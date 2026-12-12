-- Session settings (m3-spec 2.10). Kept for the session; saving them is M4 (DataStore).
-- Scripts read Prefs.get(key) and listen with Prefs.onChange(fn(key, value)).
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Prefs = {}

local values = {
	music = 6, -- 0..10
	effects = 8, -- 0..10
	reduceMotion = nil :: boolean?, -- nil follows the Roblox setting
	damageNumbers = true,
	lowDetail = false,
	keyHints = true,
}
local listeners = {}

-- Low detail starts on for compact touch screens (the shorter side under 500 px).
do
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		local probe = pg:FindFirstChild("LayoutProbe")
		if probe and probe:IsA("ScreenGui") and probe.AbsoluteSize.X > 2 then
			v = probe.AbsoluteSize
		end
	end
	if UserInputService.TouchEnabled and math.min(v.X, v.Y) < require(game:GetService("ReplicatedStorage").Shared.Config).UI.compactBelow then
		values.lowDetail = true
	end
end

function Prefs.get(key: string): any
	return values[key]
end

function Prefs.set(key: string, value: any)
	if values[key] == value then
		return
	end
	values[key] = value
	for _, fn in listeners do
		task.spawn(fn, key, value)
	end
end

function Prefs.onChange(fn)
	table.insert(listeners, fn)
end

function Prefs.all(): { [string]: any }
	return table.clone(values)
end

return Prefs
