-- UI audit for Studio MCP checks (m3-spec 8.2). Walks every visible GuiObject under
-- PlayerGui and returns lists of rule breaks. An empty list passes.
--
--   small      a GuiButton under 44 px on either axis, unless a child "HitPad" is 44 or more
--   inReserve  a tappable or persistent object overlapping a thumb reserve (touch mode only)
--   offSafe    an object outside its ScreenGui's safe rectangle by more than 1 px
--   tinyText   visible text under 11 px
--   clipped    a TextLabel or TextButton with TextFits false
--   overlap    two tappables whose rectangles intersect, neither an ancestor of the other
--   tooMany    more than 5 persistent HUD groups visible (attribute HudGroup)
--   rects      name, centre and size of every tappable (for user_mouse_input)
local Players = game:GetService("Players")

local Audit = {}

local MIN_TAP = 44
local MIN_TEXT = 11

local function visible(g: GuiObject): boolean
	local p: Instance? = g
	while p do
		if p:IsA("GuiObject") then
			if not p.Visible then
				return false
			end
			if p:IsA("CanvasGroup") and p.GroupTransparency >= 0.99 then
				return false
			end
		elseif p:IsA("LayerCollector") then
			return p.Enabled
		end
		p = p.Parent
	end
	return false
end

local function scaleOf(g: Instance): number
	local s = 1
	local p: Instance? = g
	while p and not p:IsA("LayerCollector") do
		local u = p:FindFirstChildOfClass("UIScale")
		if u then
			s *= u.Scale
		end
		p = p.Parent
	end
	return s
end

local function rect(g: GuiObject)
	local p, s = g.AbsolutePosition, g.AbsoluteSize
	return { x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y }
end

local function intersects(a, b): boolean
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end

local function path(g: Instance): string
	local parts = {}
	local p: Instance? = g
	while p and not p:IsA("PlayerGui") do
		table.insert(parts, 1, p.Name)
		p = p.Parent
	end
	return table.concat(parts, ".")
end

local function screenGui(g: Instance): ScreenGui?
	return g:FindFirstAncestorWhichIsA("ScreenGui")
end

-- A tappable is a visible, active GuiButton.
local function tappable(g: GuiObject): boolean
	return g:IsA("GuiButton") and g.Active ~= false and g.Interactable ~= false
end

-- reserves: { Left = {x0,y0,x1,y1}?, Right = ... } in screen pixels, or nil off touch.
function Audit.run(reserves: { [string]: any }?)
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local out = { small = {}, inReserve = {}, offSafe = {}, tinyText = {}, clipped = {}, overlap = {}, tooMany = {}, rects = {} }
	local taps = {}
	local groups = {}
	-- A modal is open when the Backdrop layer shows something: layers under it cannot be
	-- tapped, and the dim itself is a full-screen "tap to close".
	local modalOrder = nil
	local back = pg:FindFirstChild("Backdrop")
	if back and back:IsA("ScreenGui") and back.Enabled then
		for _, c in back:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				modalOrder = back.DisplayOrder
			end
		end
	end
	for _, g in pg:GetDescendants() do
		if not g:IsA("GuiObject") or not visible(g) then
			continue
		end
		local sg = screenGui(g)
		if not sg or sg.Name == "Freecam" or sg.Name == "TouchGui" then
			continue
		end
		if modalOrder and (sg.Name == "Backdrop" or sg.DisplayOrder < modalOrder) then
			continue
		end
		local r = rect(g)
		local full = r -- size checks use the whole control, even when scrolled half out of view
		-- Inside a ScrollingFrame only the part in its window is on screen.
		local scroller = g:FindFirstAncestorWhichIsA("ScrollingFrame")
		if scroller then
			local w = rect(scroller)
			if not intersects(r, w) then
				continue
			end
			r = { x0 = math.max(r.x0, w.x0), y0 = math.max(r.y0, w.y0), x1 = math.min(r.x1, w.x1), y1 = math.min(r.y1, w.y1) }
		end
		if g:GetAttribute("HudGroup") then
			table.insert(groups, path(g))
		end
		-- Billboards and world UI are not screen layout.
		if g:FindFirstAncestorWhichIsA("BillboardGui") or g:FindFirstAncestorWhichIsA("SurfaceGui") then
			continue
		end
		if r.x1 - r.x0 < 0.5 or r.y1 - r.y0 < 0.5 then
			continue
		end
		local isTap = tappable(g)
		if isTap then
			local pad = g:FindFirstChild("HitPad")
			local w, h = full.x1 - full.x0, full.y1 - full.y0
			if pad and pad:IsA("GuiObject") then
				w, h = math.max(w, pad.AbsoluteSize.X), math.max(h, pad.AbsoluteSize.Y)
			end
			if w < MIN_TAP - 0.01 or h < MIN_TAP - 0.01 then
				table.insert(out.small, ("%s %.0fx%.0f"):format(path(g), w, h))
			end
			table.insert(taps, { g = g, r = r })
			table.insert(out.rects, { name = path(g), x = math.floor((r.x0 + r.x1) / 2), y = math.floor((r.y0 + r.y1) / 2), w = math.floor(r.x1 - r.x0), h = math.floor(r.y1 - r.y0) })
		end
		if reserves and (isTap or g:GetAttribute("HudGroup")) then
			for side, rr in reserves do
				if rr and intersects(r, rr) then
					table.insert(out.inReserve, `{path(g)} in {side}`)
				end
			end
		end
		-- Safe rectangle: the ScreenGui's own absolute rect (it already applies ScreenInsets).
		if sg.ScreenInsets ~= Enum.ScreenInsets.None and not g:GetAttribute("AllowOffscreen") then
			local sr = { x0 = sg.AbsolutePosition.X, y0 = sg.AbsolutePosition.Y, x1 = sg.AbsolutePosition.X + sg.AbsoluteSize.X, y1 = sg.AbsolutePosition.Y + sg.AbsoluteSize.Y }
			if r.x0 < sr.x0 - 1 or r.y0 < sr.y0 - 1 or r.x1 > sr.x1 + 1 or r.y1 > sr.y1 + 1 then
				table.insert(out.offSafe, ("%s (%.0f,%.0f)-(%.0f,%.0f)"):format(path(g), r.x0, r.y0, r.x1, r.y1))
			end
		end
		if (g:IsA("TextLabel") or g:IsA("TextButton")) and g.Text ~= "" and g.TextTransparency < 0.99 then
			local px = if g.TextScaled then g.TextBounds.Y else g.TextSize * scaleOf(g)
			if px < MIN_TEXT - 0.01 then
				table.insert(out.tinyText, ("%s %.1f px %q"):format(path(g), px, string.sub(g.Text, 1, 24)))
			end
			if not g.TextFits and not g.TextWrapped and g.AutomaticSize == Enum.AutomaticSize.None then
				table.insert(out.clipped, ("%s %q"):format(path(g), string.sub(g.Text, 1, 24)))
			end
		end
	end
	for i = 1, #taps do
		for j = i + 1, #taps do
			local a, b = taps[i], taps[j]
			if intersects(a.r, b.r) and not a.g:IsAncestorOf(b.g) and not b.g:IsAncestorOf(a.g) then
				table.insert(out.overlap, `{path(a.g)} x {path(b.g)}`)
			end
		end
	end
	if #groups > 5 then
		out.tooMany = groups
	end
	return out
end

return Audit
