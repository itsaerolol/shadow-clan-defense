-- The first match tutorial (TU-1): four short prompts, only in a player's first match. It watches
-- what the player does and never blocks it: the card takes input on SKIP alone. Finished or
-- skipped, the profile remembers (flags.tutorial, TutorialDone).
-- To change a step (the gates are about to be redesigned), edit its row in STEPS.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Parent.Core.Ui)
local ProfileView = require(script.Parent.Parent.Core.ProfileView)
local Placement = require(ReplicatedStorage.Shared.Placement)
local Strings = require(ReplicatedStorage.Shared.Strings)
local GatePanel = require(script.Parent.Parent.Parent:WaitForChild("UI"):WaitForChild("panels"):WaitForChild("GatePanel"))

local player = Players.LocalPlayer
local T = Ui.T

-- What the player has done. Once true it stays, so a prompt never comes back.
local done = { place = false, upgrade = false, gate = false }
local mine: Instance? = nil -- one of my placed ninjas

local function verb(): string
	return Strings[if Ui.input() == "Mouse" then "tutorial.click" else "tutorial.tap"]
end

-- { id, done(), text() }, shown in order: the first one not done.
local STEPS = {
	{
		id = "pick",
		done = function(): boolean
			return done.place or Ui.state.placing == true
		end,
		text = function(): string
			return string.format(Strings["tutorial.pick"], verb())
		end,
	},
	{
		id = "place",
		done = function(): boolean
			return done.place
		end,
		text = function(): string
			return Strings[if Ui.input() == "Mouse" then "tutorial.place_mouse" else "tutorial.place"]
		end,
	},
	{
		id = "upgrade",
		done = function(): boolean
			return done.upgrade
		end,
		text = function(): string
			local unit = mine and Placement.unit(mine:GetAttribute("UnitId"))
			local nextTier = unit and unit.levels[2]
			if nextTier and (player:GetAttribute("Coins") or 0) < nextTier.cost then
				return Strings["tutorial.upgrade_wait"]
			end
			return string.format(Strings["tutorial.upgrade"], verb())
		end,
	},
	{
		id = "gate",
		done = function(): boolean
			return done.gate
		end,
		text = function(): string
			return string.format(Strings["tutorial.gate"], verb())
		end,
	},
}

local function watch()
	local match = workspace:FindFirstChild("Match")
	local towers = match and match:FindFirstChild("Towers")
	mine = nil
	for _, m in (if towers then towers:GetChildren() else {}) do
		if m:GetAttribute("Owner") == player.UserId and not m:GetAttribute("Sold") then
			mine = m
			done.place = true
			if (m:GetAttribute("Level") or 1) > 1 then
				done.upgrade = true
			end
		end
	end
	if GatePanel.current() then
		done.gate = true
	end
end

-- ── The card ───────────────────────────────────────────────────────────────
local card = Ui.new("Frame", { Name = "Tutorial", BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15, Visible = false, Parent = Ui.layer("Hud", "Match") })
Ui.corner(card, 12)
Ui.stroke(card, Ui.GOLD, 1.5, true)
local count = Ui.text(card, { Name = "Count", Size = UDim2.fromOffset(40, 16), Position = UDim2.fromOffset(12, 6), Font = Ui.DISPLAY, TextSize = 14, TextColor3 = Ui.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
local words = Ui.text(card, { Name = "Words", Size = UDim2.new(1, -96, 1, -22), Position = UDim2.fromOffset(12, 20), TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = "" })
local skip = Ui.button(card, Strings["tutorial.skip"], T.button.paper[1], T.button.paper[2], { Name = "Skip", Size = UDim2.fromOffset(72, 56), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), TextSize = 16 })
GatePanel.avoid(card)

-- Clear of the shrine bar, the vote card, the manage panel and both thumb corners.
local function layout()
	if Ui.compact() then
		card.Size, card.AnchorPoint, card.Position = UDim2.fromOffset(320, 64), Vector2.new(0, 0), UDim2.new(0.5, -280, 0, 88)
	else
		card.Size, card.AnchorPoint, card.Position = UDim2.fromOffset(400, 64), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 164)
	end
end
Ui.onLayout(layout)
layout()

local over = false
local shown: string? = nil -- the step on the card

local function hide()
	if shown then
		shown = nil
		Ui.motion.close(card)
	end
end

local function finish(completed: boolean)
	if over then
		return
	end
	over = true
	hide()
	-- "done" keeps the gate coach quiet: this player has tapped a gate already.
	player:SetAttribute("TutorialStep", if completed and done.gate then "done" else nil)
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		local rf = remotes:WaitForChild("TutorialDone", 10)
		if rf then
			pcall(rf.InvokeServer, rf)
		end
	end)
end
skip.Activated:Connect(function()
	Ui.audio.play("click")
	finish(false)
end)

local function show(id: string, number: string, text: string)
	count.Text = number
	words.Text = text
	if shown ~= id then
		shown = id
		player:SetAttribute("TutorialStep", id)
		if not Ui.reducedMotion() then
			Ui.motion.scaleOf(card).Scale = 0.92 -- each new prompt springs in
		end
		Ui.motion.open(card, "rise", 0.92)
	end
end

local first: boolean? = nil -- read once, from the profile as it arrived
local function readFirst(view: any)
	if first == nil and type(view) == "table" and view.flags then
		local stats = view.progress and view.progress.stats
		first = view.flags.tutorial == nil and ((stats and stats.matches) or 0) == 0
	end
end
readFirst(ProfileView.data)
ProfileView.changed:Connect(readFirst)

task.spawn(function()
	local seen = false -- a prompt has been on screen
	while not over and first ~= false do
		task.wait(0.2)
		if over then
			break -- SKIP landed during the wait: draw nothing more, or the card comes back dead
		end
		local state = workspace:GetAttribute("MatchState")
		local live = player:GetAttribute("Scene") == "Match" and (state == "Vote" or state == "Wave" or state == "Break")
		if seen and (state == "Won" or state == "Lost") then
			finish(false) -- the first match is over, whatever was left
		elseif not live or not first or Ui.curtain.isUp() or Ui.state.flagging then -- the flag picker takes its place
			hide()
		else
			watch()
			local step, at = nil, 0
			for i, s in STEPS do
				if not s.done() then
					step, at = s, i
					break
				end
			end
			if step then
				seen = true
				skip.Visible = true
				show(step.id, `{at}/{#STEPS}`, step.text())
			else
				skip.Visible = false
				show("done", "", Strings["tutorial.done"])
				task.wait(3)
				finish(true)
			end
		end
	end
end)
