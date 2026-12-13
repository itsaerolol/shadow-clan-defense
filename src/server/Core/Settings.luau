-- SettingsSet(key, value) (m4-spec 13 note): M3's session settings move into profile.settings,
-- through Guard, with a whitelist of keys and value types. partyInvites lives in social.
local Core = script.Parent
local Guard = require(Core.Guard)
local Remotes = require(Core.Remotes)
local Save = require(Core.Save)

local Settings = {}

-- The match listens (Core never requires Match).
Settings.onSet = function(_entry: Instance, _key: string) end

-- [key] = check(value) -> boolean
Settings.KEYS = {
	music = function(v)
		return type(v) == "number" and v == math.floor(v) and v >= 0 and v <= 10
	end,
	effects = function(v)
		return type(v) == "number" and v == math.floor(v) and v >= 0 and v <= 10
	end,
	reduceMotion = function(v)
		return type(v) == "boolean"
	end,
	damageNumbers = function(v)
		return type(v) == "boolean"
	end,
	lowDetail = function(v)
		return type(v) == "boolean"
	end,
	keyHints = function(v)
		return type(v) == "boolean"
	end,
	feed = function(v)
		return type(v) == "boolean"
	end,
	title = function(v)
		return type(v) == "boolean"
	end,
	autoSkip = function(v)
		return type(v) == "boolean"
	end,
	partyInvites = function(v)
		return v == "Everyone" or v == "Friends" or v == "Nobody"
	end,
}

function Settings.set(entry: Instance, key: string, value: any): (boolean, string?, string?)
	local check = Settings.KEYS[key]
	if not check then
		return false, "BAD_KEY", `key {key}`
	end
	if not check(value) then
		return false, "BAD_ARGS", `{key} = {tostring(value)}`
	end
	local profile = Save.of(entry)
	if key == "partyInvites" then
		profile.data.social.partyInvites = value
	else
		profile.data.settings[key] = value
	end
	Save.main:touch(profile)
	if key == "title" then
		require(Core.Wardrobe).publish(entry)
	end
	Settings.onSet(entry, key)
	return true
end

-- The first match tutorial ended, finished or skipped (TU-1): never again.
function Settings.tutorialDone(entry: Instance): boolean
	local profile = Save.of(entry)
	if not profile.data.flags.tutorial then
		profile.data.flags.tutorial = true
		Save.main:touch(profile)
	end
	return true
end

function Settings.start()
	local rf = Remotes.func("SettingsSet")
	local handler = Guard.wrap("SettingsSet", { args = { "string", "boolean|number|string" }, member = false, profile = true }, Settings.set)
	rf.OnServerInvoke = function(player, ...)
		local ok, code = handler(player, ...)
		return ok, code
	end
	Settings.handler = handler
	local done = Guard.wrap("TutorialDone", { args = {}, member = false, profile = true }, Settings.tutorialDone)
	Remotes.func("TutorialDone").OnServerInvoke = function(player)
		local ok, code = done(player)
		return ok, code
	end
	Settings.tutorialHandler = done
end

return Settings
