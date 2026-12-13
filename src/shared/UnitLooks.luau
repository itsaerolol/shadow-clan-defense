--!strict
-- Each ninja's own look (m5-spec 4): the base ninja for its element, minus its base weapon,
-- plus the rarity trim and its kit. The silhouette line in 4.2 is the contract; offsets were
-- nudged in the Lookbook. The four Commons keep M3's looks unchanged.
-- Rare kits are 4 pieces so a Rare stays at 14 Parts (the 14 rule still holds for Rares, A123).
-- Epic and Legendary kits may go over 14 (M5-17): their field limits keep the count on screen low.

local Looks = require(script.Parent.Looks)
local Units = require(script.Parent.Units)
local Rarity = require(script.Parent.Rarity)
local CharacterArt = require(script.Parent.CharacterArt)

local UnitLooks = {}

type Piece = Looks.Piece

local C, V, A, rad = Color3.fromRGB, Vector3.new, CFrame.Angles, math.rad
local INK = C(22, 22, 26)
local STEEL, IRON, GOLD = C(176, 182, 194), C(92, 94, 100), C(214, 170, 58)
local WOOD, STONE, PAPER, GOURD = C(96, 66, 44), C(124, 118, 108), C(244, 236, 220), C(170, 120, 64)

local function kits(accent: Color3, dark: Color3): { [string]: { Piece } }
	return {
		-- round pot swinging low, torch on the back
		okibi = {
			{ name = "PotChain", on = "RightHand", size = V(0.06, 0.6, 0.06), at = CFrame.new(0, -1.2, 0), color = IRON, mat = "Metal" },
			{ name = "Pot", on = "RightHand", shape = "Ball", size = V(0.95, 0.95, 0.95), at = CFrame.new(0, -3.6, 0), color = IRON, mat = "Metal" },
			{ name = "Ember", on = "Pot", shape = "Ball", size = V(0.5, 0.5, 0.5), at = CFrame.new(0, 0.5, 0), color = accent },
			{ name = "Torch", on = "UpperTorso", size = V(0.14, 2.2, 0.14), at = CFrame.new(0.1, 0, 0.62) * A(0, 0, rad(-32)), color = WOOD, mat = "Wood" },
		},
		-- banner above the head
		noroshi = {
			{ name = "Pole", on = "UpperTorso", size = V(0.12, 4.8, 0.12), at = CFrame.new(-0.2, 0.9, 0.62), color = WOOD, mat = "Wood" },
			{ name = "Banner", on = "Pole", size = V(1.2, 1.9, 0.06), at = CFrame.new(5.4, 0.28, 0), color = accent, mat = "Fabric", sway = 6 },
			{ name = "BannerBar", on = "Pole", size = V(1.3, 0.1, 0.1), at = CFrame.new(5.4, 0.49, 0), color = INK, mat = "Wood" },
			{ name = "WarHat", on = "Head", shape = "Cylinder", size = V(0.22, 2.0, 2.0), at = CFrame.new(0, 0.6, 0) * A(0, 0, rad(90)), color = INK, mat = "Metal" },
			{ name = "WarHatRim", on = "WarHat", shape = "Cylinder", size = V(0.08, 2.1, 2.1), at = CFrame.new(-0.4, 0, 0), color = accent, mat = "Fabric" },
			{ name = "Baton", on = "RightHand", size = V(0.1, 1.2, 0.1), at = CFrame.new(0, 0, -0.5) * A(rad(70), 0, 0), color = INK, mat = "Wood" },
			{ name = "BatonTuft", on = "Baton", size = V(0.3, 0.4, 0.3), at = CFrame.new(0, 0.6, 0), color = PAPER, mat = "Fabric", sway = 8 },
		},
		-- a disc behind the shoulders
		hinowa = {
			{ name = "Wheel", on = "UpperTorso", shape = "Cylinder", size = V(0.12, 3.0, 3.0), at = CFrame.new(0, 0.15, 0.7) * A(0, rad(90), 0), color = GOLD, mat = "Metal" },
			{ name = "WheelCore", on = "Wheel", shape = "Cylinder", size = V(0.14, 2.1, 2.1), at = CFrame.new(0, 0, 0), color = dark, mat = "Metal" },
			{ name = "WheelGrip", on = "Wheel", size = V(0.16, 0.3, 2.1), at = CFrame.new(0, 0, 0), color = dark, mat = "Fabric" },
			{ name = "WheelEdge", on = "Wheel", shape = "Cylinder", size = V(0.06, 3.2, 3.2), at = CFrame.new(0, 0, 0), color = accent, mat = "Metal" },
		},
		-- the tallest thin line, at the side
		oroshi = {
			{ name = "BowUpper", on = "LeftHand", size = V(0.1, 2.5, 0.12), at = CFrame.new(0, 4.0, -0.5) * A(rad(-8), 0, 0), color = INK, mat = "Wood" },
			{ name = "BowLower", on = "LeftHand", size = V(0.1, 2.0, 0.12), at = CFrame.new(0, -3.2, -0.5) * A(rad(8), 0, 0), color = INK, mat = "Wood" },
			{ name = "BowGrip", on = "LeftHand", size = V(0.16, 0.5, 0.18), at = CFrame.new(0, 0.3, -0.5), color = accent, mat = "Fabric" },
			{ name = "Quiver", on = "UpperTorso", shape = "Cylinder", size = V(1.6, 0.4, 0.4), at = CFrame.new(0.15, 0.05, 0.66) * A(0, 0, rad(60)), color = accent, mat = "Fabric" },
		},
		-- an X behind the body
		tsumuji = {
			{ name = "BladeA", on = "UpperTorso", size = V(0.34, 3.4, 0.08), at = CFrame.new(0, 0.1, 0.66) * A(0, 0, rad(45)), color = STEEL, mat = "Metal" },
			{ name = "BladeB", on = "UpperTorso", size = V(0.34, 3.4, 0.08), at = CFrame.new(0, 0.1, 0.7) * A(0, 0, rad(-45)), color = STEEL, mat = "Metal" },
			{ name = "Hub", on = "UpperTorso", shape = "Cylinder", size = V(0.16, 0.8, 0.8), at = CFrame.new(0, 0.1, 0.72) * A(0, rad(90), 0), color = accent, mat = "Metal" },
			{ name = "HubPin", on = "Hub", shape = "Cylinder", size = V(0.2, 0.3, 0.3), at = CFrame.new(0, 0, 0), color = INK, mat = "Metal" },
		},
		-- two flat fans out wide
		nowaki = {
			{ name = "FanR", on = "RightHand", size = V(1.9, 1.2, 0.06), at = CFrame.new(0.9, 1.6, -0.3) * A(0, 0, rad(-20)), color = PAPER, mat = "Fabric" },
			{ name = "FanRimR", on = "FanR", size = V(1.0, 0.1, 1.4), at = CFrame.new(0, 0.5, 0), color = accent, mat = "Fabric" },
			{ name = "FanL", on = "LeftHand", size = V(1.9, 1.2, 0.06), at = CFrame.new(-0.9, 1.6, -0.3) * A(0, 0, rad(20)), color = PAPER, mat = "Fabric" },
			{ name = "FanRimL", on = "FanL", size = V(1.0, 0.1, 1.4), at = CFrame.new(0, 0.5, 0), color = accent, mat = "Fabric" },
			{ name = "StreamerL", on = "Head", size = V(0.14, 2.4, 0.06), at = CFrame.new(-0.12, -0.7, 0.66) * A(rad(-14), 0, rad(10)), color = accent, mat = "Fabric", sway = 10 },
			{ name = "StreamerR", on = "Head", size = V(0.14, 2.1, 0.06), at = CFrame.new(0.12, -0.6, 0.66) * A(rad(-14), 0, rad(-10)), color = accent, mat = "Fabric", sway = 10 },
		},
		-- hammer head above the shoulder
		tsubute = {
			{ name = "MaulShaft", on = "UpperTorso", size = V(0.2, 3.6, 0.2), at = CFrame.new(0.3, 0.35, 0.62) * A(0, 0, rad(-24)), color = WOOD, mat = "Wood" },
			{ name = "MaulHead", on = "MaulShaft", size = V(1.2, 0.8, 0.8), at = CFrame.new(0, 0.42, 0), color = STONE, mat = "Slate" },
			{ name = "MaulBand", on = "MaulHead", size = V(0.2, 0.86, 0.86), at = CFrame.new(0, 0, 0), color = IRON, mat = "Metal" },
			{ name = "Cord", on = "UpperTorso", fit = true, size = V(0.14, 1.2, 1.06), at = CFrame.new(0, 0, 0) * A(0, 0, rad(-38)), color = accent, mat = "Fabric" },
		},
		-- huge fists
		jinari = {
			{ name = "FistR", on = "RightHand", size = V(1.0, 1.0, 1.0), at = CFrame.new(0, -0.6, 0), color = STONE, mat = "Slate" },
			{ name = "FistL", on = "LeftHand", size = V(1.0, 1.0, 1.0), at = CFrame.new(0, -0.6, 0), color = STONE, mat = "Slate" },
			{ name = "KnuckleR", on = "FistR", size = V(1.06, 0.2, 1.06), at = CFrame.new(0, -0.2, 0), color = IRON, mat = "Metal" },
			{ name = "KnuckleL", on = "FistL", size = V(1.06, 0.2, 1.06), at = CFrame.new(0, -0.2, 0), color = IRON, mat = "Metal" },
			{ name = "CuffR", on = "RightLowerArm", fit = true, size = V(1.2, 0.4, 1.2), at = CFrame.new(0, -0.3, 0), color = accent, mat = "Fabric" },
			{ name = "CuffL", on = "LeftLowerArm", fit = true, size = V(1.2, 0.4, 1.2), at = CFrame.new(0, -0.3, 0), color = accent, mat = "Fabric" },
		},
		-- a wall on one side
		ishizue = {
			{ name = "Slab", on = "LeftLowerArm", size = V(0.4, 3.0, 1.9), at = CFrame.new(-0.7, -0.2, -0.2), color = STONE, mat = "Slate" },
			{ name = "SlabBandTop", on = "Slab", size = V(0.46, 0.18, 1.96), at = CFrame.new(0, 0.3, 0), color = GOLD, mat = "Metal" },
			{ name = "SlabBandLow", on = "Slab", size = V(0.46, 0.18, 1.96), at = CFrame.new(0, -0.3, 0), color = GOLD, mat = "Metal" },
			{ name = "SlabSeal", on = "Slab", size = V(0.44, 0.7, 0.7), at = CFrame.new(-0.05, 0, 0) * A(rad(45), 0, 0), color = accent, mat = "Fabric" },
			{ name = "Helm", on = "Head", fit = true, size = V(1.14, 0.4, 1.14), at = CFrame.new(0, 0.42, 0), color = IRON, mat = "Metal" },
		},
		-- two stacked balls on the back
		sazanami = {
			{ name = "GourdLow", on = "UpperTorso", shape = "Ball", size = V(1.2, 1.2, 1.2), at = CFrame.new(0, -0.25, 0.95), color = GOURD },
			{ name = "GourdTop", on = "GourdLow", shape = "Ball", size = V(0.8, 0.8, 0.8), at = CFrame.new(0, 0.7, 0), color = GOURD },
			{ name = "GourdCord", on = "GourdLow", shape = "Cylinder", size = V(0.14, 0.7, 0.7), at = CFrame.new(0, 0.42, 0) * A(0, 0, rad(90)), color = accent, mat = "Fabric" },
			{ name = "Ladle", on = "RightHand", size = V(0.1, 1.5, 0.1), at = CFrame.new(0, 0, -0.5) * A(rad(60), 0, 0), color = WOOD, mat = "Wood" },
		},
		-- a long horizontal bar at the waist
		mizore = {
			{ name = "Umbrella", on = "LowerTorso", shape = "Cylinder", size = V(3.8, 0.16, 0.16), at = CFrame.new(0, 0.3, 0.75), color = WOOD, mat = "Wood" },
			{ name = "Canopy", on = "Umbrella", shape = "Cylinder", size = V(2.2, 0.44, 0.44), at = CFrame.new(-0.1, 0, 0), color = accent, mat = "Fabric" },
			{ name = "CanopyRing", on = "Umbrella", shape = "Cylinder", size = V(0.24, 0.5, 0.5), at = CFrame.new(-0.1, 0, 0), color = PAPER, mat = "Fabric" },
			{ name = "Tip", on = "Umbrella", shape = "Cylinder", size = V(0.3, 0.1, 0.1), at = CFrame.new(-0.52, 0, 0), color = IRON, mat = "Metal" },
		},
		-- a staff with a ring above the head
		yunagi = {
			{ name = "Staff", on = "RightHand", size = V(0.14, 5.4, 0.14), at = CFrame.new(0, 3.0, -0.5), color = INK, mat = "Wood" },
			{ name = "Ring", on = "Staff", shape = "Cylinder", size = V(0.08, 1.1, 1.1), at = CFrame.new(0, 0.56, 0) * A(0, rad(90), 0), color = GOLD, mat = "Metal" },
			{ name = "RingCore", on = "Ring", shape = "Cylinder", size = V(0.1, 0.7, 0.7), at = CFrame.new(0, 0, 0), color = accent, mat = "Metal" },
			{ name = "CoatL", on = "LowerTorso", size = V(0.8, 2.0, 0.08), at = CFrame.new(-0.24, -2.8, 0.56) * A(rad(6), 0, rad(4)), color = dark, mat = "Fabric", sway = 5 },
			{ name = "CoatR", on = "LowerTorso", size = V(0.8, 2.0, 0.08), at = CFrame.new(0.24, -2.8, 0.56) * A(rad(6), 0, rad(-4)), color = dark, mat = "Fabric", sway = 5 },
		},
	}
