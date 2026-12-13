# Shadow Clan Defense: Clan Map spec (level select and pre-battle)

2026-12-13. Status: spec, ready to build. No code changed by this document.

Replaces the Mission screen's level list (`ui-system.md` 4.13, `src/ui/panels/Mission.luau`) with a full-screen Clan Map, and adds a pre-battle screen in the match. Reference: `docs/07-bad-north-map-teardown.md` and the frames in `docs/ref-sheets/badnorth/`.

Citations: **[T n]** is a section of the teardown. **[bn_NN]** and **[owner_N]** are frames in `docs/ref-sheets/badnorth/`. **[CM-n]** is an owner decision in `docs/decisions.md`. Owner decisions win over everything here.

All sizes are **du** (`ui-system.md` 1.1). Regular is checked at 1920x1080 (`s` 1.5, canvas 1280 x 720 du, px = du x 1.5). Compact is checked at 667x375 (`s` 0.893, canvas 747 x 420 du, we count on 720 x 340 du inside the safe area, px = du x 0.893).

---

## 0. What changes

| Today | After |
|---|---|
| Gate ring opens the Mission sheet: WHERE list, HOW HARD, WHO | Gate ring opens the **Clan Map**: a paper province with one node per mission, a side strip for HOW HARD, party flags in the top row [CM-1, T 7.1] |
| 3 missions in a list | 9 nodes: 3 main islands and 6 side islands that replay a map with a fixed omen and their own reward [CM-3, T 7.4] |
| Party picks a `map` | Party picks an `island`. The island names its map (the arena) |
| Curtain shows the game title and a tip | Curtain also carries the node's glyph and "Preparing <name>" [T 7.2, bn_09] |
| Match opens on the 30 s start vote | Match opens on the **pre-battle screen**: slow orbit, island name, oni, squad banners, EXIT TO MAP, DEPLOY [T 7.1, bn_09, owner_4] |
| RETURN lands in the courtyard with a toast | RETURN lands **on the Clan Map**: stamp, brush path, fog lifts, koban counts up [CM-1, T 5.4, bn_03, bn_04] |

Left out on purpose:

- No frontier line, turn numbers, Next Turn, fatigue or rest marks [CM-2]. Nothing on the map closes or expires.
- No Upgrade sheet and no base building on the map [CM-4]. CHANGE still opens Ninjas.
- No pan, pinch or drag. The map is one fixed page per province (`ui-system.md` section 5: tap and long press only).
- No new maps or rethemes are built here [CM-3: "finish the three current maps first"]. The data takes them as one row (section 1.5).

---

## 1. Data model

### 1.1 Two tables, one job each

| Table | Holds | Changes here |
|---|---|---|
| `src/shared/Maps.luau` | **Arenas**: road, art, wave table, oni types, per-difficulty omens. Three rows today | Two optional fields per row: `province: number?` (default 1), `at: { number }?` (x, y) |
| `src/shared/Islands.luau` (new) | **Nodes** on the Clan Map. What the party picks, what progress and rewards are keyed by | new |

Why not add rows to `Maps`: `Maps.list` is walked by lighting, art, the balance runs, the quests and a dozen checks that expect one row per built arena (`#Maps.list == 3` in `Dev/M6Maps.luau`). A side island is not an arena.

### 1.2 `Islands.luau`

```lua
export type Island = {
	id: string,          -- never reused. A main island's id is its map id
	name: string,
	kind: "main" | "side",
	map: string,         -- arena: the Maps id whose road, art and waves it plays
	theme: string?,      -- retheme id ("volcano", "ice"). nil: the arena's own look
	twist: { string },   -- omen ids that are always on, every difficulty. {} on a plain main island
	province: number,
	at: { number },      -- x, y in 0..1 of the node field (section 3.2)
	unlock: string?,     -- island id to win on Normal first (leader's profile). nil: open
	factor: number,      -- reward factor m (m6-spec 7.4)
	material: string,    -- Forge material this island drops
	reward: any?,        -- bundle in Rewards.give's shape. Paid once per player, first win, any difficulty
	order: number,
}
```

- **Main islands are derived.** One per `Maps.list` row: `id = map.id`, `name`, `unlock`, `factor`, `material` copied, `twist = {}`, `province = map.province or 1`, `at = map.at`, `order = map.order * 10`.
- **Everything else is a row** in `Islands.rows`: side islands now, rethemes later.
- An island whose arena is not `built` is not listed.

API (pure, shared):

| Function | Returns |
|---|---|
| `Islands.list` | every playable island, by `order` |
| `Islands.get(id)` | island or nil (bad type or unknown id gives nil) |
| `Islands.of(mapId)` | the main island of an arena |
| `Islands.first` | id of the first island |
| `Islands.children(id)` | islands whose `unlock` is `id` |
| `Islands.omens(id, diffId)` | `twist`, then the arena's `Maps.omens(map, diffId)`, no repeats |
| `Islands.provinces` | `{ { id = 1, name = "The Home Passes" } }` |
| `Islands.tagOf(island)` | mark name for the reward tag: first of `Horn`, `Lantern`, `Tag`, `Koban`, the material's mark. nil with no reward |

### 1.3 The rows that ship [CM-3]

`at` values are checked for overlap at both sizes (test T5).

| Id | Name | Kind | Arena | Twist | Unlock | Factor | Material | `at` | First-win reward |
|---|---|---|---|---|---|---|---|---|---|
| `crow_pine_pass` | Crow Pine Pass | main | itself | none | open | 1.00 | cord | 0.22, 0.50 | none (first-clear koban as today) |
| `crow_mossback` | Mossback Trail | side | crow_pine_pass | ironhide | crow_pine_pass | 1.10 | cord | 0.30, 0.16 | 2 Stone Horn |
| `crow_hollow` | Old Pine Hollow | side | crow_pine_pass | mending | crow_pine_pass | 1.10 | cord | 0.34, 0.84 | 2 rerolls |
| `bamboo_marsh` | Bamboo Marsh | main | itself | none | crow_pine_pass | 1.15 | reed | 0.52, 0.48 | none |
| `marsh_ford` | Reedbreak Ford | side | bamboo_marsh | siege | bamboo_marsh | 1.25 | reed | 0.60, 0.12 | 1 Drum charge |
| `marsh_still` | Stillwater Bend | side | bamboo_marsh | ironhide | bamboo_marsh | 1.25 | reed | 0.62, 0.80 | 2 Tide Horn, 8 Marsh Reed |
| `ember_pass` | Ember Pass | main | itself | none | bamboo_marsh | 1.30 | coal | 0.84, 0.52 | none |
| `ember_run` | Cinder Run | side | ember_pass | swift | ember_pass | 1.40 | coal | 0.90, 0.16 | 1,000 koban |
| `ember_ash` | Ashfall Rest | side | ember_pass | mending | ember_pass | 1.40 | coal | 0.88, 0.86 | 2 Cinder Horn, 8 Ember Coal |

Rules behind the table:

- Each twist is an omen its arena does **not** already use on Hard or Nightfall (`Maps.luau` omens), so a side island never shows the same seal twice.
- A side island's factor is its arena's factor plus `Config.CLAN_MAP.sideFactor` (0.10). One omen is about x1.08 harder (`m6-spec.md` 7.3).
- No new omen rules. Swift, Siege, Mending and Ironhide already run in `Match/Enemies.luau`.
- Every island has all three difficulties, unlocked per island exactly as today (win Normal for Hard, Hard for Nightfall).
- Reward amounts are first-pass tunables. Bundles use only kinds `Rewards.give` already writes (`koban`, `mats`, `boosts`, `rerolls`).

Why side islands sit behind their own main island: the reward tag is then a reason to replay a map you just learned, before the next map asks more of you. Bad North's tags work the same way: a reason to detour [T 3, owner_1].

### 1.4 Progress, unlocks, save

