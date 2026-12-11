-- M1 tunables. Every gameplay number lives here.
return {
	START_COINS = 10,
	BASE_HP = 10,
	BUILD_SECONDS = 15,

	WAVE = { count = 12, gap = 1.8 },
	ENEMY = { hp = 50, speed = 7, coins = 1, leak = 1 },
	TOWER = { damage = 20, cooldown = 0.8, range = 18, shotTime = 0.15 },

	-- Standing on a pad pays one coin per tick. The tick starts at `first`
	-- and shrinks by `accel` per coin down to `min` (Kingshot: ~90 ms to ~30 ms).
	PAY = { first = 0.09, min = 0.03, accel = 0.85, stepOnDelay = 0.15 },

	PICKUP_RADIUS = 7,
	PAD_SIZE = 8,
	STACK_MAX_SHOWN = 60,
}
