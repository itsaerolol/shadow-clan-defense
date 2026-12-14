-- Settings (m3-spec 2.10; m4-spec 13 note). Saved in the profile from M4: a change is sent with
-- SettingsSet, and the saved values are applied when the profile view first arrives.
-- Scripts read Prefs.get(key) and listen with Prefs.onChange(fn(key, value)).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Prefs = {}

local values = {
	music = 6, -- 0..10
	effects = 8, -- 0..10
	reduceMotion = nil :: boolean?, -- nil follows the Roblox setting
	damageNumbers = true,
	lowDetail = false,
	keyHints = true,
	feed = true, -- M7: team feed lines
	title = true, -- M7: show my title
	partyInvites = "Friends", -- Everyone | Friends | Nobody (m4-spec 5.2)
	autoSkip = false, -- a standing yes to skipping the wait between waves (QL-1)
}
local listeners = {}

-- Every touch device starts in Low detail (7.4 fix 3, A83); the player can turn it off.
if UserInputService.TouchEnabled then
	values.lowDetail = true
end

local function apply(key: string, value: any)
	if values[key] == value then
		return
	end
	values[key] = value
	for _, fn in listeners do
		task.spawn(fn, key, value)
	end
end

function Prefs.get(key: string): any
	return values[key]
end

function Prefs.set(key: string, value: any)
	if values[key] == value then
		return
	end
	apply(key, value)
	if value ~= nil then
		task.spawn(function()
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local rf = remotes and remotes:FindFirstChild("SettingsSet")
			if rf then
				pcall(function()
					rf:InvokeServer(key, value)
				end)
			end
		end)
	end
end

function Prefs.onChange(fn)
	table.insert(listeners, fn)
end

function Prefs.all(): { [string]: any }
	return table.clone(values)
end

-- Saved values win over the defaults once, when the profile arrives.
task.spawn(function()
	local ProfileView = require(script.Parent.ProfileView)
	local applied = false
	local function load(view)
		if applied or type(view) ~= "table" then
			return
		end
		applied = true
		for k, v in view.settings or {} do
			if values[k] ~= nil or k == "reduceMotion" then
				apply(k, v)
			end
		end
		if view.social and view.social.partyInvites then
			apply("partyInvites", view.social.partyInvites)
		end
	end
	if ProfileView.data then
		load(ProfileView.data)
	end
	ProfileView.changed:Connect(load)
end)

return Prefs