end

-- Tier pieces (world-pass 3.6, W34): posts are cut, so a ninja's Tier shows on the ninja. Each
-- tier adds to the one before. At most 5 parts at Tier 4. Built by the client (Pose.client) on the
-- unit in play; `sway` pieces swing like every cloth tail.
UnitLooks.tiers = {
	[2] = function(accent: Color3, _dark: Color3): { Piece }
		return {
			{ name = "TierTail", on = "Head", size = V(0.16, 1.3, 0.06), at = CFrame.new(0, -0.1, 0.9) * A(rad(-30), 0, 0), color = accent, mat = "Fabric", sway = 10 },
		}
	end,
	[3] = function(_accent: Color3, dark: Color3): { Piece }
		return {
			{ name = "TierGuardR", on = "RightUpperArm", fit = true, size = V(1.3, 0.42, 1.25), at = CFrame.new(0.1, 0.42, 0) * A(0, 0, rad(-14)), color = dark, mat = "Metal" },
			{ name = "TierGuardL", on = "LeftUpperArm", fit = true, size = V(1.3, 0.42, 1.25), at = CFrame.new(-0.1, 0.42, 0) * A(0, 0, rad(14)), color = dark, mat = "Metal" },
		}
	end,
	[4] = function(accent: Color3, _dark: Color3): { Piece }
		return {
			{ name = "TierPole", on = "UpperTorso", size = V(0.12, 3.2, 0.12), at = CFrame.new(-0.28, 0.75, 0.62), color = WOOD, mat = "Wood" },
			{ name = "TierBanner", on = "TierPole", size = V(0.9, 1.3, 0.06), at = CFrame.new(4.2, 0.26, 0), color = accent, mat = "Fabric", sway = 6 },
		}
	end,
}
UnitLooks.TIER_GOLD = GOLD -- Tier 4 edges the shoulder guards in gold

