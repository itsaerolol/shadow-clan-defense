-- The party's invite sheet and the invite card (m4-spec 5.2), moved as they were from the old
-- Mission screen (clan-map-spec 3.6). The card names the island.
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local PartyInvite = {}

-- partyId(): the party the viewer is in. invoke(name, ...): a remote that toasts its refusal.
function PartyInvite.build(Ui: any, remotes: Instance, scene: string, partyId: () -> string?, invoke: (string, ...any) -> boolean)
	local T = Ui.T.color
	local B = Ui.T.button
	local player = Players.LocalPlayer
	local p = {}

	local inviteSheet = Ui.new("Frame", { Name = "InviteSheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 320), BackgroundColor3 = T.PANEL, Visible = false, ZIndex = 10, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(inviteSheet, 12)
	Ui.stroke(inviteSheet, T.LINE, 2, true)
	Ui.text(inviteSheet, { Size = UDim2.new(1, -80, 0, 40), Position = UDim2.fromOffset(16, 6), Text = "INVITE", Font = Ui.DISPLAY, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11 })
	local inviteClose = Ui.seal(inviteSheet, { Position = UDim2.new(1, -6, 0, 4), ZIndex = 11 })
	local inviteList = Ui.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 1, -130), BackgroundTransparency = 1, ScrollBarThickness = 4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 11, Parent = inviteSheet })
	Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = inviteList })
	local friendsBtn = Ui.button(inviteSheet, "INVITE FRIENDS", B.info[1], B.info[2], { Name = "InviteFriends", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 56), Position = UDim2.new(0.5, 0, 1, -10), TextSize = 20, ZIndex = 11 })

	local card = Ui.new("Frame", { Name = "InviteCard", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(420, 132), BackgroundColor3 = T.INK, Visible = false, ZIndex = 20, Parent = Ui.layer("Overlay", scene) })
	Ui.corner(card, 12)
	Ui.stroke(card, T.GOLD, 2, true)
	local cardText = Ui.fitName(Ui.text(card, { Name = "Text", Size = UDim2.new(1, -80, 0, 56), Position = UDim2.fromOffset(16, 8), TextSize = 17, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 }), 13)
	local joinBtn = Ui.button(card, "JOIN", B.go[1], B.go[2], { Name = "Join", AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(150, 56), Position = UDim2.new(0, 16, 1, -8), TextSize = 22, ZIndex = 21 })
	local cardClose = Ui.seal(card, { Position = UDim2.new(1, -6, 0, 6), ZIndex = 21 })
	p.sheet, p.card = inviteSheet, card

	function p.invite(uid: number): boolean
		local ok = invoke("PartyInvite", uid)
		if ok then
			Ui.toast("Invite sent", "info")
		end
		return ok
	end
	function p.inviteFriends(): boolean
		local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
		if not (ok and can) then
			Ui.toast("Invites are not available here", "info")
			return false
		end
		local opts = Instance.new("ExperienceInviteOptions")
		opts.LaunchData = "party:" .. (partyId() or "")
		pcall(SocialService.PromptGameInvite, SocialService, player, opts)
		return true
	end

	local function fillInvites()
		for _, c in inviteList:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local n = 0
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("Scene") == "Lobby" and other:GetAttribute("PartyId") == nil then
				n += 1
				local row = Ui.new("Frame", { Name = other.Name, Size = UDim2.new(1, -6, 0, 64), BackgroundColor3 = T.INK, LayoutOrder = n, ZIndex = 11, Parent = inviteList })
				Ui.corner(row, 8)
				Ui.text(row, { Size = UDim2.new(1, -150, 1, 0), Position = UDim2.fromOffset(12, 0), Text = other.DisplayName, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
				local b = Ui.button(row, "INVITE", B.go[1], B.go[2], { AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(120, 56), Position = UDim2.new(1, -4, 0.5, 0), TextSize = 18, ZIndex = 12 })
				b.Activated:Connect(function()
					p.invite(other.UserId)
				end)
			end
		end
		if n == 0 then
			Ui.text(inviteList, { Name = "Empty", Size = UDim2.new(1, 0, 0, 40), Text = "Nobody free in this lobby", TextSize = 15, TextColor3 = T.GREY, ZIndex = 12 })
		end
	end
	function p.openInvites(): boolean
		Ui.showPanel(inviteSheet, { home = UDim2.fromScale(0.5, 0.5), render = fillInvites })
		return true
	end
	inviteClose.Activated:Connect(function()
		Ui.hidePanel(inviteSheet)
	end)
	friendsBtn.Activated:Connect(p.inviteFriends)

	local cardParty: string? = nil
	local cardToken = 0
	remotes:WaitForChild("PartyInvited").OnClientEvent:Connect(function(id, fromName, islandName, diffName, _expires)
		cardParty = id
		cardText.Text = `{fromName} invites you. {islandName}, {diffName}`
		Ui.showPanel(card, { home = UDim2.new(0.5, 0, 0, 80) })
		cardToken += 1
		local token = cardToken
		task.delay(15, function()
			if token == cardToken then
				Ui.hidePanel(card)
			end
		end)
	end)
	function p.answer(accept: boolean): boolean
		Ui.hidePanel(card)
		cardToken += 1
		if cardParty then
			local id = cardParty
			cardParty = nil
			return invoke("PartyAnswer", id, accept)
		end
		return false
	end
	joinBtn.Activated:Connect(function()
		p.answer(true)
	end)
	cardClose.Activated:Connect(function()
		p.answer(false)
	end)

	function p.close()
		Ui.hidePanel(inviteSheet)
	end
	return p
end

return PartyInvite