- Progress stays in `progress.maps[<islandId>][<difficultyId>] = { wins, losses, bestWave, bestTime, firstWin }`. Main island ids equal map ids, so **no migration** and every existing save reads the same.
- `Progress.mapOpen(maps, id)` reads `Islands.get(id).unlock` instead of `Maps.row(id).unlock`. Same answer for the three maps (test T3). `Progress.unlocked` is untouched.
- The island reward is paid when `won` and no difficulty row of that island had a win before this grant. No new save field.
- `ledger.last` gains fields (add only): `islandId`, `waves`, `firstClear` (koban), `bundle` (what `Rewards.give` really added, or nil), `opened` (ids of islands this win opened: `Islands.children(id)` on the first Normal win).
- Quests keep walking `Maps.list`. Side island wins do not count toward them in this spec.

### 1.5 Adding content later [CM-3]

| To add | Do |
|---|---|
| A new map | its arena files as today (`maps/<id>`, `waves/<id>`, art), and **one `Maps.luau` row** with `at` (and `province` if not 1). Its main island appears by itself |
| A retheme of a built map (volcano, ice) | **one `Islands.rows` row**: `kind = "main"`, `map = "<arena>"`, `theme = "ice"`, its own `name`, `at`, `province`, `unlock`, optional `twist` |
| A side island | one `Islands.rows` row |
| A new province | give rows a new `province` number and add its name to `Islands.provinces` |

`theme` is carried end to end now (the island id rides the ticket, the match sets workspace attribute `Theme`). The node plate takes the theme's tint (section 6.1). Until the theme art slice exists, a rethemed island plays with the arena's own look. That slice is out of scope here.

### 1.6 Config and strings

`Config.CLAN_MAP = { sideFactor = 0.10, peekSeconds = 3, arrival = { glow = 0.6, stamp = 0.6, paths = 1.0, pathEach = 0.5, pathStagger = 0.12, koban = 1.0 } }`

`Config.MUSTER = { holdSeconds = 20, orbitDegPerSec = 6, fov = 50, exitArm = 3, swap = true }`

`Strings.luau` keys (all added by slice S1, nobody else edits the file):

| Key | Text |
|---|---|
| `clanmap.title` | CLAN MAP |
| `clanmap.province.1` | The Home Passes |
| `clanmap.home` | Crow Pine Hold |
| `clanmap.locked` | Win %s on Normal to open |
| `clanmap.leaderMap` | %s's map |
| `clanmap.on` | On %s |
| `clanmap.firstClear` | First clear: %s |
| `clanmap.cleared` | Cleared |
| `clanmap.new` | NEW |
| `curtain.preparing` | Preparing %s |
| `curtain.toMap` | Returning to the Clan Map |
| `muster.squad` | YOUR SQUAD |
| `muster.open` | OPEN SLOT |
| `muster.deploy` | DEPLOY |
| `muster.exit` | EXIT TO MAP |
| `muster.exitArm` | RELOADS. TAP AGAIN |
| `muster.waiting` | Waiting for %s |
| `muster.hold` | The oni wait for your signal |
| `muster.count` | Wave 1 in %d |
| `results.toMap` | CLAN MAP |
| `results.island` | Island reward: %s |

---

## 2. Flow

```mermaid
flowchart LR
  A[Courtyard] -->|walk into a gate, 0.6 s| B[Clan Map]
  B -->|leader taps a node| B
  B -->|START, 3 s| C[Curtain with the node]
  C -->|teleport| D[Pre-battle: orbit, squad, DEPLOY]
  D -->|EXIT TO MAP| C2[Curtain] --> B
  D -->|DEPLOY| E[Start vote, place, waves]
  E --> F[Results]
  F -->|CLAN MAP| C3[Curtain] --> G[Clan Map: stamp, path, fog, koban]
  G --> B
  B -->|LEAVE| A
```

| # | Step | What happens | Reference |
|---|---|---|---|
| F1 | Gate | Unchanged (`m4-spec.md` 4.3, 4.4): 0.6 s in the ring, the server makes or joins the party, locks movement, sends `PartyState`. The DEPLOY button on the lobby HUD also still makes a party | CM-1 |
| F2 | Map opens | Ink slash 0.3 s (the existing T2 wipe), then the map. The party's island is already picked: the leader's last played island if it is open, else the furthest open main island. START is live for a solo player at once | T 5.3, T 5.4 "one button is yellow" |
| F3 | Pick | Leader taps an open node: `PartySetIsland`. Ready flags clear, as with `PartySetMap` today | T 5.5 |
| F4 | START | Unchanged rules (`m4-spec.md` 5.4): Departing 3 s, then Traveling | |
| F5 | Curtain | `Curtain(true, tip, { kind = "island", id })`. The curtain shows the node plate and "Preparing Mossback Trail". The same picture is the teleport gui | T 5.1, T 7.2, bn_09 |
| F6 | Arrival | Ticket checks (section 7.3). The map is built, members gather (up to 20 s, as today). The curtain lifts onto the pre-battle screen, not the HUD | T 5.1 |
| F7 | Pre-battle | Orbit, name, oni, squad banners. The wave 1 timer is held. EXIT TO MAP or DEPLOY | bn_09, bn_10, owner_4 |
| F8 | DEPLOY | Panels fade, camera eases to the player, HUD rises. The 30 s start vote runs as today: place at full refund, vote to start | bn_10 |
| F9 | Results | Unchanged (`m4-spec.md` 10), plus an island reward line. RETURN reads "CLAN MAP". AGAIN unchanged. The 90 s auto return also lands on the map | T 5.4 |
| F10 | Return | Curtain "Returning to the Clan Map". The lobby puts the player in a party with no gate and opens the map under the curtain | CM-1, bn_03 |
| F11 | Payoff | The played node glows, gets its stamp, paths draw to new nodes, fog lifts, koban counts up, START shines | T 5.4, bn_04 |
| F12 | LEAVE | Party left, movement back, player stands where they are (lobby spawn after a return, 3 studs outside the ring after a gate) | |

Required taps, win to next battle: **CLAN MAP, START, DEPLOY**. Bad North's are Continue, pick island, Deploy [T 2]. Ours matches it because the next node is already picked.

Timing targets (Dev build, mock travel): `Scene = Lobby` to map open under 1.0 s. Curtain off to pre-battle panels in under 0.6 s.

---

## 3. Screen: Clan Map (lobby)

One screen replaces the Mission sheet. It renders from `PartyState` and the viewer's `ProfileView` alone.

### 3.1 Layout

```
Regular
(seal) CLAN MAP  The Home Passes      [flag][flag][flag][ + ]   [ENEMIES] [LEAVE]
+-- node field 852 x 536 ------------------------------+ +-- strip 380 x 536 --+
|        Mossback          Reedbreak          Cinder   | | MOSSBACK TRAIL      |
|          (o)                (o)               (o)    | | On Crow Pine Pass   |
|  hold -- (CROW) --------- (MARSH) --------- (EMBER)  | | (seal) Ironhide ... |
|          (o)                (o)               (o)    | | oni heads, elements |
|        Old Pine          Stillwater         Ashfall  | | (NORMAL)(HARD)(NIGHT)|
+------------------------------------------------------+ | omens, spoils, tag  |
  SQUAD [c][c][c][c][c] (CHANGE)  war banner      reason  | privacy, bonus      |
                                              [  START  ] +---------------------+
```