-- Every tier piece a unit wears at `tier`, and the guard colour at that tier.
function UnitLooks.tierPieces(element: string, tier: number): { Piece }
	local accent = Looks.Element[element] or Color3.new(1, 1, 1)
	local dark = accent:Lerp(Color3.new(0, 0, 0), 0.4)
	if tier >= 4 then
		dark = dark:Lerp(GOLD, 0.45)
	end
	local out = {}
	for t = 2, math.min(tier, 4) do
		for _, p in UnitLooks.tiers[t](accent, dark) do
			table.insert(out, p)
		end
	end
	return out
end

-- Kit pieces added for a unit (no trim). nil for the four Commons.
function UnitLooks.kit(unitId: string): { Piece }?
	local u = Units.get(unitId)
	if not u then
		return nil
	end
	local accent = Looks.Element[u.element]
	return kits(accent, accent:Lerp(Color3.new(0, 0, 0), 0.35))[unitId]
end

-- The full look for a unit: base, minus its weapon and the trim's removals, plus trim and kit.
function UnitLooks.get(unitId: string): Looks.Look
	local u = assert(Units.get(unitId), `UnitLooks.get: unknown unit {unitId}`)
	local base = Looks.ninja(u.name, u.element)
	base.art = (CharacterArt.units :: any)[unitId]
	if unitId == "kaen" then
		local keep: { Piece } = {}
		for _, piece in base.pieces do
			if piece.name ~= "Headband" and piece.name ~= "BandTailL" and piece.name ~= "BandTailR" and piece.name ~= "Hood" then
				if piece.name == "KunaiR" then
					piece.size = V(0.14, 1.05, 0.10)
					piece.at = CFrame.new(0.72, -0.25, -0.38) * A(0, 0, rad(-18))
				elseif piece.name == "KunaiL" then
					piece.size = V(0.14, 1.05, 0.10)
					piece.at = CFrame.new(-0.72, -0.25, -0.38) * A(0, 0, rad(18))
				end
				table.insert(keep, piece)
			end
		end
		base.pieces = keep
	end
	local kit = UnitLooks.kit(unitId)
	if not kit then
		return base -- M2's Commons keep M3's look
	end
	local accent = Looks.Element[u.element]
	local trimRemove, trimAdd = Looks.rarityTrim(u.rarity, accent)
	local drop: { [string]: boolean } = {}
	for _, n in Looks.WEAPON_NAMES[u.element] do
		drop[n] = true
	end
	for _, n in trimRemove do
		drop[n] = true
	end
	local pieces: { Piece } = {}
	for _, p in base.pieces do
		if not drop[p.name] then
			table.insert(pieces, p)
		end
	end
	for _, p in trimAdd do
		table.insert(pieces, p)
	end
	for _, p in kit do
		table.insert(pieces, p)
	end
	base.pieces = pieces
	base.budget = 14 + (if u.rarity == "Epic" or u.rarity == "Legendary" then Rarity.PIECES[u.rarity] else 0)
	return base
end

return UnitLooks
