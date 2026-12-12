-- Session settings (m3-spec 2.10). Kept for the session; saving them is M4 (DataStore).
-- Scripts read Prefs.get(key) and listen with Prefs.onChange(fn(key, value)).
local UserInputService = game:GetService("UserInputService")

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

-- Every touch device starts in Low detail (7.4 fix 3, A83); the player can turn it off.
if UserInputService.TouchEnabled then
	values.lowDetail = true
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
