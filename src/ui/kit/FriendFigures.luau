-- Standing party figures for the Clan Map lobby screen (owner, 2026-12-13, from ref/lobby_ref.png):
-- the viewer's avatar stands front-centre at full height, the other members stand behind at either
-- side, and empty seats are black silhouettes with a bright green "+" button. Full-body avatar
-- thumbnails load in the background; until one arrives the figure reads as a silhouette. The leader
-- wears a gold star, a ready member a green dot. No role words sit with the names.
--
-- local figs = FriendFigures.new(Ui, area)
-- figs.set(members, viewerUserId, compact, emptyCount, onInvite, onTapMember)
-- members: { { userId, name, leader?, ready?, removable? } } -- any count
-- emptyCount: extra silhouette seats after the members
-- onInvite(slotIndex) fires from a silhouette's "+" button; onTapMember(userId) from a filled figure.
--
-- Rebuilds only when the signature changes (ids, names, badges, seat count, compact).
local Players = game:GetService("Players")

local FriendFigures = {}

local C = Color3.fromRGB
local GREEN = C(140, 255, 46)
local GROUND = 0.9 -- feet line, as a share of the area's height

-- Behind-row offsets from centre, alternating sides, as { x, height } pairs.
local BEHIND = {
	{ 0.3, 0.74 }, { -0.3, 0.74 }, { 0.46, 0.66 }, { -0.46, 0.66 }, { 0.6, 0.58 }, { -0.6, 0.58 },
}

