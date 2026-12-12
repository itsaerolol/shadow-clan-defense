# Shadow Clan Defense: v1 balance spec (first-timer targets, one price for starters, team limit)

Written 2026-12-12 by the design lead. Model: Fable. Every rule cites a source from section 1 or a file path. All numbers live in `src/shared/`. Tune there, never in logic.

The owner's targets:

1. Map 1 is won on the first try by a new player with the 4 starters, placed sensibly and upgraded a little, losing only a few shrine HP [G Q1].
2. Levels are forgiving early and ramp up over waves and maps [P G11].
3. Kaen, Soyo, Iwao and Shizuku all cost 200. Every new player owns them [P G4, G Q4].
4. Income up 25 to 35%. Default +30% [P G7].
5. One team limit of 30 per player. No per-ninja caps. A counter that is always on screen [G Q2, P G9].
6. Homura on map 1 is beatable by that squad [P G10].

**Read this first: the playtest had no working gates.** The Studio tester proved that stale scripts in `places/dev.rbxlx` emptied the gate list on map 1 (`src/server/Dev/M6Gates.luau:1` to `:6`: an old `Server.Main` called `Gates.setup` without the map data). So "too hard" (G3, G10, G11) was judged with every oni walking through both gates. This spec keeps the owner's targets. It does not soften bosses, waves or unit stats on that evidence. Step 1 of the work is to measure map 1 again with gates (section 6).

---

## 1. Sources

| Id | Source | Used for |
|---|---|---|
| P | `docs/playtest-1.md`, gripes G0 to G11 | what went wrong |
| G | `docs/v1-grill.md`, answers Q1 to Q16 | targets. They win over any spec |
| T | The Studio tester's finding, 2026-12-12, in `src/server/Dev/M6Gates.luau` (header and check "G8 stale") and the coordinator's note to this spec | the playtest ran with an empty gate list |
| W | `docs/design/world-pass-spec.md`, Amendment 1 | map 1 is now 245 studs with a loop. Posts and pads are cut |
| M2 | `docs/design/m2-spec.md` 7.6, 8, 13 | income, gates, the Load method, the reference build |
| M5 | `docs/design/m5-spec.md` 10, `docs/design/m5-balance-call.md` | B1 to B7, M5B-1 to M5B-11 |
| M6 | `docs/design/m6-spec.md` 7.2, 11, 13.7 | difficulties, `E / P`, B1 to B12 |
| L | `docs/testing.md`, "M5 balance log" and "M5 review M2" | what the old runs measured |
| D | `docs/decisions.md` A82, A84, A137, A148 | render budget: 900 draw calls, 500k triangles |
| C | Code: `src/shared/Units.luau`, `Config.luau`, `Oni.luau`, `Difficulties.luau`, `waves/*.luau`, `src/server/Match/Towers.luau:94`, `:190`, `Start.luau:72`, `src/shared/Squad.luau:16` | what exists |
| S | A match simulator written for this spec. A design aid, not in the repo, as m2-spec 13.1 and m6-spec 11.1 did. 0.1 s steps, real road geometry, ranges, gates and queues, splash, slow, the wheel, kill and wave income, leaks | every "predicted" number below |

### Gaps

- S is not the game. It has no shot travel time, no side offsets, no Tobi arc, and it counts Uzu's shell as flat HP. Its bot aims better than a person. Every prediction is an estimate until the runs in section 7 pass.
- S could not be checked against the owner's match: that match had no gates and the screenshot is one moment. With today's numbers and gates off, S's owner build loses on wave 12 with Homura at the shrine. That matches the owner's story, no more.
- The render cost of 30 ninjas a player is not measured. A148 measured 28 in all [D].

---

## 2. Did the gate bug touch earlier balance runs?

Checked against `docs/testing.md` and `src/server/Dev` [L, C].

