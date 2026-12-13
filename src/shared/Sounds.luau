-- Every sound in the game (art-direction 5.2, m3-spec 6.2). Ids are free Creator Store audio;
-- sources are logged in docs/detail-log.md and docs/sound-picks.md (the v1 picks).
-- id 0 means "not found yet": Audio skips it silently.
-- Fields:
--   id, volume (0..1), pitch = { min, max } (PlaybackSpeed, random per play),
--   voices (most at once for this row; over the cap the play is skipped, never queued),
--   delay (s after the event), group ("SFX" or "Music"), world (true: positional, else flat),
--   stop (s: cut a longer file short with a fade), fade (s: that fade, else 60 ms),
--   loop (true: loops until stopped), region = { from, to } (s: a loop repeats only this part),
--   layer (name of a second row played with it), again (s: play a second time after this gap),
--   rise = { step, cap, window }: pitch goes up by step per play within window s, up to cap.
--   key (true: feedback for a player's own action or a match beat; when all 12 voices are
--   busy it takes the oldest voice of a row without key, instead of being skipped).
-- Tier: 1 must ship, 2 depth, 3 later or optional.
local R = "rbxassetid://"

local function s(id: number, volume: number, opts: { [string]: any }?)
	local row = { id = if id == 0 then "" else R .. id, volume = volume, pitch = { 1, 1 }, voices = 2, delay = 0, group = "SFX", world = false }
	for k, v in opts or {} do
		row[k] = v
	end
	return row
end

