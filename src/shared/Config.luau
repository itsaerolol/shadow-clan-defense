-- Match tunables (scalars). Unit, oni, wave and map data live beside this file:
-- Units.luau, Oni.luau, Waves.luau, Elements.luau, MapData.luau. See docs/design/m2-spec.md §10.
return {
	START_COINS = 650,
	BASE_HP = 25, -- Clan Shrine, solo. Scales with the oni count factor.
	SELL_REFUND = 0.5, -- share of everything spent on the unit
	SELL_REFUND_PREWAVE = 1.0, -- during the start vote (before wave 1)
	SHOT_TIME = 0.15, -- seconds from throw to hit
	TARGET_MODES = { "First", "Last", "Strongest" },
	HOTBAR_SLOTS = 5,

	START_VOTE_SECONDS = 30,
	BREAK_SECONDS = 8,
	BOSS_WARN_SECONDS = 10,
	EARLY_CALL = { perSecond = 1, max = 40, minWaveSeconds = 10 },
	VOTE = { need = { 1, 2, 2, 3 } }, -- by players in the match (1 to 4)
	MAX_TEAM = 4, -- players in one match; a 5th is turned away (the server is not the lobby)

	-- Co-op. Index is the team size.
	COOP = {
		countPer = 0.6, -- oni count x (1 + 0.6 per extra player)
		bossPer = 0.75, -- boss HP x (1 + 0.75 per extra player)
		killShare = { 1, 0.5, 0.34, 0.26 },
		bonusShare = { 1, 0.8, 0.75, 0.7 },
	},
	TEAM_LIMIT = 30, -- ninjas on the field per player, any team size (v1 grill Q2)
	FIELD_LIMIT = 80, -- ninjas on the whole field, all players together (owner, PF-1)

	GATE_CLEAR = 5, -- placement keeps this far from a gate (preset gates only)

	-- Moving ninjas (MV-1 to MV-3): the Move button and the rally flag. Seconds are real seconds,
	-- so 2x Speed does not shorten them.
	MOVE = {
		seconds = 0.4, -- the smoke bomb throw: the ninja leaves when it ends and attacks nothing till then
		wait = 6, -- per ninja, after its Move button
		flagWait = 15, -- per player, after a flag
		flagReach = 10, -- studs: a flag this far from a lane's centre still means that road
		flagRadius = 30, -- studs around the flag searched for spots
		flagStep = 1, -- studs between the spots tried
		puffsPerFrame = 4, -- smoke puffs started each frame, so a whole army costs no spike
		puffParticles = 14, -- half that in Low detail
	},

	-- Gates (gate-system-spec). mode: "placed", players put their own gates on the road. "preset"
	-- keeps the map files' gates, the way back for one release.
	GATES = {
		mode = "placed",
		rackSlots = 3,
		posts = 2, -- gates one player may have on the road at the start
		postsMax = 4,
		share = { 4, 3, 2, 2 }, -- most posts each, by team size
		fieldCap = 8, -- gates on the whole field
		teamHp = { 1, 1.15, 1.3, 1.45 }, -- gate HP by team size (placed gates; prices never scale)
		raiseSeconds = 3, -- a gate placed during a wave stops nothing for this long
		refund = 0.5, -- recall after the start vote: this share of place and fortify coins x HP left
		fortify = { levels = 5, growth = 1.4, rebuildGrowth = 1.25 },
		-- The snap (5.1). Studs.
		snapReach = 14, -- farther than this from every lane is not on the road
		portalClear = 16,
		shrineClear = 12,
		crossClear = 9, -- no other road this near the gate
		crossApart = 12, -- studs of road: nearer than this is the same stretch
		queueDepth = 10, -- where the last row of oni stands, before the gate
		queueClear = 4, -- no other road this near the last row
		sameRoad = 0.5, -- lanes this close at the same d share one gate
		spacingRoad = 16, -- between two gates on one lane
		spacingWorld = 10, -- between any two gates
		width = 9.5, -- the built gate is squeezed to this across the road
		nudge = 2, -- studs a nudge button slides the ghost
		nudgeRepeat = 0.15, -- seconds, while the button is held
		queue = { width = 6, length = 10 }, -- the strip that shows where oni will stand
		reachRings = 30,
		-- Element gates, growth outside the match and the shop (later slices).
		grade = { max = 10, step = 0.04, koban = 40, iron = 10 }, -- Grade g to g+1 costs koban x g and iron x g
		starStep = 0.04,
		postPrice = { third = 1500, thirdLevel = 4, fourth = 4000, fourthLevel = 9 },
		choose = { Common = 150, Rare = 400, Epic = 1200, Legendary = 4000 }, -- restricted players (9.5)
		logCap = 20,
	},

	PLACE = { laneClearance = 2.0, unitSpacing = 3.0, tooCloseClear = 0.55, bounds = { minX = -70, maxX = 50, minZ = -100, maxZ = 40 } },
	GATE_STOP = { distance = 2.5, rowDepth = 2.5, perRow = 3, rows = 4 },
	SIDE_OFFSET = 2, -- oni walk -2..+2 studs across the lane (visual only)
	RATE_LIMIT = { perSecond = 8, burst = 12 }, -- per player, all remotes together
	BOSS = { slowFactor = 0.5, stunFactor = 0.25, pushFactor = 0.25 }, -- bosses take half a slow, a quarter of a stun or push
	HASTE_CAP = 1.5, -- m6-spec 6.2: Tailwind, Swift and any other haste multiply up to this
	FORGE = { gearCap = 40, stackCap = 9999, minInterval = 0.3 }, -- m6-spec 9, 10.1
	-- M5 traits (m5-spec 3.3)
	CHAIN_RANGE = 8, -- studs from the oni just hit to the next jump
	STUN_IMMUNE = 3.0, -- seconds an oni cannot be stunned after a stun ends
	BURN_TICK = 0.5, -- a burn deals burn x tick every tick
	HITS_PER_SECOND = 10, -- Hits batches sent to clients
	-- Shot effects go out in batches too (m2-spec 11.3). Shots beyond maxShots in one batch are
	-- dropped (visual only).
	FX_BATCH = { shotsPerSecond = 20, maxShots = 20, maxHits = 24 }, -- maxHits: per Hits batch (m3 review M1)
	-- Seconds a dead oni or a sold unit stays for its client effect before the server destroys
	-- it (m3-spec 6.1). The oni stops and no longer counts the moment it dies.
	DEATH_LINGER = { normal = 0.4, brute = 0.6, boss = 1.1, leak = 0.1 },
	SELL_LINGER = 0.3,
	FIRST_SHOT = 0.3, -- seconds from placing to the first throw
	MAX_SHOTS_PER_FRAME = 3, -- a unit with a very short cooldown catches up at most this many
	-- The gate as a tap target (world-pass 3.5.3): the dip and door rattle on a tap, the coins that
	-- fly on an accepted one, and the one time coach line.
	GATE_TAP = { dip = 0.15, rattle = 2, seconds = 0.12, coins = 6, coinsLow = 3, flight = 0.25, fill = 0.3, coachBelow = 0.7, coachSeconds = 4 },

	-- Dev only (Studio tests, see docs/testing.md). Leave at 1: the server
	-- ignores it outside Studio. Scales match time: timers, spawns, movement, cooldowns.
	-- startScene: where a Dev build Play starts, "Lobby" or "Match" (m4-spec 3.4). `scene Match` moves a
	-- player into the match; the scripted checks do that first.
	-- realStore: Studio talks to the real data store `Profiles_studio` (needs API access, owner step 4).
	-- realTravel: Studio test teleports in the Lobby or Match build (needs place ids). Both ignored live.
	-- Parties in the lobby (m4-spec 5.1, 5.2, 5.4). Seconds on the mock-able clock.
	PARTY = {
		size = 4,
		departSeconds = 3,
		idleLeaderSeconds = 60,
		inviteSeconds = 15, -- an invite card lives this long
		inviteEvery = 10, -- 1 invite per target per 10 s
		openInvites = 6, -- per party
	},
	-- The two published places (m4-spec 11.2 step 3). 0 until the owner sends the ids; while either
	-- is 0 a published START is refused "Missions are not open yet". Not secrets.
	PLACES = { lobby = 0, match = 0 },
	-- Travel between the lobby and a match (m4-spec 9). Seconds; autoReturn and reform on the
	-- mock-able clock.
	TRAVEL = {
		curtainLead = 0.35, -- the curtain covers before anyone moves (9.1 step 1)
		rejoinSeconds = 300, -- QL-1: "Return to mission" is offered this long after a disconnect
		tries = 5, -- TeleportAsync attempts, retryGap apart (9.1 step 3)
		retryGap = 1,
		gatherSeconds = 20, -- the match waits this long for every ticket member (9.1 step 7)
		autoReturn = 90, -- results with nobody acting: everyone back to the lobby (9.5)
		reformWindow = 30, -- old party members arriving this close re-form (9.5)
		curtainStill = 20, -- the curtain tip turns to "Still travelling..." (8)
		curtainEscape = 45, -- the curtain offers RETURN TO HOLD (8); the server honours it from here
		curtainMin = 1.2, -- the curtain stays up at least this long (8)
		floodedWait = 15, -- TeleportInitFailed Flooded: wait, then one retry (R12)
		initRetryWait = 1, -- any other TeleportInitFailed: wait, then one retry
		welcomeWait = 20, -- the lobby waits this long for an arrival's profile before the welcome
	},
	DEV = { timeScale = 1, startScene = "Lobby", realStore = false, realTravel = false },
	-- Endless (EN-1, EN-2; shared/Endless). Its own gate. Waves past the map's table come round
	-- again, oni HP x growth each, a boss every bossEvery-th wave. It ends with the shrine.
	ENDLESS = {
		growth = 1.15,
		bossEvery = 6,
		cycle = 4, -- the last this many authored waves come round again
		timer = 60, -- seconds to the next wave
		bossDelay = 12,
		bossReward = 325, -- match coins for an endless boss
		earlyWaves = 10, -- these pay earlyWeight, so quitting early is never the fast farm
		earlyWeight = 0.6,
		-- Pay per cleared wave (one unit). At a 25 wave run of about 21 minutes this is koban about
		-- 8% and materials about 12% over the best mission farm, and about 50% more XP (A474).
		per = { koban = 168, iron = 10, mapMat = 1.85, unitXp = 80, clanXp = 43 },
		horns = 4, -- per boss killed, times the wave's weight
		map = { crow_pine_pass = 0.9, bamboo_marsh = 0.95, ember_pass = 1.0 },
	},
	-- Clan Map (clan-map-spec 1.6). sideFactor: a side island's reward factor over its arena's.
	-- arrival: the return payoff's beats, seconds after the curtain is off (9.1).
	CLAN_MAP = { sideFactor = 0.10, peekSeconds = 3, arrival = { glow = 0.6, stamp = 0.6, paths = 1.0, pathEach = 0.5, pathStagger = 0.12, koban = 1.0 } },
	-- Pre-battle screen (5, 7.4). swap: squad changes on that screen.
	MUSTER = { holdSeconds = 20, orbitDegPerSec = 6, fov = 50, exitArm = 3, swap = true },
	-- Phone budget (m3-spec 7.2). maxOniAlive: the wave spawner waits while this many are alive,
	-- by team size: each player character costs what about 3 to 5 oni do, so a full team gets
	-- 45 (7.4 fix 6, m3 review H1, A82).
	PERF = {
		maxOniAlive = { 60, 60, 50, 45 },
		-- Oni bars and element rims (world-pass 3.7.1). Sizes in px, not du.
		oniBarPool = 64, -- bar frames made once
		oniBar = {
			regular = { small = { icon = 12, w = 40, h = 5 }, large = { icon = 14, w = 60, h = 7 }, boss = { icon = 14, w = 88, h = 10 } },
			compact = { small = { icon = 10, w = 32, h = 4 }, large = { icon = 12, w = 48, h = 6 }, boss = { icon = 12, w = 88, h = 10 } },
			lowHp = 0.3, -- under this share the fill turns red
			shell = 2, -- px: the shell strip above the track
		},
		oniMarks = { full = 20, low = 10 }, -- status marks only on the nearest this many
		-- Element marks over placed ninjas, nearest the camera first (A320). A team can field 120
		-- now; 28 is the largest team A148 measured.
		unitMarks = { full = 28, low = 12 },
		oniRim = "highlight", -- "highlight": one per oni, see oniRimNear. "part": the Neon Block fallback
		-- Highlight rims go to the nearest oni on screen: total - on screen, kept from min to max
		-- (A328). Each rim is about 4.5k triangles, and WO2's 60 oni leave room for about 5.
		-- low: the flat cap in Low detail, where every phone starts and ninjas are cheap (A380).
		oniRimNear = { max = 24, min = 3, total = 62, low = 8 },
		oniRimPart = { grow = 1.15, transparency = 0.55 },
		fullDeathsPerTenth = 6, -- oni deaths with flash, smoke and shrink per 0.1 s; the rest fade (review M2)
		goldNumbers = 8, -- reward numbers alive at once, pooled (review M2)
		hitNumbers = { regular = 12, compact = 8 }, -- damage numbers alive at once (spec 7.2)
		-- Client effect budgets (spec 7.2 rows; m3 review M6 moved them here from the client scripts).
		maxDebris = 40, -- debris parts alive; none in Low detail
		rings = { full = 6, low = 3 }, -- ground rings alive
		slashes = 6, -- slash beams in the pool
		fxAnchors = 8, -- emitter anchors, used round robin
		hitEffects = { full = 12, low = 6 }, -- element hit effects per 0.5 s
		sfxVoices = 12, -- pooled SFX voices
		sfxRollOff = 120, -- studs, world sounds
		swayDistance = 120, -- studs: no cloth sway beyond this
	},
	-- Save sessions (m4-spec 6.3, 6.4). Seconds unless named.
	SAVE = {
		autosave = 150, -- period
		stagger = 30, -- random 0 to this, once per player
		deadLock = 600, -- a lock with no save for this long is dead
		firstRetry = 2, -- load: second try
		retry = 3, -- load: later tries
		steal = 40, -- take over a live lock after trying this long
		giveUp = 60, -- kick if not loaded by then
		retries = { 1, 2, 4, 8, 16 }, -- autosave and checkpoint waits; release repeats the last
		jitter = 0.25, -- plus or minus, on each wait
		budgetFloor = 5, -- autosave waits while UpdateAsync budget is under players + this
		budgetWait = 10,
		failingPeriods = 3, -- SaveState "failing" after this many autosave periods with no success
		shutdownWait = 25, -- of the 30 the platform gives
		syncEvery = 1, -- ProfileSync at most this often
	},
	-- UI motion (ui-v2 section 5): the bubblyui spring presets as damping ratio and frequency (Hz,
	-- mass 1). Seconds for the tweens. Reduce motion uses `fade` only.
	UI_MOTION = {
		presets = {
			morph = { ratio = 0.82, freq = 2.17 }, -- a surface opening from its button
			settle = { ratio = 0.88, freq = 2.47 }, -- a container changing size
			rise = { ratio = 0.80, freq = 2.60 }, -- rows and tiles entering
			pop = { ratio = 0.50, freq = 4.50 }, -- a pressed control springing back
			stamp = { ratio = 0.50, freq = 3.37 }, -- badges, seals, counters
			hop = { ratio = 0.55, freq = 2.68 }, -- a portrait reacting
			cheer = { ratio = 0.50, freq = 2.53 }, -- victory, a Legendary
			gate = { ratio = 0.80, freq = 3.57 }, -- the gate panel growing out of its gate (response 0.28 s)
		},
		exit = 0.16, dismiss = 0.18, fade = 0.18,
		press = 0.06, pressScale = 0.96,
		openFrom = 0.92, closeTo = 0.96,
		stagger = 0.03, staggerCap = 12, staggerFrom = 0.2,
		count = 0.2,
		shine = 0.55, shineEvery = 4,
		-- Idle glints on Epic and Legendary unit cards (ui-system 3, Legendary sheen 2.4 loop):
		-- seconds between sweeps, sweep time, and the band's brightest transparency. Off under
		-- Reduce motion; Low detail sweeps half as often.
		glint = {
			Legendary = { every = 2.4, sweep = 0.8, peak = 0.45 },
			Epic = { every = 5.2, sweep = 0.7, peak = 0.62 },
		},
		hopRise = 8, -- du a portrait jumps before it springs back on `hop`
		-- Modal panels: du they rise from, the blur behind them, and when their tiles start.
		panelRise = 32, blur = 12, blurTime = 0.2, tileDelay = 0.07, rowFrom = 0.85,
	},
		-- Touch and layout numbers (m3-spec 2; review M6).
	UI = {
		compactBelow = 500, -- px: compact layout when the shorter screen side is under this
		compactScale = { 0.8, 1.1 }, -- s clamp in compact
		touchMinScale = 0.88, -- regular layout with touch: s never under this (44 px floor)
		mouseMinScale = 0.6,
		longPress = 0.4, -- seconds: press and hold a hotbar card for the stat card
		pickRadius = 44, -- px: a tap this close to a unit selects it
		gatePick = 30, -- px: a tap this close to a gate's base to ridge line selects it (3.5.1)
		-- du. The button is 56 tall so it is 44.8 px at the compact floor scale 0.8.
		-- beside: du between the gate and a panel moved to its side; hidesGate: what covering the
		-- gate costs, in du of extra travel, when the panel must move off the HUD.
		gatePanel = {
			regular = { 288, 212 }, compact = { 272, 204 },
			main = { regular = { 164, 52 }, compact = { 150, 56 } }, -- FORTIFY, REPAIR, REBUILD
			recall = { regular = { 92, 52 }, compact = { 94, 56 } },
			gap = 14, beside = 24, hidesGate = 1000,
		},
		-- The gate placing cluster (10.2), du: nudge buttons, PLACE and the cancel button.
		gatePlace = { nudge = 56, place = { 130, 56 }, gap = 8, inset = { regular = 16, compact = 12 } },
		gateButton = { regular = 96, compact = 50, gap = { regular = 26, compact = 7 } }, -- beside the hotbar
		toasts = { regular = 4, compact = 2 }, -- toasts on screen at once
		replyTimeout = 3, -- s: a panel's request with no answer by then shows "No answer" (M5)
	},
	-- M5 recruit and reveal (m5-spec 9.4, 11.2; review L6).
	RECRUIT = {
		floor = 0.5, -- s between calls per player (11.2 Rate)
		lateReply = 15, -- s: a call reply this late still plays its reveal (review L3)
		-- MON-4: restricted players pick a ninja at a fixed price instead of calling (as gates, 9.5).
		choose = { Common = 150, Rare = 400, Epic = 1200, Legendary = 4000 },
	},
	REVEAL = { dim = 0.1, unroll = 0.25, slam = 0.9, tag = 1.6, total = 3.2, legendExtra = 0.4, legendTotal = 3.8, batchStagger = 0.12, batchTotal = 3.6, reducedEnd = 0.6 },
	-- World pass (world-pass-spec 6.0): empty until the roads and motion streams fill them.
	-- Winding roads (world-pass-spec 2.4). No lane turns tighter than minRadius.
	ROAD = {
		step = 2, -- studs of road between two lane samples
		minRadius = 12, -- centre line radius of the tightest bend
		maxTurnDeg = 10, -- most a lane may turn between two samples
		designRadius = 12.5, -- what layouts aim for
		gateStraightBefore = 9, -- straight road before a gate line
		gateStraightAfter = 4,
		width = 7, -- road strips (laneWidth stays 6 for rules)
		edgeWidth = 8, -- the dark band under them
		stripTurnDeg = 12, -- most one road strip may turn
		kerbEvery = 4, -- studs between kerb stones on each side
		minCrossDeg = 60, -- a crossing meets at this angle or more
		crossGateClear = 14, -- studs of road between a crossing and a gate line
		crossLift = 0.01, -- height step between overlapping strips
	},
	-- Far ninjas (G9, gap 2): beyond `distance` studs from the camera, or past the nearest
	-- `maxFull` on screen, a ninja wears the cheap build (shared/FarBuild). low: the Low detail setting.
	FAR_UNITS = {
		enabled = true,
		distance = { full = 90, low = 55 }, -- the camera zooms 12 to 70 studs from the hero
		maxFull = { full = 28, low = 16 }, -- on screen, nearest first: a crowd by the camera is bounded too
		-- Past `over` on screen, one fewer full build for each `per` more, down to `least`. A field
		-- that big is seen from well back, and 500k triangles is the budget (VP1).
		crowd = { over = 60, per = 6, least = { full = 20, low = 16 } },
		viewReach = 8, -- studs around a ninja that still count as on screen
		hysteresis = 6, -- studs of slack before a ninja switches back
		minPiece = 0.9, -- longest side of a weapon or kit piece that still shows far off
		ring = false, -- the unit ring on far ninjas (one SurfaceGui each)
		checkEvery = 0.25, -- s
		maxSwaps = 12, -- per check, so a fast camera never hitches
	},
	-- World motion (world-pass 3.1): the Ambient runner and the small life pools.
	MOTION = {
		hz = { mouse = 30, touch = 20 }, -- moves a second
		fadeHz = 10, -- colour, light and transparency only
		maxParts = { mouse = 320, touch = 160 }, -- parts moved a tick, at most
		cullDistance = 110, -- studs from the camera: beyond this things rest
		viewMargin = 6, -- studs past the edge of the view: nearer than this still moves (A264)
		nearDistance = 30, -- studs: nearer units move every tick
		slots = 3, -- farther units take turns, one slot a tick (30 Hz becomes 10 Hz far off)
		chevronHz = 30, -- the road chevrons' pulse and slide
		sortEvery = 0.5, -- s between choosing what moves
		easeSeconds = 0.3, -- into and out of motion
		gustPeriod = 9, -- s for one gust wave
		gustSpan = 60, -- studs along the wind for one wave length
		leaves = { full = 6, touch = 4 },
		birds = { full = 3, touch = 3 },
		dragonflies = { full = 4, touch = 2 },
		edgeClear = 14, -- studs from every lane: life stays this far off the road
		poses = 12, -- rigs posing at once, nearest first
	},
}
