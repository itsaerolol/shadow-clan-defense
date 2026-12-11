-- Match tunables. Every gameplay number lives here.
return {
	START_COINS = 400,
	BASE_HP = 10,
	BUILD_SECONDS = 15,

	WAVE = { count = 12, gap = 1.8 },
	ENEMY = { hp = 50, speed = 7, reward = 25, leak = 1 },

	-- Units deployed from the hotbar. Level 1 is bought with `cost`;
	-- each later level lists its own upgrade cost.
	UNITS = {
		{
			id = "kaen",
			name = "Kaen",
			element = "Fire",
			rarity = "Common",
			cost = 250,
			cap = 8,
			levels = {
				{ damage = 20, range = 16, cooldown = 0.9 },
				{ damage = 30, range = 18, cooldown = 0.8, cost = 200 },
				{ damage = 45, range = 20, cooldown = 0.7, cost = 350 },
			},
		},
	},
	HOTBAR_SLOTS = 5,
	SELL_REFUND = 0.5, -- share of everything spent on the unit
	SHOT_TIME = 0.15,
	TARGET_MODES = { "First", "Last", "Strongest" },

	-- Placement rules.
	PLACE = { laneClearance = 2.0, unitSpacing = 3.0, bounds = { minX = -70, maxX = 50, minZ = -100, maxZ = 40 } },

	-- Gate pad: stand on it to pay from your bank. Partial payment stays.
	-- Each completion adds max HP, heals the gate to full, and raises the price.
	GATE_PAD = { cost = 300, addHp = 5, priceGrowth = 1.5 },
	-- One chunk per tick; the tick starts at `first` and shrinks by `accel` down to `min`.
	PAY = { first = 0.09, min = 0.03, accel = 0.85, stepOnDelay = 0.15, chunk = 10 },
	PAD_SIZE = 8,

	-- Dev only (Studio tests, see docs/testing.md). Leave at 1: the server
	-- ignores it outside Studio. Scales match time: countdown, wave gaps, movement, cooldowns, pad ticks.
	DEV = { timeScale = 1 },
}
