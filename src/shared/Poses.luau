-- Pose curves (world-pass 3.6, 3.7, W23): client-only offsets on joint `Transform`, over the
-- stock idle or walk. No animation assets.
--
-- A pose is a list of rows { joint, axis, degrees, t0, t1 }: between t0 and t1 (seconds) that
-- joint turns `degrees` more about its own `axis`, eased. Rows add up, so a wind up, a strike and
-- a settle are three rows that sum back to 0 at the end. Joints are found by name.
-- Angles: Shoulder X+ lifts the arm forward, Shoulder Z+ lifts the right arm out to the side,
-- Waist Y+ turns the chest to the left, Waist X+ leans it forward.
local M = {}

export type Row = { string | number }

M.poses = {
	-- Ninja throws, one per element: wind up 80 ms, strike 90 ms, settle 150 ms.
	Fire = { -- overhand cast
		{ "RightShoulder", "X", 190, 0, 0.08 },
		{ "Waist", "Y", -20, 0, 0.08 },
		{ "RightShoulder", "X", -120, 0.08, 0.17 },
		{ "Waist", "Y", 30, 0.08, 0.17 },
		{ "Waist", "X", 10, 0.08, 0.17 },
		{ "RightShoulder", "X", -70, 0.17, 0.32 },
		{ "Waist", "Y", -10, 0.17, 0.32 },
		{ "Waist", "X", -10, 0.17, 0.32 },
	},
	Wind = { -- flat side sweep
		{ "RightShoulder", "Z", 85, 0, 0.08 },
		{ "Waist", "Y", -35, 0, 0.08 },
		{ "Waist", "Y", 75, 0.08, 0.17 },
		{ "RightShoulder", "X", 40, 0.08, 0.17 },
		{ "RightShoulder", "Z", -85, 0.17, 0.32 },
		{ "RightShoulder", "X", -40, 0.17, 0.32 },
		{ "Waist", "Y", -40, 0.17, 0.32 },
	},
	Earth = { -- two-hand slam down
		{ "RightShoulder", "X", 170, 0, 0.08 },
		{ "LeftShoulder", "X", 170, 0, 0.08 },
		{ "Waist", "X", -10, 0, 0.08 },
		{ "RightShoulder", "X", -140, 0.08, 0.17 },
		{ "LeftShoulder", "X", -140, 0.08, 0.17 },
		{ "Waist", "X", 30, 0.08, 0.17 },
		{ "RightShoulder", "X", -30, 0.17, 0.32 },
		{ "LeftShoulder", "X", -30, 0.17, 0.32 },
		{ "Waist", "X", -20, 0.17, 0.32 },
	},
	Water = { -- two-palm push
		{ "RightShoulder", "X", 55, 0, 0.08 },
		{ "LeftShoulder", "X", 55, 0, 0.08 },
		{ "RightElbow", "X", 70, 0, 0.08 },
		{ "LeftElbow", "X", 70, 0, 0.08 },
		{ "RightShoulder", "X", 30, 0.08, 0.17 },
		{ "LeftShoulder", "X", 30, 0.08, 0.17 },
		{ "RightElbow", "X", -70, 0.08, 0.17 },
		{ "LeftElbow", "X", -70, 0.08, 0.17 },
		{ "Waist", "X", 12, 0.08, 0.17 },
		{ "RightShoulder", "X", -85, 0.17, 0.32 },
		{ "LeftShoulder", "X", -85, 0.17, 0.32 },
		{ "Waist", "X", -12, 0.17, 0.32 },
	},
	-- The smoke bomb (MV-2): the right hand goes up, then throws down. The ninja leaves at 0.4 s,
	-- so it straightens up at the new spot.
	smokeBomb = {
		{ "RightShoulder", "X", 175, 0, 0.2 },
		{ "RightElbow", "X", 45, 0, 0.2 },
		{ "Waist", "X", -10, 0, 0.2 },
		{ "RightShoulder", "X", -150, 0.24, 0.34 },
		{ "RightElbow", "X", -45, 0.24, 0.34 },
		{ "Waist", "X", 30, 0.24, 0.34 },
		{ "RightShoulder", "X", -25, 0.42, 0.6 },
		{ "Waist", "X", -20, 0.42, 0.6 },
	},
	-- Oni at a gate: a two-arm overhead swing, 300 ms.
	gateSwing = {
		{ "RightShoulder", "X", 165, 0, 0.1 },
		{ "LeftShoulder", "X", 165, 0, 0.1 },
		{ "Waist", "X", -12, 0, 0.1 },
		{ "RightShoulder", "X", -165, 0.1, 0.18 },
		{ "LeftShoulder", "X", -165, 0.1, 0.18 },
		{ "Waist", "X", 24, 0.1, 0.18 },
		{ "Waist", "X", -12, 0.18, 0.3 },
	},
	-- An oni flinches from a hit: the torso leans back 8 degrees and returns, 120 ms.
	flinch = {
		{ "Waist", "X", -8, 0, 0.04 },
		{ "Waist", "X", 8, 0.04, 0.12 },
	},
}

-- Held while an attribute is true (Tobi's leap), eased in and out over `ease` seconds.
M.holds = {
	tuck = {
		ease = 0.12,
		rows = { { "RightHip", "X", 40 }, { "LeftHip", "X", 40 }, { "RightKnee", "X", -40 }, { "LeftKnee", "X", -40 } },
	},
}

-- Aim: the waist turns toward the target, at most `max` degrees, in `rise` s, and eases back
-- `hold` s after the last shot over `back` s.
M.aim = { joint = "Waist", max = 45, rise = 0.12, hold = 0.6, back = 0.3 }

-- How long a pose lasts.
function M.length(rows: { Row }): number
	local t = 0
	for _, r in rows do
		t = math.max(t, r[5] :: number)
	end
	return t
end

return M