| Run | Evidence in the log | Verdict |
|---|---|---|
| M2 acceptance, `gates` A10 to A14 | gate stops, breaks and rebuild pass in every full suite (291 and 298 of 298) | gates worked |
| M2 dry runs | "Outer Gate broken once" | gates worked |
| M5 B3, B4, 5 runs each (`m5balance5`) | gate damage listed by wave in every run, first break at wave 12 | gates worked. A gate cannot take damage with an empty gate list |
| M5 reference runs | run 1 "break 12". Runs 2 to 5 "no break" in the same Play session as B3 | gates worked in that session |
| M5 B5 | "Homura reaches a gate every time" | gates worked |
| M5 B2 (each new unit alone) and B6 (Hard, Level 25) | no gate line in the log. B6 reads "no break" | not proven either way. Same harness and session type as B3, so probably fine. Run both again |
| M6 P5 to P13 | P7 stops an oni at `d` 70.5 | gates worked |
| M6 B1 to B12 | not run yet (S14) | not affected |
| Owner playtest 1 | oni walk past two full-health gates [P G8] | **no gates** |

Why the suites were safe and the owner's Play was not: the harness plays the Rojo tree, where `Start.luau:72` passes the map data. The stale `Server.Main` sat in the saved place file and ran beside it. Which one ran last decided it.

Rule from now on (V2): a balance run counts only if check "G8 stale" (`M6Gates.luau`) passed in the same Play session and the run's log shows a non-empty gate list. The runner prints the gate count on its first line.

---

## 3. The owner build

Scripted builds buy the best order and stand on the best spots. The owner does neither [P G3]. So the balance rules gain a second bot.

`src/server/Dev/V1Balance.luau`, `Checks.runOwner(mapId, difficulty, opts)`. It plays through the real remotes, as `runBuild` does [L].

| Rule | Detail |
|---|---|
| Squad | the 4 starters at Level 1, no gear (squad S0, m6-spec 11.5), unless a rule names another squad |
| Spots | 30 spots spread evenly along the lane: `d` from 14 to (length - 8), sides alternating, 6 to 10 studs off the centre line, each passed through `Placement.check`. On Ember Pass: spread along each branch, then the tail, taking turns. Stored as `{ lane, d, side, off }` [W 2.10] |
| Order of spots | middle first, then the middle of each half, and so on. So at any moment the ninjas are spread along the whole road, as a new player's are |
| What it buys | every time it can afford a ninja and is under the team limit, it places the next of Kaen, Soyo, Iwao, Shizuku in turn at the next spot. If the next one is too dear it takes the next it can afford |
| Upgrades a little | every fourth purchase is an upgrade: the oldest ninja still at Tier 1 goes to Tier 2. It never buys Tier 3. At the team limit it only upgrades |
| Never sells | no sell, no move |
| Gates | rebuilds a broken gate when it can pay. Fortifies each gate once, the first time it is under half HP. Nothing more |
| Hands | one action, then a wait of 1.5 to 4.0 s, seeded |
| Votes | votes to start at 20 s. Never skips a wave |
| Seeds | 5 seeds per rule. A seed moves the spots by up to 3 studs along the lane and sets the waits |
| Output | state, wave, shrine HP, gate breaks and first break, time, ninjas placed, Tier 2 count, coins left, boss HP left on a loss, gate count |

A second form, `runOwner(..., { spend = 0.7 })`, stops buying once it has spent 70% of what it has earned. It stands for slow hands. It is the live margin test.

---

## 4. The new numbers

Three groups. Group A is what the owner asked for, by number. Group B follows from map 1's new road [W]. Group C is everything that stays, with the dials that may move after measuring.

### 4.1 Group A: asked for by the owner

**Ninjas** (`Units.luau`).

| Ninja | Element | Counters | Place cost | Was | Tier 1: damage, cooldown, range | Tier 2 / 3 / 4 cost |
|---|---|---|---|---|---|---|
| Kaen | Fire | Wind | **200** | 250 | 20, 0.90 s, 16 (22.2 a second) | 200 / 350 / 650, unchanged |
| Soyo | Wind | Earth | **200** | 300 | 8, 0.30 s, 14 (26.7 a second) | 250 / 400 / 700, unchanged |
| Iwao | Earth | Water | **200** | 400 | 26, 1.60 s, 15, splash 7 (16.3 a second, each oni hit) | 300 / 450 / 750, unchanged |
| Shizuku | Water | Fire | **200** | 350 | 12, 1.00 s, 18, slow 35% for 3 s (12 a second) | 250 / 400 / 650, unchanged |

