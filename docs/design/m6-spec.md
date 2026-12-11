# Shadow Clan Defense: M6 design spec (content: maps, difficulties, forge, posts)

Written 2026-12-11 by the designer. Model: Fable. Every major choice cites a reference id from section 1.

M6 goal from the plan [R1]: maps 2 and 3, difficulties, forge and equipment, defense-spot levels. Accept line: each map winnable on each difficulty.

Rules this spec keeps:

- Server owns state. Every request is validated. All numbers live in `src/shared/` [R1].
- Map 1 data, M2's wave table and every M2, M4 and M5 check stay as they are [R4, R7, R8].
- Parts only. No catalog ids, no uploads [R2 A4, M3-9].
- Touch first. No new gesture. Every new tappable goes through the kit [R9].
- No random loot, no paid path [R2 A2].

---

## 0. What changes from M5

| Area | M5 | M6 |
|---|---|---|
| Maps | Crow Pine Pass | plus Bamboo Marsh (14 waves) and Ember Pass (15 waves, two lanes) |
| Map data | one `MapData.luau`, one `Waves.luau` | one file per map under `shared/maps/` and `shared/waves/`. The old two files stay as re-exports of map 1 |
| Ground rules | lane, pads, gates, dressing | plus water (map 2) and lava (map 3). Codes `WATER`, `LAVA` |
| Oni | Gaki, Kakeri, Dozan, boss | plus Tobi (leaps gates) and Kanabo (gate breaker) |
| Bosses | Gan, Homura | Arashi with Tailwind, Uzu with Tide Shell. All four meet on Ember Pass |
| Difficulties | first pass x1.6 and x2.4 [R7] | retuned to x1.4 and x1.8, plus shrine HP and fixed omens per map |
| Rewards | by difficulty | by difficulty and by map. Matches also pay forge materials |
| Forge | schema fields only [R7] | 8 materials, 10 gear pieces, craft, temper, equip |
| Power | Level and stars | plus gear: up to +15% damage and +2 range |
| Unit look by Tier | pips | a post under the ninja: ground, cover, tower |
| Belt | NINJAS, RECRUIT | plus FORGE |

---

## 1. References