| Element | Regular (du, px at 1920x1080) | Compact (du, px at 667x375) |
|---|---|---|
| Paper | full screen, `Backdrop` layer, `ScreenInsets None`. Covers the lobby, no blur needed | same |
| Top row | y 0, h 64 (96 px) | y 0, h 52 (46 px) |
| Title | hanko 44 + "CLAN MAP" 30 du at x 16. Province name 15 du `MUTE` after it. Members see "Aki's map" in place of the province name | "CLAN MAP" 20 du at x 8, 110 wide. No province name |
| Party flags | 4 x (150 x 52), gap 8, from x 328: headshot 40, name 13, status 13 (LEADER, READY, ...). Empty: plus mark, opens the invite sheet | 4 x (52 x 50), gap 6, from x 130: headshot 36, ready dot, gold top bar on the leader. No name |
| Privacy | in the strip, 170 x 50 at x 12, y 478 (leader only). Friend bonus line right of it | top row, 120 x 50 at x 364 |
| ENEMIES | 150 x 56 (225 x 84 px), left of LEAVE | 110 x 50 (98 x 45 px) at x 492 |
| LEAVE | 130 x 56 (195 x 84 px), right edge less 16 | 100 x 50 (89 x 45 px) at x 612 |
| Node field | x 16, y 72, 852 x 536 (1278 x 804 px) | x 8, y 58, 464 x 216 (414 x 193 px) |
| Strip | x 884, y 72, 380 x 536 (570 x 804 px), `panel_lacquer` | x 480, y 58, 232 x 216 (207 x 193 px) |
| Bottom bar | y 616, h 96 | y 280, h 56 |
| Squad | 5 cards 64, gap 6, from x 16 | 5 cards 50, gap 6, from x 8 |
| CHANGE | 120 x 56 | 96 x 50 (86 x 45 px) |
| War Banner | 330 x 56, as today. Hidden when all three are 0 | 158 x 50 |
| START | 240 x 72 (360 x 108 px), right edge less 16. Reason text 15 du above it, 300 wide | 150 x 50 (134 x 45 px). Reason text is the strip's last line |

Bottom bar roles are Bad North's: your people on the left, the one action on the right [T 3, bn_05, owner_2].

### 3.2 Node field

- A node's centre is `field.pos + at * field.size`, then clamped so its whole cell stays inside the field.
- **Home marker**, not a node: the `Gate` mark in a 40 du ring at `at = 0.05, 0.50`, label "Crow Pine Hold" under it (regular only). A faint line runs from it to the first island. Bad North's map starts at "This is your home" [bn_04].
- **Paths.** One line per `unlock` edge, parent to child. Child locked: faint dotted, `MAP_INK` at 0.7 transparency, 2 du. Child open: brush stroke, `MAP_INK`, 5 du (3 compact) [T 3 "faint lines", owner_1, owner_5 arrows].
- **Provinces.** When `Islands.provinces` has more than one: two 50 x 50 arrow buttons at the field's left and right edges, page pips at the bottom centre, swap on `settle`. With one province (today) none of this is drawn.

### 3.3 Node anatomy

The icon is the level [T 5.2]: the plate shows the arena's real road, drawn from `Maps.data(arena).lanes` (section 6.1).

| Part | Regular | Compact | Reference |
|---|---|---|---|
| Cell and hit pad | 150 x 132 (225 x 198 px) | 84 x 66 (75 x 59 px, and 67 x 53 px at the `s` floor 0.8) | touch rule: 50 du or more |
| Name | 15 du display, above the plate, 20 tall | 13 du, 14 tall, truncated | bn_05 serif label above the glyph |
| Plate | 72 x 72, radius 14. Side islands 60 x 60 | 46 x 46. Side 40 x 40 | bn_05 |
| Road glyph | inside the plate, 6 du margin, stroke 3 | margin 4, stroke 2.5 | T 5.2, T 7.1 |
| Twist seal | 24 round crimson seal with the omen mark, plate top right | 16 | the same seal as the match HUD (`m6-spec.md` 7.3) |
| Element discs | up to 4 x 18, under the plate, left | 12 | T 3 "heads above the glyph"; ours shows the wheel (`ui-system.md` 4.13) |
| Difficulty pips | 3 x 12 (steel, ember, crimson), under the plate, right. Filled when won | 3 x 8 | T 7.1 "best result as difficulty seals" |
| Reward tag | 28 x 28 tab hanging from the plate's bottom right, with `Islands.tagOf`. Claimed: a `Check` and 0.5 transparency | 20 x 20 | bn_05, bn_08 coloured tags under the glyph |
| Clan stamp | 32 hanko, plate top left, rotated -8 | 22 | bn_04, owner_2 "visited: white with a red mark" |
| Leader chip | the leader's headshot 20 on the ring of the picked node (parties of 2 or more) | 16 | |

States. The **leader's** profile decides open, near and fog for everyone in the party (`m4-spec.md` 5.3). The stamp, pips and tag show the **viewer's** own record.

| State | Look | Tap |
|---|---|---|
| Fog | an ink blot covers the node. No name, no glyph. Its parent island is not open yet | plate for 3 s: "???" and the parent's rule |
| Near | visible at 0.5 transparency, slate plate, `Lock` mark on it. Its parent is open but not yet won on Normal | shake, then a plate with "Win Crow Pine Pass on Normal to open" |
| Open, not won | slate plate (`MAP_SLATE`), paper road | leader: picks it. Member: peek plate |
| Won on Normal | paper plate (`MAP_PAPER`), ink road, clan stamp | same |
| Picked | plate scale 1.12, gold ring 3 du, leader chip | no change |
| Departing | picked ring pulses gold, every other node dims to 0.5 | none |
| Last main island of the province | plate 1.25x, gold stroke, crimson outer ring | as its state. Derived from `order`, no data |

Unvisited dark and visited paper white is Bad North's own read [owner_2, owner_5]. The big ringed final node is "Your Last Stand" [owner_5, T 7.1]; today that is Ember Pass.

**Peek plate** (replaces hover [bn_05, bn_08: the glyph grows into a white plate]): 220 x 96 (compact 200 x 80) paper plate above the node, or below it in the top third. Name, "On Crow Pine Pass. 12 waves", the twist's one line, the reward. Closes after `peekSeconds`, on any other tap, or when the party state changes. Tap only, no long press needed.

### 3.4 Strip (the picked island)