- No stat changes. At one price the four are already close. S, owner build on map 1, Tier 1 only, each ninja taking each place in the buying order: damage dealt per coin spent is Kaen 7.4 to 8.3, Soyo 8.1, Iwao 7.5 to 9.3, Shizuku 5.0 to 5.2 plus her slow [S]. The old prices hid that: Iwao cost twice a Kaen.
- "Strong against the element it counters" is the wheel: x1.5 against the element it beats, x0.75 against the one that beats it (`Elements.luau`). Map 1 gives each starter its wave early: wave 1 Wind (Kaen), wave 2 Earth (Soyo), wave 3 Water (Iwao), wave 4 Fire (Shizuku). Those elements stay.
- The other 12 ninjas keep their costs and stats.
- The `cap` field is removed from all 16 rows [G Q2].
- `Units.STARTERS` is unchanged: every profile owns the four (m4-spec 6.8) [P G4].

**Income** (+30%, [P G7]).

| Thing | Was | Now | File |
|---|---|---|---|
| Gaki kill | 14 | **18** | `Oni.luau` |
| Kakeri kill | 10 | **13** | |
| Dozan kill | 60 | **78** | |
| Tobi kill | 12 | **16** | |
| Kanabo kill | 40 | **52** | |
| Mid boss reward (Gan on maps 1 and 3, Arashi on map 2) | 250 | **325** | `waves/*.luau` |
| Uzu on Ember Pass, wave 10 | 300 | **390** | |
| Wave bonus, Crow Pine Pass | 60, 70, 80, 90, 100, 150, 120, 130, 140, 150, 160, 0 | **80, 90, 105, 115, 130, 195, 155, 170, 180, 195, 210, 0** | |
| Wave bonus, Bamboo Marsh | 60, 70, 80, 90, 100, 110, 160, 120, 130, 140, 150, 160, 170, 0 | **80, 90, 105, 115, 130, 145, 210, 155, 170, 180, 195, 210, 220, 0** | |
| Wave bonus, Ember Pass | 60, 70, 80, 90, 150, 100, 110, 120, 130, 180, 140, 150, 160, 170, 0 | **80, 90, 105, 115, 195, 130, 145, 155, 170, 235, 180, 195, 210, 220, 0** | |
| `START_COINS` | 500 | **650** | `Config.luau` |
| Early call, sell refund, co-op shares | | unchanged | |

Bonuses are the old value x 1.3, rounded to 5. Map 1 solo over a full match: 650 start + 6,262 kills + 325 Gan + 1,625 bonuses = **8,862 coins**, was 6,840. That is +29.6%.

Start coins 650 places three starters before wave 1. The dial is 800, which places all four (section 6).

**Team limit** [G Q2, P G9].

| Key | Was | Now |
|---|---|---|
| `Config.CAPS.total` (by team size) | 14, 10, 8, 7 | removed |
| `Config.TEAM_LIMIT` | none | **30** per player, at every team size |
| Per-ninja `cap` | 6, 4, 3, 2 or 1 | removed. `Towers.luau:190` and the `UNIT_CAP` code go |
| Server refusal | `UNIT_CAP`, `TEAM_CAP` toasts | one code, `TEAM_FULL`. The client never sends a place request at the limit, so the toast is a fallback only |

The counter, in the match HUD:

| Rule | Detail |
|---|---|
| What | a small chip: the ninja mark and "12 / 30". Always on screen from the start vote to the results |
| Where | left of the coin count, above the hotbar. Not a button. 24 du tall, text 14 du, 60% weight of the coin count |
| Source | the player attribute `UnitCount` (exists, m2-spec 11) and `Config.TEAM_LIMIT` |
| 27 to 29 | the numbers turn amber |
| At 30 | the chip turns red and glows: one pulse of 0.6 s, then a steady red glow. Reduce motion: steady red, no pulse. The hotbar cards dim and their price line reads "Team full". Selling a ninja clears it at once |
| No surprise | no toast is the first sign of the limit [G Q2] |
| Removed | "n / cap" on the hotbar card (`Deploy.client.luau:784`) and "Field limit" in the Ninjas panel (`Ninjas.luau:470`) |