Web pages were read on 2026-12-11. Several wikis blocked direct reading. Facts taken from search summaries are marked **unverified**. No number in this spec depends on an unverified fact alone.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/06-autonomous-plan.md` | M6 row and accept line. Standing rules. Slices of half a day |
| R2 | `docs/decisions.md` | D2 hotbar deploy, pads for gates only. A2 no paid path. A4 Part pieces. A5 panel words. A8 mechanics specs win on rules. M3-5 dressing blocks. M3-6 60 oni cap. M3-7 part budget. M4-9, M4-13 rewards and difficulties. M5-3 field limits |
| R3 | `docs/02-interview.md` | Forge and equip in the MVP list. 3 maps at launch. Defense spots: level 1 ground, levels 2 to 4 cover, level 5+ tower. Fairness between new and veteran players is open |
| R4 | `docs/design/m2-spec.md` | Map 1 layout, wave rows, gate rules, oni stats, boss names Arashi and Uzu (unused), balance method and Load bands (section 13), Guard and codes, Debug hooks |
| R5 | `docs/design/m3-spec.md` | Map art laid over fixed gameplay data. `MapArtData`, `BLOCKED`. Part plan 1,180 for map 1. Budget 1,800, cap 2,500. Phone budget table. 8 lights |
| R6 | `docs/design/art-direction.md` 2.3 to 2.6 | Construction recipes. Palette, lighting and ideas for "Bamboo Marsh" and "Ember Pass". Density rules. Lava at 3% of the frame at most |
| R7 | `docs/design/m4-spec.md` | `Maps.luau`, `Difficulties.luau`, unlock by the leader's profile, schema v1 (`items.stacks`, `items.gear`, `units.owned[uid].gear`, `progress.maps`), reward formulas, mocks, `DevChecks` commands, party remotes, arrival checks |
| R8 | `docs/design/m5-spec.md` | 16 ninjas, traits, `power` formula, stars, power ladder (10.2), "forge is the koban sink" (10.4), `own`, `dummy`, `unitStats` hooks |
| R9 | `docs/design/ui-system.md` 4.3, 4.5, 4.8, 4.13 | Forge screen (three columns, CRAFT and TEMPER tabs, hammer flashes). Mission screen (map cards, three seals, oni marks). Belt tile 3 FORGE, ember. Manage panel |
| R10 | `src/shared/MapData.luau`, `Waves.luau`, `Oni.luau`, `Config.luau`, `Placement.luau`, `Units.luau` | The real data shapes the builder has today. This spec extends them and renames nothing |
| R11 | `docs/aether/frames/v1b_0634_party_story_goblin.jpg`, `v1b_0637_party_snow_field.jpg` | Three story maps as chapters (Goblin Cave, Snow Field, Atlantis), each with its own preview, wave count and reward tiles. Three difficulty seals: Normal, Hard, Expert. The second map is a full palette swap of the first |
| R12 | `docs/aether/frames/v1a_0359_crafting.jpg` | Crafting: tabs, recipe grid, one ingredient strip with "have / need" per material, coins as the last ingredient, one CRAFT button. A material is named after its map ("Goblin Blood"). No chance shown |
| R13 | `docs/04-aether-teardown.md` sections 3 and 9 | Inventory has a Material tab. Win pays 600 coins and 100 EXP on the first map on Normal |
| R14 | `docs/ideas.md` | Parked ideas this spec adopts: oni that ignore gates, an oni with a gate specialty. Others stay parked |

### Other games

| Id | Game and page | Facts used |
|---|---|---|
| R15 | Kingdom Rush, campaign level design. https://www.gamedeveloper.com/design/kingdom-rush---the-wonderful-campaign-level-design | Each level has one core idea. Level 3 has two paths and a few points that cover both. Level 4 splits the path early and joins it at the end, so funds must be divided. Level 6 adds flyers that soldiers cannot block. Level 7 rewards towers beside 180 degree turns. New enemies arrive one or two per level, in small numbers first. A breather level sits before a hard one |
| R16 | Kingdom Rush guides. https://www.pocketgamer.com/kingdom-rush/basic-strategies (search summary, **unverified**) | Where paths converge is where to build the bottleneck. Flying enemies pass blockers |
| R17 | Kingdom Rush, Game Modes. https://wikily.gg/kingdom-rush/game-modes | Heroic and Iron challenges unlock after the stage is cleared. They change rules (1 life, fewer waves, limited towers), not only enemy health |
| R18 | Bloons TD 6, difficulty. https://www.bloonswiki.com/Difficulty, `/Easy`, `/Medium`, `/Hard` (search summary, **unverified** on lives) | Difficulty turns several small dials at once: prices -15% on Easy and +8% on Hard, speed +10% then +25%, fewer lives (200, 150, 100), more rounds (40, 60, 80). First-win pay rises 75, 125, 200 |
| R19 | Bloons TD 6, map difficulty. https://bloons.fandom.com/wiki/Map_Difficulty and https://www.bloonswiki.com/Map (search summary) | Map tiers come from layout, not from enemy stats: short tracks, more than one lane, things that block towers. Harder tiers pay more (x1.0 to x1.3 XP) |
| R20 | Bloons TD 6, bloon properties. https://www.bloonswiki.com/Regrow_Bloon_(BTD6), `/Fortified_Bloon_(BTD6)` (search summary) | Regrow: an enemy left alone heals. Fortified: extra health on heavy enemies only. Properties are flags added to existing types |
| R21 | Anime Vanguards, modifiers. https://www.droidgamers.com/guides/anime-vanguards-modifiers-guide/ | Eight modifiers: Fast, Regen, Shielded, Strong, Thrice, Champions, Exploding, Revitalize. They belong to the harder mode. The page gives no numbers |
| R22 | Anime Vanguards, game modes. https://bloxodes.com/wiki/anime-vanguards/gamemodes | The hard difficulty unlocks after the normal clear. Harder stage versions add modifiers and drop upgrade materials |
| R23 | Anime Vanguards, crafting (search summary of https://bloxodes.com/wiki/anime-vanguards/crafting-recipes, **unverified**) | Materials from stages are crafted at a lobby desk for a gold fee |
| R24 | Anime Crusaders X, relics. https://bloxodes.com/wiki/anime-crusaders-x/relics | Two gear slots per unit. Bonuses stack. Some gear only fits one unit type. Forged in the lobby from currency plus a stage material. Stats are random rolls with rerolls |
| R25 | Anime Expeditions, equipment. https://beebom.com/anime-expeditions-equipment-guide/ | Gear stat sizes in the genre: +1 to +10% damage, +1 to +10% range. Drops at 5% with a pity of 20. Rerolls for gold |
| R26 | Tower Defense Simulator, modes (search summary of https://www.sportskeeda.com/roblox-news/tower-defense-simulator-molten-rework-guide, **unverified**) | Harder modes are longer and pay more: 30 waves for 400 coins, 35 waves for 750 |

### Gaps

- Kingdom Rush difficulty multipliers were not found. Ours are derived from M2's own balance method [R4].
- Aether's Hard and Expert numbers are unknown [R11].
- No Roblox tower defense with breakable gates was found (same gap as M2 [R4]). Gate rules on the new maps are ours.
- Modifier strengths in Anime Vanguards are not public [R21]. Our omen numbers are estimates and are checked by the acceptance runs.

---

## 2. Names

All names are ours. Japanese words are plain vocabulary.

| Thing | Name | Note |
|---|---|---|
| Map 2 | Bamboo Marsh, id `bamboo_marsh` | name from [R6] |
| Map 3 | Ember Pass, id `ember_pass` | name from [R6] |
| Map 2 gates | Reed Gate, Mist Gate | in path order |
| Map 3 gates | West Gate, East Gate, Last Gate | plain words, so a toast reads at a glance |
| Leaping oni | Tobi ("leap") | new type |
| Gate breaker oni | Kanabo (the oni's iron club) | new type |
| Arashi's power | Tailwind | |
| Uzu's power | Tide Shell | |
| Difficulty rule | omen | "Omen: Swift" |
| Omens | Swift, Siege, Mending, Ironhide | |
| Unit dressing by Tier | post | ground post, cover post, tower post |
| Gear slots | Weapon, Charm | |
| Upgrade a gear piece | temper, shown as +1 to +5 | word from [R9] |
| Materials | Iron Sand, Pine Cord, Marsh Reed, Ember Coal, Stone Horn, Cinder Horn, Gale Horn, Tide Horn | ids `iron`, `cord`, `reed`, `coal`, `horn_earth`, `horn_fire`, `horn_wind`, `horn_water` |

---

## 3. Map data shape

Today `MapData.luau` returns one map with `name`, `lane`, `laneWidth`, `gates`, `gate`, `base` [R10]. M6 keeps every field and adds optional ones.

| Field | Type | Default | Use |
|---|---|---|---|
| `id` | string | | key in `Maps.luau` [R7] |
| `lanes` | `{ { id, points } }` | one lane `main` made from `lane` | Ember Pass has two. Every lane ends at the same last point |
| `gates[i].lane` | lane id or nil | nil means every lane | which oni stop here |
| `spawn` | Vector3 | (0, 0, 0) | player spawn |
| `bounds` | `{ minX, maxX, minZ, maxZ }` | `Config.PLACE.bounds` | placement and cliff ring |
| `ground.allow` | list of shapes | nil means all ground | units may stand only inside one of these. Else `WATER` |
| `ground.deny` | list of `{ shape, code }` | none | units may not stand here. Code `LAVA` |
| `camera` | `{ focus, offset }` | map 1's | evaluation camera [R5] |

A shape is `{ kind = "rect", minX, maxX, minZ, maxZ }` or `{ kind = "disc", x, z, r }`.

Files:

| File | Holds |
|---|---|
| `src/shared/maps/crow_pine_pass.luau`, `bamboo_marsh.luau`, `ember_pass.luau` | one map each |
| `src/shared/MapData.luau` | `return require(script.Parent.maps.crow_pine_pass)`. M2 code and checks keep working [R4] |
| `src/shared/waves/<mapId>.luau` | wave rows. `Waves.luau` re-exports map 1 |
| `src/shared/Maps.luau` [R7] | registry rows (section 6.1) and `Maps.get(id)`, which fills the defaults above |
| `src/shared/MapArtData.luau` [R5] | becomes `shared/mapart/<mapId>.luau` with a re-export, same pattern |

Rule for two lanes: path distance `d` must mean the same thing on every lane after they join. So the branches of a map must have equal length up to the join. Ember Pass branches are both 115 studs. A pure check enforces it (D2 in 13.2).

New wave group fields [R10]: `lane = "west"` (default the first lane). Boss rows may add `aura`, `shield`, `shieldRegenDelay`, `gateHitMult` (section 5.3).

---

## 4. Map 2: Bamboo Marsh

### 4.1 The idea

One core idea per map [R15]: **limited ground**. The lane is a plank walkway over shallow water. Ninjas stand only on banks and isles. The lane folds back on itself twice, so an isle between two legs covers both [R15 level 7]. The two gates sit on the two legs beside the same isle. One strong cluster serves both gates. That is the map's lesson: pick the right ground.

Layout tier by layout, not by stats [R19]. Wave 1 here equals wave 1 on map 1.

### 4.2 Layout

Lane length 284 studs (map 1 is 205 [R4]). A Gaki crosses in 41 s, a Kakeri in 24 s, a Tobi in 32 s, a Dozan in 63 s, a boss in 81 s.

```lua
-- src/shared/maps/bamboo_marsh.luau
local V = Vector3.new
return {
	id = "bamboo_marsh",
	name = "Bamboo Marsh",
	lane = {
		V(-45, 0, -88), -- portal, d 0
		V(-45, 0, -60), -- d 28
		V(25, 0, -60),  -- d 98
		V(25, 0, -32),  -- d 126
		V(-30, 0, -32), -- d 181
		V(-30, 0, 4),   -- d 217
		V(15, 0, 4),    -- d 262
		V(15, 0, 26),   -- Clan Shrine, d 284
	},
	laneWidth = 6,
	spawn = V(-10, 0, 24),
	bounds = { minX = -70, maxX = 55, minZ = -104, maxZ = 46 },
	gates = {
		{ id = "reed", name = "Reed Gate", d = 73, pos = V(0, 0, -60), fortifyPad = V(0, 0, -70), rebuildPad = V(12, 0, -70), startHp = 320, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "mist", name = "Mist Gate", d = 163, pos = V(-12, 0, -32), fortifyPad = V(-12, 0, -22), rebuildPad = V(0, 0, -22), startHp = 420, fortifyAdd = 150, fortifyPrice = 350, rebuildPrice = 450 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(15, 0, 26) },
	ground = {
		allow = {
			{ kind = "rect", minX = -70, maxX = 55, minZ = -104, maxZ = -67 }, -- north bank
			{ kind = "rect", minX = -32, maxX = 14, minZ = -53, maxZ = -39 },  -- Twin Gate Isle
			{ kind = "rect", minX = -22, maxX = 18, minZ = -25, maxZ = -3 },   -- Heron Isle
			{ kind = "rect", minX = -70, maxX = 55, minZ = 11, maxZ = 46 },    -- south bank
			{ kind = "disc", x = 38, z = -46, r = 8 },                         -- east reed bar
			{ kind = "disc", x = -43, z = -14, r = 8 },                        -- west reed bar
		},
	},
	camera = { focus = V(-8, 0, -30), offset = V(0, 44, 52) },
}
```

| Thing | Position (X, Z) | `d` | Note |
|---|---|---|---|
| Portal | (-45, -88) | 0 | on the north bank, faces +Z |
| Reed Gate | (0, -60) | 73 | leg 2, oni walk +X |
| Reed pads | fortify (0, -70), rebuild (12, -70) | | both on the north bank edge |
| Mist Gate | (-12, -32) | 163 | leg 4, oni walk -X |
| Mist pads | fortify (-12, -22), rebuild (0, -22) | | both on Heron Isle's north edge |
| Clan Shrine | (15, 26) | 284 | on the south bank. Yard centre (15, 38) |
| Player spawn | (-10, 24) | | south bank |

Choices:

| Choice | Detail | Why |
|---|---|---|
| Both pads of a gate on the same side | M2 puts them on opposite sides. Here that would put a pad on Twin Gate Isle and its 8 stud keep-out would eat most of the isle | the isle is the map's best ground. The data shape allows any pad position [R10] |
| Gate queues line up | Reed Gate oni queue at x -10 to -2.5 on z -60. Mist Gate oni queue at x -9.5 to -2 on z -32. A ninja at (-6, -46) is 14 studs from both | one isle, two gates. Range 16 reaches both [R15] |
| Twin Gate Isle is small | 46 x 14 studs. About 80 legal spots on a 3 stud grid, but only 4 reach both queues at range 16 and 12 at range 18 | the best ground is scarce. Range upgrades and charms open more of it. A team of 4 must share it or split by gate |
| Long back stretch | 121 studs from the Mist Gate to the shrine | Tobi leap gates (5.1). The back stretch is where they are caught. Heron Isle and the west reed bar cover it |
| Reed bars | two small discs beside the outside of the 180 degree turns | a spot beside a turn sees oni twice [R15 level 7] |
| Players wade | water is 1.5 studs deep over a flat floor. The hero walks through it at full speed. Only ninjas are limited | no pathing problems for pads. No swimming state |

Placement on this map: a spot must be inside one `ground.allow` shape. If not: code `WATER`, text "Ninjas can't stand in water". Then the M2 and M3 checks run as before [R4, R5]. Check D3 counts legal spots on a 3 stud grid. A count from the data above gives 34 within 16 studs of the Reed Gate queue, 20 for the Mist Gate queue, and 196 within 16 studs of the back stretch.

### 4.3 Scenery recipe

From `art-direction.md` 2.4 and 2.5 [R6], laid over the data above the way M3 did for map 1 [R5]. Colours are RGB.

| Piece | Recipe |
|---|---|
| Banks and isles | Parts, top at Y 0, Material Grass, moss 86, 150, 78. 6 to 8 pale reed patches (flat Cylinders, 110, 168, 96). Edges get a 1.5 wide Mud rim, 96, 110, 84 |
| Water | one Part 140 x 0.4 x 160, top at Y -0.4, Material Glass, colour 70, 170, 190, transparency 0.5, `CanCollide` off. Floor Part at Y -1.9, Material Mud, 60, 96, 96. Parts, not Terrain: an agent can place and screenshot them exactly [R6 2.3] |
| Walkway | each leg is one Part, 7 wide, 0.4 thick, top at Y 0.12, Material WoodPlanks, 170, 128, 86. Plank seams: dark strips 0.1 x 7 every 4 studs on the first and last 12 studs of each leg only. Posts 0.6 x 2.4 every 8 studs on both sides, with one rope rail (Part 0.2 thick, 38, 34, 30). Corner decks 8 x 8. Over land the walkway sits on the grass with an edge band |
| Bamboo groves | 12 groves outside the placement shapes and on bank corners. 8 stalks each: Cylinder 0.5 wide, 22 to 30 tall, 148, 190, 84, tilted 2 to 5 degrees, with one flat leaf Wedge cluster on top, 120, 176, 72 [R6 palette] |
| Bamboo fence | the 2.4 recipe along the outside of the two turns, 6 runs |
| Rocks | boulder and pebble recipes in teal-grey 104, 140, 150. 10 boulders, 20 pebbles. 4 stand in the water as stepping stones (dressing only) |
| Reeds | tuft recipe at 2x height, 30 tufts along water edges. Colour 140, 180, 90 |
| Lily pads | 20 flat Cylinders 1.5 to 3 wide on the water, 70, 150, 80. 4 carry a Ball flower, 240, 200, 210 |
| Cliff ring | the 2.4 cliff wall in teal-grey, 6 to 10 studs outside the bounds |
| Gates | M3's gate recipe [R5 4.3]. Reed Gate: plaster towers 4 tall, bamboo fence wings 4 studs each side into the water. Mist Gate: towers 5.5 tall, wider roof |
| Pad docks | each pad sits on a 10 x 10 plank deck, 0.3 thick, where it meets water |
| Shrine, torii, portal | map 1 recipes. The portal's scorched ring becomes a ring of dead reeds, 96, 86, 70 |
| Lighting | `LightingData` row `bamboo_marsh` from [R6 2.5]: ClockTime 10.5, OutdoorAmbient 132, 160, 168, Atmosphere colour 196, 226, 224 and density 0.32, tint 244, 255, 250 |
| Dressing that blocks | boulders on land, grove edges, fence posts, as in M3 [R5 4.2]. `shared/mapart/bamboo_marsh.luau`, seeded with `Random.new(6)`, stored as literals |

Part plan:

| Group | Parts |
|---|---|
| Banks, isles, rims, patches | 40 |
| Water and floor | 2 |
| Walkway, seams, posts, rails, corner decks | 170 |
| Bamboo groves 12 | 192 |
| Fences 6 runs | 80 |
| Rocks | 60 |
| Reeds and lily pads | 144 |
| Cliff ring | 150 |
| Two gates with fortify pieces and rubble | 200 |
| Shrine yard, hut, lanterns, torii | 150 |
| Portal, pads, docks | 70 |
| **Total** | **about 1,260** |

Under the 1,800 budget [R2 M3-7]. Lights: 8 at most, as map 1 [R5].

### 4.4 Wave table (solo counts)

14 waves. Mid boss on 7, final boss on 14. Oni here are mostly Wind and Water, so the Mission card shows those two marks [R9]. Groups read: count, type, element (gap in seconds, start delay in seconds).

| Wave | HP scale | Timer | Bonus | Groups |
|---|---|---|---|---|
| 1 | x1.00 | 50 | 60 | 10 Gaki Water (1.5, 0) |
| 2 | x1.05 | 50 | 70 | 8 Gaki Wind (1.4, 0). 6 Kakeri Wind (1.0, 8) |
| 3 | x1.15 | 50 | 80 | 12 Gaki Water (1.3, 0). 4 Tobi Wind (2.0, 8) |
| 4 | x1.25 | 50 | 90 | 12 Kakeri Water (0.8, 0). 10 Gaki Earth (1.2, 5). 1 Dozan Water (0, 10) |
| 5 | x1.35 | 55 | 100 | 14 Gaki Wind (1.1, 0). 8 Tobi Wind (1.5, 6). 2 Dozan Wind (6, 10) |
| 6 | x1.50 | 55 | 110 | 16 Kakeri Water (0.7, 0). 12 Gaki Fire (1.1, 6). 3 Dozan Water (5, 10) |
| 7 | x1.60 | 80 | 160 | 12 Gaki Wind (1.1, 0). **Arashi** at 12 s. 14 Kakeri Wind (0.8, 16). 6 Tobi Wind (1.5, 22) |
| 8 | x1.80 | 55 | 120 | 18 Gaki Water (1.0, 0). 10 Tobi Water (1.2, 6). 3 Dozan Earth (5, 10) |
| 9 | x2.00 | 55 | 130 | 22 Kakeri Wind (0.6, 0). 4 Dozan Water (4, 8). 8 Gaki Water (1.0, 12) |
| 10 | x2.20 | 55 | 140 | 18 Gaki Earth (0.9, 0). 12 Tobi Wind (1.0, 6). 4 Dozan Wind (4, 10) |
| 11 | x2.45 | 60 | 150 | 4 Dozan Water (4, 0). 18 Gaki Water (0.9, 4). 14 Kakeri Fire (0.6, 10). 2 Dozan Wind (5, 14) |
| 12 | x2.70 | 60 | 160 | 14 Gaki Wind (0.9, 0). 14 Tobi Wind (0.9, 4). 16 Kakeri Water (0.6, 10). 5 Dozan Water (3.5, 14) |
| 13 | x3.00 | 60 | 170 | 16 Gaki Water (0.8, 0). 4 Dozan Earth (4, 4). 12 Tobi Water (1.0, 10). 16 Kakeri Wind (0.6, 14). 3 Dozan Water (4, 18) |
| 14 | x3.40 | none | 0 | 18 Gaki Water (0.9, 0). 4 Dozan Water (4, 6). **Uzu** at 14 s. 10 Tobi Water (1.0, 18). 14 Kakeri Water (0.7, 22) |

| Boss row | HP (solo) | Reward | Leak | Extra fields |
|---|---|---|---|---|
| Arashi, wave 7 | 2,000 | 250 | half | `aura = { kind = "haste", radius = 14, factor = 1.3 }` |
| Uzu, wave 14 | 4,200 | 0 | all | `shield = 600, shieldRegenDelay = 4.0` |

Tobi arrive as 4 on wave 3, then 8, then in every other wave. A new enemy comes in small numbers first [R15]. Wave 8 is the breather after the boss [R15].

Solo income for a full match: 500 start + 7,184 kills + 250 boss + 1,540 bonuses = **9,474 coins**. Expected length 10 to 11.5 minutes (timers sum to 795 s against map 1's 640 s).

---

## 5. Map 3: Ember Pass

### 5.1 The idea

One core idea: **two fronts**. Two portals feed two branches that join at a fork, then one lane runs to the shrine. Each branch has its own gate. Coins and ninjas must be divided, or pooled where one spot sees both branches [R15 levels 3 and 4, R16]. Two short lanes is a known hard-map shape [R19].

### 5.2 Layout

Each lane is 200 studs: a 115 stud branch plus the shared 85 stud tail. A Gaki crosses in 29 s, a Kakeri in 17 s, a Kanabo in 36 s, a Dozan in 44 s, a boss in 57 s.

```lua
-- src/shared/maps/ember_pass.luau
local V = Vector3.new
local tail = { V(-5, 0, -20), V(-5, 0, 10), V(25, 0, 10), V(25, 0, 35) } -- fork d 115, 145, 175, shrine 200
return {
	id = "ember_pass",
	name = "Ember Pass",
	lanes = {
		{ id = "west", points = { V(-50, 0, -90), V(-50, 0, -50), V(-20, 0, -50), V(-20, 0, -20), tail[1], tail[2], tail[3], tail[4] } }, -- d 0, 40, 70, 100
		{ id = "east", points = { V(40, 0, -90), V(40, 0, -55), V(10, 0, -55), V(10, 0, -20), tail[1], tail[2], tail[3], tail[4] } },   -- d 0, 35, 65, 100
	},
	laneWidth = 6,
	spawn = V(0, 0, 26),
	bounds = { minX = -70, maxX = 60, minZ = -100, maxZ = 55 },
	gates = {
		{ id = "west", name = "West Gate", lane = "west", d = 55, pos = V(-35, 0, -50), fortifyPad = V(-35, 0, -40), rebuildPad = V(-35, 0, -60), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "east", name = "East Gate", lane = "east", d = 55, pos = V(20, 0, -55), fortifyPad = V(20, 0, -45), rebuildPad = V(20, 0, -65), startHp = 300, fortifyAdd = 100, fortifyPrice = 250, rebuildPrice = 300 },
		{ id = "last", name = "Last Gate", d = 130, pos = V(-5, 0, -5), fortifyPad = V(5, 0, -5), rebuildPad = V(-15, 0, -5), startHp = 450, fortifyAdd = 150, fortifyPrice = 400, rebuildPrice = 500 },
	},
	gate = { levels = 5, fortifyGrowth = 1.4, rebuildGrowth = 1.25 },
	base = { name = "Clan Shrine", pos = V(25, 0, 35) },
	ground = {
		deny = {
			{ shape = { kind = "rect", minX = -9, maxX = -1, minZ = -100, maxZ = -52 }, code = "LAVA" }, -- lava run
			{ shape = { kind = "disc", x = -5, z = -55, r = 6 }, code = "LAVA" },                        -- its pool
			{ shape = { kind = "disc", x = -42, z = -22, r = 7 }, code = "LAVA" },
			{ shape = { kind = "disc", x = 34, z = -28, r = 7 }, code = "LAVA" },
		},
	},
	camera = { focus = V(-2, 0, -30), offset = V(0, 44, 52) },
}
```

| Thing | Position (X, Z) | `d` | Note |
|---|---|---|---|
| West Rift, East Rift | (-50, -90), (40, -90) | 0 | two portals, both face +Z |
| West Gate | (-35, -50) | 55 | west lane only. Lane runs along X |
| East Gate | (20, -55) | 55 | east lane only. Lane runs along X |
| Fork | (-5, -20) | 115 | branches join |
| Last Gate | (-5, -5) | 130 | both lanes. Lane runs along Z, so the gate model is turned 90 degrees and its pads are east and west |
| Clan Shrine | (25, 35) | 200 | yard centre (25, 47) |
| Player spawn | (0, 26) | | |
| The Anvil | rect x -13 to 3, z -48 to -27 | | not a data field. It is the free ground between the branches. A ninja at (-5, -38) is 15 studs from both branches |

Choices:

| Choice | Detail | Why |
|---|---|---|
| Three gates | one per branch at d 55, one shared at d 130 | each front needs its own wall. The shared gate is the bottleneck where the paths join [R16] |
| Branch gates are weaker | 300 HP each against 450 | two cheap walls and one strong one. The team chooses where coins go |
| The Anvil | 16 x 21 studs. About 42 legal spots on a 3 stud grid. 9 of them reach both branches at range 16, 18 at range 18 | the map's best ground covers both branches from d 70 to 115. It is contested in a team of 4 |
| Short window | the Last Gate is at d 130, against 150 on map 1 | less time under fire. This is the hard map [R19] |
| Lava is small | one run 8 wide, three pools. About 3% of the camera frame [R6] | lava is the accent, not the floor. It removes the strip north of the Anvil and two side spots |
| Equal branches | 115 and 115 | section 3's rule. Oni that spawn at the same moment reach the fork together |

Placement: a spot inside any `ground.deny` shape is refused with code `LAVA`, text "Too hot to stand on". The lane check runs over every lane.

Gate rule for lanes: an oni stops at a gate only if `gate.lane` is nil or equals the oni's lane. Queues at the Last Gate hold oni from both lanes in the same rows [R4 6.2].

### 5.3 Scenery recipe

| Piece | Recipe |
|---|---|
| Ground | plateau Part, Material Sand, ash 196, 176, 150. 8 darker scorch patches (flat Cylinders, 150, 132, 118) |
| Path | the 2.4 path recipe in dark flagstone 92, 86, 96 (Material Slate) with a pale edge band 170, 160, 150. Each branch gets its own chevrons. The fork is a 10 x 10 flagstone square |
| Lava | run and pools: Part or Cylinder, top at Y -0.2, Material CrackedLava, 255, 130, 40. A basalt lip 1 stud wide and 0.4 tall around each. One PointLight per pool, range 12, brightness 0.8, colour 255, 150, 70, `Shadows` off |
| Rocks | boulder recipe in basalt 72, 68, 84, Material Basalt. 18 boulders, 30 pebbles. 5 basalt columns (3 stacked hex-like Cylinders, 2.4 wide, 5 to 9 tall) near the rifts |
| Trees | 10 maples: the 2.4 tree with leaf clumps in red 214, 84, 48 and gold 232, 170, 60 [R6]. None within 6 studs of a lane |
| Fences | spike barricade recipe, 8 runs, along the outside of bends |
| Cliff ring | cliff wall recipe in basalt, lit warm by the lighting row |
| Gates | M3's gate recipe. West and East: towers 4 tall, charcoal roof, vermilion banners. Last Gate: towers 5.5 tall, wider roof, two braziers (Part bowl with a Neon insert 255, 170, 80, no light) |
| Rifts | two oni portals from the 2.4 recipe. The east one is mirrored. Shards in both |
| Shrine, torii | map 1 recipes. The torii stands across the tail at (25, 24) |
| Lighting | row `ember_pass` from [R6 2.5]: ClockTime 16.8, OutdoorAmbient 172, 148, 140, Atmosphere colour 244, 214, 190 and density 0.25, tint 255, 240, 226. Still day, not dusk |
| Dressing that blocks | as M3. `shared/mapart/ember_pass.luau`, seeded with `Random.new(9)`. Nothing on the Anvil except 2 pebbles |

Part plan:

| Group | Parts |
|---|---|
| Ground, patches | 24 |
| Path: two branches and tail, bands, fillets, chevrons | 170 |
| Lava, lips | 30 |
| Rocks, columns | 150 |
| Maples 10 | 120 |
| Barricades 8 runs | 110 |
| Cliff ring | 160 |
| Three gates with fortify pieces and rubble | 290 |
| Shrine yard, hut, lanterns, torii | 150 |
| Two rifts | 80 |
| Pads 6 | 24 |
| **Total** | **about 1,310** |

Lights: 10, the M3 hard cap [R5]. 2 Last Gate lanterns, 3 lava pools, the hut, 2 rifts, 2 stone lanterns. The lava run has no light. The branch gates' fortify level 4 lanterns are Neon inserts with no PointLight. If a phone test fails, drop the pool lights first.

### 5.4 Wave table (solo counts)

15 waves. Bosses on 5, 10 and 15. W and E name the lane.

| Wave | HP scale | Timer | Bonus | Groups |
|---|---|---|---|---|
| 1 | x1.00 | 45 | 60 | 6 Gaki Fire W (1.6, 0). 5 Gaki Earth E (1.6, 4) |
| 2 | x1.00 | 45 | 70 | 7 Gaki Earth E (1.4, 0). 6 Kakeri Fire W (1.0, 6) |
| 3 | x1.05 | 50 | 80 | 8 Gaki Fire W (1.3, 0). 6 Gaki Wind E (1.3, 2). 1 Kanabo Earth W (0, 10) |
| 4 | x1.10 | 50 | 90 | 8 Kakeri Wind E (0.9, 0). 9 Gaki Fire W (1.2, 4). 2 Kanabo Fire E (6, 8) |
| 5 | x1.20 | 80 | 150 | 9 Gaki Earth E (1.2, 0). **Gan** W at 12 s. 2 Kanabo Earth W (5, 14). 8 Kakeri Earth E (0.9, 18) |
| 6 | x1.30 | 50 | 100 | 11 Gaki Fire W (1.1, 0). 10 Gaki Water E (1.1, 0). 2 Dozan Fire W (6, 8). 5 Tobi Wind E (1.5, 10) |
| 7 | x1.45 | 50 | 110 | 12 Gaki Fire W (1.0, 0). 12 Kakeri Wind E (0.7, 4). 2 Dozan Water E (5, 8). 2 Kanabo Fire W (5, 10) |
| 8 | x1.60 | 55 | 120 | 14 Kakeri Fire W (0.6, 0). 12 Gaki Water E (1.0, 2). 8 Tobi Wind W (1.2, 8). 3 Dozan Earth E (4, 10) |
| 9 | x1.75 | 55 | 130 | 14 Gaki Earth W (0.9, 0). 12 Gaki Fire E (0.9, 0). 3 Kanabo Earth E (4, 8). 2 Dozan Fire W (4, 10) |
| 10 | x1.95 | 85 | 180 | 14 Gaki Water W (0.9, 0). **Uzu** E at 12 s. 8 Tobi Water W (1.0, 14). 12 Kakeri Water E (0.7, 18). 2 Dozan Water W (4, 22) |
| 11 | x2.15 | 55 | 140 | 16 Gaki Fire W (0.8, 0). 14 Gaki Wind E (0.8, 2). 3 Dozan Earth W (4, 8). 3 Kanabo Wind E (3.5, 10) |
| 12 | x2.40 | 60 | 150 | 18 Kakeri Fire E (0.5, 0). 4 Dozan Fire W (3.5, 4). 14 Gaki Earth W (0.8, 8). 10 Tobi Wind E (0.9, 10) |
| 13 | x2.65 | 60 | 160 | 16 Gaki Water E (0.8, 0). 4 Kanabo Earth W (3, 4). 16 Kakeri Wind W (0.5, 8). 4 Dozan Water E (3.5, 10) |
| 14 | x2.85 | 60 | 170 | 3 Dozan Fire W (3.5, 0). 2 Dozan Wind E (3.5, 2). 14 Gaki Fire W (0.8, 6). 14 Gaki Wind E (0.8, 6). 3 Kanabo Fire W (3, 14). 8 Tobi Wind E (0.9, 14) |
| 15 | x3.30 | none | 0 | 14 Gaki Fire W (0.9, 0). 14 Gaki Wind E (0.9, 0). 3 Dozan Fire W (4, 6). **Homura** W at 12 s. 3 Kanabo Fire W (4, 16). **Arashi** E at 24 s. 14 Kakeri Wind E (0.6, 28) |

| Boss row | HP (solo) | Reward | Leak | Extra fields |
|---|---|---|---|---|
| Gan, wave 5, west | 1,400 | 250 | half | `gateHitMult = 2` |
| Uzu, wave 10, east | 2,400 | 300 | half | `shield = 400, shieldRegenDelay = 4.0` |
| Homura, wave 15, west | 3,600 | 0 | all | none |
| Arashi, wave 15, east | 2,600 | 0 | all | Tailwind as on map 2 |

All four lords appear on the last map. The final wave sends two bosses with opposite answers: Homura is weak to Water, Arashi is weak to Fire. One `BossWarn` fires per boss, 10 s before each [R4]. The boss bar shows the boss that is furthest along. Skip stays off while any boss lives [R4]. The match is won when wave 15 has spawned and no oni is alive.

Solo income: 500 + 7,782 kills + 550 bosses + 1,710 bonuses = **10,542 coins**. Expected length 11 to 12.5 minutes.

---

## 6. New oni and boss rules

### 6.1 Types

Added to `Oni.types` [R10]. Same columns as M2 [R4 6.1].

| Type | Name | HP | Speed | Reward | Gate hit | Every | Shrine damage | Flag |
|---|---|---|---|---|---|---|---|---|
| Leaper | Tobi | 40 | 9.0 | 12 | none | | 1 | `leapsGates = true` |
| Gate breaker | Kanabo | 220 | 5.5 | 40 | 30 | 1.5 s | 2 | `brute = true` |

| Type | Rule | Why |
|---|---|---|
| Tobi | Never stops at a gate. Between `gate.d - 2.5` and `gate.d + 4` it plays a leap arc (client only, from an attribute `Leaping`). It can be hit the whole time. Slow, stun, burn and soak work as normal | flyers that pass blockers are the classic answer to "stack everything at the wall" [R15 level 6, R14]. Low HP keeps them fair |
| Kanabo | Deals 20 gate damage per second, twice a Dozan and five times a Gaki. Three of them break a 300 HP gate in 5 s | gives Strongest targeting, Tsubute and Oroshi a clear job [R14, R8] |

Looks: Tobi is the Kakeri rig at 0.9 scale with two cloth streamers (2 Parts) on the back, skin 96, 150, 170. Kanabo is the brute rig at 1.45 scale with one club (3 Parts: handle, head, studs strip), skin 120, 60, 40. Both inside the 14 piece budget [R5].

`Maps.luau` lists which types a map uses so the client preloads only those looks.

### 6.2 Arashi: Tailwind

| Item | Value |
|---|---|
| Field | `aura = { kind = "haste", radius = 14, factor = 1.3 }` on the boss row |
| Rule | every other oni on the same lane with `abs(d - boss.d) <= 14` moves at x1.3. Checked on the movement tick. Path distance only, no spatial query |
| Stacking | multiplies with slows and with the Swift omen. Total haste is capped at x1.5 (`Config.HASTE_CAP`) |
| Ends | when Arashi dies or leaks |
| Client | oni attribute `Hasted`. A streak mark over hasted oni. Arashi gets wind streak particles from the M3 pool [R5] |
| Counter | kill Arashi first (Strongest), or slow the pack. Banner line: "Oni near him run faster. Weak to Fire" |

### 6.3 Uzu: Tide Shell

| Item | Value |
|---|---|
| Fields | `shield`, `shieldRegenDelay` on the boss row |
| Rule | damage goes to the shell first. Overflow passes to HP. The wheel, soak, power and burn all apply to shell damage |
| Regrow | if Uzu takes no damage for `shieldRegenDelay` seconds, the shell returns to full at once. A burn tick is damage, so a burning Uzu does not regrow [R8 burn] |
| Co-op | shell scales by the boss factor, like HP [R4] |
| Client | attributes `Shield`, `ShieldMax`. A thin cyan bar above the boss bar. A ring pulse on regrow |
| Counter | no gaps in cover. Burn. Banner line: "His shell returns if you stop hitting. Weak to Earth" |

A shield that must be broken first and a heal for enemies left alone are both known modifiers [R20, R21]. Ours is on one boss, with a clear rule.

### 6.4 Gan on Ember Pass

`gateHitMult = 2`. His gate hit is 80 every 1.5 s. Data only. The banner adds "Breaks gates fast".

### 6.5 Scaling

Counts, boss HP, shares, caps, gate and shrine HP scale exactly as M2 section 9 [R4]. The 60 oni cap holds [R2 M3-6]. Largest solo wave is 51 oni. With two lanes the spawner picks the next due spawn across both lanes when it has been waiting.

---

## 7. Maps, unlocks, difficulties

### 7.1 `Maps.luau`

| Id | Order | Waves | Marks on the card | Unlock | Reward factor `m` | Hard omen | Nightfall omens |
|---|---|---|---|---|---|---|---|
| `crow_pine_pass` | 1 | 12 | Earth, Fire | open | 1.00 | Swift | Swift, Siege |
| `bamboo_marsh` | 2 | 14 | Wind, Water | win Crow Pine Pass on Normal | 1.15 | Mending | Mending, Swift |
| `ember_pass` | 3 | 15 | all four | win Bamboo Marsh on Normal | 1.30 | Siege | Siege, Ironhide |

- Unlocks are derived from `progress.maps[mapId][difficultyId].wins >= 1` [R7 rule 7]. Nothing new is saved.
- The leader's profile decides, as in M4 [R7]. A leader can bring friends.
- A locked map shows its card with the Lock mark and the rule text [R9 4.13]. Only built maps are listed [R7].
- Harder maps pay more [R19, R26]. Aether's later chapters also show bigger reward tiles [R11].

### 7.2 `Difficulties.luau` (replaces M4's first pass)

| Id | Name | Oni HP (bosses and shells too) | Oni speed | Shrine HP (solo) | Omens | Reward factor `f` | Horns per boss | Unlock (per map) |
|---|---|---|---|---|---|---|---|---|
| `normal` | Normal | x1.0 | x1.0 | 20 | 0 | 1.0 | 1 | open |
| `hard` | Hard | x1.4 | x1.0 | 15 | 1 | 1.5 | 2 | win Normal on this map |
| `nightfall` | Nightfall | x1.8 | x1.1 | 10 | 2 | 2.25 | 3 | win Hard on this map |

What does not change with difficulty: counts, timers, income, prices, gate HP, co-op factors, the wave table.

Why this shape: the reference games turn several small dials, not one big one. Bloons changes speed, lives and prices together [R18]. Kingdom Rush's challenge modes change rules [R17]. Anime Vanguards adds modifiers on its hard mode [R21, R22]. M4's x1.6 and x2.4 were HP only and asked for a Level 25 squad on Hard [R7, R8 10.2]. Section 11 shows the new numbers fit squads a player really has.

Nightfall does not change the lighting. The art direction says every map is bright day [R6]. Nightfall shows as the crimson seal, the omen seals and red oni eyes (a Neon eye Part recolour). Open question 4.

### 7.3 Omens

`src/shared/Omens.luau`. An omen is a fixed rule per map and difficulty, shown before departure. No omen is random and none is picked by the player. That keeps tests stable and the Mission screen honest [R17].

| Id | Name | Rule | Est. factor |
|---|---|---|---|
| `swift` | Swift | Gaki, Kakeri and Tobi move x1.15 | x1.08 |
| `siege` | Siege | every gate hit deals x1.5 | x1.08 |
| `mending` | Mending | an oni that took no damage for 3.0 s heals 2% of max HP per second. Bosses 0.5%. Shells are not healed by this | x1.08 |
| `ironhide` | Ironhide | Dozan, Kanabo and bosses spawn with a shell of 20% of their max HP. It does not regrow. Uzu keeps his own shell and gains nothing | x1.08 |

Fast, regenerating and shielded enemies are the common modifier set [R20, R21]. Siege is ours, because gates are ours. Each omen fits its map: Mending punishes the cover gaps that water creates. Siege joins the Kanabo. The factor column is a design estimate for section 11. The acceptance runs are the real check.

Shown: two round seals under the difficulty seals on the Mission screen, each with its name and one line. In the match, the same seals sit beside the wave counter, 28 du, with a tooltip on tap.

### 7.4 Rewards

M4's formulas [R7 7.1] with two changes: `wavesCleared` runs to the map's wave count, and everything is multiplied by the map factor `m`.

| Reward | Formula |
|---|---|
| Koban | `round((10 x wavesCleared + 480 if won) x f x m x (1 + friendBonus))` |
| Clan XP | `round((5 x wavesCleared + 40 if won) x f x m)` |
| Unit XP, per eligible unit | `round((10 x wavesCleared + 60 if won) x f x m)` |
| First clear | `round(300 x f x m)` koban, once per map and difficulty |

| Full win | Koban | Clan XP | Unit XP | First clear |
|---|---|---|---|---|
| Crow Pine Pass: Normal, Hard, Nightfall | 600, 900, 1,350 | 100, 150, 225 | 180, 270, 405 | 300, 450, 675 |
| Bamboo Marsh | 713, 1,070, 1,604 | 127, 190, 285 | 230, 345, 518 | 345, 518, 776 |
| Ember Pass | 819, 1,229, 1,843 | 150, 224, 336 | 273, 410, 614 | 390, 585, 878 |

Map 1 rows are M4's own values, unchanged [R2 M4-9].

Materials are in 9.2.

---

## 8. Defense-spot levels become posts

The interview's rule: a spot starts as ground, gains cover at levels 2 to 4, and becomes a tower at 5+ [R3]. Then the owner replaced spots with hotbar units and kept pads for gates only [R2 D2]. Units now have Tiers 1 to 4 [R4, R7].

**Decision: keep the read, drop the mechanic.** Each placed ninja gets a post that grows with its Tier. It is visual only.

| Tier | Post | Build | Parts |
|---|---|---|---|
| 1 | Ground | a round woven mat: flat Cylinder 3.2 wide, 0.1 thick | 1 |
| 2 | Cover | the mat plus a mantlet on the facing side: 3 uprights 0.7 x 2.4 x 0.3 in a shallow arc | 4 |
| 3 | Cover, braced | the mantlet on a stone footing 3 x 0.5 x 0.8, with 2 leaning side stakes | 7 |
| 4 | Tower | a watch platform 2.8 x 2.8 with the deck at Y +3. 4 legs, 2 cross braces, a low rail on 3 sides, a small banner in the element colour. The ninja stands on the deck | 12 |

| Rule | Detail |
|---|---|
| No stat effect | range, damage and placement rules do not read the post. Range already grows with Tier [R4], so the platform explains the longer reach |
| Server | XZ only, as today. The Tier 4 model is raised 3 studs. The range ring stays on the ground |
| Footprint | every post fits inside the 3 stud unit spacing [R10]. No new placement rule |
| Theme | materials by map. Crow Pine Pass: pine wood 112, 74, 50 and Slate. Bamboo Marsh: bamboo 148, 168, 78 with dark ties. Ember Pass: basalt 72, 68, 84 and charred wood 60, 44, 36 |
| Change | on upgrade the new pieces scale from 0.6 to 1 in 0.25 s with the existing upgrade effect [R5]. Reduced motion: fade. On sell the post goes with the unit |
| Tap | the unit's tap target covers the post |
| Low detail | Tier 4 uses 6 parts (deck, 4 legs, banner). Tiers 2 and 3 use 2 |
| Budget | 28 units x 12 = 336 parts at most. New budget row "posts 340". `CastShadow` on for the Tier 4 deck only |
| Data | `src/shared/Posts.luau`: pieces per Tier as data, like `UnitLooks` [R8] |

Why not a mechanic:

| Option | Why not |
|---|---|
| Cover that protects ninjas | ninjas never die and nothing attacks them [R3]. Cover would protect nothing |
| Tower that adds range or damage | Tier already does that. A second system on the same axis doubles the tuning and the UI rows |
| Spots with a head count | removed by D2. Field limits per ninja do that job [R8] |

Upgrade visuals that show what the coins bought are a genre norm, and the art direction asks the same of gates [R6 2.4]. This keeps the owner's "ground, cover, tower" picture on screen without bringing spots back. Open question 1.

---

## 9. Forge

### 9.1 Shape

| Choice | Detail | Why |
|---|---|---|
| Materials come from matches, fixed amounts | no chance, no crates | Aether's crafting shows counts, not odds [R12]. Others use 2 to 5% drops with pity [R25]. Fixed amounts need no odds screen, no pity code, and tests are exact [R2 A2] |
| Two slots per ninja | Weapon (damage) and Charm (range) | two slots is a known small shape [R24]. Fewer slots means less inventory work on a phone, M5's own rule [R8] |
| Plain gear fits anyone. Element gear fits that element only | 2 plain and 8 element pieces | type-locked gear is a genre norm [R24]. It also ties gear to our wheel |
| Fixed stats | no rolls, no rerolls | rerolls are a second gacha [R24, R25]. One piece has one answer |
| Temper never fails | +1 to +5 | the Forge screen's "now > next" row is a promise [R9] |
| Gear is an instance | `items.gear[gearUid]`, schema v1 [R7] | a piece moves between ninjas |
| No salvage, no selling | cap 40 pieces | 16 ninjas x 2 slots is 32. Nothing to clear out. No third tab [R9] |
| Equip in the lobby only | never in a match or while departing | same rule as the squad [R8 M5-13] |

### 9.2 Materials

| Id | Name | Comes from |
|---|---|---|
| `iron` | Iron Sand | every map |
| `cord` | Pine Cord | Crow Pine Pass |
| `reed` | Marsh Reed | Bamboo Marsh |
| `coal` | Ember Coal | Ember Pass |
| `horn_earth`, `horn_fire`, `horn_wind`, `horn_water` | Stone, Cinder, Gale, Tide Horn | a boss of that element dying. Gan, Homura, Arashi, Uzu |

A material named after its map teaches where to farm it [R12].

Drops for one match. Server values only, granted in the same step as M4's reward grant with the same `matchId` guard [R7 7.5].

| Material | Formula | Crow Pine Pass win: N, H, NF | Bamboo Marsh win | Ember Pass win |
|---|---|---|---|---|
| Iron Sand | `round((2 x wavesCleared + 6 if won) x f x m)` | 30, 45, 68 | 39, 59, 88 | 47, 70, 105 |
| Map material | `round((0.5 x wavesCleared + 2 if won) x f)` | 8, 12, 18 | 9, 14, 20 | 10, 14, 21 |
| Horn | `hornsPerBoss` for each boss killed this match | 1+1, 2+2, 3+3 | 1+1, 2+2, 3+3 | 4, 8, 12 (one element each x4) |

- A loss pays iron and the map material for waves cleared, and horns for bosses already killed.
- Nothing if `wavesCleared` is 0.
- A stack caps at 9,999. Past the cap nothing is added and nothing is lost elsewhere.
- `MatchResult` gains `mats = { [id] = n }`. The results screen shows them as small tiles under Spoils, counting up with the kit's Reward kind [R7 10].

### 9.3 Gear

`src/shared/Gear.luau`. Damage is added to `power`. Range is added to the Tier's range.

| Id | Name | Slot | Fits | At +0 | Per temper | At +5 |
|---|---|---|---|---|---|---|
| `iron_kunai` | Iron Kunai | Weapon | any | +3% damage | +1% | +8% |
| `cinder_blade` | Cinder Blade | Weapon | Fire | +5% | +2% | +15% |
| `storm_kunai` | Storm Kunai | Weapon | Wind | +5% | +2% | +15% |
| `stone_wraps` | Stone Wraps | Weapon | Earth | +5% | +2% | +15% |
| `tide_needle` | Tide Needle | Weapon | Water | +5% | +2% | +15% |
| `paper_charm` | Paper Charm | Charm | any | +0.5 range | +0.1 | +1.0 |
| `ember_charm` | Ember Charm | Charm | Fire | +1.0 | +0.2 | +2.0 |
| `gale_charm` | Gale Charm | Charm | Wind | +1.0 | +0.2 | +2.0 |
| `root_charm` | Root Charm | Charm | Earth | +1.0 | +0.2 | +2.0 |
| `tide_charm` | Tide Charm | Charm | Water | +1.0 | +0.2 | +2.0 |

Three of these names are the ones in the Forge mock [R9].

```
power = 1 + 0.02 x (Level - 1) + 0.04 x stars + weaponDamage      (M5's formula plus one term [R8])
range = tierRange + charmRange
```

Limits inside the balance:

| Limit | Value | Why |
|---|---|---|
| Most damage from gear | +15% | the genre gives +1 to +10% per piece and stacks pieces [R25]. One piece at +15% sits just under Level (+48%) and stars (+20%) [R8] |
| Most range from gear | +2.0 studs | Kaen Tier 4 goes 22 to 24. Oroshi Tier 4 goes 32 to 34. M5's dial for Oroshi's reach still applies [R8 10.4] |
| What gear never touches | cooldown, splash, traits, prices, field limits | cooldown would speed up stun and slow uptime [R8]. Prices would move M2's economy [R4] |
| Max power | 1 + 0.48 + 0.20 + 0.15 = x1.83 | was x1.68 [R8] |

Looks: a worn Weapon recolours the ninja's weapon piece trim to the gear colour (iron grey, or the element colour). A Charm adds one small Part at the belt. Two parts at most. No new silhouettes.

### 9.4 Recipes

`src/shared/Forge.luau`. "Horn" means the horn of the piece's element. "Home" is Pine Cord for Fire and Earth pieces and Marsh Reed for Wind and Water pieces, because those bosses live there.

Craft:

| Piece | Iron | Other | Koban |
|---|---|---|---|
| Iron Kunai | 8 | | 200 |
| Paper Charm | 6 | 4 Pine Cord | 200 |
| Element Weapon | 20 | 2 Horn | 600 |
| Element Charm | 14 | 1 Horn, 8 Home | 500 |

Temper, to reach each level:

| Level | Plain: iron, other, koban | Element: iron, other, koban |
|---|---|---|
| +1 | 6, none, 150 | 10, 1 Horn, 300 |
| +2 | 10, none, 250 | 16, 2 Horn, 500 |
| +3 | 14, 4 Pine Cord, 400 | 22, 3 Horn and 6 Marsh Reed, 800 |
| +4 | 18, 4 Marsh Reed, 600 | 30, 4 Horn and 6 Ember Coal, 1,200 |
| +5 | 24, 4 Ember Coal, 900 | 40, 6 Horn and 10 Ember Coal, 1,800 |

At most 4 need rows per recipe, koban included. The Needs column holds them without scrolling [R9].

Totals and pace:

| Goal | Iron | Horns | Koban | About |
|---|---|---|---|---|
| First Iron Kunai | 8 | 0 | 200 | after the first win (30 iron, 900 koban with the first clear) |
| Plain piece to +5 | 80 | 0 | 2,500 | |
| Element Weapon to +5 | 138 | 18 | 5,200 | |
| Plain set at +2 on four ninjas | 184 | 0 | 4,800 | 7 to 8 Normal wins |
| Element set at +2 on five ninjas | 430 | 45 | 13,500 | 10 to 13 Hard wins |
| Element set at +5 on five ninjas | 1,350 | 175 | 51,500 | 40 to 60 wins across Hard and Nightfall |

The forge is the koban sink M5 asked for [R8 10.4]. Later levels need later maps, so gear pulls players through the map list [R22].

### 9.5 Save fields

Schema v1 already has them [R7 6.8]. No version bump.

| Field | Use |
|---|---|
| `items.stacks[matId]` | whole number 0 to 9,999 |
| `items.gear[gearUid]` | `{ id, level, got }`. `level` is the temper, 0 to 5 |
| `items.nextUid` | counter. Uids are `"g" .. n` |
| `units.owned[uid].gear` | `{ weapon = gearUid, charm = gearUid }`. A missing key is an empty slot |
| `progress.stats.crafts`, `tempers` | counters |
| `flags.forgeSeen` | first open, for the belt badge |

Validator additions: every `id` exists in `Gear`. `level` is a whole number 0 to 5. At most 40 pieces. Every worn uid exists, sits in the right slot, fits the ninja's element, and is worn by one ninja only. A bad reference is removed with a `warn`. A piece is never deleted by the validator.

### 9.6 Screens

Forge panel: `ui-system.md` 4.8 as drawn [R9]. This spec fixes its content.

| Part | Content |
|---|---|
| Tabs | CRAFT and TEMPER. No third tab |
| CRAFT list | the 10 recipes. Plain first, then by wheel order. A row shows the tile, name, slot mark and "owned 2". Element recipes whose horn the player has never held show the Lock mark and "Beat Arashi" (the boss name) |
| TEMPER list | owned pieces, worn first. A row shows the tile, name, "+2" and the wearer's small portrait |
| Anvil | tile, name, "+2 > +3", compare chips ("damage +9% > +11%" or "range +1.4 > +1.6"), "Fits: Wind" or "Fits: any", WORN BY row |
| WORN BY | portrait and name, or "Nobody". Tap opens the ninja picker |
| Needs | rows "have / need". Short rows in `RED`. Summary line "Short 2 Gale Horn". The button reads CRAFT or TEMPER, `disabled` with the reason when short, at +5 ("MAX") or at the cap ("40 / 40 pieces") |
| Result | three hammer flashes, the seal lands, the level counts up [R9]. Plays after the server reply. Reduced motion: one fade |
| Ninja picker | a sheet with Mini unit cards for owned ninjas that fit, 5 per row. The wearer is marked. A NONE tile unequips. If the ninja already wears a piece in that slot, the two swap in one request |
| Material strip | under the header: the 8 material tiles with counts, 40 du each. Compact: a single "Materials" button that opens them as a sheet |

Other screens:

| Screen | Change |
|---|---|
| Belt | FORGE tile, slot 3, ember [R9 4.5]. Badge when something can be crafted or tempered and `forgeSeen` is false, or right after a match that paid materials |
| Ninjas detail [R8 8.2] | two gear slots 56 du under the stars row. Filled: tile and "+2". Empty: plus mark. Tap opens the Forge on TEMPER, filtered to that slot, with this ninja preselected in the picker |
| Unit cards | no change. Gear does not show on cards |
| Mission [R9 4.13] | map cards for three maps with lock states. Omen seals. Spoils adds an iron tile |
| Results [R7 10] | material tiles under Spoils |
| Hotbar ghost ring | uses the range with the charm (10.3) |
| Manage panel [R9 4.3] | damage and range rows show values with gear. One line under the name: "Storm Kunai +2, Gale Charm +1" in `B3`, or nothing |

---

## 10. Server authority

The server owns materials, gear, what is worn, map and difficulty unlocks, omens and every new oni rule. Nothing a client sends contains a price, an amount, a stat or a result.

### 10.1 Lobby requests

All through `Core/Guard` with C1 and C2 (rate, argument types and sizes), C3 (`NO_PROFILE`) and M5's C4L (scene is `Lobby`) [R4, R7, R8]. On a Match build these remotes do not exist.

| Remote (function) | Arguments | Checks, in order | Codes |
|---|---|---|---|
| `ForgeGet` | none | C1 to C4L | none of its own |
| `ForgeCraft` | `gearId: string` | string under 32 characters. `gearId` exists in `Gear`. No other forge call by this player is in flight. Party is not `Departing` or `Traveling`. Fewer than 40 pieces. Every material covers the recipe. Koban covers the price. Only then: take, add the piece, reply | `BAD_ARGS`, `BAD_GEAR`, `BUSY`, `BAD_STATE`, `GEAR_CAP`, `NO_MATS`, `NO_KOBAN` |
| `ForgeTemper` | `gearUid: string` | string under 16 characters. The piece exists in this player's `items.gear`. In flight and party checks as above. `level < 5`. Materials. Koban. Then: take, `level + 1`, reply | `BAD_ARGS`, `NOT_OWNED`, `BUSY`, `BAD_STATE`, `MAX_TEMPER`, `NO_MATS`, `NO_KOBAN` |
| `GearEquip` | `unitUid: string, slot: string, gearUid: string` (`""` unequips) | strings under 16 characters. The ninja is owned. `slot` is `weapon` or `charm`. If `gearUid` is not empty: the piece is owned, its slot equals `slot`, it fits the ninja's element. Party check. Then: remove the piece from any other wearer, set the slot, reply | `BAD_ARGS`, `NOT_OWNED`, `BAD_SLOT`, `WRONG_ELEMENT`, `BAD_STATE` |
| `PartySetMap`, `PartySetDifficulty` (M4) | unchanged | "unlocked for the leader" now reads 7.1 and 7.2 | `LOCKED`, as M4 |

Replies: `ok, code, text, data` [R4].

| Remote | `data` on success |
|---|---|
| `ForgeGet` | `{ stacks, gear = { [uid] = { id, level, wornBy } }, cap = 40 }`. Recipes are shared data, not sent |
| `ForgeCraft` | `{ gearUid, gear, stacks, wallet }` |
| `ForgeTemper` | `{ gearUid, level, stacks, wallet }` |
| `GearEquip` | `{ changed = { [unitUid] = { weapon, charm } } }` for every ninja whose slots changed |

| Kind | Codes | Logged as |
|---|---|---|
| Normal play | `NO_MATS`, `NO_KOBAN`, `GEAR_CAP`, `MAX_TEMPER`, `BUSY`, `BAD_STATE` | `print`, level `info` |
| Forged | `RATE`, `BAD_ARGS`, `BAD_GEAR`, `NOT_OWNED`, `BAD_SLOT`, `WRONG_ELEMENT`, `NO_PROFILE`, `LOCKED` | `warn`, level `forged`, counts on `Forged` [R4 11.2] |

`NO_MATS` and `MAX_TEMPER` are normal: the panel can be a moment stale. `WRONG_ELEMENT` is forged: the picker never offers it.

One forge call, step by step, in `Lobby/Forge.luau`. Steps 2 to 5 run in one frame with no yield [R7 7.5, R8 11.2].

1. Set the in-flight flag.
2. Take a snapshot of `items`, `wallet` and the changed ninjas.
3. Take materials and koban. Apply the change.
4. Update `progress.stats`.
5. Run the validator on the changed parts. If it fails: restore the snapshot, reply `ERROR`, `warn`. Nothing is charged.
6. Queue a checkpoint save. Send `ProfileSync` with `items` in the view.
7. Clear the flag. Reply.

`ForgeCraft` and `ForgeTemper` also have a floor of 1 call per 0.3 s per player. Faster calls get `BUSY`.

### 10.2 Match requests

No new remote. Existing ones gain checks.

| Request | New check | Code | Kind |
|---|---|---|---|
| `PlaceUnit` | bounds come from the map. The spot is inside a `ground.allow` shape if the map has any | `OUT_OF_BOUNDS`, `WATER` | normal |
| `PlaceUnit` | the spot is in no `ground.deny` shape | `LAVA` | normal |
| `PlaceUnit` | the lane check runs over every lane. Pads and gates come from the map in play | `ON_PATH`, `ON_PAD` | normal |
| `UpgradeUnit`, `SellUnit`, `TargetUnit`, `Vote` | unchanged | | |

Order in `Placement.check(map, pos, others)`: bounds, ground, lanes, pads, gates, dressing, spacing. The client ghost calls the same function with the same map, so red and refusal always agree [R10].

Arrival [R7 9.3], additions:

| # | Check | If it fails |
|---|---|---|
| A5 | `map` and `diff` exist in `Maps` and `Difficulties` | first map, `normal`, log forged (as M4) |
| A6 | the leader has `diff` unlocked on `map` | drop to the highest unlocked difficulty (as M4) |
| A6b | the leader has `map` unlocked | fall back to the highest unlocked map by `order`, then run A6. Team toast. Log forged |

Other server rules:

| Rule | Detail |
|---|---|
| Difficulty and omens | read once from the checked ticket when wave 1 starts. Stored in `workspace` attributes `MapId`, `DifficultyId`, `Omens` (comma list). Nothing changes them mid-match |
| Gear in a match | at placement the server reads the ninja's worn pieces from the owner's profile and stores `OwnerGearDamage` and `OwnerGearRange` on the unit. Later profile changes do not reach placed units. The lobby is the only place gear changes, and the match server has no forge remotes |
| `Loadout` payload [R7 7.6] | each slot gains `gear = { damage, range }` so the ghost ring and the manage panel show true values. Display only. The server never reads it back |
| Tobi, Kanabo, Tailwind, Tide Shell, omens | all run on the server from data rows. Clients get attributes and `Hits` only |
| Lanes | an oni's lane is set at spawn from the wave row. No remote names a lane |
| Materials | granted with the reward, from server values, behind the `matchId` ledger [R7] |
| Posts | built by the server with the unit model from `Tier`. No remote |

---

## 11. Balance

### 11.1 Method

M2's method [R4 13]: wave HP against the build's damage per second gives a Load. `Load = (wave HP / build DPS) / window`. `window = spawn span + walk time to the last gate`, where walk time is `(last gate d - 10) / 7`. That gives 20 s on map 1 (M2's number), 22 s on Bamboo Marsh and 17 s on Ember Pass.

The build is M2's reference build order [R4 13.1], continued for longer matches: Kaen 3 to T4, Iwao 1 to T4, a fourth Kaen to T4, Soyo 1 to T3, Iwao 2 to T2, Shizuku to T3, and so on. It buys at wave starts as soon as it can afford the next step.

A small script (a design aid, not in the repo) reproduces M2's solo table to the digit, then runs the new tables. Uzu's shell is counted as HP plus two shells (one regrow).

M2's bands [R4 13.2]: under 0.35 easy, 0.35 to 0.50 fair, 0.50 to 0.60 tight, over 0.60 leaks. M2's simulation showed the reference build still wins when it fires 20% slower and loses at 30% slower. This spec uses that as the yardstick: **a squad wins while `E / P` is 1.25 or less. It is comfortable at 1.15 or less.** `E` is how much harder the content is than map 1 Normal. `P` is the squad's power against four Level 1 starters.

### 11.2 Bamboo Marsh, Normal, solo

| Wave | Oni | Wave HP | Kill coins | Bonus | Bank earned | Build DPS | Fire time | Window | Load |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 10 | 500 | 140 | 60 | 700 | 44 | 11.2 s | 36 s | 0.32 |
| 2 | 14 | 616 | 172 | 70 | 942 | 44 | 13.9 s | 35 s | 0.40 |
| 3 | 16 | 868 | 216 | 80 | 1,238 | 71 | 12.2 s | 36 s | 0.34 |
| 4 | 23 | 1,486 | 320 | 90 | 1,648 | 86 | 17.2 s | 38 s | 0.46 |
| 5 | 24 | 2,248 | 412 | 100 | 2,160 | 118 | 19.1 s | 38 s | 0.50 |
| 6 | 31 | 3,060 | 508 | 110 | 2,778 | 130 | 23.6 s | 42 s | 0.56 |
| 7 (Arashi) | 33 | 4,016 | 380 + 250 | 160 | 3,568 | 179 | 22.4 s | 52 s | 0.44 |
| 8 | 31 | 4,068 | 552 | 120 | 4,240 | 229 | 17.8 s | 42 s | 0.42 |
| 9 | 34 | 4,680 | 572 | 130 | 4,942 | 271 | 17.3 s | 42 s | 0.41 |
| 10 | 34 | 5,852 | 636 | 140 | 5,718 | 320 | 18.3 s | 44 s | 0.42 |
| 11 | 38 | 7,954 | 752 | 150 | 6,620 | 385 | 20.7 s | 41 s | 0.50 |
| 12 | 49 | 9,018 | 824 | 160 | 7,604 | 418 | 21.6 s | 50 s | 0.43 |
| 13 | 51 | 12,000 | 948 | 170 | 8,722 | 502 | 23.9 s | 48 s | 0.50 |
| 14 (Uzu) | 47 | 15,600 | 752 | 0 | 9,474 | 566 | 27.6 s | 53 s | 0.52 |

Average Load 0.44 (map 1: 0.44). Peak 0.56 on wave 6, the wave before the boss. End build: 9 units (Kaen T4, T4, T4, T3. Soyo T3, T1. Iwao T3, T1. Shizuku T2).

Boss checks:

- **Arashi, wave 7.** 2,000 HP, 21 s walk to the Reed Gate. The build is Kaen T3, T2, T1, Soyo, Iwao, Shizuku. Against Wind: Fire x1.5 gives 186, Soyo 27, Iwao x0.75 gives 12, Shizuku 12. That is 237 DPS on Arashi, 8.4 s of fire. He should fall at the Reed Gate. His escorts run at x1.3 near him, so Kakeri reach the gate first and the gate takes hits.
- **Uzu, wave 14.** 4,200 HP and a 600 shell. The Kaen-heavy build is weak to Water: Fire x0.75 gives 303, Soyo 89, Iwao x1.5 gives 82, Shizuku 18. That is 493 DPS, so 9.7 s for the hull and the first shell. Each regrow costs 1.2 s more. Homura on map 1 takes 8.6 s [R4]. A player who reads the banner and builds Earth has it easier. That is the wheel doing its job.

Map adjustments the table cannot see: Tobi are about 10% of the match's oni HP and are not held by gates. Good ground is limited. Estimate x1.06. So `E` for Bamboo Marsh Normal is 0.444 / 0.437 x 1.06 = **1.08**.

### 11.3 Ember Pass, Normal, solo

| Wave | Oni | Wave HP | Kill coins | Bonus | Bank earned | Build DPS | Fire time | Window | Load |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 11 | 550 | 154 | 60 | 714 | 44 | 12.4 s | 27 s | 0.45 |
| 2 | 13 | 530 | 158 | 70 | 942 | 44 | 11.9 s | 28 s | 0.43 |
| 3 | 15 | 973 | 236 | 80 | 1,258 | 71 | 13.7 s | 27 s | 0.51 |
| 4 | 19 | 1,243 | 286 | 90 | 1,634 | 86 | 14.4 s | 31 s | 0.46 |
| 5 (Gan) | 20 | 2,756 | 286 + 250 | 150 | 2,320 | 118 | 23.4 s | 41 s | 0.57 |
| 6 | 28 | 2,457 | 474 | 100 | 2,894 | 157 | 15.7 s | 33 s | 0.48 |
| 7 | 28 | 2,970 | 488 | 110 | 3,492 | 179 | 16.6 s | 32 s | 0.52 |
| 8 | 37 | 3,680 | 584 | 120 | 4,196 | 229 | 16.1 s | 35 s | 0.46 |
| 9 | 31 | 4,563 | 604 | 130 | 4,930 | 271 | 16.8 s | 33 s | 0.51 |
| 10 (Uzu) | 37 | 7,152 | 532 + 300 | 180 | 5,942 | 320 | 22.4 s | 43 s | 0.52 |
| 11 | 36 | 6,723 | 720 | 140 | 6,802 | 385 | 17.5 s | 34 s | 0.51 |
| 12 | 46 | 7,008 | 736 | 150 | 7,688 | 418 | 16.8 s | 35 s | 0.47 |
| 13 | 40 | 9,132 | 784 | 160 | 8,632 | 502 | 18.2 s | 38 s | 0.48 |
| 14 | 44 | 11,357 | 908 | 170 | 9,710 | 566 | 20.1 s | 37 s | 0.54 |
| 15 (Homura, Arashi) | 50 | 17,552 | 832 | 0 | 10,542 | 624 | 28.1 s | 53 s | 0.53 |

Average Load 0.50. Peak 0.57 on Gan's wave. Every wave sits in the fair to tight bands. There is no easy wave: this is the last map. End build: 9 units (Kaen T4 x4. Soyo T3, T1. Iwao T3, T2. Shizuku T2).

Boss check, wave 15: the build has 624 DPS. On Homura (Fire): 610, so 5.9 s. On Arashi (Wind): 835, so 3.1 s. Nine seconds of the whole build's fire for both. They arrive 12 s apart on different branches, so only ninjas on the Anvil and the tail see both.

Map adjustments: two lanes split the fire before the fork. Kanabo shorten gate holds. Estimate x1.05. So `E` for Ember Pass Normal is 0.496 / 0.437 x 1.05 = **1.19**.

### 11.4 Four players, Normal

Same script with M2's co-op factors [R4 9]. Each player on the reference build.

| Map | Average Load | Peak | Final wave | Income per player |
|---|---|---|---|---|
| Crow Pine Pass (M2's own table) | 0.39 | 0.56 | 0.56 | 5,057 |
| Bamboo Marsh | 0.39 | 0.52 (wave 14) | 0.52 | 6,962 |
| Ember Pass | 0.45 | 0.59 (wave 5) | 0.52 | 7,739 |

Co-op stays a little easier than solo, as M2 chose [R4 13.4]. Uzu's shell in a team of 4 is 1,950. Four players' wave 13 on Bamboo Marsh has 143 oni, so the 60 cap will pace it [R2 M3-6].

### 11.5 Every map on every difficulty

`E = map factor x HP factor x speed factor x omen factors`. Speed x1.1 counts as x1.1: oni spend 9% less time in range. Each omen counts as x1.08 (7.3).

| | Normal | Hard (x1.4, one omen) | Nightfall (x1.8, x1.1, two omens) |
|---|---|---|---|
| Difficulty factor | 1.00 | 1.51 | 2.31 |
| Crow Pine Pass (1.00) | 1.00 | 1.51 | 2.31 |
| Bamboo Marsh (1.08) | 1.08 | 1.63 | 2.49 |
| Ember Pass (1.19) | 1.19 | 1.80 | 2.75 |

Benchmark squads. `P` = power x squad factor x reach factor. Power is the formula in 9.3. Squad factor is M5's pack figure: a Rare-led squad x1.07, a Legendary-led squad x1.25 [R8 10.1]. One Rare beside the starters counts as x1.03. Reach factor is x1.03 per stud of charm range (a design estimate: one more stud on a range of 18 is about 5% more lane, and ninjas fire about half the time [R4 13.2]).

| Squad | Who | Level | Stars | Weapon | Charm | Power | `P` | A player reaches it after about |
|---|---|---|---|---|---|---|---|---|
| S0 Fresh | four starters | 1 | 0 | none | none | 1.00 | 1.00 | the first match |
| S1 Settled | four starters | 5 | 0 | Iron Kunai +0 | none | 1.11 | 1.11 | 5 wins |
| S2 Seasoned | starters and one Rare | 10 | 1 | Iron Kunai +2 | Paper Charm +2 | 1.27 | 1.34 | 15 wins |
| S3 Veteran | Rare-led | 15 | 2 | element +2 | element +2 | 1.45 | 1.62 | 30 wins, some on Hard |
| S4 Master | Legendary-led | 22 | 4 | element +4 | element +4 | 1.71 | 2.25 | 60 to 70 wins |
| S5 Max | Legendary-led | 25 | 5 | element +5 | element +5 | 1.83 | 2.42 | the long tail |

`E / P` for the sensible squad in each cell. 1.25 or less wins. 1.15 or less is comfortable.

| Cell | Sensible squad | `E / P` | Reading |
|---|---|---|---|
| Crow Pine Pass, Normal | S0 | 1.00 | M2's result: wins with 20% to spare [R4] |
| Bamboo Marsh, Normal | S0 | 1.08 | comfortable. S1 gives 0.97 |
| Ember Pass, Normal | S1 | 1.07 | comfortable. S0 gives 1.19: winnable with clean play |
| Crow Pine Pass, Hard | S2 | 1.13 | comfortable |
| Bamboo Marsh, Hard | S2 | 1.22 | tight. S3 gives 1.01 |
| Ember Pass, Hard | S3 | 1.11 | comfortable. S2 gives 1.34: not yet |
| Crow Pine Pass, Nightfall | S4 | 1.03 | comfortable. S3 gives 1.43: not yet |
| Bamboo Marsh, Nightfall | S4 | 1.11 | comfortable |
| Ember Pass, Nightfall | S4 | 1.22 | tight. S5 gives 1.14. S4 in a team with Rally or Soak gives about 1.06 |

So every cell is winnable by a squad the player can own when the cell unlocks. Ember Pass on Nightfall is the summit: solo needs a near-max squad and clean play, a team with one support has room. A Legendary-led squad is weak on a lone boss [R8], so S4 and S5 still want a Kaen, a Tsubute or an Oroshi for the lords.

How the pace fits the unlock chain: three Normal clears take about 5 to 8 matches, which is S1. Hard on map 1 opens after the first win, but pays off around 15 wins. That gap is filled by the two new Normal maps, which pay x1.15 and x1.3.

Shrine HP is not in `E`. Fewer shrine points make a leak cost more. They do not make oni harder to kill. They are the "fewer lives" dial [R18].

### 11.6 Guard rails

| Rule | Check |
|---|---|
| Map 1 Normal does not move | every M2, M4 and M5 check passes with no gear, on `crow_pine_pass`, `normal` |
| Gear alone never skips a difficulty | S0 with max gear is `P` 1.15 x 1.06 = 1.22. Hard on map 1 gives 1.24: the very edge, by design not comfortable |
| No omen on Normal | Normal has an empty omen list on every map |
| A gate still matters on Ember Pass | three Kanabo break a branch gate in 5 s. The reference run must fortify at least once |
| Tobi never decide a match alone | Tobi are at most 22% of any wave's HP (wave 10 on Bamboo Marsh) and about 10% of that match. On Ember Pass 4% |

### 11.7 Soft spots and first dials

| Risk | Sign | First dial |
|---|---|---|
| Twin Gate Isle solves Bamboo Marsh | runs with every ninja on the isle win with full shrine HP | shrink the isle to 40 x 12, or move the Mist Gate to x -20 so one spot no longer covers both queues |
| Tobi leak through weak back lines | most shrine damage on Bamboo Marsh comes from Tobi | Tobi HP 40 to 34 |
| Ember Pass is a wall for S0 | first tries lose on wave 5 | Gan 1,400 to 1,200, or wave 3 to 5 HP scale down by 0.05 |
| The Anvil is the only plan | every win stacks the Anvil | widen the tail's free ground, or add a small lava pool on the Anvil |
| Uzu's shell never matters | no regrow seen in logs | `shieldRegenDelay` 4.0 to 3.0 |
| Uzu's shell is a brick wall for Fire-heavy squads | losses on wave 14 with full gates | shell 600 to 450 |
| Mending is invisible | win rates on Bamboo Marsh Hard equal map 1 Hard | 2% to 3% per second |
| Siege with Kanabo is too much | branch gates fall inside 3 s on Ember Pass Hard | Siege x1.5 to x1.3 |
| Nightfall gap from S3 to S4 is too long | players stall after Ember Pass Hard | Nightfall HP x1.8 to x1.7. Each 0.1 is 5.5% |
| Range charms let Oroshi cover both branches from one spot | one Oroshi sees both branch gates | element charm +2.0 to +1.5 at +5 |
| Koban is short because the forge and recruiting compete | wallets near zero at S2 | plain temper koban costs down 25% |

Tune only in `src/shared/`.

---

## 12. Data and file layout

| File | New or changed | Holds |
|---|---|---|
| `src/shared/maps/*.luau`, `MapData.luau` | new, re-export | section 3 |
| `src/shared/waves/*.luau`, `Waves.luau` | new, re-export | sections 4.4, 5.4 |
| `src/shared/mapart/*.luau`, `MapArtData.luau` | new, re-export | dressing lists |
| `src/shared/Maps.luau` | changed | 7.1 rows, `Maps.get`, `Maps.unlocked(profile, id)` |
| `src/shared/Difficulties.luau` | changed | 7.2 rows, `unlocked(profile, mapId, id)` |
| `src/shared/Omens.luau` | new | 7.3 |
| `src/shared/Oni.luau` | changed | Tobi, Kanabo |
| `src/shared/Placement.luau` | changed | takes the map. Ground shapes. All lanes |
| `src/shared/Gear.luau`, `Forge.luau` | new | 9.3, 9.4, pure `Forge.cost`, `Forge.can`, `Forge.drops` |
| `src/shared/Posts.luau` | new | section 8 |
| `src/shared/Progress.luau` | changed | `power` takes weapon damage. Rewards take `m` and the map's wave count |
| `src/shared/LightingData.luau` | changed | two new rows |
| `src/shared/Config.luau` | changed | `HASTE_CAP = 1.5`, `FORGE = { gearCap = 40, stackCap = 9999, minInterval = 0.3 }`, the reach factor in 11.5 is a design estimate, not config |
| `src/server/Match/Map.luau`, `Enemies.luau`, `Waves.luau`, `Gates.luau`, `Towers.luau`, `Arrival.luau` | changed | map by id, lanes, new oni, boss rules, omens, posts, gear at placement |
| `src/server/Lobby/Forge.luau` | new | 10.1 |
| `src/server/Core/Profile/Schema.luau` | changed | 9.5 validator |
| `src/ui/panels/Forge.luau`, `GearPicker.luau` | new | 9.6 |
| `src/ui/panels/Ninjas.luau`, `Mission.luau`, `Results.luau`, `src/ui/Belt.luau`, `Marks.luau` | changed | 9.6. New marks: hammer, kunai, charm, 8 materials, 4 omens, haste, shell |
| `src/shared/Strings.luau` | changed | every name, code text and banner line in this spec |

---

## 13. Acceptance tests

Run through the Studio MCP on the Dev build with the mock store, clock and travel [R7 6.5]. Nothing here needs a published place. M4's `scene`, `profile`, `envelope`, `save`, `rejoin`, `store seed`, `grant`, `endMatch` and M5's `own`, `koban`, `squad set`, `dummy`, `unitStats` are used as they are [R7, R8].

### 13.1 New test hooks

Added to `ServerStorage.DevChecks`. Studio only.

| Command | Does |
|---|---|
| `scene Match <mapId> <difficultyId>` | M4's hook. Must work for all 9 cells |
| `unlock <mapId> <difficultyId> [player]` | writes a win into `progress.maps` through the real grant path |
| `mats <id> <n> [player]` | sets a stack |
| `forge state` | the `ForgeGet` data as JSON |
| `forge craft <gearId>`, `forge temper <gearUid>` | run the real handlers for the local player |
| `gear give <gearId> [level]` | adds a piece through the Forge module, no cost |
| `gear equip <unitId> <slot> <gearUid or ->` | runs the real `GearEquip` handler |
| `bench <S0..S5>` | sets the local profile to a benchmark squad from 11.5 through `Collection` and the Forge module: owns the ninjas, sets Level, stars, gear, squad |
| `refrun <mapId> <difficultyId> [timeScale]` | starts the scripted reference build for the current squad on that cell. Buys in the order of 11.1 at fixed spots from a per-map list, fortifies a gate under half HP, rebuilds a broken one. Poll with `report`. Returns won or lost, wave reached, shrine HP, gate breaks, time |
| `spots <mapId>` | counts legal placement spots on a 3 stud grid, in total and per kill zone |
| `lane <mapId>` | lane ids, lengths, gate `d` values |
| `omens` | the active omen ids |
| `bossState` | boss HP, shell, shell max, seconds since last damage, hasted oni count |
| `post <towerId>` | part count and deck height of that unit's post |

Mock save for forge tests: `store seed` with an envelope whose `items` holds stacks and gear, then `rejoin`. Example seed fragment:

```
"items": { "stacks": { "iron": 60, "horn_wind": 3, "reed": 8 },
           "gear": { "g1": { "id": "storm_kunai", "level": 2, "got": 0 } }, "nextUid": 2 }
```

### 13.2 Data (pure checks)

| Id | Test | Pass when |
|---|---|---|
| D1 | Registry | `Maps` has 3 rows. Each map file loads. Wave counts are 12, 14, 15. `MapData` and `Waves` still equal map 1 |
| D2 | Lanes | `lane ember_pass`: both lanes 200 long, branches 115 each, last four points identical. Bamboo Marsh 284 |
| D3 | Ground | `spots bamboo_marsh` on a 3 stud grid, before dressing: at least 30 legal spots within 16 studs of the Reed Gate queue, 18 for the Mist Gate queue, 10 that reach both queues at range 18, 100 within 16 studs of the lane from d 163 to 284, none in water. `spots ember_pass`: at least 36 on the Anvil, 8 that reach both branches at range 16, 12 within 16 studs of the Last Gate queue, 18 for each branch gate, none in lava. After dressing (S7, S8) each count may fall by at most a quarter. Spawn points are legal ground |
| D4 | Wave rows | every group names a known type, element and lane. Boss rows name a known boss. Totals match 4.4 and 5.4: solo kill coins 7,184 and 7,782 |
| D5 | Difficulties and omens | factors match 7.2. Each map has 0, 1, 2 omens. Every omen id exists |
| D6 | Gear and recipes | 10 pieces. Stats at +0 and +5 match 9.3. No recipe has more than 4 rows. Totals match 9.4: an element Weapon to +5 costs 138 iron, 18 horns, 5,200 koban |
| D7 | Drops | `Forge.drops` returns the 9.2 table for all 9 cells, and for a loss on wave 5 |
| D8 | Rewards | `grant` for a full win in all 9 cells returns the 7.4 table. Map 1 values equal M4's |
| D9 | Power | Level 25, 5 stars, element Weapon +5 gives 1.83. No gear gives M5's 1.68 |

### 13.3 Maps in play

| Id | Test | Steps | Pass when |
|---|---|---|---|
| P1 | Boot each map | `scene Match <map> normal` for all three | no Output errors. `Debug.state()` shows the right map, wave max, gate count and HP. Screenshot from the evaluation camera |
| P2 | Water | on Bamboo Marsh, `PlaceUnit` at (0, -46) and at (0, -10) on land, at (20, -46) in water | two placed. Third refused `WATER`, logged `info`. The ghost is red at the same spot (client screenshot) |
| P3 | Lava | on Ember Pass, place at (-5, -38) and at (-5, -70) | first placed. Second refused `LAVA` |
| P4 | Twin isle | one Kaen T1 at (-6, -46). Spawn a `dummy` at each gate queue | it hits both |
| P5 | Two lanes | Ember Pass wave 1 | 6 Gaki leave the west rift, 5 the east. Oni attribute `Lane` is set. West oni stop at the West Gate, never at the East Gate. Both stop at the Last Gate |
| P6 | Fork timing | spawn one Gaki on each lane at the same tick, gates broken | they reach d 115 within 0.2 s of each other |
| P7 | Tobi | no units. Spawn 1 Tobi and 1 Gaki on Bamboo Marsh | the Gaki stops at d 70.5. The Tobi never stops, has `Leaping` true near the gate, and leaks. Gate HP falls only from the Gaki |
| P8 | Kanabo | no units. Spawn 3 Kanabo at the West Gate | gate HP falls by 60 per second, within 10% |
| P9 | Tailwind | Bamboo Marsh, `gotoWave(7)`, no units, gates at 100,000 HP | a Gaki within 14 studs of Arashi moves at 9.1, within 5%. One further away moves at 7.0. `Hasted` matches. After Arashi is killed, all move at 7.0 |
| P10 | Tide Shell | spawn Uzu from the wave 14 row beside one Kaen | `bossState` shell falls before HP. Sell the Kaen: after 4.0 s the shell is 600 again. With an Okibi burn on him, no regrow while the burn lasts |
| P11 | Gan on Ember Pass | `gotoWave(5)`, no units | West Gate HP falls by 80 per boss hit |
| P12 | Two bosses | Ember Pass `gotoWave(15)` | two `BossWarn`, each 10 s before its boss, within 0.2 s. Skip stays closed until both are dead. Killing both with no oni left gives `Won` |
| P13 | Final leak | wave 15, kill Homura, let Arashi leak | `Lost` |
| P14 | Co-op scale | 3 bots, Bamboo Marsh wave 14 | Uzu HP 13,650 and shell 1,950. Shrine 56 |
| P15 | Art counts | each map built | static part count under 1,800. Lights at most 10. Shadow casters under 400 [R5 7.3] |
| P16 | Lighting | each map | Lighting values equal the `LightingData` row. Screenshot per map |

### 13.4 Difficulties and unlocks

| Id | Test | Pass when |
|---|---|---|
| U1 | Fresh profile | only Crow Pine Pass Normal is offered. `PartySetMap bamboo_marsh` from the client is refused `LOCKED`, logged forged |
| U2 | Chain | `endMatch won` on map 1 Normal unlocks Bamboo Marsh Normal and map 1 Hard, nothing else. Then the same for map 2 to map 3 |
| U3 | Hard numbers | `scene Match crow_pine_pass hard`: a wave 1 Gaki has 70 HP. Shrine 15. `omens` is `swift`. A Gaki moves at 8.05 |
| U4 | Nightfall numbers | Ember Pass Nightfall: wave 1 Gaki 90 HP, speed 7.7. Shrine 10. `omens` is `siege,ironhide`. A Dozan spawns with a shell of 20% of its HP. A Gaki's gate hit is 6 |
| U5 | Mending | Bamboo Marsh Hard. Hurt a `dummy` to half HP, wait 3 s with no hits | it heals 2% of max per second. A hit stops it for 3 s |
| U6 | Forged ticket | `joinData` naming `ember_pass` and `nightfall` for a fresh profile | the match runs Crow Pine Pass Normal. Team toast. Forged log line (A6b) |
| U7 | Mission screen | captures at 1920x1080 and 667x375 with 1, 2 and 3 maps unlocked, each difficulty selected | lock states, omen seals with text, element marks, Spoils with koban, XP and iron match the data |

### 13.5 Forge

| Id | Test | Pass when |
|---|---|---|
| F1 | First craft | fresh profile, `endMatch won` on map 1 Normal, then `forge craft iron_kunai` | iron 30 to 22. Koban 1,100 to 900 (200 start, 600 win, 300 first clear, minus 200). One piece `g1` at level 0 |
| F2 | Short | `forge craft storm_kunai` with no horns | `NO_MATS`, `info`. Nothing taken |
| F3 | Temper | `mats iron 100`, `koban 5000`, temper `g1` five times, then once more | levels 1 to 5 with the 9.4 costs. Sixth: `MAX_TEMPER`. Nothing taken |
| F4 | Equip | `gear equip kaen weapon g1` | `units.owned` shows it. `forge state` shows `wornBy` |
| F5 | Swap | equip `g1` on Soyo while Kaen wears it | Kaen's slot is empty, Soyo wears it, one reply lists both |
| F6 | Wrong element | `gear give storm_kunai`, equip it on Kaen from the client with `InvokeServer` | `WRONG_ELEMENT`, forged |
| F7 | Forged set | from the client: unknown gear id, a uid the player does not own, slot `"boots"`, a 300 character string, a number in place of a string, 30 calls in one second | `BAD_GEAR`, `NOT_OWNED`, `BAD_SLOT`, `BAD_ARGS`, `BAD_ARGS`, `RATE`. All in the Guard log. Profile unchanged |
| F8 | Cap | `gear give` 40 pieces, then craft | `GEAR_CAP` |
| F9 | Departing | party in `Departing`, then craft and equip | both `BAD_STATE` |
| F10 | Save | craft, temper, equip, `save`, `rejoin` | the profile after reload is equal. The envelope is valid JSON |
| F11 | Seeded profile | `store seed` with the fragment in 13.1 plus a worn uid that does not exist | loads. The bad reference is removed with a `warn`. The real piece stays |
| F12 | Double grant | `endMatch won` then run the grant again with the same match id | materials are paid once |
| F13 | Validator rollback | force the validator to fail once (a dev flag) during a craft | reply `ERROR`. Stacks and koban unchanged |
| F14 | Gear in a match | Kaen Level 1 with Cinder Blade +5 and Ember Charm +5. Place it beside a neutral `dummy` | hits read 23 (20 x 1.15). Range is 18. The ghost ring radius was 18 before placing. The manage panel shows both and the gear line |
| F15 | Lobby only | in a match, fire `ForgeCraft` from the client | the remote does not exist on a Match build. On Dev: `BAD_STATE` |
| F16 | Screens | captures at both sizes: Forge CRAFT with a short row, TEMPER at +5, the picker, the material sheet on compact, Ninjas detail with slots, Results with material tiles, belt with the FORGE badge | match 9.6. Every tap target is 50 du or more [R9] |

### 13.6 Posts

| Id | Test | Pass when |
|---|---|---|
| T1 | Tiers | place a Kaen, upgrade three times, `post` after each | 1, 4, 7, 12 parts. Deck at Y +3 at Tier 4. The ninja stands on it |
| T2 | No stat effect | `unitStats` damage and range at Tier 4 equal the data row | equal |
| T3 | Theme | one Tier 3 post on each map | materials differ per map. Screenshot |
| T4 | Sell | sell a Tier 4 unit | no post parts remain |
| T5 | Budget | 28 units at Tier 4 (3 bots) | post parts 336 or fewer. Frame time guard from M3 holds [R5 7.3] |

### 13.7 Balance runs (the accept line)

One scripted run per cell with the sensible squad from 11.5. Solo, `timeScale` 4, then the three Normal cells again at `timeScale` 1 for the pace record.

| Id | Cell | Squad | Pass when |
|---|---|---|---|
| B1 | Crow Pine Pass, Normal | S0 | Won. This is M2's A23 [R4] |
| B2 | Bamboo Marsh, Normal | S0 | Won. 10 to 11.5 min at 1x. A gate took damage |
| B3 | Ember Pass, Normal | S1 | Won. 11 to 12.5 min at 1x. At least one gate fortified |
| B4 | Crow Pine Pass, Hard | S2 | Won |
| B5 | Bamboo Marsh, Hard | S2 | Won, possibly with a broken gate (tight). Also run S3: won with room |
| B6 | Ember Pass, Hard | S3 | Won |
| B7 | Crow Pine Pass, Nightfall | S4 | Won |
| B8 | Bamboo Marsh, Nightfall | S4 | Won |
| B9 | Ember Pass, Nightfall | S5 | Won. Also run S4 and record the result (expected tight) |
| B10 | Too early | S0 on Crow Pine Pass Hard. S3 on Crow Pine Pass Nightfall | Lost, or won with a broken gate and shrine under half. If S0 wins Hard with a full shrine, Hard is too soft: raise HP to x1.5 |
| B11 | Four players | 3 bots on the reference build, Ember Pass Normal, S0 | Won. Oni alive never above 60 |
| B12 | Careless | S0, 5 units, no upgrades, Bamboo Marsh Normal | Lost after wave 8 |

Each result goes in `docs/testing.md`: won or lost, wave, shrine HP, gate breaks, time, and any dial turned with the old and new value.

### 13.8 Regression

All M2, M3, M4 and M5 checks pass on `crow_pine_pass`, `normal`, with no gear.

---

## 14. Build slices

Each slice is half a day or less. One builder, in order. Every slice ends with: all three `rojo build` commands pass [R7], Play starts with no new Output errors, the listed checks pass, one local commit [R1].

| # | Slice | Files | Verify | Helper at the same time |
|---|---|---|---|---|
| S1 | **Data.** Map files, wave files, re-exports, `Maps`, `Difficulties`, `Omens`, Tobi and Kanabo rows, config keys. No behaviour change | `src/shared/maps/*`, `waves/*`, `MapData.luau`, `Waves.luau`, `Maps.luau`, `Difficulties.luau`, `Omens.luau`, `Oni.luau`, `Config.luau` | D1, D2, D4, D5. Regression on map 1 | `Strings.luau` keys. `Gear.luau` and `Forge.luau` pure data with D6, D7 |
| S2 | **Map by id.** `Match/Map` builds any map from its data as plain blocks. `Placement.check(map, ...)` with bounds, ground shapes and all lanes on server and client. Spawn point. `scene Match <map>`. `spots`, `lane` hooks | `src/server/Match/Map.luau`, `Arrival.luau`, `src/shared/Placement.luau`, `src/client/match/Deploy.client.luau`, `Dev/Checks.luau` | P1 (graybox), P2, P3, D3 | `Posts.luau` data |
| S3 | **Lanes.** Oni carry a lane. Wave groups pick a lane. Gates filter by lane. Queues at a shared gate. Two portals. Two bosses in one wave, win rule | `src/server/Match/Enemies.luau`, `Waves.luau`, `Gates.luau`, `Votes.luau` | P5, P6, P12, P13. Regression | Tobi and Kanabo looks in `Looks.luau` |
| S4 | **New oni.** Tobi leap flag and attribute. Kanabo. Client leap arc and marks | `src/server/Match/Enemies.luau`, `src/client/match/Oni.client.luau`, `src/ui/Marks.luau` | P7, P8 | none |
| S5 | **Boss rules.** Tailwind with the haste cap. Shell with regrow (one shell system, also used by Ironhide). `gateHitMult`. Boss bar shell line, banner lines, `bossState` | `src/server/Match/Enemies.luau`, `Waves.luau`, `src/client/match/Banners.client.luau`, `Hud.client.luau`, `Dev/Checks.luau` | P9, P10, P11, P14 | none |
| S6 | **Difficulties, omens, unlocks.** Factors at spawn, shrine HP, four omens, match attributes, omen seals in the HUD. Unlock functions, A6b, `unlock` hook. Reward map factor and wave count | `src/server/Match/Waves.luau`, `Enemies.luau`, `Gates.luau`, `Arrival.luau`, `src/shared/Progress.luau`, `src/server/Lobby/Party.luau` (unlock call only), `Dev/Checks.luau` | U1 to U6, D8. M4 reward checks | Mission panel: three map cards, lock states, omen seals (U7) |
| S7 | **Bamboo Marsh art.** Section 4.3 over the graybox. Dressing data. Lighting row | `src/server/Match/Map.luau` (recipe functions), `src/shared/mapart/bamboo_marsh.luau`, `LightingData.luau` | P15, P16, D3 again with dressing. Evaluation screenshots through the art loop [R6 6.2] | none |
| S8 | **Ember Pass art.** Section 5.3 | same files, `mapart/ember_pass.luau` | P15, P16, D3 | none |
| S9 | **Posts.** Built with the unit model by Tier. Theme by map. Low detail. Tap target | `src/server/Match/Towers.luau` (model build only), `src/shared/Posts.luau`, `src/client/match/Fx.client.luau` (pop) | T1 to T5 | none |
| S10 | **Forge server.** Validator additions. `Lobby/Forge` with the three handlers and `ForgeGet`. Drops in the reward grant, `mats` in `MatchResult`. Hooks | `src/server/Lobby/Forge.luau`, `Core/Profile/Schema.luau`, `Match/Rewards` (grant), `ProfileView`, `Dev/Checks.luau` | F1 to F13, D9 | Forge marks and material tiles in `Marks.luau` |
| S11 | **Gear in the match.** `power` term, range term, unit attributes, `Loadout` payload, ghost ring, manage panel rows and gear line, gear look parts | `src/shared/Progress.luau`, `src/server/Match/Towers.luau` (power and range only), `Roster.luau` or `Arrival.luau`, `src/client/match/Deploy.client.luau` | F14, F15. M5 trait checks still pass | none |
| S12 | **Forge panel.** 9.6 at both sizes: tabs, lists, anvil, needs, result motion, picker, material strip. Belt tile and badge | `src/ui/panels/Forge.luau`, `GearPicker.luau`, `src/ui/Belt.luau`, `src/client/lobby/LobbyHud.client.luau` | F16 (forge captures). F1, F3, F4 by tapping real buttons | none |
| S13 | **Other screens.** Ninjas detail slots with the jump to the Forge. Results material tiles. Mission Spoils iron tile | `src/ui/panels/Ninjas.luau`, `Results.luau`, `Mission.luau` | F16 (rest), U7 | none |
| S14 | **Balance runs.** `bench` and `refrun` hooks with per-map spot lists. B1 to B12. Tune in `src/shared/` only, inside 11.7's dials. Record | `src/server/Dev/Checks.luau`, `src/shared/*`, `docs/testing.md` | B1 to B12 | none |
| S15 | **Acceptance.** Every test in section 13 and the regression. One full loop by taps: win map 1, craft, equip, unlock and win Bamboo Marsh | `docs/testing.md` | full list | none |

Notes for the builder:

- S2 is the risky one. `Placement.check` gains a first argument. Keep a wrapper so M2's checks, which pass no map, still mean map 1.
- `Enemies.luau` is touched in S3, S4, S5, S6. Keep them in order and keep each touch to the lines named.
- S5 builds one shell system. Uzu's row and the Ironhide omen both use it. Regrow is a field, off by default.
- S7 and S8 use M3's recipe functions. If M3 is not in the tree yet, ship the graybox from S2 and note the gap. Gameplay does not depend on art.
- The balance script from 11.1 is not in the repo. `refrun` is the real check.
- New ideas go to `docs/ideas.md` [R1].

---

## 15. Decisions made in this spec

For the orchestrator to copy into `decisions.md` as **Auto**.

| Id | Decision | Reason |
|---|---|---|
| M6-1 | Defense-spot levels become visual posts by Tier: ground at 1, cover at 2 and 3, tower at 4. No stat effect | D2 removed spots. Ninjas never die, so cover has nothing to protect. Tier already carries the power [R2, R3] |
| M6-2 | Bamboo Marsh: 14 waves, one folded lane of 284 studs over water, 2 gates beside one isle, ninjas on land only | one core idea per map [R15, R19] |
| M6-3 | Ember Pass: 15 waves, two equal branches that join, 3 gates | two fronts [R15, R16, R19] |
| M6-4 | Map data gains optional `lanes`, `ground`, `spawn`, `bounds`, `camera`. One file per map. Old modules re-export map 1 | no M2 check changes [R10] |
| M6-5 | Branches of a map must be equal in length up to the join | one meaning for `d` |
| M6-6 | Both pads of a gate may sit on the same side | protects Twin Gate Isle. Data already allows it |
| M6-7 | Two new oni: Tobi leaps gates, Kanabo breaks them | adopted from `ideas.md` [R14, R15] |
| M6-8 | Arashi has Tailwind (nearby oni x1.3, cap x1.5). Uzu has Tide Shell (regrows after 4 s without damage) | boss identity from known modifier types [R20, R21] |
| M6-9 | Ember Pass uses all four lords. Its last wave has two bosses and either leak loses | a finale for the last map |
| M6-10 | Difficulties retuned: Hard HP x1.4, Nightfall HP x1.8 and speed x1.1. Shrine HP 20, 15, 10. Replaces M4-13's HP factors. Reward factors stay | fits squads players really have [R7, R8, R18] |
| M6-11 | Omens: fixed per map and difficulty, shown before departure. Four built: Swift, Siege, Mending, Ironhide | rule changes, not only HP [R17, R21]. Fixed keeps tests stable |
| M6-12 | Nightfall does not change the lighting | art direction: every map is bright day [R6] |
| M6-13 | Unlock order: map 2 after map 1 Normal, map 3 after map 2 Normal. Derived from `progress.maps` | [R7, R11, R22] |
| M6-14 | Map reward factor x1.0, x1.15, x1.3 on koban, XP and iron | harder maps pay more [R19, R26] |
| M6-15 | Materials drop in fixed amounts. No chance, no crates | no odds to disclose, exact tests [R2 A2, R12] |
| M6-16 | Two gear slots: Weapon (damage) and Charm (range). Plain gear fits any ninja, element gear fits its element | small and readable [R24] |
| M6-17 | Gear stats are fixed. Temper +1 to +5 never fails. No rerolls | no second gacha [R24, R25] |
| M6-18 | Gear caps: +15% damage, +2.0 range. Gear never changes cooldown, traits or prices | stays inside M5's ladder [R8] |
| M6-19 | 40 gear pieces at most. No salvage, no selling, no third Forge tab | nothing to clear out [R9] |
| M6-20 | Gear changes in the lobby only. A placed unit keeps the gear it was placed with | same rule as the squad [R8] |
| M6-21 | Equip from the Forge anvil. The Ninjas detail shows slots and jumps to the Forge | one place to build and test |
| M6-22 | `WATER` and `LAVA` are normal-play refusals. `WRONG_ELEMENT`, `BAD_GEAR`, `BAD_SLOT` are forged | what a fair client can send [R4] |
| M6-23 | A6b: a ticket for a map the leader has not unlocked falls back to the highest unlocked map | never trust the ticket [R7] |

---

## 16. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default |
|---|---|---|
| 1 | Posts are visual only. Should the tower post add anything real, such as +1 range? | no. Tier already adds range |
| 2 | Is two lanes on the last map wanted, or should every map have one lane? | two lanes on Ember Pass |
| 3 | Omens fixed per map, or should the leader pick one of three as Anime Vanguards does? | fixed |
| 4 | Should Nightfall look like dusk? It would bend the "bright day" art rule | no lighting change |
| 5 | Should unlocks need every party member, or only the leader? | leader only, as M4 |
| 6 | Two gear slots or three? A third could hold a trait piece later | two |
| 7 | Should gear show on unit cards (a small mark)? | no. It shows in the Ninjas detail and the manage panel |
| 8 | Gate names on Ember Pass are plain (West, East, Last). Themed names instead? | plain |
| 9 | Is fixed material income right, or should bosses have a small bonus drop chance for excitement? | fixed only |
| 10 | Wave counts 14 and 15 make matches of 10 to 12.5 minutes. Is that too long for phones? | keep. Map 1 stays the short map |
| 11 | Should Hard and Nightfall first clears also give a fixed gear piece? | no. Koban and materials only |

---

## 17. Ideas for later

Out of M6 scope. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| Daily omen: one extra rotating omen on any map for bonus koban | a return reason from data that already exists |
| Leader picks one of three omens on Nightfall | player choice, the Anime Vanguards pattern [R21] |
| More omens: Horde (+20% oni), Lean Purse (wave bonuses halved), Thrice (an oni splits in two on death) | cheap variety from the same system |
| Challenge runs per map: one shrine point, or one element only | Kingdom Rush's Heroic and Iron modes [R17]. A badge per map |
| Salvage tab: break a gear piece for half its iron | needed only if the 40 cap ever bites |
| Third gear slot for trait pieces (burn time, slow strength) | depth for Epic and Legendary ninjas. Needs careful stun and slow limits |
| Set bonus for a matching Weapon and Charm | a small goal inside the forge |
| Posts with a map-specific tower look per element | more identity at Tier 4 |
| Dusk lighting for Nightfall as a setting | mood, if the owner relaxes the day rule |
| Wave preview strip showing lanes on Ember Pass | tells a team which branch is next. Pairs with the parked M2 idea |
| A fourth map with a lane that changes mid-match (a bridge falls on wave 8) | Kingdom Rush swaps paths late [R15] |
| Oni that swim: they leave the walkway and cross water in a straight line | a Bamboo Marsh twist that makes the banks matter |
| Gate traits by map: reed spikes, basalt braziers | pairs with the parked gate traits idea |
| Material exchange: 5 Pine Cord for 1 Marsh Reed | unsticks a player who dislikes one map |
| Mastery marks on the Mission card for a no-leak win | a reason to replay a cleared cell |
| The balance script in `scripts/`, reading the shared data | already parked twice. Three maps make it worth more |