return {
	-- UI
	hover = s(15675059323, 0.05, { tier = 3, pitch = { 1.2, 1.2 } }),
	click = s(15675059323, 0.14, { key = true, tier = 1, voices = 2 }),
	panelOpen = s(80984744279155, 0.30, { tier = 2, delay = 0.12, stop = 0.35 }),
	panelClose = s(15675059323, 0.16, { tier = 2, pitch = { 0.9, 0.9 } }),
	hotbarSelect = s(9126283592, 0.20, { key = true, tier = 1, pitch = { 0.95, 1.05 }, stop = 0.3 }),
	invalid = s(91501650514390, 0.30, { key = true, tier = 1, stop = 0.3 }),
	vote = s(15675059323, 0.14, { key = true, tier = 2, pitch = { 1.1, 1.1 } }),

	-- Units
	place = s(9116618323, 0.50, { key = true, tier = 1, world = true, delay = 0.13, pitch = { 0.97, 1.03 }, stop = 0.9, layer = "placeShimmer" }),
	placeShimmer = s(9119447936, 0.25, { key = true, tier = 1, world = true, delay = 0.13, stop = 0.9 }),
	upgrade = s(112485797063762, 0.55, { key = true, tier = 1, world = true, delay = 0.15, stop = 0.6, layer = "upgradeDrum" }),
	upgradeDrum = s(9125514674, 0.40, { key = true, tier = 1, world = true, delay = 0.15, stop = 0.5 }),
	sell = s(9117246569, 0.40, { key = true, tier = 1, world = true, stop = 0.6 }),

	-- Attacks (per shot, 4 voices each)
	attackFire = s(9114446852, 0.32, { tier = 1, world = true, voices = 4, pitch = { 0.92, 1.08 }, stop = 0.35 }),
	attackWind = s(9120972444, 0.30, { tier = 1, world = true, voices = 4, pitch = { 0.92, 1.10 }, stop = 0.3 }),
	attackEarth = s(9118617342, 0.38, { tier = 1, world = true, voices = 4, pitch = { 0.90, 1.05 }, stop = 0.4 }),
	attackWater = s(9125702803, 0.32, { tier = 1, world = true, voices = 4, pitch = { 0.92, 1.08 }, stop = 0.4 }),
	strongHit = s(132504023010884, 0.35, { tier = 2, world = true, voices = 3, pitch = { 1.0, 1.1 }, stop = 0.25 }),

	-- Oni
	oniDeath = s(106984966606682, 0.30, { tier = 1, world = true, voices = 3, pitch = { 0.85, 1.15 } }),
	bruteDeath = s(9113481839, 0.50, { tier = 2, world = true, voices = 2, pitch = { 0.9, 1.0 }, stop = 0.7 }),

	-- Coins and gates
	coinGain = s(130378474223829, 0.18, { tier = 1, voices = 3, stop = 0.2, rise = { step = 0.03, cap = 1.3, window = 1 } }),
	fortify = s(9119072660, 0.60, { key = true, tier = 1, stop = 0.8, layer = "gong" }),
	gong = s(9125585925, 0.50, { key = true, tier = 1, voices = 1, stop = 1.4, fade = 0.5 }),
	rebuild = s(9114756916, 0.60, { key = true, tier = 1, stop = 0.8 }),
	gateHit = s(9113647302, 0.60, { tier = 1, voices = 2, pitch = { 0.92, 1.04 }, stop = 0.45, layer = "gateHitCrack" }),
	-- An oni reached the shrine (BaseHit). One voice, so a crowd of hits rings once per 1.4 s.
	shrineHit = s(9114630556, 0.55, { tier = 2, voices = 1, pitch = { 0.9, 0.95 }, stop = 1.4 }),
	gateHitCrack = s(9120964098, 0.60, { tier = 1, voices = 2, stop = 0.4 }),
	gateLow = s(132163421525060, 0.25, { tier = 2, voices = 1, loop = true }),
	gateBreak = s(9120963881, 0.90, { key = true, tier = 1, voices = 1, stop = 1.2 }),

	-- Match flow
	waveStart = s(9125514674, 0.50, { key = true, tier = 1, voices = 1, stop = 0.8 }),
	waveClear = s(9120917813, 0.40, { tier = 2, voices = 2, again = 0.14 }),
	bossBanner = s(6875748361, 0.60, { tier = 2, voices = 1, stop = 1.6 }),
	bossArrival = s(9125484367, 1.00, { key = true, tier = 1, voices = 1, stop = 1.2, layer = "bossArrivalBright" }),
	bossArrivalBright = s(9118612665, 0.80, { key = true, tier = 1, voices = 1, stop = 1.0, layer = "demonRoar" }),
	demonRoar = s(9116299987, 1.00, { key = true, tier = 1, voices = 1, pitch = { 0.8, 0.8 }, stop = 3.2, fade = 0.8 }),
	bossDeath = s(9125484743, 0.90, { tier = 2, voices = 1, stop = 1.6, layer = "gongDeep" }),
	-- The same gong, played low so it reads as a large one.
	gongDeep = s(9125585925, 0.80, { key = true, tier = 1, voices = 1, pitch = { 0.62, 0.62 }, stop = 2.6, fade = 0.8 }),
	victory = s(1836473422, 0.70, { key = true, tier = 1, voices = 1, stop = 3 }),
	defeat = s(9045918379, 0.70, { key = true, tier = 1, voices = 1, stop = 2.5 }),
	results = s(80984744279155, 0.35, { tier = 2, voices = 2, stop = 0.35, again = 0.77 }),
	-- Played by first/Curtain as the seal lands, before Audio is up.
	loading = s(9047072745, 0.30, { tier = 3 }),

	-- Music (loops, Music group)
	musicLobby = s(76684747203407, 0.25, { tier = 3, group = "Music", loop = true, voices = 1 }),
	musicMatch = s(114866759876150, 0.22, { tier = 2, group = "Music", loop = true, voices = 1 }),
	musicBoss = s(74553068502659, 0.28, { tier = 2, group = "Music", loop = true, voices = 1 }),
	ambience = s(9112748005, 0.05, { tier = 3, loop = true }),
	-- The file is very quiet, so its volume is high. The region skips its fade in and out.
	wind = s(9113286969, 0.70, { tier = 3, loop = true, region = { 3, 31 } }),
	-- M6 forge (m6-spec 9.6): three hammer strikes, then the seal (craft) or the chime (temper).
	forgeHammer = s(9113130730, 0.40, { key = true, tier = 2, voices = 3, stop = 0.3 }),
	forgeDone = s(9113131192, 0.50, { key = true, tier = 2, stop = 0.9 }),
	temper = s(9116741873, 0.45, { key = true, tier = 2, pitch = { 1.15, 1.25 }, stop = 0.7 }),
	equip = s(9116672113, 0.35, { key = true, tier = 2, stop = 0.6 }),
	-- M5 recruit and squad (m5-spec 9.5).
	["recruit.unroll"] = s(133458134586635, 0.3, { tier = 2, stop = 0.8 }),
	["recruit.slam.common"] = s(9120917813, 0.35, { tier = 2 }),
	["recruit.slam.rare"] = s(9125514674, 0.35, { tier = 2, stop = 0.6 }),
	["recruit.slam.epic"] = s(9118612665, 0.4, { tier = 2, stop = 0.8 }),
	["recruit.slam.legendary"] = s(9125484367, 0.45, { tier = 2, stop = 1.2 }),
	["recruit.new"] = s(112485797063762, 0.35, { tier = 2 }),
	["recruit.copy"] = s(106984966606682, 0.3, { tier = 2 }),
	["recruit.star"] = s(9119447936, 0.35, { tier = 2, stop = 0.7 }),
	["squad.add"] = s(106984966606682, 0.25, { tier = 2 }),
	["squad.bench"] = s(80984744279155, 0.25, { tier = 2, stop = 0.3 }),
	["squad.refuse"] = s(91501650514390, 0.3, { tier = 2, stop = 0.3 }),
}
