-- World motion data (world-pass 3): one row per Kind. The server only builds anchored parts, tags
-- them "Ambient" and sets attribute `Kind`; `client/match/Ambient` moves its own copy.
-- client/core/Motion is the UI spring module, not this one.
--
-- What a tagged BasePart or Model may carry:
--   Kind    (string, required) the row below
--   Pivot   (CFrame) the hinge. Default: the instance's own pivot. Its X, Y, Z are the local axes
--   Unit    (string) siblings with the same Unit and the same Pivot move as one
--   Amp, Period, Phase, Lag (numbers) override the row for this one instance
--   Fade    (string) a fade row as well as Kind: a lantern that swings and flickers
-- A tagged instance inside another tagged Model rides it (a leaf tuft on a clump).
--
-- Row fields. mode: swing (rock about `axis`), bob (rise and turn), glint (bob along the wind and
-- fade), flicker, breathe, ripple, puff. axis: "wind" leans with the wind, "x" "y" "z" are the
-- pivot's. amp in degrees, rise in studs, period in seconds. gust: the amplitude follows the gust
-- wave. tier: what keeps moving first when the part budget runs out (1 first). fade: colour, light
-- or transparency only, not counted in the budget and still running under Reduce motion unless
-- the row says `hold`.
local M = {}

export type Row = {
	mode: string,
	tier: number?,
	axis: string?,
	amp: number?,
	period: number?,
	rise: number?,
	yaw: number?,
	gust: boolean?,
	out: boolean?, -- swing one way only, away from the wall it hangs on
	adopt: boolean?, -- another script moves it too: a place we did not write becomes its rest
	fade: boolean?,
	-- fades
	depth: number?, -- flicker: +- share
	steps: number?, -- flicker: new values a second
	to: Color3?, -- breathe: the far colour
	light: { number }?, -- breathe: brightness range, as a share of the light's own
	clear: { number }?, -- glint, ripple: transparency at rest and at its brightest
	hold: number?, -- glint: transparency under Reduce motion
	grow: { number }?, -- ripple: width in studs, from and to
	slide: number?, -- glint: studs down the wind
	count: number?, -- puff: particles per burst
}

M.kinds = {
	-- Tier 1: gates and their banners.
	banner = { mode = "swing", axis = "x", out = true, amp = 6, period = 2.4, gust = true, tier = 1 },
	gateLantern = { mode = "swing", axis = "z", amp = 3, period = 2.1, tier = 1 },
	flame = { mode = "swing", axis = "wind", amp = 9, period = 0.55, tier = 1 }, -- brazier blades, with Fade brazier
	-- Tier 2: trees and bamboo. A clump's Amp and Lag are set by the tree (higher sways wider).
	canopy = { mode = "swing", axis = "wind", amp = 2.2, period = 3.2, gust = true, tier = 2 },
	pad = { mode = "swing", axis = "wind", amp = 1.2, period = 4, gust = true, tier = 2 },
	tuft = { mode = "swing", axis = "x", amp = 10, period = 0.7, tier = 2 },
	stalk = { mode = "swing", axis = "wind", amp = 5, period = 2.6, gust = true, tier = 2 },
	snag = { mode = "swing", axis = "wind", amp = 0.8, period = 5, tier = 2 },
	-- Characters' cloth tails (tag "Sway", a weld swing). With the trees, so the near ones keep
	-- moving and far trees rest first.
	tail = { mode = "tail", period = 1.6, tier = 2 },
	-- Tier 3: flags, ropes, cloth.
	strip = { mode = "swing", axis = "x", amp = 8, period = 1.9, gust = true, tier = 3 },
	cloth = { mode = "swing", axis = "x", out = true, amp = 4, period = 2.8, gust = true, tier = 3 },
	hallBanner = { mode = "swing", axis = "x", out = true, amp = 3, period = 2.6, gust = true, tier = 3 },
	partyStrip = { mode = "swing", axis = "x", amp = 4, period = 2.4, gust = true, tier = 3 },
	-- Tier 4: grass, reeds, lilies, shards.
	grass = { mode = "swing", axis = "wind", amp = 6, period = 1.8, gust = true, tier = 4 },
	reed = { mode = "swing", axis = "wind", amp = 5, period = 2.2, gust = true, tier = 4 },
	lily = { mode = "bob", rise = 0.08, yaw = 3, period = 3.5, tier = 4 },
	shard = { mode = "bob", rise = 0.25, yaw = 4, period = 3, tier = 4, adopt = true }, -- the boss preview lifts them
	rope = { mode = "bob", rise = 0.06, period = 2.6, gust = true, tier = 4 },
	-- Fades. Lanterns: brightness and glow +-12%. Steady under Reduce motion and Low detail.
	lantern = { mode = "flicker", depth = 0.12, steps = 5, fade = true },
	brazier = { mode = "flicker", depth = 0.3, steps = 9, fade = true }, -- Ember's Last Gate fire
	lava = { mode = "breathe", to = Color3.fromRGB(255, 170, 70), light = { 0.8, 1.1 }, period = 2.4, fade = true },
	-- Maps 2 and 3 (stream C tags them; the rows may be tuned or added to under its own heading).
	glint = { mode = "glint", clear = { 1, 0.55 }, hold = 0.8, slide = 2, period = 4, tier = 4 },
	ripple = { mode = "ripple", grow = { 1, 3 }, clear = { 0.5, 1 }, period = 2.8, fade = true },
	vent = { mode = "puff", count = 4, period = 1.2, fade = true },
} :: { [string]: Row }

-- A piece's own offset in its cycle, so a row of things does not move in step.
function M.phase(pos: Vector3): number
	return (pos.X * 0.37 + pos.Z * 0.21) % (math.pi * 2)
end

-- One gust wave crosses the map along the wind: 0.2 to 1 of a row's amplitude. `along` is the
-- distance of the thing along the wind.
function M.gust(t: number, along: number, period: number, span: number): number
	return 0.6 + 0.4 * math.sin(math.pi * 2 * (t / period - along / span))
end

return M
