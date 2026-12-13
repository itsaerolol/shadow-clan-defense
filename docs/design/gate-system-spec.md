# Shadow Clan Defense: gate system spec (a gate roster, free placement on the road)

Status: build-ready. Written 2026-12-13 for owner decision GT-1 (`docs/decisions.md`).
Scope: gates become a collection as big as the ninja roster. Players call for gates on the same scrolls, level them, bring a rack of them into a match, and place them anywhere on the road.
Not in scope: new maps, new oni, the koban packs themselves (the Market's work; section 9.5 covers what they mean for gate calls), the first-match tutorial itself (TU-1 has its own spec; section 12.4 gives it two lines).

How to read: **[Rn]** points at section 1. "Today" means the code on `main` at commit `3facb5d`. Sizes are du (`ui-system.md` 1.1). 1920x1080 is `s` 1.5. 667x375 is `s` 0.893.

---

## 0. What changes

| Today | After this spec |
|---|---|
| 2 or 3 gates per map, fixed in the map file | no preset gates. Players place their own |
| One kind of gate | 17 gates: 1 plain starter and 16 element gates (4 elements x 4 rarities) |
| Nothing to collect | gates are called on the Recruit panel's GATES tab: same scrolls, koban, rarities and ODDS sheet as ninjas [O2] |
| Gates are free | the first gate you place each match is free. The rest cost coins |
| Tap a gate: fortify, repair, rebuild | the same, plus RECALL, and the gate's power line |
| A gate is a wall | a gate is a wall with an element and a power: fire burns oni that hit it, water slows them [O1] |
| Any number the map says | 2 gates on the road per player at the start, up to 4 through upgrades [O3] |
| Map 1: a new player loses the Outer Gate in wave 1 because no mid-road ninja reaches it | the ghost starts at the spot most of your ninjas reach, and says how many reach it |

What does not change: oni still walk by distance `d` and never pick a way. A gate never reroutes them. Rows, stop distance, gate hits, Tobi's leap, Kanabo, the Siege omen, Stout Gates training and the fortify ladder (5 levels, x1.4 prices, repair after level 5, rebuild x1.25) all stay as they are (`m2-spec.md` 8, `m6-spec.md` 6).

### Owner answers this spec is built on

| Id | Answer (2026-12-13) |
|---|---|
| O1 | Each gate has an element and a power. Rarer gates have stronger powers |
| O2 | Gates are obtained the same way as ninjas: same scrolls, koban, rarities and odds screen, on a separate gate tab. Everyone starts with one plain gate |
| O3 | A player starts able to have 2 gates on the road at once and can earn up to 4 through upgrades. A broken gate can be rebuilt for coins |
| O4 | The 80 ninja cap is the whole field. Each player still places at most 30 |
| O5 | "Make them as big as heroes. Place them anywhere on the path yourself, not just preset areas. Don't let this idea sit forever" (GT-1) |
| O6 | The shop will sell koban packs for Robux, and koban buys scrolls. So gate calls are paid random items: odds as percentages must be shown, and the paid path is hidden where PolicyService restricts it, failing closed |

---

## 1. References

Project files were opened for this spec. Other games are cited from memory and were **not re-read today**: only their shape is used, never a number.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/design/m2-spec.md` 6.2, 8, 9 | stop rows, fortify ladder, rebuild rule, "rebuild is never the cheap heal", co-op HP scale |
| R2 | `docs/design/world-pass-spec.md` 2.6, 3.5 to 3.5.3 | crossing and loop rules, the gate as a tap target, the gate panel, gate motion per state |
| R3 | `docs/design/m5-spec.md` 5, 6, 7, 8, 9, 11 | stars and copies, scrolls, odds tables, guarantees, ODDS sheet and policy table, squad rules, panel taps, call flow |
| R4 | `docs/design/m6-spec.md` 5.2, 6, 9.2 | lane gates and the shared Last Gate, Tobi and Kanabo, Iron Sand and map materials |
| R5 | `docs/design/v1-balance-spec.md` 4, 7 | map 1 targets V-B1 to V-B3, income, team limit chip, VP1 render budget |
| R6 | `docs/design/ui-system.md` 1.1, 4.1 to 4.3, 4.5 to 4.7, 5, 7.4 | du and scale, hotbar and placement cluster, thumb reserves, 50 du targets, Ninjas and Recruit layouts, kit rules |
| R7 | `docs/design/art-direction.md` 2.4, 3.4 | gate recipe, three tones, no bare box |
| R8 | `src/server/Match/Gates.luau`, `GateRequests.luau`, `Enemies.luau`, `Map.luau` | what exists: `stopAt`, queue rows, `damage`, `fortify`, `rebuildDone`, gate attributes |
| R9 | `src/shared/Road.luau`, `Placement.luau`, `maps/*.luau`, `Config.luau` | `Road.nearest`, `Road.pose`, lane samples, the 5 stud no-ninja corridor, `GATE_STOP`, `ROAD.crossGateClear` |
| R10 | `src/shared/Recruit.luau`, `Rarity.luau`, `Squad.luau`, `Units.luau`, `Training.luau`, `Shop.luau` | roll tables, `percentList`, copies per star, squad validate and repair, Stout Gates, `PAID_KOBAN = false` |
| R11 | `src/server/Core/Profile/Template.luau`, `Schema.luau` | add-only schema, `reconcile` fills missing fields, caps on lists |
| R12 | `docs/testing.md` 1, 2 | Studio MCP limits, the `DevChecks` bridge, multi-client runs |
| R13 | `docs/decisions.md` GT-1, PF-1, A167, A328; `docs/waiting-on-you.md`; `docs/v1-grill.md` Q1 to Q3 | owner direction, whole-price gate payment, the map 1 wave 1 problem |
| R14 | `docs/ref-sheets/b_tower_00.jpg`, `b_gar_00.jpg`; `docs/01-teardown.md` rows 1:40 to 2:58 | the ad loop: a ground pad shows where a build goes before coins land, walls carry a green HP bar, bosses stop and hit walls |
| R15 | `docs/04-aether-teardown.md` 5, 7; frames `v1b_0658_placement_ghost.jpg`, `v2_0236_invalid_placement_red.jpg`, `v1a_0139_summon_panel.jpg`, `v1a_0206_towers_list.jpg` | ghost and red invalid state, Place and Cancel cluster, summon panel with a worded rates button, roster grid with a detail card |
| R16 | `docs/07-bad-north-map-teardown.md` 5.5, 5.7 | every choice answers "should I go here" without a click. Your force is always on screen |

### Roblox platform

| Id | Source | What it informed |
|---|---|---|
| R17 | Paid random items policy and PolicyService, as read for `m5-spec.md` [R13, R14 there] on 2026-12-11 | every outcome with a percentage, total 100%, shown before the spend, a worded button, guarantees explained, odds follow the player's state, `ArePaidRandomItemsRestricted` |

### Other games (recalled, not re-read)

| Id | Game | The shape taken |
|---|---|---|
| R18 | Bloons TD 6, road items | a thing that only goes on the track snaps to the track. The ghost is red off it |
| R19 | Plants vs. Zombies, Wall-nut | a cheap blocker whose only job is time. Its look shows damage in steps. Planting beside your shooters is the whole skill |
| R20 | Kingdom Rush, barracks rally point | the player picks the hold point on the road, inside reach of the towers |
| R21 | Arknights, Defenders | blockers are collected by the same rolls as attackers, with rarities and published rates, and brought in a squad with a deploy limit |
| R22 | Orcs Must Die, barricades | a small fixed count of barricades. Placement is the decision, not the number |
| R23 | Dungeon Defenders, blockades | barriers are repaired and upgraded mid fight for match currency. Elemental ones hurt what hits them |
| R24 | They Are Billions, walls and gates | a broken wall is rubble that blocks nothing and costs more to bring back than to keep up |

### Gaps

- No reference game was found where blockers are free-placed on a winding lane with loops and merges. Section 5 is ours and is the part to test hardest.
- R18 to R24 were not opened today. If a builder wants a number from one, read it first.
- The policy pages were not re-read today. Koban will be sold for Robux [O6], so the policy applies in full. Section 9.4 is written to the M5 reading of it [R17]. The builder of S3 re-reads the live page and `get_best_practices(query: "paid random")` before writing the call handler, and reports any rule 9.4 misses.
- Phone frame rate with 80 ninjas, 45 oni and 8 gates is not measured. Test GT-40 measures it.

---

## 2. Names

| Thing | Name on screen | In code |
|---|---|---|
| The collection | GATES | `GateRoster` |
| What you bring to a match | GATE RACK (3 slots) | `gates.rack` |
| How many you may have on the road | GATE POSTS (2 to 4) | `gates.posts` |
| The starter | Clan Gate | `clan_gate` |
| In-match upgrade | FORTIFY, Level 0 to 5 (unchanged) | `level` |
| Lobby upgrade | REINFORCE, Grade 1 to 10 | `grade` |
| Copies | stars, 0 to 5 (as ninjas) | `stars`, `copies` |
| Take a gate back | RECALL (the ninja word, `ui-system.md` 4.3) | `recall` |
| A gate's special effect | its power | `power` |

"Grade" is used so a gate never shows two different things called Level.

---

## 3. The roster

17 gates. One plain starter, then four per element, one per rarity, the same grid as the ninjas [R3 3.1, O1].

### 3.1 Elements

| Element | Job | Takes x0.75 from | Takes x1.5 from |
|---|---|---|---|
| Earth | holds longest | Earth oni | Wind oni |
| Fire | hurts what hits it | Fire oni | Water oni |
| Water | slows and soaks | Water oni | Fire oni |
| Wind | pushes back | Wind oni | Earth oni |
| none (Clan Gate) | plain | | |

Gates use the same element rule as ninjas (`Elements.luau`, EL-1): elements are opposed pairs, never a loop. An oni of the opposite element hits for 1.5x, an oni of the gate's own element for 0.75x, any other for 1x. A new element arrives with its pair. The Clan Map already shows each island's oni elements, so the rack is a real choice before departure [R16].

### 3.2 The rows

`cost` is coins to place. `hp` is max HP at Level 0. `add` is max HP per fortify level. `fortify` is the first fortify price (then x1.4, rounded to 10, 5 levels). `rebuild` is the first rebuild price (then x1.25). Power numbers are "Level 0 to Level 5", straight line between, rounded to the unit shown.

| id | Name | Element | Rarity | cost | hp | add | fortify | rebuild | Power |
|---|---|---|---|---|---|---|---|---|---|
| `clan_gate` | Clan Gate | none | Common | 150 | 300 | 100 | 250 | 300 | none |
| `stake_wall` | Stake Wall | Earth | Common | 200 | 380 | 120 | 250 | 300 | Guard: every hit deals 1 less |
| `stone_bar` | Stone Bar | Earth | Rare | 350 | 460 | 150 | 300 | 380 | Guard 2 to 3 |
| `bulwark` | Bulwark | Earth | Epic | 550 | 540 | 180 | 350 | 450 | Guard 2 to 4. Mend: heals 4 to 10 HP a second after 3 s with no hit |
| `mountain_gate` | Mountain Gate | Earth | Legendary | 850 | 700 | 230 | 420 | 560 | Guard 3 to 5. Last Stand: when it breaks, every oni at it is stunned 2.0 to 3.5 s |
| `brazier_fence` | Brazier Fence | Fire | Common | 200 | 280 | 90 | 250 | 300 | Burn: oni that hit it burn for 5 to 15 a second, 2 s |
| `spike_gate` | Spike Gate | Fire | Rare | 350 | 340 | 110 | 300 | 380 | Thorns: each hit on it deals 3 to 8 back |
| `forge_gate` | Forge Gate | Fire | Epic | 550 | 400 | 130 | 350 | 450 | Burn 8 to 20. Thorns 3 to 8 |
| `dragon_kiln` | Dragon Kiln | Fire | Legendary | 850 | 520 | 170 | 420 | 560 | Burn 10 to 24. Flare: every 6 s, 40 to 120 to every oni at it |
| `reed_weir` | Reed Weir | Water | Common | 200 | 280 | 90 | 250 | 300 | Slow: oni within 12 studs before it move 20 to 35% slower, and for 3 s after |
| `fog_gate` | Fog Gate | Water | Rare | 350 | 340 | 110 | 300 | 380 | Slow 25 to 40%. Soak: oni at it take 6 to 12% more damage |
| `tide_lock` | Tide Lock | Water | Epic | 550 | 400 | 130 | 350 | 450 | Slow 30 to 45%. Soak 10 to 18% |
| `stillwater_gate` | Stillwater Gate | Water | Legendary | 850 | 520 | 170 | 420 | 560 | Slow 35 to 50%. Soak 12 to 22%. Pool: when it breaks, its slow stays on the spot for 8 s |
| `rope_gate` | Rope Gate | Wind | Common | 200 | 260 | 80 | 250 | 300 | Gust: every 9 to 6 s the front row is pushed back 4 studs |
| `net_gate` | Net Gate | Wind | Rare | 350 | 320 | 100 | 300 | 380 | Gust 9 to 6 s. Net: a Tobi is held 3 to 6 s before it leaps |
| `gale_gate` | Gale Gate | Wind | Epic | 550 | 380 | 120 | 350 | 450 | Gust every 7 to 4 s, every row, 6 studs |
| `storm_torii` | Storm Torii | Wind | Legendary | 850 | 500 | 160 | 420 | 560 | Gust 7 to 4 s, every row. Rally: ninjas within 12 studs deal 10 to 20% more |

Grounding: the Clan Gate row is today's Outer Gate row, so nothing about the base wall is new [R1]. Earth gates carry about 25% more HP per coin than the rest: they are the "just hold" pick [R19]. Fire and Water gates pay for their power with HP [R23]. Place costs follow the ninja ladder (200, 350, 550 to 600, 900) a little lower, because a gate deals no damage of its own [R10].

### 3.3 Power rules

All powers reuse effects the match already has. One new one: push back. Burn, Thorns and Flare are damage of the gate's element, so they follow the element rule (`Elements`, EL-1): 1.5x on the opposite element, 0.75x on the same, else 1x.

| Power | Rule | Reuses |
|---|---|---|
| Guard | subtract from each gate hit after the element factor. A hit never goes below 1 | new line in `Gates.damage` |
| Mend | per second, while the gate stands and has not been hit for 3 s. Never above max | new timer |
| Last Stand | `Enemies.applyStun` on the queue at the moment of the break | stun, with `STUN_IMMUNE` |
| Burn | applied to the oni that hit, refreshed by each hit | `burn`, `BURN_TICK` |
| Thorns | damage to the oni that hit. It pays its normal reward if it dies | `Enemies` damage path, no owner credit needed: rewards are shared [R1 9.1] |
| Flare | every 6 s while one oni or more is in the queue | damage to the queue list |
| Slow | oni on the gate's lanes with `d` in `[gate.d - 12, gate.d]`, checked every 0.25 s, 3 s linger | `Enemies.applySlow` |
| Soak | oni in the queue carry the mark | `mark` (Mizore's) |
| Pool | a broken Stillwater Gate keeps its Slow zone for 8 s | the Slow check, on a timer |
| Gust | pushed oni lose `d`, never below the last row line. They leave the queue and walk back in | **new**: `Enemies.push(e, studs)` |
| Net | a Tobi stops at the gate line for the hold time, then leaps as usual. It deals no gate hit | `leapsGates` branch |
| Rally | the Noroshi aura from the gate's position. Auras do not stack: the best one counts | `Towers.recomputeRally` |

Bosses: slow x0.5, stun x0.25 (`Config.BOSS`), push x0.25. Guard works on bosses: 40 a hit becomes 35 at best. Soak and Rally are the only powers that raise ninja damage, capped by "best one counts".

### 3.4 Progress outside the match

Parallel to ninjas: a slow line you buy, and stars from copies [R3 5]. HP only, as ninjas are damage only.

| Item | Value |
|---|---|
| Grade | 1 to 10. +4% max HP per Grade above 1 |
| Grade price, Grade g to g + 1 | `40 x g` koban and `10 x g` Iron Sand. All nine: 1,800 koban, 450 Iron Sand |
| Stars | 0 to 5. +4% max HP each. Copies needed and the koban refund past 5 stars are `Rarity.COPIES` and `Rarity.REFUND`, unchanged |
| Clan Gate | has Grades. No stars: it is not on a scroll |
| Top | Grade 10 with 5 stars: x1.56 |

`max HP = round((hp + level x add) x (1 + 0.04 x (grade - 1) + 0.04 x stars) x teamHp x banner)`

`banner` is Stout Gates, unchanged. `teamHp` is in 6.2.

Why Grades are bought and not earned as XP: a gate gets no kills, so XP would only count matches. Iron Sand has one sink today and piles up [R4 9.2]. A second sink that a player chooses is better than a bar that fills by itself.

Gear for gates: **not in this spec.** A fitting slot would be a third multiplier on the same number, HP. Powers already tell gates apart. It is parked in section 15.

### 3.5 Gate posts

How many gates one player may have on the road [O3].

| Posts | How |
|---|---|
| 2 | every profile |
| 3 | buy THIRD POST: 1,500 koban, needs Clan Level 4 |
| 4 | buy FOURTH POST: 4,000 koban, needs Clan Level 9 |

Bought in the GATES view (10.5). Stored as `gates.posts`. Never lost by Renew the Oath.

### 3.6 Row shape (`src/shared/GateRoster.luau`)

```lua
{ id = "forge_gate", name = "Forge Gate", element = "Fire", rarity = "Epic", role = "Burn and thorns",
  cost = 550, hp = 400, add = 130, fortify = 350, rebuild = 450,
  power = { burn = { 8, 20 }, burnTime = 2, thorns = { 3, 8 } } }
```

`GateRoster.list`, `.byId`, `.get(id)`, `.STARTER = "clan_gate"`, `.POOL` (the 16 with an element), `.power(row, level)` (returns the numbers for a level). Data only. Tune here, never in logic.

---

## 4. In the match: the rack and the hotbar

### 4.1 The rack

| Rule | Value | Why |
|---|---|---|
| Slots | 3 | with 2 to 4 posts and 4 elements, 3 forces a pick. 5 ninja cards plus 3 gate cards is the widest row that fits (10.1) |
| G1 | exactly 3 entries, each `""` or a gate uid the player owns | as Q1 [R3 7.2] |
| G2 | no uid twice | one instance per gate |
| G3 | at least one gate | a player always has something to place |
| Repair on arrival | entries that fail G1 or G2 become `""`. If G3 then fails, slot 1 is the Clan Gate | as `Squad.repair` [R10] |
| The same gate twice on the road | allowed, up to the posts | ninjas work this way |
| Changing it | in the lobby only, not while the party is `Departing` or `Traveling` | as `LoadoutSet` [R3 7.3] |

The match server reads the rack from the player's own profile on arrival, never from the ticket or the client [R3 7.4]. It sends `GateLoadout`: `{ { uid, gateId, grade, stars } or false }` for 3 slots.

### 4.2 Limits

| Limit | Value | Where |
|---|---|---|
| Posts in play, solo | the player's own `gates.posts`, 2 to 4 | `GatePosts` player attribute |
| Posts in play, team | `min(own posts, share)`. Share by team size: 4, 3, 2, 2 | field totals at most 4, 6, 6, 8 |
| Field cap | 8 gates, any team | `Config.GATES.fieldCap` |
| What counts | every gate of yours on the road, standing, raising or broken | a broken gate keeps its post until rebuilt or recalled |
| Set when | at wave 1, with the team size, as the count factor is today. During the start vote it follows the roster live | [R1 8.5] |
| Over the limit | if a late joiner lowers your share during the vote, your newest gates are recalled at full refund until you fit | no surprise loss |

A counter chip sits beside the ninja chip: gate mark and "1 / 2". Amber at one below, red and steady at the limit, no pulse under Reduce motion. Same build as the ninja chip [R5 4.1].

Ninja limits are not changed here. For the record [O4]: 30 per player (`Config.TEAM_LIMIT`), 80 on the whole field. The field number belongs to the PF-1 work. This spec only budgets against it (section 11.3).

### 4.3 Prices in the match

| Action | Price | Who can |
|---|---|---|
| Place, your first gate of the match | **0**, whatever its rarity | the owner |
| Place, later gates | the row's `cost` | the owner |
| Fortify, Level 0 to 5 | `fortify`, then x1.4 each. Adds `add` max HP and heals to full | anyone |
| Repair, at Level 5 | the fifth fortify price, fixed. Heals to full | anyone |
| Rebuild, broken | `rebuild`, then x1.25 each time for that gate. Stands at full, levels kept | anyone |
| Recall | pays back (below) | the owner only |

Fortify, repair and rebuild are today's rules to the letter [R1 8, R2 3.5.1]. One tap pays the whole price from the tapper's bank (A167).

The free first gate replaces the free preset gates. A new player on map 1 spends 600 of 650 coins on three starters and still has a gate.

Recall pays back:

| When | Refund |
|---|---|
| start vote | everything spent on that gate. A free first gate gives its free placement back |
| later, standing | `50% x (place cost paid + fortify coins) x HP / max HP`, rounded down to 10 |
| broken | 0. It frees the post |

Repair and rebuild coins are never refunded. Scaling by HP means a gate about to fall is worth almost nothing, so "recall it and drop a fresh one behind" always loses coins [R24].

---

## 5. Placing a gate on the road

### 5.1 The snap (`src/shared/GateRules.luau`, pure)

`GateRules.spot(map, pos, gates) -> { ok, code, lane, lanes, d, pos, dir }`. The server and the ghost call the same function. The client sends only a ground point: the server does its own snap.

1. For each lane, `Road.nearest(lane, pos)`. Take the lane with the smallest distance. On a loop this is the nearer pass, which is what the finger means [R2 2.6].
2. Farther than `snapReach` 14 studs from every lane: `FAR`.
3. Round `d` to a whole stud. `pos, dir = Road.pose(lane, d)`. The gate stands across the road at `pos`, facing back up the lane.
4. `lanes`: every lane whose own pose at the same `d` is within 0.5 stud of `pos`. On Ember Pass a gate on the tail holds both lanes, and a gate on a branch holds one. This replaces the `lane` field in map files [R4 5.2].
5. Checks, in this order. The first failure is the code.

| Code | Rule | Number | Why |
|---|---|---|---|
| `FAR` | within reach of a lane | 14 studs | the ghost must mean one place |
| `PORTAL` | `d >= 16` | queue is 10 deep, plus 6 | oni must not queue inside the portal |
| `SHRINE` | `d <= total - 12` | | the gate model must clear the shrine roof |
| `CROSSING` | no sample of another lane, or of the same lane more than 12 studs of road away, lies within 9 studs of the gate point, unless that lane is in `lanes`. The same test at the queue tail (`d - 10`) with 4 studs | 9, 4 | a gate on a crossing would stand in a road it does not hold. A queue on a crossing stands in the other pass [R2 2.6] |
| `TOO_CLOSE` | no other gate that shares a lane within 16 studs of road, and no gate at all within 10 studs in the world | 16, 10 | queues never reach into the next gate |
| `NO_POSTS` | under the player's posts and the field cap | | 4.2 |
| `NO_COINS` | the bank holds the price | | 4.3 |

No rule about bends. A gate may stand on a curve: oni rows are placed by `d`, so they follow the bend. `Config.ROAD.gateStraightBefore` was for hand-laid gates and is not read for placed ones.

No rule about ninjas. A placed gate is at most 9.5 studs wide and 4.6 deep. Ninjas already keep 5 studs from the lane centre (`laneWidth / 2 + laneClearance`), so a gate always fits inside the strip no ninja can stand on. `Config.GATE_CLEAR` is not needed for placed gates and is dropped with the presets.

Where a gate can go, for the three maps:

| Map | Legal `d` | Notes |
|---|---|---|
| Crow Pine Pass, 245 | 16 to about 91, about 115 to 180, about 204 to 233 | the Knot crosses at 100.84 and 189.16. A gate inside the Knot is covered twice by one ninja |
| Bamboo Marsh, 284 | 16 to 272 | the gate stands on the planks. Ninjas still need a bank or an isle in reach |
| Ember Pass, 200 | each branch 16 to about 104, tail about 119 to 188 | the last few studs before the fork fail `CROSSING`: the other branch is close but not the same road |

`GateRules.legal(map, lane)` returns these stretches from the samples, for the ghost's road tint and for test GT-8. "About" numbers are for the reader. The test reads the function.

### 5.2 The smart first spot

`GateRules.best(map, gates, units, ranges)` returns the legal spot whose stop point (`d - 2.5`) is inside the range of the most ninjas of the placing player. Ties go to the larger `d`. With no ninjas placed it returns the legal spot nearest two thirds of the way along the first lane.

The ghost opens there. A new player who taps a gate card and then PLACE gets a gate their ninjas can defend. This is the fix for the map 1 wave 1 loss [R13]: the game stops putting the wall where the map maker guessed and puts it where the player built [R19, R20].

### 5.3 The ghost

| Part | Detail |
|---|---|
| Gate ghost | the gate's own model, 50% clear, tinted jade when legal, red when not [R15] |
| Queue strip | a 6 x 10 stud band on the road behind the gate line, pale gold. It shows where oni will stand |
| Reach rings | each ninja of yours whose range covers the stop point gets a gold ground ring. Ninjas that miss get none |
| Reach chip | above the ghost: ninja mark and "3 reach". Red "0 reach" when none do. 132 x 28 du |
| Road tint | legal stretches glow faint gold along the kerbs, illegal stretches do not. One pooled part per 4 studs of kerb, built once per map. Off in Low detail |
| Other gates | each standing gate shows its own queue strip while a ghost is up |

A legal spot with 0 reach can still be placed. The chip warns, it does not refuse.

### 5.4 Touch and mouse

Touch first. Tap and nothing else [R6 5].

| Step | Touch | Mouse and keys |
|---|---|---|
| Start | tap a gate card (4.4). The ghost opens at the best spot. The camera does not move | click the card or press 6, 7, 8 |
| Move far | tap the ground or the road anywhere. The ghost jumps to the snap of that point | the ghost follows the cursor's snap |
| Move a little | the two nudge buttons slide it 2 studs back or on along the road. Hold to repeat every 0.15 s | A and D, or the wheel |
| Confirm | PLACE | left click |
| Cancel | CANCEL, or tap the card again | Q or Esc |
| Bad spot | PLACE is `disabled` and reads the reason: "TOO NEAR A GATE", "AT THE PORTAL", "AT THE SHRINE", "ON A CROSSING", "TAP THE ROAD", "NO POSTS", "NO COINS" | the same words on a chip by the cursor |

The nudge buttons are the answer to "no precision gestures": a tap gets close, two fat buttons get exact [R6 5]. A tap that misses the road by up to 14 studs still lands on it.

### 5.5 Raising

| State when placed | Rule |
|---|---|
| start vote, break | the gate stands at once |
| during a wave | it raises for 3 s as a scaffold. It stops nothing and cannot be hit until it stands |
| oni already past the stop line (`d > gate.d - 2.5`) | keep walking, as after a rebuild today [R1 8.3] |

The raise stops a gate being dropped on a boss's nose as a free stun. Rebuild keeps today's rule: it stands at once, because its price already grows.

---

## 6. Blocking, breaking, co-op

### 6.1 Blocking

`Gates.stopAt` already picks "the nearest standing gate ahead on my lane" from a list [R8]. The list becomes dynamic and `data.lane` becomes the `lanes` set. Nothing else in the stop rule changes: 3 per row, 4 rows, 2.5 studs apart, later arrivals share the last row.

| Case | Rule |
|---|---|
| Winding road | rows are points on the lane by `d`. They bend with it |
| Loop | a gate holds the pass it stands on. Oni on the other pass are at a different `d` and never see it |
| Merge | a gate past the join holds both lanes in one queue. A gate before it holds its own lane |
| Two gates in a row | oni stop at the first standing one. When it breaks they walk to the next |
| Gate placed behind a queue | the queue keeps hitting its own gate |
| Gate recalled or broken | `release`: its queue walks on |
| Tobi | leaps every gate. A Net Gate holds it first (3.3) |
| A gate cannot be walked round | there is no way round: oni have no pathing. Gates buy time. They never make a maze [R22] |

### 6.2 HP in a team

| Team size | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Oni count factor (today) | 1.0 | 1.6 | 2.2 | 2.8 |
| Gates on the field, at most | 4 | 6 | 6 | 8 |
| `teamHp`, was the count factor | 1.0 | 1.15 | 1.3 | 1.45 |

Today each gate's HP is multiplied by the oni count factor because the gate count is fixed [R1 8.5]. Now the count grows with the team, so the factor on each gate is smaller. Prices still never scale. `teamHp` is a dial (11.2).

### 6.3 Who owns what

| Thing | Rule |
|---|---|
| A placed gate | belongs to the player who placed it. Its Grade, stars and row are theirs, fixed at placement |
| Fortify, repair, rebuild | anyone, from their own bank, as today (A167) |
| Recall | the owner only |
| The panel for someone else's gate | shows "Kaede's gate" under the name. No RECALL button |
| Toasts | "Kaede placed a Forge Gate", "rebuilt", "fortified", "recalled". Team feed, as today |
| The owner leaves | the gate stays until the match ends. Anyone can still fortify, repair and rebuild it. Nobody can recall it. Its post is not handed to anyone |
| Kills by Thorns, Burn, Flare | pay everyone their kill share, like any kill |

### 6.4 Breaking and rebuilding

Unchanged [R1 8.3, R2 3.5]: at 0 HP the gate becomes rubble that blocks nothing, the queue walks on, the panel's button turns to REBUILD, levels are kept, the price grows. Rubble stays tappable with the same pick area. Added: Last Stand and Pool fire at the break. A broken gate's power is off.

---

## 7. Server authority

The client never sends a lane, a `d`, a price, a gate row or an owner.

### 7.1 Match requests

| Remote | Args | Checks, in order | Does |
|---|---|---|---|
| `PlaceGate` | `slot: number`, `pos: Vector3` | `Guard`: rate, types, roster, state `Vote`, `Wave` or `Break`. Slot is 1 to 3 and filled in the server's copy of the rack. `pos` is finite and inside the map bounds. `GateRules.spot` with the live gate list. Posts and field cap. Coins | charges, records the gate, builds the model, answers `{ ok, code, gate }` |
| `GateAction` | `gateId: string`, `action: string` | as today, plus `"recall"`: the caller owns the gate. Fortify, repair and rebuild also refuse a gate that is still raising | as today, or recalls and refunds |

Codes: `BAD_SLOT`, `EMPTY_SLOT`, `FAR`, `PORTAL`, `SHRINE`, `CROSSING`, `TOO_CLOSE`, `NO_POSTS`, `NO_COINS`, `NOT_OWNER`, `RAISING`, and today's `UNKNOWN_GATE`, `GATE_CHANGED`, `MAX_LEVEL`, `BAD_KIND`.

### 7.2 Lobby requests

| Remote | Args | Checks | Does |
|---|---|---|---|
| `GateRackSet` | `slots` | shape (3 strings under 16 chars), G1 to G3, party not departing | writes `gates.rack`, `ProfileSync`, fresh `PartyState` |
| `GateCallGet` | none | lobby scene | the state for the GATES tab: scroll, next table, counters, odds rows |
| `GateCall` | `scrollId`, `count` | count is 1 or 5. `scrollId` is the open scroll, else `STALE_SCROLL`. Rate floor 0.5 s. `Policy.paidRandomRestricted(p)` is false, else `RESTRICTED` (9.5). Koban | rolls on the server's `Random`, applies results, logs, answers the results in order |
| `GateReinforce` | `uid` | owned, Grade under 10, koban and Iron Sand | takes both, Grade + 1 |
| `GateChoose` | `gateId` | only for a player the policy restricts (9.5), else `NOT_RESTRICTED`. The id is in `GateRoster.POOL`. Koban for its fixed price | grants that gate or a copy of it, exactly as a call result would. No roll |
| `GatePostBuy` | none | posts under 4, clan level, koban | posts + 1 |

`GateCallGet` also returns `restricted` and the fixed prices. Every write is one profile update, so a failed step leaves nothing half done [R3 11.2].

### 7.3 Exploits thought through

| Attempt | Stopped by |
|---|---|
| Place a gate off the road, on a crossing, on the shrine | the server's own `GateRules.spot` |
| Send a rack slot holding a gate you do not own | the rack is the server's copy from the profile |
| Place more gates than posts by firing fast | the count is read and written in one step, in the handler. `Guard` rate limit |
| Recall a dying gate and drop a full one behind it | refund scales with HP. The new gate costs full price and raises for 3 s |
| Chain cheap gates in front of a boss | posts (2 to 4), 16 stud spacing, the raise, and broken gates holding their post until rebuilt at a growing price |
| Recall after the vote for a full refund | full refund only in `Vote` |
| Free gate twice | one flag per player per match, given back only by a recall in `Vote` |
| Recall a teammate's gate | `NOT_OWNER` |
| A restricted player fires `GateCall` by hand | the server asks `Policy` itself on every call. The client's hidden button is not the guard |
| Roll on a table the player was not shown | `STALE_SCROLL`. The server picks the table from the counters |
| Call faster than the floor, or with 0 koban | floor and balance checks before the roll |
| Rejoin to reset posts or the free gate | both are keyed by user id in the match roster, not by the Player instance |
| A gate's model pushed by a physics exploit | gates are anchored and the stop rule reads data, not parts |
| NaN or huge `pos` | finite and bounds checks before any math |

---

## 8. Saving

Schema stays version 1. All fields are new with defaults, so `Schema.reconcile` fills them for every existing profile and no migration runs [R11].

```lua
gates = {
	nextUid = 2,
	owned = { g1 = { id = "clan_gate", grade = 1, got = 0, src = "starter", stars = 0, copies = 0 } },
	seen = { clan_gate = true },
	rack = { "g1", "", "" },
	posts = 2,
	pulls = 0,
	pity = { oath = 0, legend = 0 },
	log = {}, -- { t, id, r, k }, newest last, cap 20
},
```

| Rule | Detail |
|---|---|
| One instance per gate id | copies fold into stars, as ninjas [R3 5] |
| Validate | `grade` whole, 1 to 10. `stars` 0 to 5. `copies` under the next need. `posts` 2 to 4. Every id is in `GateRoster`. Rack passes G1 to G3 or is repaired. A profile with no `clan_gate` gets one. Smallest fix and a `warn`, never a wipe |
| Flags | `flags.firstGateCall`, `flags.gateCoach` |
| Stats | `progress.stats.gateCalls`, `gatesPlaced`, `gatesRebuilt` |
| Caps | `Template.CAPS.gateLog = 20` |
| Keys | the profile key is already the user id. Nothing new is keyed |
| Nothing derived is stored | max HP, prices and odds are computed |

Existing players log in owning the Clan Gate in rack slot 1 with 2 posts.

---

## 9. Calling for gates

### 9.1 Same scrolls, same prices

| Item | Value |
|---|---|
| Where | the Recruit panel, tab GATES beside NINJAS [O2] |
| Scroll | the same daily element scroll (`Recruit.scrollAt`). Today's element features that element's Epic and Legendary gate at weight 3 |
| Price | CALL 1 for 100 koban, CALL 5 for 450 |
| Pool | the 16 element gates. The Clan Gate is not on a scroll |
| Rarity weights | `Recruit.TABLES`, read, not copied: standard 60 / 28 / 9 / 3, first, oath, legend |
| First gate call | Rare or better (`flags.firstGateCall`), as the first ninja call |
| Result | a new gate at Grade 1, or a copy, or koban past 5 stars |

A new player owns no element gates, so early Commons are new gates, not copies. Koban is shared with ninja calls. That is the choice the owner asked for: one currency, two things to want.

### 9.2 Guarantees

The same two rules, on the gate tab's own counters (`gates.pity`): 10 calls seal an Epic or better, the 50th seals a Legendary. Kept apart from the ninja counters so a ninja call never spends a gate guarantee, and so each tab's ODDS sheet can state one plain rule (question 3).

### 9.3 `src/shared/GateDraft.luau` (pure)

`oddsList(tableId, scrollId)`, `roll(rng, tableId, scrollId)`, `tableFor(pity, flags)`, `advance(pity, rarity)`, `simulate(...)`. Same signatures as `Recruit.luau` with `GateRoster.POOL` as the pool. It calls `Recruit.percentList` for the rounding and reads `Recruit.TABLES`, `PRICE`, `OATH_SIZE`, `LEGEND_SIZE`. `Recruit.luau` is not edited.

### 9.4 Odds on screen

Koban is sold for Robux [O6], so a gate call is a paid random item. These rules are requirements, not courtesy. The gate tab meets every row of the M5 policy table [R3 6.8, R17]:

| Rule | What the gate tab does |
|---|---|
| Every outcome with a percentage | the ODDS sheet lists all 16 gates |
| Total exactly 100% | `Recruit.percentList`, largest remainder, 2 places |
| Before the spend | ODDS sits beside the CALL buttons, always enabled, free |
| A worded button | it reads ODDS |
| Guarantees explained | the Oath Card and Legend Oath lines are on the tab and on the sheet |
| Odds follow the player | the sheet header names the table the next gate call uses and lists that table |
| Shown is rolled | sheet and roll read the same module. `STALE_SCROLL` refuses a call for a scroll the player was not shown |
| Restricted users | the paid random path is hidden and refused. See 9.5 |
| No trading | none exists |

### 9.5 Restricted players: fail closed

`Core/Policy.luau` already answers "restricted" when the lookup fails or has not come back, and caches only real answers [R10]. The gate tab uses it as is.

| Rule | Detail |
|---|---|
| Who is restricted | `Policy.paidRandomRestricted(p)` is true: the platform says so, **or** the lookup failed, **or** it has not answered yet |
| Server | `GateCall` checks it first on every call and refuses `RESTRICTED`. Nothing is rolled, nothing is charged. This does not depend on `Shop.PAID_KOBAN`: the check is always on |
| Client | `GateCallGet` returns `restricted`. When true the tab never builds CALL 1, CALL 5, the Oath Card or the Legend bar. While the state has not arrived the tab shows the spinner, not the buttons |
| What they get instead | CHOOSE: the pool grid becomes the shop. Tap a gate, see its fixed koban price, buy that gate or a copy of it. No chance is involved, so it is not a random item |
| Fixed prices | Common 150, Rare 400, Epic 1,200, Legendary 4,000 koban. Each is a little above the average koban a call player spends per result of that rarity (167, 357, 1,111, 3,333 on the standard table, less with guarantees), so the fixed path is never the cheaper one for everyone else |
| ODDS | still shown to a restricted player, greyed, with the line "Calls are not open for your account". Nothing is hidden about how the game works |
| A lookup that recovers | the next `GateCallGet` (each time the tab opens) reads the fresh answer |
| Ninja tab | the same guard and the same CHOOSE path are owed there the day koban packs go on sale. That is outside this spec, and it must ship in the same release as the packs. Listed in question 6 |
| Telemetry | `gate_call_refused_restricted` counts refusals, with no user data beyond the standard event |

---

## 10. Screens

Every screen at both sizes. px = du x 1.5 at 1920x1080, du x 0.893 at 667x375. All tappables go through the kit (`Ui.btn`, `Ui.unitCard`, `Ui.slot`, `Ui.tabs`, `Ui.close`), so the 50 du hit pad is enforced [R6 7.4].

### 10.1 Match hotbar with gate cards

```
Regular 1280 x 720
        ( ninja 12/30 ) ( gate 1/2 ) ( coin 358 )
  [n1][n2][n3][n4][n5]   |   [g1][g2][g3]

Compact 747 x 420
        (12/30)(1/2)( coin 358 )
        [n1][n2][n3][n4][n5] (GATES)      tap (GATES): [g1][g2][g3]  1 / 2  (NINJAS)
```

| Element | Regular (1920x1080) | Compact (667x375) |
|---|---|---|
| Row | A(0.5, 1) `{0.5, 0, 1, -10}`. 5 ninja cards 96, gap 10, group gap 26, 3 gate cards 96: 854 x 96 du, 1281 x 144 px | the hotbar frame keeps its place and size: 344 x 64 du, 307 x 57 px, x 201 to 545 |
| Flip button | none: both groups show | round Icon 50 du (44.6 px) at x 551 to 601, bottom aligned with the hotbar. Gate mark, label "GATES". In gate mode it shows the ninja mark and "NINJAS". Clear of the right reserve, which starts at 617 |
| Gate mode | none | the 3 gate cards 64 du (57 px) sit left in the same frame. The free space at the right shows "1 / 2" `D4` |
| Gate card | element border (plain: `LINE`), rarity pips, the gate's small portrait, name, price. The price reads "FREE" in gold while the free gate is unused. Key cap 6, 7, 8 on mouse | no key cap, no name under 64: pips, portrait, price |
| Card states | lifted when selected. Dim with "No posts" at the limit. Dim with a red price when short of coins. An empty rack slot is the empty card and takes no input | same |
| Gate chip | right of the ninja chip, 24 du tall: 36 px | 21 px. Not a button |
| Mode memory | | the row flips back to ninjas when a gate is placed or cancelled |

Persistent HUD elements stay at five: the hotbar is still one element [R6 5]. The flip button is the only new control on a phone.

### 10.2 Gate placement

```
Touch (compact)                               Mouse
      ( 3 reach )                                   ( 3 reach )
   ===[ ghost ]====  road                        ===[ ghost ]===
      ::queue::                    [<][>]        [LMB place] [A D slide] [Q cancel]
                                  [PLACE ]
                                  [  X   ]
```

| Element | Regular touch | Compact touch | Mouse |
|---|---|---|---|
| Cluster | A(1, 0.5) `{1, -16, 0.45, 0}`. Nudge pair: two Icon `steel` 56 x 56 du (84 px), gap 6. PLACE Medium `go` 130 x 56 (195 x 84 px). CANCEL Icon `danger` 56. Stacked, gap 8: 130 x 184 du | `{1, -12, 0.45, 0}`. Same du: nudge 50 x 50 px each, PLACE 116 x 50 px, CANCEL 50 px. 116 x 164 px, in the right thumb arc, above the jump reserve | none |
| Hint strip | none | none | A(0.5, 1) `{0.5, 0, 1, -160}`: three key-cap chips 28 tall (42 px) |
| Reach chip | world anchored, 132 x 28 du (198 x 42 px) | 118 x 25 px | same as regular |
| Disabled PLACE | reads the reason (5.4) | same | chip by the cursor |

This is the ninja placement cluster with TURN swapped for the nudge pair [R6 4.2]. A gate faces along the road by itself, so it needs no turn.

### 10.3 Gate panel

Grows out of the gate, as today (`Config.UI_MOTION.presets.gate`). Same file, more rows.

```
Regular 288 x 212                         Compact 272 x 204
+------------------------------------+    +----------------------------------+
| FORGE GATE [fire] ooo   Level 2/5  |    | FORGE GATE [fire] ooo   Lv 2/5   |
| [=========== 310 / 660 ==========] |    | [========== 310 / 660 =========] |
| Burn 13 a second. Thorns 5.        |    | Burn 13/s. Thorns 5.             |
| Next: +130 max HP and a full repair|    | Next: +130 HP, full repair       |
| [ FORTIFY  490 ]   [ RECALL +120 ] |    | [ FORTIFY 490 ] [ RECALL +120 ]  |
+------------------------------------+    +----------------------------------+
```

| Part | Regular (432 x 318 px) | Compact (243 x 182 px) |
|---|---|---|
| Header | name `D4`, element mark 18, pips, "Level 2 / 5" right. Second line `B3` in `MUTE` when not yours: "Kaede's gate" | name `D5` |
| HP bar | 264 x 12 du with the numbers. Green, amber under 50%, red under 25% | 248 x 10 |
| Power line | `B3`, the numbers at the current level. Plain gate: "No power" | same, short form |
| Next line | `B3`: what the main button gives | same |
| Main button | 164 x 52 du `go`: FORTIFY, REPAIR or REBUILD with price | 150 x 56 du (134 x 50 px) |
| RECALL | 92 x 52 du `danger` with the refund. Hidden when not yours: the main button then spans the row | 94 x 56 du (84 x 50 px) |
| Raising | the bar is a striped fill counting 3 s. Both buttons `disabled` with "Raising" | same |
| Cannot afford | as today: dim, red price, "Need 120 more", shake on tap | same |

Where it sits, how it closes, one panel at a time, live updates: all as `world-pass-spec.md` 3.5.2. `Config.UI.gatePanel` gets the new sizes.

### 10.4 Recruit panel, GATES tab

The Recruit panel gains a two-tab header (`Ui.tabs`): NINJAS and GATES. Tabs 120 x 44 du visual with a 50 du hit pad. The body under them is today's layout with gate content [R6 4.7].

| Element | Regular, content 908 x 440 du (1362 x 660 px) | Compact, content 700 x 300 du (625 x 268 px) |
|---|---|---|
| Tabs | header row, left of the timer | same, 104 x 40 visual |
| Calling scroll | 300 x 360: the featured Legendary gate's portrait 200 x 170, name, rarity word, role line | 230 x 250 |
| Pool grid | 584 x 180: 16 mini cards 64 x 76 with pips, unowned as silhouettes | one scrolling row, 64 tall |
| Oath card | 584 x 110: ten stamps and "10 gate calls seal an Epic or better". Under it the Legend bar "23 / 50" | stamps 28 |
| ODDS | Small `steel`, bottom left | same |
| CALL 1, CALL 5 | Large `gold`, bottom right, with cost | 150 x 50 du each (134 x 45 px) |
| Restricted (9.5) | no CALL buttons, no Oath card. The pool grid grows to 584 x 300 with cards 104 x 124, each with its koban price. A tapped card shows CHOOSE, Large `gold`, bottom right, with the price | grid of 4 columns, cards 96 x 112. CHOOSE 150 x 50 du |

The tab remembers which side was open last in the session. Reveal: the existing `RecruitReveal` with the gate portrait, same 3.2 s beat, tap to skip. End card: ADD TO RACK when a rack slot is empty.

### 10.5 Ninjas panel, GATES view

The Ninjas panel gains the same two-tab header. The GATES view mirrors the roster layout [R6 4.6, R3 8].

```
Regular content 908 x 440
(seal) NINJAS  [NINJAS][GATES] ~~~~                 5 / 17            [X]
+-- GATE RACK ----------------------------------------------------------+
| [1 CLAN][2 FORGE][3  +  ]   POSTS (o)(o)( )( )  [THIRD POST 1,500]    |
+-----------------------------------------------------------------------+
+-- detail 280 ------+  [ALL][earth][fire][water][wind]      (sort: RANK)
| +----------------+ |  +-----+ +-----+ +-----+ +-----+ +-----+
| |  gate portrait | |  |card | |card | |card | |card | |card |
| +----------------+ |  +-----+ +-----+ +-----+ +-----+ +-----+
| FORGE GATE [fire]ooo|         (scrolls, 17 cards)
| Burn and thorns.   |
| GRADE 3  stars **  |
| LEVEL (0)(1)..(5)  |
| [hp 530][cost 550][fort 350]
| Burn 13/s. Thorns 5.
| holds FIRE . weak to WATER
| [REINFORCE 120 + 30 iron]
| [   ADD TO RACK    ] |
+--------------------+
```

| Element | Regular (1362 x 660 px) | Compact (625 x 268 px) |
|---|---|---|
| Rack strip | 908 x 104. 3 slots 84 x 84, gap 10 | bottom of the sheet, 700 x 62, slots 54 |
| Posts | four pips 20, lit to `gates.posts`. Button 200 x 50 `gold`: "THIRD POST 1,500". Under Clan Level 4 it is `disabled` with "Clan Level 4". At 4 posts it is gone | pips 16, button 150 x 50 |
| Detail | 280 x 320 at (0, 120). Portrait 248 x 120. Name `D3`, element mark, pips, rarity word. Role line. Grade and stars with "copies 1 / 3". Level stepper 0 to 5 (`Ui.tabs`, small). Three chips 84 x 40: HP, place cost, first fortify. Power line for the chosen level. Match-up line. Two buttons, each full width 50 tall | hidden until a card is tapped, then a sheet 260 wide over the right of the grid, scrolling |
| Buttons | REINFORCE `info` with both costs, `disabled` with why. Then ADD TO RACK `go`, BENCH `steel`, or RACK FULL `disabled` with "Tap a rack slot to swap". Unowned: one button CALL `info` that opens Recruit on the GATES tab | same |
| Tabs, sort, grid | ALL plus four element tabs. Sort cycles RANK, COST, ELEMENT, NEW. 5 columns of 112 x 132, gap 10 | 4 columns of 96 x 112 |
| Count | "5 / 17" | same |
| Cards | owned: element border, portrait, pips, name, place cost, "GR n", star diamonds, slot seal if racked. Unowned: silhouette and lock, name and pips shown | same |

Taps are the Ninjas panel's taps with "rack" for "squad" [R3 8.3]. Every change is one `GateRackSet`, drawn from the reply.

### 10.6 ODDS sheet, gate rows

The existing `OddsSheet` at its current size and position, fed a row list. Header: "GATES. Next call: standard". 16 rows: mini portrait, name, pips, percent. Footer: the two guarantee lines and "rounded to 2 places". Captured at both sizes in GT-36.

### 10.7 Mission screen

Under each player's squad row, a rack row: 3 mini gate cards 44 x 52 du (66 x 78 px, compact 39 x 46 px) and "posts 2". Read-only, so no touch size rule applies. Teammates can see who brings which wall before START [R16].

### 10.8 Coach lines

| When | Line | Shown |
|---|---|---|
| first match, start vote, one ninja placed, no gate yet | "Place your free gate where your ninjas can reach it." The gate card (or the flip button) pulses gold | 4 s, once, `flags.gateCoach` |
| the old line "Tap a gate to fortify it." | kept as is | |

---

## 11. Balance and budgets

### 11.1 What moves

| Before | After | Effect |
|---|---|---|
| Map 1: 700 HP of free gate (300 and 400), often out of reach | 300 HP free, placed in reach. A second Clan Gate costs 150 | less free HP, far more useful HP |
| Gate HP x the count factor | x `teamHp`, more gates | about the same wall per oni |
| Fortify prices by gate (250 or 350 first) | by row (250 to 420 first) | the starter matches the old Outer Gate exactly |
| Ember Pass: 3 gates, one per branch | 2 to 4 gates, the player picks. One gate on the tail holds both lanes | new players are safer on the tail. Branch gates are a choice |

The pass rules do not change: V-B1 to V-B11 in `v1-balance-spec.md` 7 are the targets. The scripted player changes: it places its free Clan Gate at `GateRules.best` after its first three ninjas, places a second when it has 150 spare after wave 2, and fortifies as it did before.

### 11.2 Dials, in the order to turn them

| # | Dial | Start | Turn when |
|---|---|---|---|
| 1 | Clan Gate `hp` | 300 | V-B3 fails (a gate breaks in waves 1 to 3): 360, then 420 |
| 2 | second gate price | 150 | V-B2 fails: 100 |
| 3 | `teamHp` | 1, 1.15, 1.3, 1.45 | the 4 player run loses gates in waves 1 to 3, or never loses one |
| 4 | element factors | 0.75, 1.5 (`Elements`, EL-1) | the factors are the game's one element rule. If a rack of the "right" element wins V-B8 clean, tune gate HP instead |
| 5 | power steps | table 3.2 | guard rails below |
| 6 | raise time | 3 s | bosses are stalled by gate chains: 5 s |

Guard rails (tests GT-31 to GT-34):

| Rail | Rule |
|---|---|
| No gate out-damages a ninja of its rarity | the damage a Fire gate deals over a full Normal match on its map is under the damage of one same-rarity ninja at Tier 2 in the same run |
| Collection is not required | the owner build with only the Clan Gate still passes V-B1 and V-B5 |
| A full rack is felt | the same build with three Grade 10 Legendaries beats Hard on map 1 at most 5 of 5 with a gate broken in at least 2 runs. If no gate ever breaks, turn dial 4 or 5 |
| Gates do not replace ninjas | 4 gates at Level 5 and no ninjas loses map 1 before wave 4 |

### 11.3 Render and server budget

| Thing | Budget | How |
|---|---|---|
| Gate model | 36 parts or fewer at Level 5, anchored, no Neon, at most 2 lights | `GateLooks` (S7) |
| Gates on the field | 8 at most: 288 parts | `fieldCap` |
| Ghost dressing | queue strip 1 part, reach rings pooled 30, kerb tint pooled, off in Low | client only |
| Power effects | through `FxPool`. One burn mark per oni, as today. Gust and Flare: one ring each per fire | no new emitters per oni |
| Server | Slow zones: every 0.25 s, each standing Water gate scans the oni list (60 at most) by `d`. 8 gates: 480 compares | nothing per frame is added |
| With the field cap | VP1's method with 80 ninjas, 45 oni and 8 gates at Level 5: 900 draw calls or fewer, 500k triangles or fewer at 666 x 353 | GT-40 |

---

## 12. Migration

### 12.1 The switch

`Config.GATES.mode`: `"preset"` (today) or `"placed"`. One flag, read at match start. Slice 1 ships it. The owner said the presets stay until this is built [R13]: `main` runs `"placed"` from the day slice 1 passes, and `"preset"` remains for one release as the way back.

| Piece | `"preset"` | `"placed"` |
|---|---|---|
| `Gates.setup` | builds the map's `gates` rows | starts empty |
| Map `gates`, `gate` rows | read | ignored. Deleted in slice 8 |
| `Placement.check` gate keep-out | on | off: no rows to keep away from |
| `PlaceGate`, gate cards | refused `BAD_STATE`, hidden | on |
| Gate panel | today's | with RECALL |
| `Gates.applyFactor` | count factor | `teamHp` |

### 12.2 What each existing piece becomes

| Today | Becomes |
|---|---|
| `Gates.list` built once | `Gates.add(owner, row, spot, progress)` and `Gates.remove(g)`. Ids are `"g" .. n`, never reused in a match |
| `g.data.lane` | `g.lanes` (a set) |
| `g.data.startHp`, `fortifyAdd`, `fortifyPrice`, `rebuildPrice` | read from the `GateRoster` row |
| `mapData.gate` (levels 5, growth 1.4 and 1.25) | `Config.GATES.fortify` |
| `Map.buildGate(folder, data, lane, y)` | `Map.gateView(pos, dir, look)`, same parts at 9.5 wide. Slice 7 swaps in `GateLooks` |
| Gate attributes | kept, plus `Owner` (user id), `OwnerName`, `GateRow`, `Element`, `Rarity`, `Raising`, `Refund`, `Power` (the line, as text) |
| `Gates.client.luau` binds gates at start | binds on the `Gate` tag being added and removed |
| Tap panel | 10.3 |
| `GatePaid` player attribute | kept. Place prices count toward it |
| Stout Gates, Siege, Kanabo, Gan x2 on Ember, Tobi | unchanged |
| Chevrons | unchanged. A gate may stand on one |
| Orders and badges that count fortify or rebuild | unchanged: `onFortified` and `onRebuilt` still fire |
| Checks `gates` A10 to A14, `M6Gates`, `V1Gates` | run in `"preset"` until slice 8 rewrites them for placed gates |

### 12.3 Waves and maps

No wave row changes in this spec. Map files lose `gates` and `gate` in slice 8, after the balance runs pass. Header comments that name gate distances are corrected then. `Maps.luau` is not touched.

### 12.4 The first-match tutorial (TU-1)

Two beats to hand to that spec: "place your free gate" after the first ninja (10.8), and "tap a gate to fortify it" (exists). Nothing here depends on TU-1.

---

## 13. Build slices

Slice 1 runs alone and is playable alone. Slices 2, 5 and 7 can start the moment it merges, in parallel. 3 and 6 follow 2. 4 follows 2. 8 follows 4. No two slices touch the same file. `Config.luau` and `Strings.luau` belong to slice 1, which adds every dial and string in this spec at once: a later slice that needs another asks the tester to add it on `main`.

| # | Slice | Files (owned) | Done when |
|---|---|---|---|
| **S1** | **Place the Clan Gate on the road.** The switch, the snap, dynamic gates, place and recall, posts fixed at 2, first gate free, the raise, a minimal client: one GATE button beside the hotbar (the flip button's spot on compact, right of the row on regular), the ghost with nudge buttons, queue strip and reach chip, RECALL on the panel. No roster, no lobby | `src/shared/Config.luau` (the whole `GATES` block, `UI.gatePanel` sizes), `src/shared/Strings.luau` (all gate strings), `src/shared/GateRules.luau` (new), `src/shared/Placement.luau` (gate keep-out off in placed mode), `src/server/Match/Gates.luau`, `GateRequests.luau`, `Map.luau`, `Start.luau`, `Debug.luau`, `src/server/Dev/GtCore.luau` (new), `src/server/Dev/Checks.luau`, `src/client/match/GatePlace.client.luau` (new), `src/client/match/Gates.client.luau`, `src/ui/panels/GatePanel.luau` | GT-1 to GT-16, GT-27. A match on each map can be played and won with placed Clan Gates |
| S2 | **Data and save.** The 17 rows, rack rules, call tables, Grade and post math, schema fields and validate | `src/shared/GateRoster.luau`, `GateSquad.luau`, `GateDraft.luau`, `GateProgress.luau` (all new), `src/server/Core/Profile/Template.luau`, `Schema.luau`, `src/server/Dev/GtData.luau` (new) | GT-17 to GT-20 |
| S3 | **Lobby server.** The six lobby remotes, the policy guard, telemetry | `src/server/Lobby/GateCalls.luau`, `GateRack.luau` (new), `src/server/Lobby/Remotes.luau`, `src/server/Lobby/Analytics.luau`, `src/server/Dev/GtLobby.luau` (new) | GT-21 to GT-26, GT-48, GT-49 |
| S4 | **Match server: roster gates and powers.** The rack on arrival, `GateLoadout`, row stats, Grade and stars, posts and shares, `teamHp`, element factors, all powers, push and net in `Enemies` | `src/server/Match/GatePowers.luau` (new), `src/server/Match/Arrival.luau`, `Enemies.luau`, `Towers.luau` (Rally source only), `Banner.luau`, `Analytics.luau`, `src/server/Dev/GtMatch.luau` (new). After S1 merges it also takes over `Gates.luau`, `GateRequests.luau`, `Start.luau`, `Debug.luau` | GT-28 to GT-30, GT-41 to GT-46 |
| S5 | **Match HUD.** Gate cards in the hotbar, flip button, gate chip, coach line, road tint, reach rings, final panel layout | `src/client/match/Deploy.client.luau`, `Hud.client.luau`. After S1 merges it takes over `GatePlace.client.luau`, `Gates.client.luau`, `GatePanel.luau` | GT-35, GT-37, GT-38. Until S4 lands it draws the rack from `GateLoadout` if sent, else one Clan Gate card |
| S6 | **Lobby screens.** GATES view, GATES tab, odds rows, reveal, Mission rack row | `src/ui/panels/GatesRoster.luau`, `GateCallTab.luau` (new), `src/ui/panels/Ninjas.luau`, `Recruit.luau`, `OddsSheet.luau`, `RecruitReveal.luau`, `Mission.luau`, `src/client/lobby/LobbyHud.client.luau` | GT-36, GT-39 |
| S7 | **Looks, effects, sound.** 17 looks from 4 frames (by rarity) and 5 kits (plain and four elements), 6 level states each, the portrait builder, power effects, sounds | `src/shared/GateLooks.luau`, `src/server/Match/GateArt.luau`, `src/ui/kit/GatePortrait.luau` (all new), `src/client/match/Fx.client.luau`, `FxWorld.client.luau`, `src/shared/Sounds.luau` | GT-40, GT-47. `Map.gateView` (S1) calls `GateArt` when the module exists, so no S1 file is edited |
| S8 | **Balance and clean-up.** Scripted player places gates, V-B runs, dials, delete preset rows, rewrite old gate checks, test log | `src/server/Dev/V1Balance.luau`, `V1Gates.luau`, `M6Gates.luau`, `M5Balance.luau`, `M6Balance.luau`, `src/shared/maps/*.luau`, `docs/testing.md`. Dial edits to `Config.luau` and `GateRoster.luau` go through the tester | GT-31 to GT-34, and V-B1 to V-B11 at their written pass marks |

Looks, for S7: one frame per rarity (Common: two posts and a beam. Rare: adds a tiled roof. Epic: side towers. Legendary: a double roof and banners), one kit per element (Earth: stone bands and stakes. Fire: braziers and spikes. Water: reed screens and a trough. Wind: ropes, nets and streamers), built from parts under the `art-direction.md` 3.4 rules [R7]. Fortify levels reuse the five signatures of `world-pass-spec.md` 3.5. Hurt, break and rebuild motion are unchanged.

---

## 14. Acceptance tests

All run through the Studio MCP [R12]. Server checks: `execute_luau` on `Server`, `return game.ServerStorage.DevChecks:Invoke("run gt_core")` and so on. Forged requests: `execute_luau` on `Client`, firing the real remote. Captures: `screen_capture` at 1920x1080 and 667x375 with the Studio window restored.

New `DevChecks` commands (S1, S4): `gate spot x z`, `gate place x z [slot player]`, `gate act id action [player]`, `gate list`, `gate legal [lane]`, `gate rack id,id,id [player]` (S4), `gate posts n [player]` (S4). New lobby hooks (S3): `gatecall n [scroll]`, `gatecall sim n`, `gatestate`.

### Core (S1, `run gt_core`)

| # | Test | Pass when |
|---|---|---|
| GT-1 | Snap | `gate spot` with a point 6 studs off the map 1 road returns a point on the lane within 0.01, `d` whole, `dir` equal to `Road.pose` |
| GT-2 | Far | a point 20 studs from every lane returns `FAR` |
| GT-3 | Portal and shrine | `d` 10 returns `PORTAL`. `d` total minus 6 returns `SHRINE`. `d` 16 and total minus 12 are ok |
| GT-4 | Loop | map 1: spots at `d` 101 and 189 return `CROSSING`. Spots at 80, 150 and 215 are ok. A gate at 150 stops an oni on the Knot and not one at `d` 60 that passes within 12 studs of it in the world |
| GT-5 | Merge | Ember Pass: a gate on the tail has `lanes` west and east and stops oni of both in one queue. A gate at branch `d` 60 has one lane and the other lane's oni walk by. A spot 3 studs before the fork returns `CROSSING` |
| GT-6 | Spacing | with a gate at 80: 90 returns `TOO_CLOSE`, 96 is ok |
| GT-7 | Bend | Bamboo Marsh: a gate in the east hairpin is ok. 12 oni queue in 4 rows whose points all lie within 3.5 studs of the lane |
| GT-8 | Legal stretches | `gate legal` for every lane of every map: every whole `d` inside a stretch passes `spot`, the first `d` outside fails. No stretch is shorter than 10 studs |
| GT-9 | Free then paid | first `gate place`: coins unchanged, `FreeGate` cleared. Second: coins drop by 150. Third with 2 posts: `NO_POSTS` |
| GT-10 | Stop and break | oni stop at `gate.d - 2.5` in rows, hit, break it, walk on. `GateBroken` fires. Rebuild through `GateAction` stands it at full and the price grows x1.25 |
| GT-11 | Fortify ladder | five fortifies cost 250, 350, 490, 690, 970 and end at 800 HP solo. The sixth action is repair |
| GT-12 | Recall | in `Vote`: full refund and the free gate comes back. In a wave at half HP with 250 spent on fortify and a paid place: refund is `rounddown10(0.5 x 400 x 0.5)` = 100. Broken: 0 and the post is free |
| GT-13 | Raise | placed in a wave: `Raising` is true for 3 s on the match clock. An oni that arrives in that time walks through. One that arrives after stops |
| GT-14 | Oni past the line | an oni at `gate.d - 1` when the gate is placed keeps walking |
| GT-15 | Preset mode | with `mode = "preset"`: the old `gates` checks A10 to A14 pass and `PlaceGate` is refused |
| GT-16 | Forged, from the client | `PlaceGate` with slot 0, slot 9, a string, a NaN vector, a point outside bounds, in state `Won`, and 30 times in one second: every call refused with the right code, logged, no gate made, no coins moved. `GateAction` recall on a bot's gate: `NOT_OWNER` |
| GT-27 | Play it | on each of the three maps, solo, `timeScale` 4, the scripted player with placed Clan Gates finishes a match with no error in the Output log |

### Data (S2, `run gt_data`)

| # | Test | Pass when |
|---|---|---|
| GT-17 | Rows | 17 rows, ids unique, 4 per element per the grid, every power key known to `GateRoster.power`, every number positive, the Clan Gate equals the old Outer Gate row |
| GT-18 | Odds | for each of the 4 tables and 4 scrolls: 16 rows, percents sum to exactly 100.00, featured Epic and Legendary at 3 times their peers. `GateDraft.simulate` with 200,000 calls lands within 0.3 points of the standard table |
| GT-19 | Save | a profile saved before this spec loads with `gates` filled: Clan Gate, rack `{ g1, "", "" }`, posts 2. Bad values (grade 99, posts 7, two instances of one id, an unknown id in the rack) are fixed with a warn and the rest of the profile is untouched |
| GT-20 | Rack rules | G1 to G3 each refuse the right shapes. `repair` turns an all-empty rack into the Clan Gate in slot 1 |

### Lobby (S3, `run gt_lobby`)

| # | Test | Pass when |
|---|---|---|
| GT-21 | First call | on a fresh profile the first gate call is Rare or better and new. Koban drops by 100 |
| GT-22 | Guarantees | forced runs: the 10th call with no Epic uses the oath table. The 50th with no Legendary uses the legend table. Ninja counters do not move |
| GT-23 | Results | new gate, copy, star and koban-past-5-stars each write what section 3.4 says. The log holds 20 at most |
| GT-24 | Stale and floor | a call with yesterday's scroll id: `STALE_SCROLL`. Two calls 0.1 s apart: the second refused. 99 koban: `NO_KOBAN` |
| GT-25 | Reinforce and posts | Grade 1 to 2 takes 40 koban and 10 Iron Sand. Short of either: refused, nothing taken. `GatePostBuy` under Clan Level 4: refused. At level 4 with 1,500: posts 3 |
| GT-26 | Forged, from the client | `GateRackSet` with 4 slots, a number, an unowned uid, a repeat: refused. `GateCall` with count 3, count -1, a table: refused |
| GT-48 | Restricted, fail closed | mock policy restricted: `GateCall` is `RESTRICTED`, koban unchanged, `GateCallGet.restricted` is true, and a capture of the tab at both sizes shows no CALL button. Mock policy throwing an error: the same. Mock policy not yet answered: the same. Mock policy clear: calls work and `GateChoose` is `NOT_RESTRICTED` |
| GT-49 | Choose | restricted: `GateChoose` for an Epic takes 1,200 koban and grants it. Again: a copy. An id not in the pool, or 1,199 koban: refused, nothing taken |

### Match with the roster (S4, `run gt_match`)

| # | Test | Pass when |
|---|---|---|
| GT-28 | Arrival | a rack of three owned gates arrives as three cards with the right Grade and stars. A rack edited in the store to hold an unowned uid arrives repaired |
| GT-29 | HP formula | Forge Gate, Grade 5, 2 stars, Level 2, solo, no banner: `round((400 + 260) x 1.24)` = 818 |
| GT-30 | Posts and shares | posts 4 solo: the 5th gate is `NO_POSTS`. Two players with 4 posts each: each may place 3. Four players: 2 each, 8 on the field, the 9th refused |
| GT-41 | Element | a Fire gate takes 0.75 of a Fire Gaki's hit, 1.5 of a Water Gaki's and 1.0 of a Wind Gaki's. The Clan Gate takes 1.0 |
| GT-42 | Earth | Guard 2 turns a Gaki's 4 into 2 and never under 1. Mend heals only after 3 s unhit. Last Stand stuns the queue once, bosses for a quarter |
| GT-43 | Fire | Burn lands on the oni that hit. Thorns kills pay the normal shared reward. Flare fires every 6 s only with a queue |
| GT-44 | Water | an oni at `gate.d - 8` is slowed, at `gate.d - 14` is not. Soak marks only queued oni. Pool slows for 8 s after the break, then stops |
| GT-45 | Wind | Gust moves the front row back 4 studs, never past the last row line, bosses 1 stud. A Tobi is held 3 s at a Net Gate and leaps. Rally adds 10% to a ninja 10 studs away and nothing to one 14 away, and does not stack with Noroshi |
| GT-46 | Owner leaves | two test clients (`StudioTestService`): the owner leaves. The gate stays, the other player can fortify and rebuild it, recall is refused |

### Balance (S8)

| # | Test | Pass when |
|---|---|---|
| GT-31 | Starter only | V-B1, V-B2, V-B3 and V-B5 pass with a rack of just the Clan Gate. This closes the map 1 wave 1 item in `waiting-on-you.md` |
| GT-32 | Gate damage rail | in 5 runs on each map, each Fire gate's total damage is under one same-rarity Tier 2 ninja's |
| GT-33 | Full rack rail | three Grade 10 Legendaries on map 1 Hard: a gate breaks in at least 2 of 5 runs |
| GT-34 | Gates alone | 4 Level 5 gates and no ninjas lose map 1 before wave 4. Four players, owner builds, map 1 Normal: won, with no gate lost in waves 1 to 3 and at least one lost by wave 12 |

### Screens and feel (S5, S6, S7)

| # | Test | Pass when |
|---|---|---|
| GT-35 | Hotbar captures | both sizes: every card and the flip button 44 px or more, nothing in the thumb reserves, "FREE" on the first gate, the chip amber then red |
| GT-36 | Lobby captures | GATES view, GATES tab, ODDS sheet, reveal, Mission rack row at both sizes: no clipped text, no text under 11 px, every tappable 44 px or more. The ODDS rows on screen equal `GateDraft.oddsList` for the state |
| GT-37 | Touch flow | with touch emulation at 667x375, by taps only: flip, tap a gate card, tap the road, nudge twice, PLACE, tap the gate, FORTIFY, RECALL. No drag, no long press, no double tap |
| GT-38 | Ghost | the ghost opens at `GateRules.best`. The reach chip equals the count of the player's ninjas whose range covers the stop point. Red with the reason on each bad code |
| GT-39 | Lobby flow | by taps only: open Recruit, GATES, ODDS, close, CALL 1, skip the reveal, ADD TO RACK, open Ninjas, GATES, REINFORCE, swap two rack slots |
| GT-40 | Render | 11.3's last row. Recorded in `docs/testing.md`. If it fails, gates beyond 90 studs drop to their frame only, then say so in `waiting-on-you.md` |
| GT-47 | Looks | a lookbook capture of all 17 gates at Level 0 and Level 5: each reads as its element and rarity without its label, 36 parts or fewer, and passes the five checks of `art-direction.md` 1 |

---

## 15. Decisions made in this spec

| Id | Decision | Why |
|---|---|---|
| G-1 | 16 element gates plus one plain starter | the ninja grid, and O2's "one plain gate" |
| G-2 | Fortify, repair and rebuild keep today's rules and prices | built, tested, and the owner knows them. Only placement, ownership and powers are new |
| G-3 | A gate never reroutes oni | lanes are distances, not a grid. Mazing would be a different game [R22] |
| G-4 | The first gate each match is free | it replaces the free presets, and keeps a new player's three starters affordable |
| G-5 | The ghost opens at the best covered spot and counts reach | fixes map 1 wave 1 with a default, not a tutorial |
| G-6 | Gates may stand on bends | "anywhere on the path". Rows already follow the lane |
| G-7 | Tap to jump, two buttons to nudge | exact placement without a drag |
| G-8 | Rack of 3, posts 2 to 4 | O3. Three cards fit a phone with one flip |
| G-9 | Anyone may fortify, repair, rebuild. Only the owner recalls | today's co-op, plus the one new action kept personal |
| G-10 | More gates in a team, a smaller HP factor each | placed gates scale by count |
| G-11 | Grades are bought with koban and Iron Sand | a gate has no kills to earn XP. Iron Sand needs a sink |
| G-12 | No gear for gates | a third multiplier on one number |
| G-13 | Gate guarantees count apart from ninja guarantees | one plain rule per ODDS sheet. Question 3 |
| G-17 | A restricted player buys gates at fixed koban prices | the policy lets us block or give another path. A block would lock those players out of the whole system |
| G-14 | Gates live inside the Ninjas and Recruit panels as a tab | O2's "separate gate tab". A 7th belt tile does not fit a phone |
| G-15 | One switch, `Config.GATES.mode` | presets stay as the way back for one release |
| G-16 | Schema stays version 1 | new fields with defaults need no migration [R11] |

---

## 16. Questions for the owner

Each has a default. Work goes on with the default until you say otherwise.

| # | Question | Default |
|---|---|---|
| 1 | What earns the third and fourth post? | bought with koban in the GATES view: 1,500 at Clan Level 4, 4,000 at Clan Level 9 |
| 2 | In a team, your posts are capped so the field never holds more than 8 gates: 4 solo, 3 each for two players, 2 each for three or four. Fine? | yes. It is one number to change |
| 3 | Do gate calls and ninja calls share the "10 calls" and "50 calls" guarantee counters? | no, each tab counts its own |
| 4 | Is the first gate you place each match free, whatever its rarity? | yes |
| 6 | Players the platform restricts from paid random items cannot call. Do they get the fixed-price CHOOSE path, or nothing? And the ninja tab needs the same guard before koban packs go on sale | CHOOSE at 150, 400, 1,200, 4,000 koban. The ninja guard is built with the koban packs, not before |
| 5 | When the new system passes its tests, do the preset gates go from all three maps at once? | yes, with the switch kept one release as the way back |

---

## 17. Ideas for later

- Gate fittings: one Forge slot per gate (a lantern that widens Rally, iron bands for Guard).
- "Chip in" on the gate panel so teammates can share one price (parked in `ideas.md`).
- The fixed-price CHOOSE path opened to every player, as a second way in beside the scrolls.
- Map gate traits: a reed bonus on Bamboo Marsh, basalt on Ember Pass (`ideas.md`).
- Results screen: damage held per gate and who paid for it.
- Rack presets, with squad presets.
- A fifth lane rule if a map ever has a true fork where oni choose: gates would need a lane picker.