| Row | Regular (y, size) | Compact (y, size) |
|---|---|---|
| Island name | y 12, 30 du display | y 4, 18 du |
| Arena line | y 50, 15 du `MUTE`: "12 waves" on a main island, "On Crow Pine Pass. 12 waves" on a side island | folded into the twist line |
| Twist | y 76, h 40: seal 28, name, one line. Side islands and rethemes only | y 26, h 16: seal 16, "Ironhide. Crow Pine Pass" |
| Oni | y 122: head tokens 36 (from the arena's `types`). y 162: element discs 28 | none (ENEMIES has it) |
| Difficulty seals | y 200, 3 x (96 x 96), gap 12. States as today | y 46, 3 x (70 x 50), gap 6 (63 x 45 px) |
| Omens of the difficulty | y 304, rows of 36: seal, name, line | y 100, h 28: seals 24 with names |
| Spoils | y 384, 3 tiles 110 x 36: koban, clan XP, iron. Uses `island.factor` | y 132, 3 x (70 x 32) |
| First clear | y 428, h 28: tag icon and "First clear: 2 Stone Horn" in gold, or "Cleared" with a check | y 168, h 18 |
| Best | y 460, 13 du | hidden |
| Privacy, friend bonus | y 478 | privacy in the top row. Bonus shares the reason line |
| Reason | above START in the bottom bar | y 196, h 16 |

Every node answers "should I go here?" on the map [T 5.5]. The strip only adds the difficulty choice and the numbers.

### 3.5 ENEMIES

The existing enemy list (`Mission.luau` `renderFoes`, `Maps.roster(arena)`), unchanged in content. Regular: it covers the node field, scale 1.2. Compact: it covers the field and the strip, scale 1. The button reads BACK while it is up. The title names the island.

### 3.6 Invite sheet and invite card

Moved as they are into `src/ui/panels/PartyInvite.luau`. The card text names the island: "Aki invites you. Mossback Trail, Hard".

---

## 4. Screen: curtain with the node

`ui-system.md` 4.14 plus one row. The load hides behind the thing you picked [T 5.1, bn_09 "Preparing Island 'Stack'"].

| Element | Regular | Compact |
|---|---|---|
| Node row | centred at `{0.5, 0, 0.57, 0}`: plate 64 with the glyph and twist seal, then "Preparing Mossback Trail" 24 du display | plate 48, text 18 du |
| Title, subtitle, seal | unchanged (0.38, 0.47) | unchanged |
| Enso | unchanged at 0.68 | moves to 0.70 |
| Tip | unchanged at 0.82 | 0.84 |

- To the match: the island's plate and `curtain.preparing`. To the lobby: the home marker and `curtain.toMap`.
- With no card (first join, failures) the curtain is exactly today's.
- The row is built before `SetTeleportGui` clones the curtain, so the Roblox hand-off frame carries it. The arriving client keeps it until the curtain hides.
- The first-frame script (`src/first/Curtain.client.luau`) stays self-contained and does not draw glyphs. Only the kit curtain adds the row.

---

## 5. Screen: pre-battle (match)

Shown from the moment the curtain lifts until the player presses DEPLOY or wave 1 starts. No panel chrome: text and banners sit on the world with ink strokes and a soft dark vignette on the top and left edges, as Bad North sets its panels on fog [bn_09].

```
Regular                         MOSSBACK TRAIL
                          (gaki)(kakeri)(dozan)(boss) (Ironhide)        [Aki][Bo][+][+]
YOUR SQUAD
[portrait]=[fire] Lv 12 **  (kunai)(charm)(burn)=>
[portrait]=[wind] Lv 9  *   (kunai)=>
[portrait]=[earth] Lv 4 =>
[ OPEN SLOT ]                                            The oni wait for your signal
[ OPEN SLOT ]                                            [EXIT TO MAP] [   DEPLOY   ]
```

| Element | Regular | Compact | Reference |
|---|---|---|---|
| Island name | 44 du display, top centre, y 24 | 24 du, y 4 | bn_09 name at the top |
| Oni and omens | y 76: head tokens 36, then every omen seal in play, 28 | y 32, tokens and seals 24 | bn_09 enemy head under the name |
| Squad label | "YOUR SQUAD" 15 du at x 24, y 200 | hidden | owner_4 "Selected Commanders" |
| Squad banners | 5 x (300 x 64), gap 8, x 24, y 226: portrait 56, then a banner tail in the unit's element colour with element disc 28, "Lv 12", stars, weapon and charm marks 28 when worn, trait mark 28. A banner with less on it is shorter | 5 x (170 x 50), gap 4, x 8, y 62 to 328 (152 x 45 px): portrait 44, disc 20, level, gear marks 16 | owner_4: the build rides the banner, short banner for a thin build |
| Open slot | 64 x 64 dashed box, "OPEN SLOT" | 50 x 50 | bn_09 "Available Slot" |
| Team chips | top right, 4 x (150 x 44): headshot, name, MUSTERING or IN THE FIELD | 4 x (44 x 44) headshots with a state dot | T 5.7 |
| Status line | 15 du, right, above the buttons: `muster.hold`, then `muster.count`, or `muster.waiting` while members gather | 13 du | |
| EXIT TO MAP | 200 x 56 (300 x 84 px) steel, left of DEPLOY | 130 x 50 (116 x 45 px) | bn_09, bn_10 |
| DEPLOY | 240 x 72 (360 x 108 px) go, bottom right, 16 from the edges | 150 x 50 (134 x 45 px), 8 from the edges, in the right thumb arc | bn_10 |

Behaviour:

- **Camera.** Scriptable, orbiting `data.camera.focus` at radius `|offset.XZ| x 1.15`, height `offset.Y x 0.9`, `orbitDegPerSec` 6, FOV 50 [bn_09 turntable]. Move and jump are off and the touch stick and jump button are hidden while it is up, so the banners and DEPLOY may sit in the thumb reserves.
- **HUD.** Hidden through `Ui.modal("Muster", "Match", true, true)` (fourth argument: no blur).
- **Timer.** The server holds the wave 1 timer while anyone musters, for at most `holdSeconds` (20) after the gather ends. The first DEPLOY releases it, and the 30 s start vote runs as today. A player still on the screen when wave 1 starts is dropped into the field.
- **DEPLOY** is not the start vote. It puts you in the field with the vote card, hotbar and full-refund placing, as today. Bad North's Deploy starts the fight [bn_10]; ours keeps the place-before-wave-1 step a tower defense needs.
- **EXIT TO MAP.** Only on this screen. First tap arms it for 3 s and the button reads "RELOADS. TAP AGAIN" (the kick button's pattern). Second tap returns that player alone. No reward, no loss recorded. The others play on; the team size is worked out again as for any leaver before wave 1 [T 7.2].
- **Squad swap** (`Config.MUSTER.swap`, slice S10, owner question 2). Tap a banner or open slot: a sheet of the player's owned ninjas (the Ninjas grid, read only cards), tap one to put it in that slot. Allowed only on this screen, so nothing can be placed yet [T 7.2].

---

## 6. Art

### 6.1 Code-drawn first

Everything below works with no upload. Existing painted ids from `src/shared/UiAssets.luau` are used where they fit.

| Piece | How | Existing art used |
|---|---|---|
| Paper | full-screen Frame `MAP_PAPER`, vertical gradient to `MAP_WASH` at the right edge (the far, unknown side, as Bad North's sea pales to the east [bn_05]) | `panel_paper` as a 9-slice scroll over it when present |
| Wash | `Ui.pattern(paper, "seigaiha", MAP_INK, 0.93)`: the wave pattern is our seigaiha and Bad North's sea [bn_05, T 5.8] | `pattern_seigaiha` |
| Strip, bars | panel chrome as on every panel | `panel_lacquer`, `header_mission`, `gloss_band`, `close_seal` |
| Road glyph | `kit/Glyph.luau`: each lane's points are thinned to at most 24 segments, fitted to the box keeping aspect, drawn as rotated rounded Frames. A bar across the road at each gate's `d`. A `SEAL` red diamond at the shrine end, an ink dot at the portal. Built once per arena and cloned | none |
| Plate | rounded Frame, 2 du ink stroke. Tint by theme: none `MAP_PAPER`, `volcano` 236, 196, 170, `ice` 206, 226, 236 | none |
| Fog | three overlapping circles in `MAP_FOG`, 0.1 transparency | none |
| Stamp | `Ui.hanko` | none |
| Paths | rotated Frames: 2 du dots, or one 5 du rounded bar per segment | none |
| Reward tag | small tab with a mark: `Horn`, `Lantern` (boost), `Tag` (reroll), `Cord`, `Reed`, `Coal`, `Iron`, or `Ui.koban` | `mat_*`, `koban` |
| Oni head tokens | the `Oni` mark on a round 36 plate, with the type name under it in the strip | `oni` |
| Element discs, omen seals, lock, check | existing marks | `element_*` |
| Home marker | `Gate` mark in a ring | `gate` |
| Squad banners | Frame with a gradient in the element colour and two rotated squares for the swallow tail | none |

New tokens (`src/ui/Tokens.luau`): `MAP_PAPER` 226, 216, 192. `MAP_WASH` 168, 172, 160. `MAP_SLATE` 74, 82, 96. `MAP_FOG` 196, 190, 172. `MAP_INK` 36, 34, 40.

One art language at every scale [T 5.8]: the same glyph, twist seal and oni tokens appear on the node, the curtain, the pre-battle screen and the match HUD.

### 6.2 Images the owner could upload (optional)

Each gets a name in `UiAssets.ids` with id 0, so the code-drawn version stays until it is uploaded. 256 px sources unless noted.

| Name | What | Replaces |
|---|---|---|
| `map_paper` | 1024 x 576 ink-wash province: paper grain, far mountains, mist | the gradient paper |
| `map_fog` | 512 soft ink cloud | the three circles |
| `map_plate`, `map_plate_dark` | torn paper roundel, light and slate | the plate Frames |
| `map_stamp` | clan "cleared" stamp | `Ui.hanko` on nodes |
| `map_brush` | 512 x 64 dry brush stroke, sliced along its length | path bars |
| `map_hold` | Crow Pine Hold marker | the gate ring |
| `head_gaki`, `head_kakeri`, `head_dozan`, `head_tobi`, `head_kanabo`, `head_boss` | oni heads | the Oni mark tokens |

12 images. None blocks the build.

---

## 7. Server rules and remotes

The server owns the pick, the unlocks, the omens, the reward and every pre-battle action. No client message carries a price, an amount, a factor or a result. Every remote goes through `Core/Guard` (rate limit, argument types, loaded profile), as in `m4-spec.md` 5.5.

### 7.1 Lobby

| Remote | Arguments | Checks | Codes |
|---|---|---|---|
| `PartySetIsland` (function, new) | `islandId: string64` | caller is the leader. Party `Forming`. `Islands.get(id)` exists. `Progress.mapOpen(leader maps, id)` | `NOT_LEADER`, `BAD_STATE`, `BAD_MAP`, `LOCKED` |
| `PartySetMap` (kept) | `mapId` | now picks `Islands.of(mapId)`. Old checks keep passing | as today |
| all other `Party*` remotes | unchanged | difficulty unlocks read the island id | |

On success: `party.island = id`, `party.map = island.map`, difficulty drops to Normal if it is not unlocked on the new island, ready flags clear, state is sent. `BAD_MAP` and `LOCKED` are forged codes (the client never offers them) and are logged.

`PartyState` additions:

| Field | Value |
|---|---|
| `island`, `islandName` | the pick |
| `nodes` | `[islandId] = { open, near, won = { normal, hard, nightfall } }` from the **leader's** profile. `near`: not open, and its `unlock` island is open |
| `arrival` | only in the one send after a return (7.2), only to that player |
| `map`, `mapName`, `mapsOpen`, `unlocked` | kept. `unlocked` is for the picked island |

Gate banner and invite text use `islandName`.

### 7.2 Return to the map [CM-1]

`Lobby/Welcome.arrive`, for an arrival with a valid return hint (the hint is still checked like a ticket and must name the arriving user):

1. Wait for the profile, as today. Set player attribute `MapPending = true` (cleared when the state is sent, or after 5 s).
2. Find or make the party: if a party re-formed from the same old party id exists and is `Forming`, join it. Otherwise create one with no gate, privacy `Friends`, at once. A second old member arriving within `reformWindow` joins it. If the old leader arrives later, they become the leader.
3. Pick the island: the first id in `ledger.last.opened` that is a main island, else `ledger.last.islandId` if open, else `hint.island`, else the furthest open main island. Difficulty: the played one if unlocked there, else Normal.
4. If `ledger.last` is not yet shown: build `arrival = { island, difficulty, won, waves, koban, firstClear, bundle, opened }` **from the profile's `ledger.last`**, never from the hint, and mark it shown. No welcome toast.
5. Send `PartyState` (with `arrival` for this player). The party is not flagged `reformed`, so the screen opens.

A return with no valid hint behaves as today: courtyard, toast. EXIT TO MAP arrives with a valid hint and no unseen ledger entry: the map opens with no payoff.

Hint additions: `island`, `leader`. Both optional, both validated (short string, whole number that is in `members`).

### 7.3 Travel and arrival

Ticket: one optional field, `island`. `v` stays 1.

| # | Check (added to `m4-spec.md` 9.3) | If it fails |
|---|---|---|
| A2 | `island` is nil or a string under 64 characters | refuse, log forged |
| A5 | `Islands.get(island)` exists and its `map` equals the ticket's `map` | use `Islands.of(map)`, log forged |
| A6 | from the leader's profile on the match server: the island is open and the difficulty is unlocked on it | fall back to the furthest open main island and the best unlocked difficulty, team toast, log forged |

On open: workspace attributes `IslandId`, `IslandName`, `Theme` (or ""), then `MapName = IslandName` after `Waves.reset`. `Waves.applyOmens` reads `Islands.omens(IslandId, Difficulty)`.

Reward (`Core/Rewards.grant`): `info.islandId` (missing or unknown: `Islands.of(mapId)`). Uses the island's `factor` and `material`, the arena's wave count, writes `progress.maps[island.id]`, pays the first-clear koban as today, and pays `island.reward` through `Rewards.give` in the same frame behind the same ledger entry. `MatchResult` gains `island = { id, name }` and `bundle`.

`Curtain` event payload: `(on, tip?, card?)` with `card = { kind = "island", id }` or `{ kind = "map" }`. The client looks the id up in `Islands` and ignores an unknown one.

### 7.4 Match: pre-battle

New module `Match/Muster.luau`. Attributes: workspace `Muster` (boolean), `MusterEnds` (clock seconds); player `Mustering` (boolean).

| Remote (function) | Arguments | Checks | Codes |
|---|---|---|---|
| `MusterDeploy` | none | match state `Vote`. Caller is `Mustering` | `BAD_STATE` |
| `MusterSwap` | `slot: number, unitUid: string64` | `Config.MUSTER.swap`. State `Vote`. Caller `Mustering`. `slot` whole, 1 to 5. The new 5 slots pass `Squad.validate` against the caller's owned units. Profile loaded and not releasing | `BAD_STATE`, `BAD_ARGS`, `NO_PROFILE`, `Squad` codes |
| `ExitToMap` | none | state `Vote`, wave 0. Caller `Mustering`. Not already returning | `BAD_STATE` |

- `Muster.begin()` runs where the gather ends today (`Arrival`, in place of `Waves.hold = false`): every present player gets `Mustering`, `Waves.hold = true`, `MusterEnds = now + holdSeconds`.
- The hold ends at the first `MusterDeploy`, at `MusterEnds`, or when nobody is mustering. Then `Waves.hold = false` and the 30 s timer runs.
- Wave 1 starting clears every `Mustering`.
- A player who arrives after the gather, still in `Vote`, starts `Mustering` and does not restart the hold.
- `MusterSwap` writes `loadout.slots`, touches the save and calls `Progression.sendLoadout`. A unit only earns XP if placed, as today.
- `ExitToMap` calls `Arrival.toLobby({ player })` with the normal return hint. Nothing is granted.
- Forged (a fair client never sends them): any of these outside `Vote`, a bad slot, a unit not owned. Logged.

---

## 8. Party behaviour

| | Leader | Member |
|---|---|---|
| Whose map | their own profile: fog, near, open | the leader's. Title reads "Aki's map" |
| Stamps, pips, reward tags | their own record | their own record (first-clear rewards go to each player who has not cleared it, `m4-spec.md` 5.3) |
| Tap an open node | picks it for the party | peek plate only |
| Tap a locked node | shake and the rule | peek plate with the rule |
| Picked node | gold ring | gold ring with the leader's headshot chip |
| Strip | seals and privacy are buttons | same content, seals and privacy not pressable |
| Bottom right | START, live when everyone is ready. CANCEL while departing | READY, then WAITING |
| A new pick | | their READY clears, with a toast "Aki picked Mossback Trail" |
| Leader leaves | | the longest waiting member leads. The map redraws from the new leader's profile. If the pick is locked for them, the server moves it to their furthest open main island |
| Pre-battle | own squad banners, own DEPLOY | same. Team chips show who is still mustering |
| EXIT TO MAP | leaves alone. The others play on | same |
| Return | lands in the re-formed party as leader | joins it. Each player sees their own koban count; nodes animate from the leader's record |

A leader can bring friends to an island they have not opened, as today.

---

## 9. Motion

Springs are the presets in `Config.UI_MOTION` through `Ui.motion` (`morph`, `settle`, `rise`, `pop`, `stamp`, `cheer`). Exits are tweens: `exit` 0.16 s, `dismiss` 0.18 s. Every motion is interruptible. At most 12 objects in a stagger. With **Reduce motion** (`Ui.reducedMotion()`): fades of 0.15 to 0.2 s only, no scale, slide, draw, pulse, orbit or count.

| # | Moment | Motion | Reduce motion |
|---|---|---|---|
| M1 | Map opens from a gate | ink slash 0.3 s, paper fades in 0.18 s, nodes `rise` from 0.2 with 30 ms stagger in `order`, then paths fade in 0.2 s | cross-fade 0.2 s |
| M2 | Node press | 0.96 on press, `pop` back | none |
| M3 | Pick | ring `stamp` from 1.3 to 1, plate `settle` to 1.12, old plate `settle` to 1. Strip rows cross-fade 0.12 s, seals `rise` | ring fades 0.15 s |
| M4 | Peek plate | `morph` from the node, scale 0.92 to 1. Out: `exit` | fade |
| M5 | Locked tap | shake 4 du, 2 cycles, 0.18 s, then M4 | M4's fade only |
| M6 | Departing | picked ring pulses 0.4 s, others dim over 0.18 s | steady gold ring |
| M7 | Curtain node row | plate `stamp` at +0.2 s, text fades 0.18 s | fade |
| M8 | Pre-battle in | name `rise` at +0.25 s after the curtain, banners `rise` 40 ms stagger, buttons `rise`. Orbit 6 degrees a second | fade 0.2 s. Camera still, at the map's own `camera` focus and offset |
| M9 | DEPLOY | panels `exit` with an 8 du drop, camera 0.6 s Quad InOut to behind the player, then HUD `rise` 250 ms | panels fade, 0.2 s ink dim, camera cut, HUD fade |
| M10 | EXIT armed | button `pop`, text swap | text swap |
| M11 | Return payoff | section 9.1 | section 9.1 |
| M12 | Idle | START shine every 4 s (existing `Ui.shine`). Nothing else loops | none |
| M13 | Province swap | field `settle` slide, 40 du | cross-fade |

### 9.1 Return payoff [T 5.4, bn_03, bn_04]

The map is drawn in its **before** state (no new stamp, opened islands still `near`) and steps forward. Times are seconds after the curtain is off, from `Config.CLAN_MAP.arrival`.

| t | Beat | Motion | Reduce motion |
|---|---|---|---|
| 0.0 | the played node glows gold | ring fades in 0.2 s, holds to 0.6 [bn_04 gold node] | ring appears |
| 0.6 | win: the clan stamp lands and the difficulty pip fills. First win of the island: the plate turns from slate to paper | stamp `stamp` from 1.8, rotation -14 to -8. Plate colour 0.2 s | fade 0.15 s |
| 0.6 | first win with an island reward: the tag flips to a check and "+2 Stone Horn" rises 16 du from it and fades | `rise`, then `exit` | text shown 1.2 s |
| 1.0 | each newly opened island: brush path draws from the played node, fog fades, the node rises, a NEW tag stamps on | path width grows along its length in 0.5 s, 0.12 s apart. Fog 0.4 s. Node `rise`. Tag `stamp` [bn_04 arrow draws, T 7.1 "fog lifts"] | all appear with a 0.2 s fade |
| 1.0 | koban: "+600" counts up beside the koban pill, the pill's total counts with it | `Ui.motion.count`, 0.4 to 1.2 s [bn_04 gold counts up on the button] | final value, one 0.15 s flash |
| end | the pick moves to the server's choice (7.2 step 3), START shines | M3 [bn_04 Next Turn turns yellow] | ring appears |

A loss: beat 0.0 only, then the koban count. No stamp. Any tap skips to the end state. Buttons are live from t 0.

---

## 10. Build slices

One builder each. No file is in two slices. Each slice ends with: `rojo build` passes for the three projects, Play starts with no new Output errors, its tests pass, one local commit on its own branch. The tester owns Studio (`v1-grill.md` Q13).

Order: S1, then S2 to S5 in parallel, then S6, S8, S9 in parallel, then S7 and S10, then S11.

| # | Slice | Files (only this slice edits them) | Needs | Tests |
|---|---|---|---|---|
| S1 | **Data and rules.** `Islands` with the nine rows and its API. `at` and `province` on the three `Maps` rows. `Progress.mapOpen` through `Islands`. Config and every string in 1.6 | `src/shared/Islands.luau` (new), `src/shared/Maps.luau`, `src/shared/Progress.luau`, `src/shared/Config.luau`, `src/shared/Strings.luau`, `src/server/Dev/CMData.luau` (new) | none | T1 to T6 |
| S2 | **Rewards per island.** `Rewards.grant` by island (factor, material, progress key, first-win bundle, `ledger.last` fields, `MatchResult` fields). `Progression` passes `islandId` from the workspace attribute | `src/server/Core/Rewards.luau`, `src/server/Match/Progression.luau`, `src/server/Dev/CMRewards.luau` (new) | S1 | T7 to T11 |
| S3 | **Lobby party and return.** `party.island`, `PartySetIsland`, `PartyState` fields, default pick, leader change repick, island in the trip, ticket, hint and curtain card, return to the map (7.2), `MapPending` | `src/server/Lobby/Party.luau`, `src/server/Lobby/Remotes.luau`, `src/server/Lobby/Welcome.luau`, `src/server/Lobby/Start.luau`, `src/server/Core/Travel/init.luau`, `src/server/Core/Travel/Mock.luau`, `src/server/Dev/CMParty.luau` (new) | S1 | T12 to T21 |
| S4 | **Match arrival and muster.** Ticket checks A2, A5, A6 for islands, workspace attributes, omens by island, hint fields, `Muster` module with its three remotes and the timer hold | `src/server/Match/Arrival.luau`, `src/server/Match/Waves.luau`, `src/server/Match/Muster.luau` (new), `src/server/Match/Start.luau`, `src/server/Dev/CMMuster.luau` (new) | S1 | T22 to T31 |
| S5 | **Kit: glyph and node.** `Glyph` (pure fit and thinning, then the Frames), `MapNode` (every part and state in 3.3, both sizes), map tokens, the 12 asset names at id 0 | `src/ui/kit/Glyph.luau` (new), `src/ui/kit/MapNode.luau` (new), `src/ui/Tokens.luau`, `src/shared/UiAssets.luau` | S1 | T32 to T34 |
| S6 | **Clan Map screen.** The screen in section 3 from `PartyState`: field, paths, home marker, strip, top row, bottom bar, ENEMIES, peek plate, province arrows. Invite sheet and card moved out. `Mission.luau` deleted. `Ui.panels.mission` keeps pointing at the new screen so the lobby HUD needs no edit. `DevMission` keeps `state`, `press`, `pixels`, `foes` and gains `nodes`, `bounds`, `arrivalLog` | `src/ui/panels/ClanMap.luau` (new), `src/ui/panels/PartyInvite.luau` (new), `src/ui/panels/Mission.luau` (removed), `src/client/lobby/MissionCtl.client.luau` | S1, S3, S5 | T35 to T46 |
| S7 | **Return payoff.** Section 9.1 as `MapArrival.play(m, arrival, done)` on the handles in 10.1. Skip on tap. Event log for the test | `src/ui/kit/MapArrival.luau` (new) | S6 | T47 to T50 |
| S8 | **Curtain card.** Node row on the kit curtain, the `card` argument, row kept in the teleport gui clone, lobby curtain waits for the map while `MapPending` | `src/ui/kit/Curtain.luau`, `src/client/core/CurtainCtl.client.luau`, `src/first/Curtain.client.luau` (only if the arriving gui hand-off drops the row) | S3, S5 | T51 to T54 |
| S9 | **Pre-battle screen.** Section 5 without the swap sheet: orbit camera, panels, team chips, status line, DEPLOY, EXIT TO MAP with arming. `Ui.modal` gains a fourth argument `noBlur`. Results: RETURN reads `results.toMap`, the island reward line under First clear | `src/ui/panels/Muster.luau` (new), `src/client/match/Muster.client.luau` (new), `src/client/match/Hud.client.luau`, `src/client/core/Ui.luau` | S4, S5 | T55 to T64 |
| S10 | **Squad swap sheet.** Only if the owner says yes (question 2). `Muster.luau` opens it when the module is present and `Config.MUSTER.swap` is true | `src/ui/panels/MusterSwap.luau` (new) | S9 | T65 to T67 |
| S11 | **Acceptance.** Run every test, capture both sizes to `docs/testing/clanmap/`, record commands and results | `docs/testing.md`, `docs/testing/clanmap/*` | all | all |

Notes for builders:

- Dev check modules are found by `Dev/Checks.luau` by itself (it walks its siblings). Do not edit `Checks.luau`.
- S6 calls `MapArrival.play` only if the module exists. Without it, an `arrival` shows the end state at once.
- `Mock.luau` in S3 changes only if the mock builds its own ticket or curtain call. If it does not, leave it.
- S9 is the only slice that edits `Ui.luau` and `Hud.client.luau`.

### 10.1 Contract between S6 and S7

`ClanMap.build` returns `m` with:

```lua
m.nodes[islandId] = { cell, plate, stamp, pips = { normal, hard, nightfall }, fog, ring, tag, newTag }
m.paths[childId] = { faint, brush }      -- the edge into that child
m.koban = { pill: TextLabel, gain: TextLabel }
m.renderHeld(arrival)                    -- draws the before state for this arrival
m.render()                               -- draws the true state
```

`MapArrival.play(m, arrival, done)` runs 9.1, calls `m.render()` at the end, then `done()`. It appends `{ beat, t }` to `MapArrival.log`.

---

## 11. Acceptance tests

Run through the Studio MCP on the Dev build with mocks. Server checks: `return game.ServerStorage.DevChecks:Invoke("run", "<names>")`. Client reads: the `DevMission` and `DevMuster` BindableFunctions (`state`, `press`, `pixels`, `nodes`, `bounds`, `arrivalLog`). Sizes are forced with `Layout.forceViewport` and touch input, as `DevMission pixels` does today. Captures with `screen_capture`.

### 11.1 Data (S1, `run cmdata`)

| # | Test | Pass |
|---|---|---|
| T1 | Registry | 9 islands. Ids unique. 3 are `main` with ids equal to `Maps.list` ids. Every `map` is a built arena, every `unlock` is a listed island, every twist is in `Omens`, no unlock cycle |
| T2 | Omens | `Islands.omens(id, diff)` for all 27 pairs: twist first, no repeats, main islands equal `Maps.omens`. `crow_mossback` on Nightfall is ironhide, swift, siege |
| T3 | Unlock regression | for 8 sample `progress.maps` tables, `Progress.mapOpen` and `Progress.unlocked` on the three map ids give the same answers as before this change (expected values typed in the check) |
| T4 | Side unlock | with only Crow Normal won: `crow_mossback`, `crow_hollow`, `bamboo_marsh` open. `marsh_ford`, `ember_pass` closed |
| T5 | No overlap | node cells from `at` do not overlap each other or the home marker, and stay inside the field, at 852 x 536 with 150 x 132 cells and at 464 x 216 with 84 x 66 cells |
| T6 | One-row adds | a test row `{ id = "t_ice", map = "crow_pine_pass", theme = "ice", kind = "main", province = 2, ... }` added in memory appears in `Islands.list` with theme and province set, and `Islands.omens` works. A test `Maps` row with `at` yields a main island. Nothing else is edited |

### 11.2 Rewards (S2, `run cmrewards`)

| # | Test | Pass |
|---|---|---|
| T7 | Main island unchanged | `grant` for Crow Pine Pass Normal win, fresh profile: 600 koban plus 300 first clear, 100 clan XP, same materials as before the change |
| T8 | Side island | `crow_mossback` Normal win, 12 waves: koban `round(600 x 1.10)` = 660 plus first clear 330. `progress.maps.crow_mossback.normal.wins == 1`. `progress.maps.crow_pine_pass` untouched. 2 Stone Horn added. `ledger.last.bundle.mats.horn_earth == 2` |
| T9 | Bundle once | a second win on any difficulty of the same island pays no bundle. A loss pays none |
| T10 | Opened | first Normal win on Crow Pine Pass: `ledger.last.opened` holds `crow_mossback`, `crow_hollow`, `bamboo_marsh`. A second win: empty |
| T11 | Bad island | `info.islandId = "nope"` or a number: the grant uses the arena's main island and does not error |

### 11.3 Lobby and party (S3, `run cmparty`)

| # | Test | Pass |
|---|---|---|
| T12 | Default pick | new gate party, fresh profile: `island == "crow_pine_pass"`. With Bamboo open and last played `crow_hollow`: `crow_hollow` |
| T13 | Pick | leader `PartySetIsland("crow_mossback")` with Crow won: ok, `party.map == "crow_pine_pass"`, a ready bot's flag cleared |
| T14 | Refusals | member calls it: `NOT_LEADER`. Locked island: `LOCKED`. `"nope"`, `123`, a 200 character string: `BAD_MAP` or `BAD_ARGS`. While Departing: `BAD_STATE`. All logged by Guard, state unchanged |
| T15 | Difficulty carry | party on Crow Hard, leader picks an island with only Normal open: difficulty becomes Normal |
| T16 | State fields | `PartyState.nodes` has 9 entries. For the T4 profile: open = `crow_pine_pass`, `crow_mossback`, `crow_hollow`, `bamboo_marsh`. Near = `marsh_ford`, `marsh_still`, `ember_pass`. Fog = `ember_run`, `ember_ash`. `won.normal` is true only on `crow_pine_pass` |
| T17 | Leader change | leader with Ember open leaves, a fresh bot leads: the pick moves to `crow_pine_pass`, `nodes` is rebuilt from the bot's profile |
| T18 | Ticket | START on `crow_mossback` Hard: the mock ticket has `island = "crow_mossback"`, `map = "crow_pine_pass"`, `diff = "hard"`. The `Curtain` event carried `{ kind = "island", id = "crow_mossback" }` |
| T19 | Return, solo | `endMatch won` then return: the player is in a party with no gate within 1 s, `PartyState.arrival` matches `ledger.last` (koban, firstClear, opened), `ledger.last.shown == true`, no welcome toast sent |
| T20 | Return, forged hint | a hint naming another user, or with a 100 character island: no party, no map, courtyard and toast as today. The koban in `arrival` never comes from the hint: a hint with `koban = 99999` changes nothing |
| T21 | Return, party of two | two old members return 5 s apart: one party, the old leader leads, each gets their own `arrival` |

### 11.4 Match arrival and muster (S4, `run cmmuster`)

| # | Test | Pass |
|---|---|---|
| T22 | Attributes | `scene Match` with a `marsh_ford` Normal ticket: `IslandId == "marsh_ford"`, `MapId == "bamboo_marsh"`, `MapName == "Reedbreak Ford"`, `Omens == "siege"` |
| T23 | Twist in play | on that match a gate hit deals 1.5x the Normal Bamboo Marsh value |
| T24 | Forged ticket | `joinData` with `island = "crow_mossback"` and `map = "ember_pass"`: island becomes `ember_pass`, Guard logs `BAD_TICKET`. `island = 5`: refused |
| T25 | Locked island | leader profile without Crow won, ticket for `crow_mossback`: falls back to `crow_pine_pass`, team toast |
| T26 | Hold | after the gather: `Muster == true`, the wave timer does not move for 5 clock seconds. `MusterDeploy`: `Mustering` false, the timer runs, state still `Vote` |
| T27 | Hold cap | nobody deploys: at 20 s the timer starts by itself. At wave 1 every `Mustering` is false |
| T28 | Deploy refusals | `MusterDeploy` twice: second is `BAD_STATE`. In state `Wave`: `BAD_STATE` |
| T29 | Swap | `MusterSwap(2, <owned uid>)`: `loadout.slots[2]` changes, a `Loadout` event is sent. Refused: slot 0, slot 6, slot 1.5, a uid not owned, a uid already in another slot, after `MusterDeploy`, with `Config.MUSTER.swap = false` |
| T30 | Exit | `ExitToMap` while mustering: the player returns with a valid hint, `ledger.matches` unchanged, no loss recorded. After deploying: `BAD_STATE`. In state `Wave`: `BAD_STATE` |
| T31 | Exit in a party | two players, one exits: the other's match goes on, `TeamSize == 1`, shrine HP is the solo value |

### 11.5 Kit (S5)

| # | Test | Pass |
|---|---|---|
| T32 | Glyph fit | `Glyph.fit` for each arena at 60 and 34 du boxes: every segment end inside the box, at most 24 segments a lane, Ember Pass has two lanes that share their tail, aspect kept within 1% |
| T33 | Node states | a gallery of one node in each state of 3.3 at both sizes, captured. Fog shows no name. Near shows the Lock mark |
| T34 | Fallback art | with every `map_*` and `head_*` id at 0 the gallery draws with no missing image. With `UiTestImage` set, the image paths draw |

### 11.6 Clan Map screen (S6)

| # | Test | Pass |
|---|---|---|
| T35 | Opens from a gate | walk the character into gate A (`character_navigation` or `bot gate`): within 1 s `DevMission state` reports the map open, 9 nodes, the pick ringed |
| T36 | Fits 1920x1080 | `bounds`: every visible object inside the safe area. Capture `clanmap-regular.jpg` |
| T37 | Fits 667x375 | `bounds` at 667x375 touch: same. Nothing overlaps (`nodes` returns each cell's rectangle). Capture `clanmap-compact.jpg` |
| T38 | Touch targets | `pixels 667x375`: the smallest button side on the map, the invite sheet and the card is 44 px or more |
| T39 | Leader pick | `press node crow_mossback`: the server's party island changes, the ring moves, the strip shows "Mossback Trail", "On Crow Pine Pass", the Ironhide seal, "First clear: 2 Stone Horn" |
| T40 | Locked tap | `press node ember_pass` on a fresh profile: no remote sent (Guard count unchanged), a plate with "Win Bamboo Marsh on Normal to open" |
| T41 | Member view | as a member (bot leads): title "<bot>'s map", `press node` sends nothing and shows the peek plate, the seals are not pressable, the button reads READY |
| T42 | Viewer's record | leader has Crow won, the viewing member has not: the node is open for both, the member's node has no stamp and hollow pips |
| T43 | Spoils | strip koban for `crow_mossback` Normal on a fresh profile reads 990 (660 plus 330). After a win it reads 660 |
| T44 | ENEMIES | `press enemies` on `marsh_ford`: the list equals `DevMission foes` for `bamboo_marsh`. BACK returns |
| T45 | Departing | START solo: ring pulses, other nodes at 0.5, button CANCEL, the count runs. CANCEL returns to Forming |
| T46 | Old paths | `DevMission press leave`, `privacy`, `openInvites`, `answer`, `change` all still work. DEPLOY on the lobby HUD opens the map |

### 11.7 Return payoff (S7)

| # | Test | Pass |
|---|---|---|
| T47 | Order | after T19's return, `arrivalLog` is glow, stamp, paths, koban, done, in that order, with times within 0.1 s of `Config.CLAN_MAP.arrival` |
| T48 | Before and after | at t 0.3 `crow_pine_pass` has no stamp and `bamboo_marsh` is near. After `done`: stamp shown, three islands open, the pick is `bamboo_marsh`, the koban pill equals the profile |
| T49 | Loss | return after `endMatch lost`: log is glow, koban, done. No stamp |
| T50 | Reduce motion and skip | with Reduce motion: `done` within 0.4 s, end state correct, no scale or position tween started (the motion module's log). A tap at t 0.2 jumps to the end state |

### 11.8 Curtain (S8)

| # | Test | Pass |
|---|---|---|
| T51 | Card | on T18's start the curtain has a row with the glyph and the text "Preparing Mossback Trail" at both sizes, clear of the title, enso and tip (rectangles do not overlap) |
| T52 | No card | `DevCurtain show` with no card: no row, layout as before |
| T53 | Teleport gui | the instance passed to `SetTeleportGui` (read through a Studio hook on the pcall) contains the row |
| T54 | Lands on the map | on return the curtain hides only after the map reports open: no frame of the courtyard HUD between them (`DevCurtain log` hide time is after the map's open time) |

### 11.9 Pre-battle screen (S9, S10)

| # | Test | Pass |
|---|---|---|
| T55 | Shows on arrival | after travel, when the curtain hides: `DevMuster state` open, camera `Scriptable`, the Match HUD hidden, no `BlurEffect` size above 0 |
| T56 | Content | name is the island's. Head tokens equal the arena's `types`. Omen seals equal the workspace `Omens`. Five banners match `ProfileView.data.loadout`, empty slots read "OPEN SLOT" |
| T57 | Fits both sizes | `bounds` and `pixels` at 1920x1080 and 667x375: inside the safe area, every button 44 px or more. Captures `muster-regular.jpg`, `muster-compact.jpg` |
| T58 | Orbit | the camera's bearing about the focus changes by 6 degrees a second, within 10%. With Reduce motion it does not change |
| T59 | DEPLOY | `press deploy`: the server clears `Mustering`, panels gone within 0.3 s, camera `Custom` within 1 s, HUD visible, the start vote card showing, a unit can be placed and sold at full refund |
| T60 | Wave 1 drop | never pressing DEPLOY: at wave 1 the screen closes by itself and the HUD is up |
| T61 | EXIT arming | first `press exit`: text "RELOADS. TAP AGAIN", no remote. After 3 s it resets. Two presses inside 3 s: the player is back on the Clan Map with no payoff |
| T62 | Team chips | with a bot that has deployed and one that has not: chips read IN THE FIELD and MUSTERING |
| T63 | Results | results RETURN reads "CLAN MAP". After a first win on `crow_mossback` the Spoils box shows "Island reward: 2 Stone Horn" |
| T64 | Full loop | gate, map, pick `crow_mossback`, START, DEPLOY, `endMatch won`, CLAN MAP: the map shows the stamp on Mossback Trail and the tag checked. Three taps from results to the next DEPLOY |
| T65 | Swap sheet | tap banner 2, tap an owned ninja: banner 2 changes, the hotbar after DEPLOY has it |
| T66 | Swap limits | a ninja already in the squad is shown dimmed and cannot be picked. The sheet cannot open after DEPLOY |
| T67 | Swap fits | sheet buttons 44 px or more at 667x375 |

### 11.10 Regression (S11)

`run m6data,m6maps,m6unlock,m6gates,v1gate,v1team,coop,review` plus the M4 travel and party checks still pass. `#Maps.list == 3`.

---

## 12. Decisions made in this spec

| # | Decision | Why |
|---|---|---|
| D1 | A separate `Islands` table; `Maps` stays the arena table | `Maps.list` has many readers that mean "built arena". Main islands are derived, so a new map is still one `Maps` row [CM-3] |
| D2 | Island id is the progress key, main island id equals map id | no migration, old saves read the same |
| D3 | Twists are existing omens only, one per side island | no new rules to balance while the three maps are being finished [CM-3] |
| D4 | The map is one fixed page per province, no pan or zoom | touch rules: tap and long press only. Later provinces page with arrows |
| D5 | The strip is always open | the party always has a pick, so the map never has an empty state and START is always one tap away [T 5.4] |
| D6 | Tap replaces hover: a 3 s peek plate | `ui-system.md` section 5 [bn_05, bn_08] |
| D7 | Pre-battle DEPLOY is not the start vote | placing before wave 1 stays. The wave timer is held so reading the screen costs nothing |
| D8 | EXIT TO MAP is per player, armed by a first tap, no party vote | simplest rule that cannot strand anyone [T 7.2] |
| D9 | After a win the server picks the next island | one obvious next step [T 5.4] |
| D10 | Return opens the map for a solo player too, in a party with no gate | CM-1: a match ends on the map |
| D11 | The lobby HUD's DEPLOY button stays and opens the map | it exists today. Owner question 1 |
| D12 | Side island wins do not count for quests yet | keeps `Core/Quests.luau` out of this work |

## 13. Ideas for later

- Night Raid: a run mode with the frontier and fatigue [CM-2, T 7.3].
- Recruit islands: win to recruit the ninja on the banner [T 7.2].
- A member's tap pings the node for the leader.
- Theme art slice: palette and lighting per `theme` on the match server.
- Side island wins in Orders.

## 14. Questions only the owner can answer

1. **DEPLOY on the lobby HUD.** CM-1 says the map opens from the Mission Gates. The HUD's DEPLOY button also opens it today without walking. Keep it, or gates only?
2. **Squad swaps on the pre-battle screen** (teardown question 4, not yet answered). Build slice S10, swap on that screen only, or leave the squad fixed in the lobby?
3. **Side island rewards.** The first-win rewards include one free Drum charge and two rerolls, which the Market also sells. Fine as a taste, or materials and koban only?
4. **Names.** Mossback Trail, Old Pine Hollow, Reedbreak Ford, Stillwater Bend, Cinder Run, Ashfall Rest, and the province name "The Home Passes". Approve or rename?