Render: A148 measured 28 ninjas in all, at 764 to 875 draw calls [D]. Solo at 30 is the same count. A team of 4 can now field 120. Check VP1 (section 7) decides. Order of savings if it fails: unit marks only within 60 studs (A148's parked saving, about 97 calls per 28 marks), far ninjas lose cloth pieces, then a limit by team size, which needs the owner's yes because it changes his number.

### 4.2 Group B: follows from the map 1 loop

Map 1 is 245 studs, was 205. Outer Gate `d` 85, Inner Gate `d` 205 [W 2.7].

| Thing | Was | Now | Why |
|---|---|---|---|
| Map 1 wave timers | 45, 45, 45, 50, 50, 75, 50, 50, 55, 55, 60, none | **50, 50, 50, 55, 55, 85, 55, 55, 60, 60, 65, none** | a Gaki walks the lane in 35 s, was 29. Gan walks it in 70 s |
| Map 1 counts, elements, gaps, delays | | unchanged | the walk to the first gate is still 12 s |
| Map 1 expected length | 8 to 10 min | 10 to 11.5 min | S: 10 to 12 min of waves for the owner build |

### 4.3 Group C: stays, until measured

| Thing | Value today, kept | File |
|---|---|---|
| Wave HP scale, Crow Pine Pass | 1.00, 1.05, 1.10, 1.20, 1.30, 1.45, 1.60, 1.80, 2.00, 2.20, 2.50, 2.80 | `waves/crow_pine_pass.luau` |
| Wave HP scale, Bamboo Marsh | 1.00, 1.05, 1.15, 1.25, 1.35, 1.50, 1.60, 1.80, 2.00, 2.20, 2.45, 2.70, 3.00, 3.40 | `waves/bamboo_marsh.luau` |
| Wave HP scale, Ember Pass | 1.00, 1.00, 1.05, 1.10, 1.20, 1.30, 1.45, 1.60, 1.75, 1.95, 2.15, 2.40, 2.65, 2.85, 3.30 | `waves/ember_pass.luau` |
| Difficulty HP factor | Normal 1.0, Hard 1.4, Nightfall 1.8 (speed 1.1). Shrine 20, 15, 10 | `Difficulties.luau` |
| Boss HP, map 1 | Gan 1,600. **Homura 3,600** | wave rows |
| Boss HP, map 2 | Arashi 2,000. Uzu 4,200, shell 600 | |
| Boss HP, map 3 | Gan 1,400. Uzu 2,400, shell 400. Homura 3,600 and Arashi 2,600 | |
| Oni HP and speed | Gaki 50, Kakeri 30, Dozan 320, Tobi 40, Kanabo 220 | `Oni.luau` |
| Gate HP and prices | as m2-spec 8.1 and the map files | |

The wave HP curve per map and difficulty is the scale row x the oni's HP x the difficulty factor. Example, map 1 wave 12 Gaki: 50 x 2.80 = 140 on Normal, 196 on Hard, 252 on Nightfall.

### 4.4 What S predicts for these numbers

Owner build, squad S0, gates working, 5 seeds each. "Slower" means every ninja fires that much slower. It stands for worse spots and late buys, as m2-spec 13.3 used it [M2].

| Cell | Full speed | 15% slower | 30% slower | 60% slower |
|---|---|---|---|---|
| Today's numbers, old lane, cap 14, gates on | lost 5 of 5 on wave 12, Homura at the shrine with about 790 HP | | | |
| The same, gates off (the playtest) | lost 5 of 5 on wave 12, about 1,460 HP | | | |
| Map 1, this spec, start 650 | won 5 of 5, shrine 20 | | won 5 of 5, one run at shrine 10 (Gan leaked) | won 2 of 5 |
| Map 1, this spec, start 800 | won 5 of 5, shrine 20 | | won 5 of 5, shrine 20 | won 4 of 5 |
| Map 1, Hard | won 3 of 5 | | lost 5 of 5 | |
| Bamboo Marsh | won 5 of 5, shrine 20, 4 or 5 gate breaks | won 3 of 5 | lost 5 of 5 on wave 14, Uzu | |
| Ember Pass | lost 5 of 5 on wave 15, bosses under 900 HP | lost 5 of 5, four of them on waves 10 to 11 | lost 5 of 5 on waves 10 to 11 | |

Reading it:

- The owner's five asks and the loop carry map 1 with no boss or wave change. Homura at 3,600 falls to 30 starters with about ten at Tier 2.
- In S, working gates alone do not save a 14 ninja owner build on today's prices. The limit and the prices are the fix. Step 1 measures that live.
- The ramp is already there: map 1 has 30 to 60% to spare, Bamboo Marsh about 15%, Ember Pass none for a Level 1 squad. Hard on map 1 is a coin flip for a first-timer's build. That is "forgiving early, pressure later" [P G11, G Q1].
- Losses are cliffs. Every loss above is a final boss walking in with the shrine at 20. Shrine HP rarely drops by "a few". The pass rule of 16 of 20 is easy to meet when the run is won. The risk to watch is the boss, not the trickle. The first shrine-side dial is in section 6.
- A careless build still loses: 5 ninjas, no upgrades, loses map 1 on waves 9 to 11 [S]. m2-spec's "a careless one loses in the last third" holds.

---

## 5. Squad rule and other knock-ons

| Thing | Today | After |
|---|---|---|
| `Squad.luau:16` starter rule: a squad needs a ninja that costs `START_COINS` or less | 500 | follows `START_COINS`, so 650. Jinari, Mizore, Noroshi and Tsumuji (550 to 600) now count. The string builds itself (`Strings.luau:6`) |
| Ninjas panel price line | "Place 250. Tier 2 for 200. Field limit 6" | "Place 200. Tier 2 for 200." |
| m5-spec 10.3 rail "no new unit beats Kaen on one target per coin by more than 10%" | Tsubute 11.9 against Kaen 12.8 coins per DPS at Tier 4: 7% | Kaen is 1,400 for 113.3: 12.4. Tsubute is 4% better. Still passes |
| Rares against starters at Tier 1 | Sazanami 10.2 coins per pack DPS against Iwao 9.8 | Iwao is 4.9. Starters are now the best value per coin. Rares, Epics and Legendaries are the best value per slot, and slots are what the team limit makes scarce. That is the new reason to field them (V9) |
| m6-spec 11.5 `E / P` table | `E` 1.00 means map 1 Normal with today's economy | the table keeps its shape. Every cell gets easier by the same income and prices, and map 1 also by the loop. B10 is the guard: see section 8 |

---

## 6. Order of work and dials

Nothing in group C moves before step 1 is recorded.

| Step | Do | Record |
|---|---|---|
| 1 | **Measure map 1 again with gates, on today's numbers.** After "G8 stale" passes: the owner build 5 times, the reference build, B3, B4, B6. Old lane, cap 14, start 500 | wins, wave, shrine, breaks, Homura HP left. This is the true "before" |
| 2 | Apply group A on the old lane. Owner build 5 times | the same |
| 3 | Map 1 loop lands (world stream A, merge 1). Apply group B. Run rules V-B1 to V-B4 | section 7 |
| 4 | Only if a rule fails: turn one dial, in the order below, and run that rule again | old and new value in `docs/testing.md` |
| 5 | Maps 2 and 3 and Hard: V-B5 to V-B9, then M6's cells (section 8) | |

Dials, map 1 Normal too hard (V-B1 or V-B2 fails), in order:

| # | Dial | From | To |
|---|---|---|---|
| 1 | `START_COINS` | 650 | 800: one of each starter before wave 1 |
| 2 | Homura HP on map 1 | 3,600 | 3,200 (m2-spec 13.5's own first dial) |
| 3 | Gan HP on map 1 | 1,600 | 1,400 |
| 4 | Map 1 HP scale, waves 1 to 4 | 1.00, 1.05, 1.10, 1.20 | 0.85, 0.95, 1.05, 1.15 |
| 5 | Shrine HP on Normal | 20 | 25: more oni leak without ending the run (m2-spec 13.5) |

Dials, the other way:

| Sign | Dial |
|---|---|
| Map 1 Normal is a walkover even for the careless build (V-B4 wins) | map 1 HP scale, waves 9 to 12: 2.00, 2.20, 2.50, 2.80 to 2.10, 2.40, 2.75, 3.10 |
| The owner build wins map 1 Hard 5 of 5 with a full shrine (V-B8) | Hard HP 1.4 to 1.5, then 1.6. Nightfall 1.8 to 2.0 with it. This is M6 B10's own rule |
| Bamboo Marsh is lost at Uzu by every owner build (V-B5 under 2 of 5) | Uzu 4,200 to 3,600 |
| Ember Pass is lost before wave 8 (V-B6) | Gan 1,400 to 1,200 (m6-spec 11.7), then waves 1 and 2 scale 1.00 to 0.90 and 0.95 |
| Everyone stands inside the map 1 loop and nothing else works | the Knot Pine keep-out 4.5 to 6 [W 2.8] |
| One starter does most of the damage per coin (over 1.3 times another, Shizuku aside) | that starter's Tier 1 damage, by 10% steps |

Never a dial: the 200 price, the +30%, the limit of 30. They are the owner's numbers.

---

## 7. Pass rules

Solo unless said. `timeScale` 4, then V-B1 once at 1 for the pace record. Every run prints its gate count (V2).

| Id | Run | Pass when |
|---|---|---|
| V-B1 | Map 1 Normal, owner build, S0, 5 seeds | **Won 5 of 5. Shrine 16 of 20 or more in every run** [G Q1]. Homura dies in every run [P G10] |
| V-B2 | Map 1 Normal, owner build with `spend = 0.7`, 5 seeds | Won 4 of 5 or more. This is the room for slow hands |
| V-B3 | Map 1 Normal, forgiving start: any V-B1 run | no shrine HP lost in waves 1 to 5. No gate break in waves 1 to 3 [P G11] |
| V-B4 | Map 1 Normal, careless: 5 ninjas, no upgrades, no gate pay | Lost, on wave 8 or later |
| V-B5 | Bamboo Marsh Normal, owner build, S0, 5 seeds | Won 3 of 5 or more. A gate breaks in at least 3 runs. No loss before wave 10 |
| V-B6 | Ember Pass Normal, owner build, S0, 5 seeds | no loss before wave 8. Won 3 of 5 or fewer: Level 1 starters are not enough here |
| V-B7 | Ember Pass Normal, owner build, squad S1 (starters Level 5, Iron Kunai) | Won 4 of 5 or more |
| V-B8 | Map 1 Hard, owner build, S0, 5 seeds | Won 3 of 5 or fewer, or every win has a broken gate. If it wins 5 of 5 clean, turn the Hard dial |
| V-B9 | Map 1 Hard, owner build, squad S2 | Won 4 of 5 or more |
| V-B10 | Even starters: V-B1's five runs plus five with the buying order turned by one | damage per coin spent, Tier 1 ninjas only: Kaen, Soyo and Iwao within 30% of each other. Shizuku at half or more of the best |
| V-B11 | Scripted builds on map 1 Normal: reference, Hinowa-led, Rare-led, 5 runs each | Won 5 of 5 with the shrine at 20. No gate break before wave 12 |
| V-B12 | Income | a full map 1 match pays 8,862 coins solo, within 1%. Each kill and bonus matches 4.1 |
| V-T1 | Team limit | the 30th ninja places. The 31st is not sent by the client and is refused `TEAM_FULL` by the server through the dev hook. 30 Kaen place: no per-ninja cap. Sell one: 30 / 30 turns to 29 / 30 at once |
| V-T2 | Counter, captures at 667 x 375 and 1920 x 1080 | always visible. Amber at 27. Red glow at 30. Reduce motion: no pulse. Hotbar cards read "Team full". Inside the safe area, clear of the thumb reserves |
| VP1 | Render, A148's method, viewport 666 x 353, map 1: solo 30 ninjas at Tier 4 with 60 oni. Then a team of 4 with 30 each at Tier 2 and 45 oni | 900 draw calls or fewer and 500k triangles or fewer in both. If the team run fails, apply the savings of 4.1 in order and say so in `docs/waiting-on-you.md` |

The ramp, in one line: the owner build wins map 1 every time, Bamboo Marsh most times, Ember Pass rarely until its ninjas have levels, and Hard rarely until its squad has grown.

---

## 8. Decisions and tests that change

| Old | What it said | Now |
|---|---|---|
| m2-spec 7.6, 13 | start 500, income 6,840, Load table | start 650, income 8,862. The Load table is history. V-B rules replace A23 as map 1's accept line |
| m2-spec 9.4, `CAPS` | 14, 10, 8, 7 ninjas a player. Per-ninja caps | one limit of 30 |
| M2 A-tests and any check that asserts a price, a cap, a reward, a bonus or `START_COINS` | literal numbers | read the value from `src/shared`. List each changed check in the commit |
| m2-spec 8.2, 8.3 | pads | cut [W 3.5.1]. The reference runner pays gates through `GateAction` |
| M5 B1 | the suite passes with the four starters at Level 1 | same rule, new numbers |
| M5 B2 | each new unit alone at Tier 1 leaks by wave 4 | run again under V2. With 650 coins a lone 600 unit still stands alone. Same rule |
| M5 B3 | Hinowa-led: Won, a gate took damage, no break before wave 12 | V-B11. "A gate took damage" is dropped: a richer build may hold the oni off the gate |
| M5 B4 | Rare-led: Won with shrine 15 or more | V-B11 |
| M5 B5, M5B-8 | Homura reaches the Outer Gate every run. Kaen-led kills him faster than Hinowa-led | keep the second half. "Reaches a gate" is dropped. Record his kill time and where he died |
| M5 B6 | Commons at Level 25 with 5 stars, Hard: Won | same. Run again under V2 |
| M5 B7 table | coins per Ref with old prices | reprint from `balancePrint`. The rail still passes (section 5) |
| M5B-1 | no value in `src/shared` changes | superseded for prices, rewards, bonuses, start coins and caps |
| M5B-6 | `START_COINS` stays | superseded: 650 |
| M5B-9 | reliable means 5 of 5 | kept, and used by V-B1 |
| M5B-11 | both scripts end one step short on 6,840 income | both now finish. Check that the last step is bought |
| m5 N5 | a squad of four Legendaries plus Noroshi is refused `NO_STARTER` | Noroshi costs 600, so that squad now saves. The test uses the four Legendaries alone |
| M6 B1 | map 1 Normal, S0, reference build: Won | V-B1 and V-B11 |
| M6 B2 | Bamboo Marsh Normal, S0: Won, 10 to 11.5 min, a gate took damage | V-B5 for the owner build. Reference build: Won 5 of 5. Time band read again after the first run |
| M6 B3 | Ember Pass Normal, S1: Won, a gate fortified | V-B7 for the owner build. Reference build S1: Won |
| M6 B4 to B9 | Hard and Nightfall cells with squads S2 to S5 | same squads and rules. Run after the Hard dial of V-B8 is settled |
| M6 B10 | S0 on map 1 Hard loses, or wins hurt. Else raise Hard HP | kept. V-B8 is its owner build form |
| M6 B11 | four players, Ember Pass, reference build: Won, oni never above 60 | same. Add VP1's team run |
| M6 B12 | careless on Bamboo Marsh loses after wave 8 | same. V-B4 is its map 1 twin |
| m6-spec 11.6 "Map 1 Normal does not move" | every M2, M4, M5 check passes unchanged | superseded. Map 1 moves by the owner's order |
| m6-spec 8, S9, T1 to T5 | posts | dropped [G Q11] |
| `Config.PERF.maxOniBars` | 20 | removed [W 3.7.1] |

---

## 9. Build notes

One branch, "balance", beside the three world streams [W 6]. It owns `src/shared/Units.luau`, `Oni.luau`, `waves/*.luau`, `Difficulties.luau`, the `START_COINS`, `TEAM_LIMIT` and `CAPS` lines of `Config.luau`, `src/server/Match/Towers.luau` (caps only), the counter in `src/client/match/Deploy.client.luau` and `Hud.client.luau`, `src/ui/panels/Ninjas.luau` (one line), `src/server/Dev/V1Balance.luau` (new) and `M5Balance.luau`. It shares `Config.luau` with the world streams by block.

| Slice | Do | Checks |
|---|---|---|
| V1 | the owner build bot and the gate-count line. Step 1's runs on today's numbers | results in `docs/testing.md` |
| V2 | group A: prices, caps out, limit 30, income, start coins. Literal numbers out of old checks | V-B12, V-T1, regression |
| V3 | the counter | V-T2 |
| V4 | after world merge 1: group B, then V-B1 to V-B4, V-B10, V-B11 | |
| V5 | with S14: V-B5 to V-B9, VP1, M6 B2 to B12 | |

---

## 10. Decisions

For the orchestrator to copy into `decisions.md`. V3 to V6 are the owner's words. The rest are **Auto**.

| Id | Decision | Why | Source |
|---|---|---|---|
| V1 | No boss, wave HP or ninja stat changes on the evidence of playtest 1. Map 1 is measured again with working gates first | the playtest had an empty gate list, so it could not judge difficulty. Buffing on it would overshoot | [T], [P G8] |
| V2 | A balance run counts only when "G8 stale" passed in that session and the run printed a gate count above 0 | the bug was silent. Old M5 runs are safe only because their logs happen to show gate damage | [T], [L], section 2 |
| V3 | Kaen, Soyo, Iwao and Shizuku cost 200 to place | the owner's number | [G Q4], [P G4] |
| V4 | Kill rewards, boss rewards and wave bonuses rise 30%, rounded. `START_COINS` 650 | the owner asked for 25 to 35%. 30% is the stated default | [P G7], [G defaults] |
| V5 | One limit, `Config.TEAM_LIMIT = 30` per player at every team size. Per-ninja caps and `CAPS.total` are removed | the owner's answer | [G Q2], [P G9] |
| V6 | A "placed / 30" chip is always on screen. Amber from 27, red glow at 30, cards read "Team full". No toast as the first sign | the owner's answer | [G Q2] |
| V7 | The starters keep their stats and their own upgrade prices | at one price they are within about 25% of each other in damage per coin, with Shizuku lower for her slow. Fewer moved numbers, fewer broken checks | [S], section 4.1 |
| V8 | The balance rules gain an owner build: spread along the road, buys in turn, upgrades every fourth buy to Tier 2, never sells | scripted builds passed while the owner lost. Rules must test how a first-timer plays | [P G3, G10], section 3 |
| V9 | Starters are the best value per coin. Higher rarities are the best value per slot | with a team limit and no caps, slots are the scarce thing late in a match | section 5 |
| V10 | Map 1's pass line is the owner build winning 5 of 5 with the shrine at 16 or more, and 4 of 5 when it spends only 70% | the owner's target, plus room for slow hands | [G Q1], section 7 |
| V11 | Map 1 wave timers rise 5 s, and 10 s on Gan's wave. Nothing else in map 1's waves changes | the lane is 40 studs longer | [W 2.8] |
| V12 | The ramp is carried by the maps and difficulties as they are: map 1 easy, Bamboo Marsh most times, Ember Pass needs levels, Hard needs a grown squad | S shows that spread already. The owner asked for pressure from map 2 and the harder modes | [S], [G Q1], [P G11] |
| V13 | Dials turn one at a time, in a fixed order, only after a rule fails. The 200 price, +30% and the limit of 30 are never dials | the owner's numbers stay. Everything else is measured | section 6 |
| V14 | The squad starter rule follows `START_COINS` (650) | it means "a ninja you can afford at the start". The code already reads the key | `Squad.luau:16` |
| V15 | If a team of 4 at 30 each fails the render line, savings come first and a limit by team size last, with the owner's yes | the owner said 30 a player. A148 measured 28 in all | [D A148], section 4.1 |
| V16 | M5's "a gate took damage" and "Homura reaches a gate" clauses are dropped | they measured a poorer economy. A richer build may never let the oni touch a gate | [M5], section 8 |

---

## 11. Open questions

Work does not wait. Each has a default above.

| # | Question for the owner | Default |
|---|---|---|
| 1 | Start coins: 650 places three starters before wave 1. 800 places all four | 650. 800 is the first dial if map 1 is still too hard with gates |
| 2 | A team of 4 could field 120 ninjas. If phones cannot draw that, may the limit drop with team size (for example 30, 20, 15, 12)? | no change until VP1 says so |
| 3 | A loss is nearly always the last boss walking in with the shrine untouched. Do you want leaks to bite sooner and bosses to be less final? | no change. Shrine 25 is dial 5 |

## 12. Ideas for later

| Idea | Why it might be worth it |
|---|---|
| The simulator in `scripts/`, fed from `src/shared` | every later number change could be screened before a 30 minute Studio run |
| Seeded live runs | "5 of 5" would mean the same five matches each time (already in `ideas.md` from M5) |
| A final boss that takes shrine HP per second at the shrine, not all of it at once | turns the cliff into a fight at the door |
| The counter shows the squad's element mix as four small ticks | teaches a balanced squad without a tutorial |
| A "first match" wave 1 with one oni of each element, slow | shows the wheel before it matters |
