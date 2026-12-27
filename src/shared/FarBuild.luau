-- The cheap build for far ninjas (G9, gap 2): which parts stay, what replaces the body, and who
-- gets the full build. Pure data and rules; client/match/FarUnits does the swapping.
-- Kept: the element colour (sash, shoulder pads), every Tier piece, and the big pieces that make
-- the silhouette (weapon and kit). The R15 body becomes six blocks. Cloth and trim go.
local Config = require(script.Parent.Config)

local FarBuild = {}

local function set(list: { string }): { [string]: boolean }
	local out = {}
	for _, v in list do
		out[v] = true
	end
	return out
end

-- The element signal on every ninja (Looks.ninja).
FarBuild.KEEP = set({ "Sash", "ShoulderL", "ShoulderR" })
-- Big enough to pass the size rule, but cloth the blocks stand in for.
FarBuild.DROP = set({ "Hood", "Mask", "Headband", "BandTailL", "BandTailR", "SashTail", "WrapL", "WrapR", "BracerL", "BracerR" })
FarBuild.BODY = set({
	"HumanoidRootPart", "Head", "UpperTorso", "LowerTorso",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
})
-- The six blocks: each stands in for these body parts. The head takes the hood's shape and colour.
FarBuild.BLOCKS = {
	{ name = "Head", from = { "Head" }, cover = "Hood" },
	{ name = "Torso", from = { "UpperTorso", "LowerTorso" } },
	{ name = "ArmL", from = { "LeftUpperArm", "LeftLowerArm", "LeftHand" } },
	{ name = "ArmR", from = { "RightUpperArm", "RightLowerArm", "RightHand" } },
	{ name = "LegL", from = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" } },
	{ name = "LegR", from = { "RightUpperLeg", "RightLowerLeg", "RightFoot" } },
}

-- Whether a part stays on a far ninja. size: its longest side in studs.
function FarBuild.keeps(name: string, size: number, tierPiece: boolean?): boolean
	if tierPiece or FarBuild.KEEP[name] then
		return true
	end
	if FarBuild.BODY[name] or FarBuild.DROP[name] then
		return false
	end
	return size >= Config.FAR_UNITS.minPiece
end

-- `seen`: on screen, or close to it (inView). nil counts as seen.
export type Item = { dist: number, far: boolean, picked: boolean?, seen: boolean? }

-- How many ninjas on screen keep the full build when `shown` of them are there.
function FarBuild.cap(shown: number, low: boolean): number
	local cfg = Config.FAR_UNITS
	local most = if low then cfg.maxFull.low else cfg.maxFull.full
	local least = if low then cfg.crowd.least.low else cfg.crowd.least.full
	local fewer = math.floor(math.max(0, shown - cfg.crowd.over) / cfg.crowd.per)
	return math.max(math.min(most, least), most - fewer)
end

-- Whether `pos` is on screen, or within `reach` studs of it: the four side planes of the view.
-- fov is the camera's vertical one in degrees, aspect is width over height.
function FarBuild.inView(cf: CFrame, fov: number, aspect: number, pos: Vector3, reach: number): boolean
	local rel = cf:PointToObjectSpace(pos)
	local z = -rel.Z -- ahead of the camera
	if z < -reach then
		return false
	end
	local tanV = math.tan(math.rad(fov) / 2)
	local tanH = tanV * aspect
	return math.abs(rel.X) - z * tanH <= reach * math.sqrt(1 + tanH * tanH)
		and math.abs(rel.Y) - z * tanV <= reach * math.sqrt(1 + tanV * tanV)
end

-- Which ninjas are far. Of those on screen, the nearest `cap` within the distance keep the full
-- build; a ninja already full gets `hysteresis` studs of slack, so a moving camera does not make
-- them flicker. One within the distance but off screen is full and takes no place: the engine
-- does not draw it, and it is already dressed when the camera turns. A picked ninja (its panel
-- is open) is always full.
-- `most` overrides the cap (the dev sweep, DevClient farSweep).
function FarBuild.choose(items: { Item }, low: boolean, most: number?): { boolean }
	local cfg = Config.FAR_UNITS
	local limit = if low then cfg.distance.low else cfg.distance.full
	local order, shown = {}, 0
	for i, it in items do
		order[i] = i
		if it.seen ~= false then
			shown += 1
		end
	end
	local maxFull = most or FarBuild.cap(shown, low)
	local function score(i: number): number
		local it = items[i]
		if it.picked then
			return -math.huge
		end
		return it.dist - (if it.far then 0 else cfg.hysteresis)
	end
	table.sort(order, function(a, b)
		local x, y = score(a), score(b)
		return if x == y then a < b else x < y
	end)
	local out = {}
	local full = 0
	for _, i in order do
		local it = items[i]
		local inRange = it.dist <= limit + (if it.far then -cfg.hysteresis else cfg.hysteresis)
		local counts = it.seen ~= false
		local near = it.picked or (inRange and (not counts or full < maxFull))
		if near and counts then
			full += 1
		end
		out[i] = not near
	end
	return out
end

return FarBuild
