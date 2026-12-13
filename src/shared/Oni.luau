-- Oni types and bosses. m2-spec §6. Speed in studs per second. Rewards do not scale with the wave.
local Oni = {}

Oni.types = {
	gaki = { id = "gaki", name = "Gaki", hp = 50, speed = 7.0, reward = 18, gateHit = 4, gateEvery = 1.0, leak = 1, scale = 1.1, bar = "small" },
	kakeri = { id = "kakeri", name = "Kakeri", hp = 30, speed = 12.0, reward = 13, gateHit = 2, gateEvery = 1.0, leak = 1, scale = 0.94, bar = "small", animSpeed = 1.7 },
	dozan = { id = "dozan", name = "Dozan", hp = 320, speed = 4.5, reward = 78, gateHit = 15, gateEvery = 1.5, leak = 3, scale = 1.6, bar = "large", brute = true },
	-- M6 (m6-spec 6.1). Tobi never stops at a gate: it leaps it (`leapsGates`, gate hit none).
	tobi = { id = "tobi", name = "Tobi", hp = 40, speed = 9.0, reward = 16, gateHit = 0, gateEvery = 1.0, leak = 1, scale = 0.9, bar = "small", animSpeed = 1.4, leapsGates = true },
	-- Kanabo breaks gates: 30 every 1.5 s (20 per second).
	kanabo = { id = "kanabo", name = "Kanabo", hp = 220, speed = 5.5, reward = 52, gateHit = 30, gateEvery = 1.5, leak = 2, scale = 1.45, bar = "large", brute = true },
	-- Boss HP and reward come from the wave row. Leak rule: "half" of the shrine's max, or "all".
	boss = { id = "boss", name = "Boss", hp = 0, speed = 3.5, reward = 0, gateHit = 40, gateEvery = 1.5, leak = 0, scale = 2.56, bar = "large", brute = true, boss = true },
}

-- One boss per element. Map 1 uses Gan (wave 6) and Homura (wave 12); M6 adds Arashi and Uzu.
Oni.bosses = {
	gan = { id = "gan", name = "Gan", title = "Gan, the Stone Lord", element = "Earth" },
	homura = { id = "homura", name = "Homura", title = "Homura, the Cinder Lord", element = "Fire" },
	arashi = { id = "arashi", name = "Arashi", title = "Arashi, the Gale Lord", element = "Wind" },
	uzu = { id = "uzu", name = "Uzu", title = "Uzu, the Tide Lord", element = "Water" },
}

-- Old M2 skin colours per type. M3 looks colour oni by element (Looks.OniSkin); kept for reference.
Oni.skin = {
	gaki = Color3.fromRGB(176, 52, 46),
	kakeri = Color3.fromRGB(196, 92, 60),
	dozan = Color3.fromRGB(110, 46, 56),
	boss = Color3.fromRGB(70, 30, 40),
	tobi = Color3.fromRGB(96, 150, 170),
	kanabo = Color3.fromRGB(120, 60, 40),
}

return Oni