function FriendFigures.new(Ui: any, parent: GuiObject)
	local T = Ui.T.color
	local thumbs: { [number]: string } = {}
	local onInvite: (number) -> () = function() end
	local onTapMember: (number) -> () = function() end
	local lastSig = ""
	local figs: any = { frame = parent }

	local function centred(props: { [string]: any }?): { [string]: any }
		local p: { [string]: any } = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
		for k, v in props or {} do
			p[k] = v
		end
		return p
	end

	-- A black figure shape: round head over a rounded body. Shown until a thumbnail arrives, and
	-- for good on empty seats.
	local function silhouette(box: Frame, solid: boolean)
		local tone = if solid then C(4, 4, 8) else C(10, 10, 16)
		local head = Ui.new("Frame", { Name = "HeadShape", Size = UDim2.fromScale(0.34, 0.2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02), BackgroundColor3 = tone, BorderSizePixel = 0, Transparency = if solid then 0 else 0.25, Parent = box })
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = head })
		local body = Ui.new("Frame", { Name = "BodyShape", Size = UDim2.fromScale(0.72, 0.72), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.24), BackgroundColor3 = tone, BorderSizePixel = 0, Transparency = if solid then 0 else 0.25, Parent = box })
		Ui.corner(body, 14)
		return { head, body }
	end

	-- One standing figure. `slot` is its 1-based seat index for the invite callback.
	local function figure(slot: number, x: number, height: number, z: number, mem: any?, empty: boolean, compact: boolean)
		local box = Ui.new("Frame", {
			Name = if empty then `Seat{slot}` else `Figure{slot}`,
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(x, GROUND),
			Size = UDim2.fromScale(height * 0.62, height), BackgroundTransparency = 1, ZIndex = z, Parent = parent,
		})
		-- Shadow pool under the feet.
		local shade = Ui.new("Frame", { Name = "Shadow", Size = UDim2.fromScale(0.9, 0.055), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.985), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = z, Parent = box })
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = shade })

		local shapes = silhouette(box, empty)
		local body: ImageLabel? = nil
		if mem then
			body = Ui.new("ImageLabel", {
				Name = "Avatar", Size = UDim2.fromScale(1, 0.97), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.485),
				BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = thumbs[mem.userId] or "", Visible = thumbs[mem.userId] ~= nil, ZIndex = z + 1, Parent = box,
			})
			if thumbs[mem.userId] then
				for _, s in shapes do
					s.Visible = false
				end
			end
			-- Name under the feet.
			Ui.text(box, {
				Name = "PlayerName", Size = UDim2.fromScale(1.7, 0.075), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1.005),
				Text = mem.name, TextSize = if compact then 11 else 14, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z + 2,
			})
			if mem.leader then
				Ui.mark(box, "Star", 20, T.GOLD, centred({ Name = "LeaderStar", Position = UDim2.fromScale(0.84, 0.05), ZIndex = z + 2 }))
			elseif mem.ready then
				local dot = Ui.new("Frame", { Name = "Ready", Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.84, 0.8), BackgroundColor3 = T.NEXT, ZIndex = z + 2, Parent = box })
				Ui.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
				Ui.stroke(dot, Ui.INK, 2, true)
			end
		end

		-- The hit pad over the whole figure.
		local hit = Ui.new("TextButton", { Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z + 3, Parent = box })
		Ui.motion.press(hit)
		if empty then
			hit.Activated:Connect(function()
				onInvite(slot)
			end)
		elseif mem then
			hit.Activated:Connect(function()
				onTapMember(mem.userId)
			end)
		end

		if empty then
			-- The bright green invite square at chest height.
			local plus = Ui.new("TextButton", { Name = "Invite", Text = "", AutoButtonColor = false, BackgroundColor3 = GREEN, Size = UDim2.fromScale(0.38, 0.22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), ZIndex = z + 4, Parent = box })
			Ui.corner(plus, 6)
			Ui.stroke(plus, Ui.INK, 2, true)
			local min = Ui.new("UISizeConstraint", { Parent = plus })
			min.MinSize = Vector2.new(36, 36)
			Ui.mark(plus, "Plus", 20, Ui.WHITE, centred({ ZIndex = z + 5 }), GREEN)
			Ui.motion.press(plus)
			plus.Activated:Connect(function()
				onInvite(slot)
			end)
		end
		return box, body, shapes
	end

	function figs.set(members: { any }, viewerUserId: number, compact: boolean, emptyCount: number, inviteFn: (number) -> (), tapFn: (number) -> ())
		onInvite, onTapMember = inviteFn or onInvite, tapFn or onTapMember
		local parts = { tostring(compact), tostring(viewerUserId), tostring(emptyCount) }
		for _, mem in members do
			table.insert(parts, `{mem.userId}:{mem.name}:{if mem.leader then 1 else 0}:{if mem.ready then 1 else 0}`)
		end
		local sig = table.concat(parts, "|")
		if sig == lastSig then
			return
		end
		lastSig = sig
		for _, c in parent:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end

		-- Split the viewer out for the front-centre spot; everyone else takes the behind row.
		local viewer = nil
		local behind: { any } = {}
		for i, mem in members do
			if mem.userId == viewerUserId and not viewer then
				viewer = mem
			else
				table.insert(behind, mem)
			end
		end
		local loads: { any } = {}
		local slot = 0
		local function place(x: number, height: number, z: number, mem: any?, empty: boolean)
			slot += 1
			local box, body, shapes = figure(slot, x, height, z, mem, empty, compact)
			if mem and not thumbs[mem.userId] then
				table.insert(loads, { uid = mem.userId, body = body, shapes = shapes, box = box })
			end
		end
		-- Back row first, so the viewer draws over it.
		for i, mem in behind do
			local spot = BEHIND[((i - 1) % #BEHIND) + 1]
			place(0.5 + spot[1] * (if viewer then 0.62 else 0.8), spot[2], 2 + (i % 2), mem, false)
		end
		for e = 1, emptyCount do
			local spot = BEHIND[((#behind + e - 1) % #BEHIND) + 1]
			place(0.5 + spot[1] * (if viewer then 0.62 else 0.8), spot[2] * 0.97, 2 + ((#behind + e) % 2), nil, true)
		end
		if viewer then
			place(0.5, 0.92, 6, viewer, false)
		end

		for _, load in loads do
			local uid = load.uid
			task.spawn(function()
				local ok, img = pcall(Players.GetUserThumbnailAsync, Players, uid, Enum.ThumbnailType.Figure, Enum.ThumbnailSize.Size420x420)
				if ok and img then
					thumbs[uid] = img
					if load.box.Parent ~= nil then
						load.body.Image = img
						load.body.Visible = true
						for _, s in load.shapes do
							s.Visible = false
						end
					end
				end
			end)
		end
	end

	return figs
end

return FriendFigures
