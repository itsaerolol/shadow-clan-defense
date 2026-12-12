# Shadow Clan Defense: world pass spec (winding roads, a world that moves, new trees)

Written 2026-12-12 by the design lead. Model: Fable. Every rule cites a reference id from section 1 or a file path.

The owner asked for three things [R1]:

1. Only windy roads. Roads may cross and may loop. Never a 90 degree turn.
2. Everything in the world moves: gates breaking and being upgraded, and the rest, down to tree leaves.
3. No ball-canopy trees.

Rules this spec keeps:

- Original art only. Aether is for feel. Parts only. No meshes, no uploads, no catalog ids [R6 2.3, R9 A4, M3-9].
- Server owns oni positions and placement checks [R8 section 10].
- All tunable numbers live in `src/shared/`. Config keys are named in each section.
- Touch first. This spec adds no new tappable thing. Gate pads and unit tap targets keep their sizes [R7 2.6, 2.8].
- Reduce motion means fades only. Low detail cuts counts and distances [R7 6.1].
- No ground coin pickup. Art styles A to G stay declined.

State of the build when this was written: M6 S1 to S6 are committed (`b6122a5`). S7 (Bamboo Marsh art) was started on straight legs and is parked in `art/parked-s7/` [R16].

---

## 0. What changes

| Area | Today | After this pass |
|---|---|---|
| Lane data | 6 to 8 hand waypoints, right-angle corners (`src/shared/maps/*.luau`) | a `road`: start, heading and a list of straight and arc pieces. Sampled to waypoints 2 studs apart |
| Turn limit | none. M3-4 hides corners under a radius 4 fillet (`MapArt.luau:211`) | no turn tighter than radius 12, in the gameplay lane itself. A pure check fails the build of any map that breaks it |
| Path length and gate `d` | 205, 284, 200 and 200 | the same. Pieces sum to the same lengths by construction |
| Gate and pad positions | hand literals | follow the road at the same `d`. Gates move 1 to 13 studs. Ember Pass's rifts move about 30 (section 2.7) |
| Road art | long boxes, fillets, chevrons | curved strips, an edge band, kerb stones, chevrons that follow the curve |
| World motion | chevron pulse, portal swirl, cloth tails | every object has a motion row (section 3). One client runner |
| Trees | Ball canopies (`MapArt.luau:400`), disc pines (`MapArt.luau:389`) | layered faceted clumps from data. No Ball, no Cylinder in any tree |
| M6 slices | S7, S8 art on straight legs | 10 new slices WS1 to WS10. S7, S8, S9, S14, S15 change (section 6) |

This pass overrides one line of m6-spec: "Map 1 data stays as it is" [R8 rules]. The owner's request moves map 1's lane [R1].

---

## 1. References

| Id | Source | Used for |
|---|---|---|
| R1 | The owner's request, 2026-12-12 (this task) | scope |
| R2 | Aether frames in `docs/aether/frames/`: `v2_0053_place_ghost_menu.jpg`, `v2_0226_explosion_vfx.jpg`, `v2_0403_boss_necromancer.jpg`, `v1b_0657_match_hud_prewave.jpg`, `v1b_0940_wave5_enemies_hp.jpg`, `v1b_0637_party_snow_field.jpg` | road and tree feel. Looked at for this spec |
| R3 | `art/studio-world/final_compare.jpg` | our map 1 today: right angles, ball trees |
| R4 | `art/studio-vfx/*.jpg` | effects that exist |
| R5 | `art/m6/p1-bamboo-marsh-graybox.jpg`, `p1-ember-pass-graybox.jpg` | maps 2 and 3 today |
| R6 | `docs/design/art-direction.md` | recipes, palette, glow rule |
| R7 | `docs/design/m3-spec.md` | effects, budgets, Low detail, Reduce motion |
| R8 | `docs/design/m6-spec.md` | map ideas, lane lengths, gates, balance, slices |
| R9 | `docs/decisions.md` | A4, M3-4, M3-7, M3-9, A84, A137, A146, A148 |
| R10 | `docs/testing.md` line 536 and the M3 stress table | triangles per primitive: Block 12, Wedge 8, Cylinder about 100, Ball about 430 |
| R11 | Code. Cited inline as `path:line`. Lines are from the working tree on 2026-12-12 | what exists |
| R12 | Roblox best practices from the Studio MCP server, updated 2026-12-10: "Avatar Joint Upgrade" | pose code must use `Transform`, never `Motor6D` or `C0` |
| R13 | Roblox docs, Global Wind (`create.roblox.com/docs/environment/global-wind`), read 2026-12-12 | wind moves dynamic clouds, terrain grass and opted-in particles. Not Parts |
| R14 | Roblox docs, `WorldRoot:BulkMoveTo(partList, cframeList, eventMode)` and `Enum.BulkMoveMode`, read 2026-12-12 | the call exists. The page gives no speed claim |
| R15 | Wikipedia, "Geometric design of roads", read 2026-12-12 | roads are tangents joined by circular curves with a minimum radius |
| R16 | `art/parked-s7/README.md` | what S7 already built and what was kept in `src` |
| R17 | A layout script used for this spec. A design aid, not in the repo, as m6-spec 11.1 did | piece tables, lengths, spot counts |

### Gaps

- `BulkMoveTo` speed is not stated in the docs [R14]. WS4 measures it. The fallback is one `CFrame` write per part, as `FxWorld.client.luau:275` does today.
- Moving parts may break draw-call batching. No source gives a number. WS10 measures it with A148's method [R9].
- Phone frame cost of the runner is not measured. The owner's phone test stays the proof [R7 7.1].

---

## 2. Road shape

### 2.1 What the frames show

| Seen in Aether | Frame | What we take |
|---|---|---|
| The road never has a corner. It sweeps and snakes | `v2_0226`, `v2_0053` [R2] | every turn is an arc |
| The width is constant through the curves | `v2_0226` [R2] | one width, 7 studs [R6 2.4] |
| Curve edges are short flat facets, about 15 to 25 degrees each | `v2_0053` [R2] | strips of 12 degrees at most (2.9). Facets are in style |
| The tightest bend has an inner edge radius of about one road width | `v2_0053` [R2] | minimum centre radius 12 studs (2.4) |
| Two passes run 3 to 4 road widths apart, so one unit covers both | `v2_0226`, `v2_0403` [R2] | each map keeps one fold or hairpin with passes 27 to 33 studs apart |
| A dark thin edge and cobbles | `v2_0053` [R2] | edge band plus kerb stones |
| A spiral that wraps an island | `v2_0403` [R2] | not copied. The art direction forbids it [R6 2.4 Path]. Our shapes are an S with a hook, a serpentine and a lyre |

### 2.2 Data format: `road`

A road is a start point, a start heading and a list of pieces. A piece is a straight or a circular arc. This is how real roads are set out: tangents joined by circular curves [R15].

```lua
road = {
	start = V(-42.92, 0, -84.27),
	heading = 90,          -- degrees. 0 is +X. 90 is +Z
	pieces = { { 10, 0 }, { 10, 25 }, { 28, -115 }, ... },  -- { length in studs, turn in degrees }
}
```

| Rule | Detail | Why |
|---|---|---|
| Piece | `{ len, turn }`. `turn = 0` is a straight. Else an arc that turns `turn` degrees over `len` studs. Radius is `len / rad(abs(turn))` | exact length and exact radius with no solver [R17] |
| Turn sign | positive turns right for the walker (clockwise seen from above). Negative turns left | one rule, stated once |
| Whole numbers | `len` in whole studs. `turn` in whole degrees. `start` to 2 decimals | lengths add up by hand. `d` at a gate is a sum of whole numbers |
| Length | the lane length is the sum of `len`. Gate `d` is a prefix sum | balance numbers cannot drift when art moves |
| Start is derived | the designer fixes the shrine. `start` is worked back from it | the shrine yard code stays as it is (`MapArt.luau` shrine recipe) |
| Last piece | a straight of 6 studs or more, heading 90 | the yard and hut sit square behind the shrine point |

Why not Catmull-Rom through control points: I tried it first [R17]. A uniform spline through hand points gave radii under 10 studs next to gates, and the gate `d` moved every time a point moved. Arcs give the radius and the length directly.

Step from one piece to the next, pure:

```lua
-- p: Vector3, th: heading in radians, len, turn (radians, signed)
if turn == 0 then
	p += len * V(cos(th), 0, sin(th))
else
	local R = len / turn
	p += R * V(sin(th + turn) - sin(th), 0, cos(th) - cos(th + turn))
	th += turn
end
```

Sampling: `n = round(total / Config.ROAD.step)` equal steps of `total / n` studs along the road. `n + 1` points. A point at distance `d` uses the same formula with a part piece.

Map files:

| Field | Shape | Use |
|---|---|---|
| `road` | one road | maps with one lane |
| `roads` | `{ west = road, east = road, tail = road }` | Ember Pass |
| `lanes[i].road` | list of road names, in order, such as `{ "west", "tail" }` | a lane is its roads joined end to end |
| `lane`, `lanes[i].points` | filled by `Maps.data(id)` from the road, once | every reader of waypoints keeps working (`Enemies.luau:56`, `Placement.luau:131`, `Map.luau:169`) |
| `lanes[i].step`, `.total` | filled the same way | exact `d` (2.10) |

A join is clean when the next road starts where the last one ends, with the same heading. `tail.start` is the fork. Branch starts are worked back from the fork.

### 2.3 `src/shared/Road.luau` (new, pure)

| Function | Returns | Used by |
|---|---|---|
| `Road.build(road or list)` | `{ points, step, total }` | `Maps.data` |
| `Road.pose(lane, d)` | position, unit direction | gates, chevrons, torii, oni, checks |
| `Road.check(lane)` | ok, list of `{ d, turnDeg, radius }` | the turn check (2.5) |
| `Road.nearest(lane, pos)` | distance, `d` | placement, spot lists |
| `Road.beside(lane, d, side, off)` | a point `off` studs to the left (-1) or right (+1) of the road at `d` | pads, spot lists, checks |

No Instances, no services. Server, client and checks call the same code.

### 2.4 Limits

All in `Config.ROAD` (new):

| Key | Value | Why |
|---|---|---|
| `step` | 2 | sample spacing in studs. 103 to 143 points per lane |
| `minRadius` | 12 | centre-line radius. With the 8 wide edge band the inner edge radius is 8, about one road width, as the tightest Aether bend [R2 `v2_0053`]. Oni walk up to 2 studs off centre (`Config.SIDE_OFFSET`, `Config.luau:35`), so the inner file still turns on radius 10 |
| `maxTurnDeg` | 10 | most a lane may turn between two samples. Radius 12 at step 2 is 9.55 degrees |
| `designRadius` | 12.5 | what layouts aim for. The three layouts hold 12.5 to 13.3 |
| `gateStraightBefore` | 9 | studs of straight before a gate line. The four queue rows stand 2.5, 5, 7.5 and 10 behind the line (`Config.GATE_STOP`, `Config.luau:34`; `Gates.luau:227`). Three rows stand on the straight. The last may stand 1 stud into a bend, which is fine: rows are placed by `d` |
| `gateStraightAfter` | 4 | the gate model is 4.6 deep and 11 wide and must sit square [R7 4.3] |
| `width`, `edgeWidth` | 7, 8 | [R6 2.4]. `laneWidth` stays 6 for rules |
| `stripTurnDeg` | 12 | most a road strip may turn (2.9) |
| `kerbEvery` | 4 | studs between kerb stones on each side |
| `minCrossDeg` | 60 | a crossing must meet at 60 degrees or more (2.6) |
| `crossGateClear` | 14 | studs of path between a crossing and any gate line |
| `crossLift` | 0.01 | height step between overlapping strips |

A 90 degree change of direction now takes at least 18.8 studs of road.

### 2.5 The turn check (pure)

`Road.check(lane)` runs on the sampled points, not on the pieces. So it also catches a lane someone types in by hand.

| # | Test | Fails when |
|---|---|---|
| 1 | turn per sample | the angle between two neighbour segments is over `maxTurnDeg` |
| 2 | radius | the circle through any three neighbour samples has a radius under `minRadius - 0.05` |
| 3 | spacing | any segment is longer than `step x 1.05` or shorter than `step x 0.95` |
| 4 | piece radius | a road piece has `len / rad(abs(turn))` under `minRadius` |

`Maps.data(id)` calls it and errors on failure, in Studio and live. A map with a sharp turn cannot load. Dev check WD1 runs it on all three maps. Check WD2 is the proof that it bites: it feeds the old map 1 polyline (`crow_pine_pass.luau` lane as of `b6122a5`) and expects 4 failures of 90 degrees.

### 2.6 Crossings, merges and loops

Allowed by the owner [R1]. The rules:

| Rule | Detail | Why |
|---|---|---|
| A crossing is visual | each lane keeps its own samples. An oni follows its own lane by `d` and never picks a way | oni already move by distance with no physics (`Enemies.luau:1`, `:83`) |
| Oni do not collide | two lanes' oni pass through each other at a crossing | they have no collision today |
| A loop | a lane that crosses itself. Same rules. `Road.nearest` returns the nearer pass | nothing in the rules reads "which pass" |
| Crossing angle | `minCrossDeg` 60 or more | a shallow crossing reads as one fat road |
| A merge | two lanes share one road from a join. They arrive on the same heading. Their samples are the same from there on | `d` must mean one thing after a join [R8 section 3, M6-5] |
| Gates | no crossing within `crossGateClear` 14 studs of path of a gate line. No crossing inside the queue rows | a queue on a crossing would stand in the other lane |
| Strips | the strip built later sits `crossLift` higher. Same colour and material, so the seam does not show | no z-fight |
| Kerbs | a kerb stone is skipped when it would lie within `width / 2 + 0.6` of another lane | no stones in the middle of a road |
| Chevrons | none within 8 studs of a crossing | arrows must not point two ways |
| Placement | no new rule. A spot near either lane is already refused `ON_PATH` (`Placement.luau:131`) | |

The three layouts below have one merge (Ember Pass) and no crossing or loop. The lengths are the reason: a loop of radius 12.5 costs 79 studs of road, and no stretch between gates has that to spare without moving a gate's `d` (map 1 has 65 between its gates) [R8 4.2, 5.2]. Open question 1.

### 2.7 Layouts

Each table is the full road. Each gate stands on a straight: 9 studs or more before the gate line and 4 or more after. Positions are X, Z in studs, worked out by [R17]. The builder's WD3 check must reproduce them within 0.1.

#### Map 1, Crow Pine Pass (the brief calls it Shrine Meadow; the repo name is kept)

Idea kept [R7 4.1]: one lane, two gates, a fold between them. Shape: a bowl at the portal, a wave to the Outer Gate, a hairpin, a hook into the shrine.

`start = V(-42.92, 0, -84.27)`, `heading = 90`.

| # | len | turn | Ends at `d` | Note |
|---|---|---|---|---|
| 1 | 10 | 0 | 10 | out of the portal |
| 2 | 10 | 25 | 20 | swing right |
| 3 | 28 | -115 | 48 | the bowl, radius 13.9 |
| 4 | 15 | -20 | 63 | drift left |
| 5 | 13 | 20 | 76 | back to east |
| 6 | 13 | 0 | 89 | Outer Gate at `d` 85 |
| 7 | 52 | 180 | 141 | hairpin, radius 16.6. Passes 33.1 apart |
| 8 | 13 | 0 | 154 | Inner Gate at `d` 150 |
| 9 | 22 | -95 | 176 | radius 13.3 |
| 10 | 12 | -35 | 188 | |
| 11 | 11 | 40 | 199 | |
| 12 | 6 | 0 | 205 | Clan Shrine |

| Thing | Old (X, Z) | New (X, Z) | `d` | Heading |
|---|---|---|---|---|
| Portal | (-40, -90) | (-42.92, -84.27) | 0 | 90 |
| Outer Gate | (5, -50) | (4.01, -49.58) | 85 | 0 |
| Outer pads | fortify (5, -40), rebuild (5, -60) | fortify (4.01, -39.58), rebuild (4.01, -59.58) | | |
| Inner Gate | (10, -10) | (-0.99, -16.47) | 150 | 180 |
| Inner pads | fortify (10, -20), rebuild (10, 0) | fortify (-0.99, -26.47), rebuild (-0.99, -6.47) | | |
| Clan torii | (-10, 14) | `Road.pose(d = 200)`, on the last straight | 200 | 90 |
| Clan Shrine | (-10, 25) | (-10, 25) | 205 | 90 |
| `noBuild` | (-10, 29) r 9, (-40, -92) r 6 | (-10, 29) r 9, (-42.92, -86.27) r 6 | | |
| `spawn` | (0, 0) by default | new field `V(10, 0, 4)`. It is 20 studs from the lane and clear of the rebuild pad | | |
| Chevron sets | `d` 20, 60, 77, 120, 142, 185 (`MapArt.luau:284`) | the same `d` list | | |

Total turning 530 degrees, against 360 in four corners today. 42 of 205 studs are straight.

#### Map 2, Bamboo Marsh

Idea kept [R8 4.1]: limited ground. A plank walkway over water, folded twice, two gates beside one isle. Shape: a serpentine.

`start = V(-47.70, 0, -85.16)`, `heading = 90`.

| # | len | turn | Ends at `d` | Note |
|---|---|---|---|---|
| 1 | 6 | 0 | 6 | on the north bank |
| 2 | 8 | 25 | 14 | |
| 3 | 26 | -115 | 40 | radius 13.0, out over the water |
| 4 | 14 | -12 | 54 | weave |
| 5 | 10 | 12 | 64 | |
| 6 | 13 | 0 | 77 | Reed Gate at `d` 73 |
| 7 | 12 | 0 | 89 | |
| 8 | 42 | 180 | 131 | east hairpin, radius 13.4 |
| 9 | 6 | -8 | 137 | weave, radius 39 to 43 |
| 10 | 11 | 16 | 148 | |
| 11 | 6 | -8 | 154 | |
| 12 | 16 | 0 | 170 | Mist Gate at `d` 163: 9 straight before the line, 7 after |
| 13 | 55 | -180 | 225 | west hairpin, radius 17.5 |
| 14 | 8 | 35 | 233 | S on the south leg |
| 15 | 16 | -70 | 249 | radius 13.1 |
| 16 | 8 | 35 | 257 | |
| 17 | 20 | 90 | 277 | radius 12.7 |
| 18 | 7 | 0 | 284 | Clan Shrine |

| Thing | Old (X, Z) | New (X, Z) | `d` | Heading |
|---|---|---|---|---|
| Portal | (-45, -88) | (-47.70, -85.16) | 0 | 90 |
| Reed Gate | (0, -60) | (-4.85, -55.49) | 73 | 0 |
| Reed pads | (0, -70), (12, -70) | fortify (-4.85, -65.49), rebuild (7.15, -65.49). Both on the north bank edge, as M6-6 | | |
| Mist Gate | (-12, -32) | (-20.78, -28.75) | 163 | 180 |
| Mist pads | (-12, -22), (0, -22) | fortify (-20.78, -18.75), rebuild (-8.78, -18.75). Both on Heron Isle's north edge | | |
| Clan torii | | `Road.pose(d = 279)` | 279 | 90 |
| Clan Shrine | (15, 26) | (15, 26) | 284 | 90 |
| `noBuild` | (15, 30) r 9, (-45, -90) r 6 | (15, 30) r 9, (-47.70, -87.16) r 6 | | |
| `spawn`, `bounds`, `camera` | | unchanged | | |

`ground.allow`, refitted to the road:

| Shape | Old | New |
|---|---|---|
| North bank | rect x -70 to 55, z -104 to -67 | rect x -70 to 55, z -104 to -62.5 |
| Twin Gate Isle | rect x -32 to 14, z -53 to -39 | rect x -35 to 11, z -48.5 to -35.5 |
| Heron Isle | rect x -22 to 18, z -25 to -3 | rect x -30 to 14, z -21.75 to -0.75 |
| South bank | rect x -70 to 55, z 11 to 46 | unchanged |
| East reed bar | disc (38, -46) r 8 | disc (38, -42) r 8. It sits 13.5 outside the east hairpin |
| West reed bar | disc (-43, -14) r 8 | disc (-56, -11.25) r 8. It sits 13.7 outside the west hairpin |

The gate legs are 26.7 apart (28 before). The Reed queue stands at x -15.4 to -7.4 and the Mist queue at x -18.3 to -10.3, so one spot on Twin Gate Isle still covers both [R8 4.2]. Total turning 786 degrees, against 540 in six corners.

#### Map 3, Ember Pass

Idea kept [R8 5.1]: two fronts. Two rifts, two equal branches of 115, a merge, a tail of 85. Shape: a lyre. The branches bow out from two rifts that stand side by side, swing in above the fork, and join on one heading.

`roads.tail`: `start = V(-7.44, 0, -25.24)` (the fork), `heading = 90`.

| # | len | turn | Ends at `d` (lane) | Note |
|---|---|---|---|---|
| 1 | 19 | 0 | 134 | Last Gate at `d` 130. Both lanes queue here |
| 2 | 5 | 17 | 139 | |
| 3 | 28 | -127 | 167 | radius 12.6 |
| 4 | 24 | 110 | 191 | radius 12.5 |
| 5 | 9 | 0 | 200 | Clan Shrine |

`roads.west`: `start = V(-22.08, 0, -92.86)`, `heading = 90`. `roads.east`: `start = V(7.20, 0, -92.86)`, `heading = 90`, the same pieces with every turn negated.

| # | len | West turn | East turn | Ends at `d` | Note |
|---|---|---|---|---|---|
| 1 | 6 | 0 | 0 | 6 | out of the rift |
| 2 | 20 | 90 | -90 | 26 | bow out, radius 12.7 |
| 3 | 20 | -90 | 90 | 46 | back to south |
| 4 | 13 | 0 | 0 | 59 | branch gate at `d` 55 |
| 5 | 28 | -120 | 120 | 87 | swing in, radius 13.4 |
| 6 | 28 | 120 | -120 | 115 | onto the fork, heading 90 |

`lanes = { { id = "west", road = { "west", "tail" } }, { id = "east", road = { "east", "tail" } } }`.

| Thing | Old (X, Z) | New (X, Z) | `d` | Heading |
|---|---|---|---|---|
| West Rift, East Rift | (-50, -90), (40, -90) | (-22.08, -92.86), (7.20, -92.86). 29.3 apart, a lava run between them | 0 | 90 |
| West Gate | (-35, -50) | (-47.54, -52.40) | 55 | 90 |
| West pads | (-35, -40), (-35, -60) | fortify (-37.54, -52.40), rebuild (-57.54, -52.40) | | |
| East Gate | (20, -55) | (32.66, -52.40) | 55 | 90 |
| East pads | (20, -45), (20, -65) | fortify (22.66, -52.40), rebuild (42.66, -52.40) | | |
| Fork | (-5, -20) | (-7.44, -25.24) | 115 | 90 |
| Last Gate | (-5, -5) | (-7.44, -10.24) | 130 | 90 |
| Last pads | (5, -5), (-15, -5) | fortify (2.56, -10.24), rebuild (-17.44, -10.24) | | |
| Clan torii | (25, 24) | `Road.pose(d = 194)` | 194 | 90 |
| Clan Shrine | (25, 35) | (25, 35) | 200 | 90 |
| `noBuild` | (25, 39) r 9, two rift circles r 6 | (25, 39) r 9, (-22.08, -94.86) r 6, (7.20, -94.86) r 6 | | |
| `spawn`, `bounds`, `camera` | | unchanged. The spawn is 11 studs from the tail | | |

`ground.deny`, refitted:

| Shape | Old | New |
|---|---|---|
| Lava run | rect x -9 to -1, z -100 to -52 | rect x -11.44 to -3.44, z -100 to -58. Between the rifts |
| Its pool | disc (-5, -55) r 6 | disc (-7.44, -58) r 6 |
| Side pools | discs (-42, -22) r 7, (34, -28) r 7 | discs (-22.5, -22.5) r 6 and (7.6, -22.5) r 6, one each side of the stem. Each is 15 studs from the nearest lane |

The Anvil [R8 5.2] is now the ground inside the lyre, below the pool: rect x -21 to 6, z -54 to -42. It is a check region, not a data field, as before. Fortify pads face it. The side pools take away the ground beside the stem, where a spot would see both branches and the Last Gate queue.

Total turning 674 degrees per lane, against 540. 47 of 200 studs are straight.

### 2.8 Length change and balance

| Lane | Old length | New length | Change | Gate `d` |
|---|---|---|---|---|
| Crow Pine Pass | 205 | 205 | 0 | 85, 150: unchanged |
| Bamboo Marsh | 284 | 284 | 0 | 73, 163: unchanged |
| Ember Pass west | 200 | 200 | 0 | 55, 130: unchanged. Fork 115 |
| Ember Pass east | 200 | 200 | 0 | 55, 130: unchanged. Fork 115 |

Walk times, windows and the Load tables in m6-spec 11 use only lengths and gate `d` [R8 11.1], so they stand. What can move is how much ground sees the lane. Counted by [R17] on a 3 stud grid, before dressing, old data against new with one method:

| Map | Measure | Old | New |
|---|---|---|---|
| Crow Pine Pass | legal spots | 1,565 | 1,543 |
| | within 16 of `d` 50 to 85 | 108 | 103 |
| | within 16 of `d` 115 to 150 | 92 | 101 |
| | within 16 of both stretches | 5 | 4 |
| | within 18 of both | 7 | 8 |
| | most lane a spot covers at range 16 | 45 studs | 44 studs |
| Bamboo Marsh | legal spots | 1,111 | 1,165 |
| | within 16 of the Reed queue | 38 | 42 |
| | within 16 of the Mist queue | 38 | 33 |
| | both queues at 16, at 18 | 9, 20 | 7, 23 |
| | within 16 of `d` 163 to 284 | 220 | 200 |
| | Twin Gate Isle, Heron Isle spots | 75, 79 | 75, 72 |
| Ember Pass | legal spots | 1,735 | 1,728 |
| | both branches (`d` 70 to 115) at 16, at 18 | 33, 47 | 34, 42 |
| | within 16 of `d` 20 to 55, west, east | 103, 101 | 96, 95 |
| | within 16 of the tail | 202 | 188 |

These counts use my own stretch definitions, so compare old with new, not with the numbers printed in m6-spec D3. Every measure is within 13% of the old one. I expect `E` per map to stay inside the estimates of m6-spec 11.5. That is an estimate until the runs below pass.

Checks to run again:

| Check | Why | Pass line |
|---|---|---|
| D2 [R8 13.2] | lanes are rebuilt | 284. 200 and 200. Branches 115. Both Ember lanes share every sample from the fork. Tolerance 0.5 |
| D3 [R8 13.2] | isles and the Anvil moved | the same pass lines: 30, 18, 10, 100 on Bamboo Marsh. 36 legal spots in the new Anvil rect and 8 that reach both branches at 16 |
| P2, P3, P4 [R8 13.3] | coordinates moved | P2: place at (-12, -42) and (0, -10), refuse `WATER` at (25, -42). P3: place at (-6, -48), refuse `LAVA` at (-7, -70). P4: one Kaen at (-12, -42) hits a dummy in each queue |
| P5 to P13 [R8 13.3] | oni sampling changes (2.10) | as written. P7's stop at `d` 70.5 does not move |
| M2 A23 and M11, M5's balance runs on map 1 (`src/server/Dev/M5Balance.luau`) | map 1's lane moved | as written in their specs. Record shrine HP, gate breaks and time beside the old results |
| M6 B1 to B12 [R8 13.7] | all maps | as written. These run in S14, after dressing is regenerated |

First dials if a run moves, all in `src/shared/`:

| Sign | Dial |
|---|---|
| Map 1's fold is too strong (wins with every unit between the gate legs) | one ledge blocker on the midline at about (8, -33) in the map 1 dressing data. It removes the spots that reach both legs at 18 |
| Twin Gate Isle is weaker than planned (B2 loses a gate early) | Mist Gate weave: change pieces 9 to 11 to one straight of 26. The legs stay 26.7 apart and the Mist queue lines up 2 studs better |
| The Anvil is too strong | shrink the side pools' gap: move both to z -26, or raise r to 7 |
| The Anvil is too weak | drop one side pool |

### 2.9 How roads are built

In `MapArt.kit` (`MapArt.luau:707`), from the lane's road pieces. Replaces `run` and `path` (`MapArt.luau:212`, `:224`).

| Piece | Recipe | Why |
|---|---|---|
| Straight | one Part per straight piece. `width` x 0.3 x `len + 0.4`. Top at Y 0.12. Material and colour by map [R6 2.5] | as today |
| Arc | cut into `ceil(abs(turn) / stripTurnDeg)` equal strips. Each strip is one Part laid on its chord. Length = chord + `edgeWidth x tan(stripTurn / 2)`, so the outer edges meet | facets of 12 degrees or less read as Aether's road edge does [R2 `v2_0053`] |
| No z-fight | odd strips sit 0.004 higher than even strips | overlaps are coplanar otherwise |
| Edge band | under every strip, a Part 1 stud wider, top at Y 0.06, Material Slate, the map's edge colour [R6 2.4] | the thin dark border |
| Kerb stones | each side, every `kerbEvery` 4 studs along `d`, on the band: a Part 1.2 x 0.35 x 0.8 or 0.9 x 0.3 x 0.7 (alternate), turned to the road heading plus or minus up to 8 degrees, seeded. `CastShadow` off. Colour: the edge colour, every third one the rock colour | the "cobble edging" the owner asked for [R1] |
| Entry and exit | the first and last 8 studs are 10 wide, built from the same strips | [R6 2.4] |
| Chevrons | sets by `d` list per map. Each V is placed with `Road.pose(d + k x 1.5)`, so the three Vs fan round a curve. Each part carries attribute `D` | they follow the curve |
| Chevron slide | the client slides each V 1 stud along the road with `Road.pose(D + phase)`, not along a fixed vector (`FxWorld.client.luau:289`) | a straight slide would leave the road on a bend |
| Bamboo Marsh | the strip is a plank deck: Material WoodPlanks, 170, 128, 86, 0.4 thick. No edge band over water. Posts 0.6 x 2.4 every 8 studs each side, set on `Road.beside(d, side, 3.8)`. One rope rail per post gap, laid on the chord. Dark seam strips every 4 studs on straights only. No corner decks | [R8 4.3], fitted to curves |
| Ember Pass | dark flagstone 92, 86, 96 with the pale edge 170, 160, 150. No fork square: the two branches overlap into the stem, the later one lifted `crossLift` | [R8 5.3] |
| Merge kerbs | inner kerbs stop where the two branches' bands touch | 2.6 |

Counts [R17]. Triangles use Block 12 [R10].

| Map | Road strips | Edge bands | Kerbs, posts, rails | Chevrons | Road total | Was | Triangles |
|---|---|---|---|---|---|---|---|
| Crow Pine Pass | 55 | 55 | 102 kerbs | 36 | 248 | 110 [R7 4.5] | about 3,000 |
| Bamboo Marsh | 81 | 15 (over land) | 72 posts, 72 rails, 24 seams | 48 | 312 | 170 [R8 4.3] | about 3,700 |
| Ember Pass | 113 | 113 | 158 kerbs | 54 | 438 | 170 [R8 5.3] | about 5,300 |

Chevron `d` lists (`shared/maps/*`, new field `chevrons`): Bamboo Marsh 12, 44, 62, 100, 140, 152, 190, 232. Ember Pass 12, 44, 88 on each branch and 119, 150, 185 on the tail.

### 2.10 Code changes

| File | Today | Change |
|---|---|---|
| `src/shared/Maps.luau:96` `M.data` | returns the map file | fills `lane` or `lanes[i].points`, `.step`, `.total` from the road with `Road.build`, runs `Road.check`, caches |
| `src/shared/maps/*.luau` | `lane` waypoints, literal gate and pad points | `road` or `roads`. Gate `pos`, `fortifyPad`, `rebuildPad`, `noBuild`, `ground` as the tables in 2.7. WD3 checks each gate `pos` against `Road.pose(d)` within 0.1 and each pad at 10 studs from the lane |
| `src/shared/Placement.luau:131` lane check | distance to each waypoint segment | no logic change. It reads the sampled points. A 2 stud chord on radius 12 is 0.04 studs off the true arc. New helper `Placement.laneDistance(map, pos)` returns the distance and `d` through `Road.nearest` |
| `src/server/Match/Enemies.luau:47` `makeLane` | sums chord lengths | keeps `step` and `total` from the lane. `d` is then true road distance |
| `src/server/Match/Enemies.luau:83` `sample` | scans every waypoint from the start for each oni each frame | index by `floor(d / step)`. Constant time. With 143 points and 60 oni the scan would be up to 8,500 steps a frame |
| `src/server/Match/Enemies.luau:562` facing | the segment's direction | blend the directions of the two nearest segments by the fraction along the step, so an oni turns smoothly and does not snap 9 degrees per sample |
| `Enemies.luau:547` leap, `Gates.luau:208` `stopAt`, `:227` rows | by `d` | no change. Rows stand along the road |
| `src/server/Match/Map.luau:59` gate direction | finds the waypoint segment that holds `pos` | `Road.pose(lane, gate.d)` |
| `src/server/Match/Map.luau:120` graybox lanes | one box per waypoint pair | one box per 4 samples, so the graybox also shows the curve |
| `src/server/Dev/Checks.luau:46` `SPOT`, `:922` `LANE3`, and literal points in `M6Maps.luau`, `M5Squad.luau`, `M4Match.luau` | fixed coordinates. `LANE3` (27, -30) would now be on the path | every test spot becomes `Road.beside(lane, d, side, off)`. Example: `SPOT = beside(main, 60, 1, 7)` |
| Spot lists for `refrun` and `bench` (S14) | planned as per-map point lists [R8 14] | lists of `{ lane, d, side, off }`. Starter list below |
| `art/studio-world/gen_map_art.py` and `shared/MapArtData.luau` | keep-outs measured from the old lane | take the sampled lane as input. Rerun for map 1. Same keep-outs [R7 4.2] |

Server authority is unchanged: the server samples the lane, moves every oni and checks every placement. The client uses `Road` only to colour the ghost and slide chevrons.

Starter spot list for the reference build (S14 tunes it):

| Map | Spots as lane, `d`, side, off |
|---|---|
| Crow Pine Pass | main 70 R 7. main 72 L 7. main 104 R 8 (inside the hairpin). main 132 R 8. main 140 L 7. main 168 L 8 |
| Bamboo Marsh | main 66 R 8 (Twin Gate Isle). main 60 L 10 (north bank). main 262 L 9 (Heron Isle). main 240 R 9 and main 262 R 8 (south bank) |
| Ember Pass | west 44 L 8. east 44 R 8. west 100 L 8 and east 100 R 8 (the Anvil). west 119 R 9. west 150 L 8 |

L and R are the walker's left and right. Each spot was checked against the rules of `Placement.check` before dressing [R17]. WD6 asserts it in the build. S14 adds more.

---

## 3. World motion

### 3.1 One runner

New `src/client/match/Ambient.client.luau`. One `RunService.Heartbeat` connection for all ambient motion. It grows out of `Sway.client.luau`, which already has the pattern: a tag, a per-piece phase from position, a distance cut, and an off switch for Low detail and Reduce motion (`Sway.client.luau:31`, `:47`, `:56`, `:77`).

| Rule | Detail | Source |
|---|---|---|
| Tag | the server tags a Model or Part `Ambient` and sets attribute `Kind`. The client registers on the tag signal, as Sway does | `Sway.client.luau:47` |
| Data | `src/shared/Motion.luau`: one row per `Kind` with `axis`, `amp`, `period`, `pivot`, `lag`, `tier` | all numbers in shared |
| Group | a Model is one group. At register the runner stores each child's offset from the pivot. Per tick it computes one pivot CFrame and writes `pivot x offset` | one sine per group |
| Write | all CFrames of a tick go in one `workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)` | [R14]. Measured in WS4 against per-part writes |
| Local only | the parts are anchored and server-built. The client moves its own copy. The server never moves them again, so nothing fights | same as chevrons today (`FxWorld.client.luau:290`) |
| Rate | `Config.MOTION.hz`: 30 with a mouse, 20 on touch. An accumulator on Heartbeat, as chevrons do | `FxWorld.client.luau:275` |
| Phase | `(x * 0.37 + z * 0.21) % 2pi` from the group's pivot | `Sway.client.luau:31` |
| Gust | one wave crosses the map along the map's wind every `Config.MOTION.gustPeriod` 9 s. Amplitude factor = 0.6 + 0.4 x sin(2pi x (t / 9 - along / 60)), `along` = the pivot's distance along the wind. Trees, bamboo, grass, reeds, banners and ropes all use it | so the world leans together, then settles |
| Wind | new `wind = V(x, 0, z)` per row in `LightingData.luau`. The server sets `workspace.GlobalWind` to it, so the clouds drift the same way | [R13]. `MapArt.luau:136` already applies the row |
| Distance | groups further than `Config.MOTION.cullDistance` 110 studs from the camera rest at their base pose | `Config.PERF.swayDistance` is 120 (`Config.luau:109`) |
| Budget | at most `Config.MOTION.maxParts` moved per tick: 320 with a mouse, 160 on touch. Twice a second the runner sorts groups by `tier`, then by distance, and takes groups until the budget is full. The rest ease back to base over 0.3 s | a hard ceiling whatever the map holds |
| Tiers | 1 gates and their banners. 2 trees and bamboo. 3 flags, ropes, lantern swing. 4 reeds, grass, lilies, shards. 5 birds, leaves | what the eye is on first |
| Fades | kinds that only change transparency, colour or light (`fade` kinds) are not counted in `maxParts`. They run at 10 Hz | cheap, and allowed under Reduce motion |
| Low detail | no CFrame kinds at all. Fade kinds stay, except lantern flicker. Pools (leaves, birds, glints) are empty | [R7 6.1]: "Sway, chevron slide, banner sway: off" |
| Reduce motion | no CFrame kinds. Fade kinds: chevron pulse stays, as today. Flicker and glint loops hold steady | [R7 6.1], `FxWorld.client.luau:269` |
| Cost | the runner times itself with `os.clock`. Budget on the dev PC: mean 0.5 ms and p95 1.0 ms per tick with a full budget. `DevClient motion` returns `{ groups, parts, meanMs, p95Ms }` | 0.5 ms at 30 Hz is under 1% of frame time. A phone number waits for the owner's test [R7 7.1] |
| Shadows | a moved part has `CastShadow` off, except one core block per tree clump | a moving shadow caster redraws the shadow map. WS10 reads `shadowDrawcalls` and cuts the cores first if it rose over 15% |
| Folded in | Sway's loop (kind `tail`, weld based, numbers unchanged) and the chevron loop move into the runner in WS4 | one connection, one budget |

What Reduce motion covers: effects and ambient motion. Rig walk and idle animations keep playing, as they do today. Open question 4.

`Config.MOTION` (new): `hz = { mouse = 30, touch = 20 }`, `fadeHz = 10`, `maxParts = { mouse = 320, touch = 160 }`, `cullDistance = 110`, `gustPeriod = 9`, `gustSpan = 60`, `leaves = { full = 10, touch = 6 }`, `birds = { full = 6, touch = 3 }`.

Column key for the tables below. **Side**: C client, S server. **Low**: Low detail. **RM**: Reduce motion. **Cost**: parts written per tick while in budget, or "fade". **Status**: exists with file and line, or new.

### 3.2 Plants

| Object | What moves | Amount | Period | Phase | Side | Low | RM | Cost | Status |
|---|---|---|---|---|---|---|---|---|---|
| Tree canopy (section 4) | each clump rocks about the trunk top | 1.5, 2.2, 3.0 degrees from the lowest clump up | 3.2 s | per tree, plus 0.5 rad lag per clump going up | C | still | still | 12 to 16 per tree | new |
| Leaf tufts on a canopy | 3 small wedge pairs flutter about their inner edge | 10 degrees | 0.7 s | own phase per tuft | C | still | still | 6 per tree | new |
| Pine pads | each pad tips about the trunk | 1.2 degrees | 4.0 s | 0.4 rad lag per pad | C | still | still | 9 per pine | new |
| Bamboo stalk | the upper segment bends at its node. Leaves ride it | 2.5 degrees, 5 at a gust peak | 2.6 s | per stalk | C | still | still | 3 to 4 per stalk | new |
| Charred snag (Ember) | branches creak | 0.8 degrees | 5.0 s | per tree | C | still | still | 4 per snag | new |
| Grass tuft | the 5 blades lean together from the root | 6 degrees | 1.8 s | per tuft | C | still | still | 5 per tuft. Tier 4, so only tufts near the camera | new. Blades exist (`MapArt.luau:448`) |
| Reeds (Marsh) | as grass, taller | 5 degrees | 2.2 s | per tuft | C | still | still | 5 per tuft | new |
| Lily pads (Marsh) | bob and turn | 0.08 studs up and down, 3 degrees yaw | 3.5 s | per pad | C | still | still | 1 per pad | new |
| Moss and patches | none | | | | | | | 0 | flat decals of the ground. Nothing to move |
| Falling leaves | a pool of wedge leaves 0.5 x 0.05 x 0.3. One drops from a random canopy every 1.5 s: falls 8 studs in 3 s, drifts 3 studs down the wind, spins, fades in the last 0.5 s. Green on map 1, bamboo green on the Marsh, red and gold on Ember | | | random | C | none | none | 10 (`MOTION.leaves`) | new |

### 3.3 Ground, water, fire, sky

| Object | What moves | Amount | Period | Phase | Side | Low | RM | Cost | Status |
|---|---|---|---|---|---|---|---|---|---|
| Chevrons | transparency pulse, and a slide along the road | 0.15 to 0.5. 1 stud | 1.2 s | 0.18 per V | C | pulse only | pulse only | 36 to 54 | exists (`FxWorld.client.luau:269` to `:296`). Change: the slide follows the curve (2.9) |
| Road, kerbs, bands | none | | | | | | | 0 | a road must hold still to be read [R6 rule 3] |
| Water surface (Marsh) | 12 pale glint strips 6 x 0.02 x 0.5 on the water, colour 180, 226, 232. Each fades in and out and slides 2 studs down the wind | transparency 1 to 0.55 | 4 s | per strip | C | none | hold at 0.8 | 12 | new. The water Part itself stays still [R8 4.3] |
| Ripple rings at walkway posts | a flat ring grows from 1 to 3 studs and fades, at one post in six | | 2.8 s | per post | C | none | none | 12 fades and size writes | new |
| Waterfalls | none on these maps | | | | | | | | no map has one. See ideas |
| Lava (Ember) | the Part's colour breathes between 255, 130, 40 and 255, 170, 70. Pool lights follow | brightness 0.8 to 1.1 | 2.4 s | per pool | C | still | still | fade, 4 | new. Lava Parts exist in the graybox (`Map.luau:120`) |
| Ember vents | 5 basalt vents near the rifts. A pooled emitter puffs `Emit(4)` embers from one vent every 1.2 s, round robin. Rate stays 0 | | | | C | `Emit(2)`, every 2.4 s | none | no parts. Uses the M3 emitter pool, so "emitters with Rate above 0" stays at 2 | new. Pool exists [R7 6.1] |
| Heat shimmer | none | | | | | | | | needs a shader. Not possible with Parts |
| Clouds | drift | by `workspace.GlobalWind` | engine | | S sets wind | on | on. Engine clouds are slow, far and not an effect | 0 | `Clouds` exist (`MapArt.luau:175`, `LightingData.luau:32`). New: the wind |
| Sky, sun | none | | | | | | | 0 | every map is fixed bright day [R6 2.5, R9 M6-12] |
| Birds (map 1), dragonflies (Marsh), ash crows (Ember) | client-built, 3 Parts each: body and two wing wedges. A flock of 3 flies a slow oval 40 studs up outside the cliff ring. Wings flap 35 degrees at 3 Hz. Dragonflies: 2 Parts, hover over lilies, dart 4 studs every 2 s | | oval 24 s | | C | none | none | 18 (`MOTION.birds` x 3) | new |
| Fireflies | none | | | | | | | | daylight maps, and glow is rare [R6 rule 5] |
| Rocks, cliffs, ledges, pebbles | none | | | | | | | 0 | rock that moves reads as a bug |
| Portal shards | hover and turn | 0.25 studs, 4 degrees | 3 s | per shard | C | still | still | 7 per portal | new idle. The boss preview lift exists (`FxWorld.client.luau:108`) |

### 3.4 Clan pieces

| Object | What moves | Amount | Period | Phase | Side | Low | RM | Cost | Status |
|---|---|---|---|---|---|---|---|---|---|
| Stone lanterns, hut light | flicker: light brightness and glow transparency | plus or minus 12% | noise, 5 steps a second | per lantern | C | steady | steady | fade | new. Lanterns exist (`MapArt.luau:509`). Going dark per 25% shrine HP exists (`FxWorld.client.luau:249`) |
| Gate lanterns (fortify level 4) | flicker as above, and swing | 3 degrees | 2.1 s | per lantern | C | steady, still | steady, still | 2 per gate | new |
| Gate banners | sway about the top edge | 3 degrees, 6 at a gust peak | 2.4 s [R6 2.4] | per banner | C | still | still | 3 per banner (cloth, bar, gold bar) | new. `MapArt.luau:620` sets a `Sway` attribute, but nothing reads it: Sway needs the tag and a weld (`Sway.client.luau:20`). The banners are still today |
| Clan torii | a rope with 3 paper strips hangs under the tie beam (new, 5 Parts). The strips swing | 8 degrees | 1.9 s | per strip | C | still | still | 3 | new |
| Shrine hut | the door cloth (new, 2 Parts over the door) sways. Paper panels flash on a hit | 4 degrees | 2.8 s | | C | still | still | 2 | flash exists (`FxWorld.client.luau:242`). Cloth new |
| Fences: rail, picket, spike | none | | | | | | | 0 | staked wood does not sway |
| Bamboo fence ties | none | | | | | | | 0 | |
| Rope rails (Marsh walkway) | sag and rise at the middle of each span | 0.06 studs | 2.6 s, with the gust | by `d` | C | still | still | Tier 4: about 20 near the camera | new |
| Portal rift | swirl, light | | | | C | Rate 4 | Rate 0, light steady | emitter | exists (`FxWorld.client.luau:51` to `:57`). Spawn flash exists (`:78`) |
| Pads | the gold fill grows as coins land | | | | S and C | on | on (a size step, no tween) | 1 | exists (`Map.luau` `drawFill`, `Fx.client.luau:296` coin arcs) |

### 3.5 The gate in every state

Triggers are the remotes that exist: `GateHit`, `GateBroken`, `GateRebuilt`, `Fortified` (`Gates.client.luau:408` to `:411`). No new remote. The server keeps swapping parts in one frame (`Map.luau` `view.show`). The client hides the real parts for the length of an animation with `LocalTransparencyModifier` and animates ghost copies, as the break does now (`Gates.client.luau:260`).

| State | What moves | Timing | Low | RM | Cost | Status |
|---|---|---|---|---|---|---|
| Idle | banners sway, level 4 lanterns flicker and swing (3.4) | loops | still | still | up to 8 | new |
| Hurt, under 50% HP | one door leaf hangs 4 degrees open. A dust wisp from the lintel every 3 s. Under 25%: both leaves, and a roof eave drops 0.3 | set on the HP attribute change | doors only | doors only, set at once | 2 | new |
| Hit | flash, 6 splinters, lintel dust, doors shake 2 degrees | 120 ms. One per gate per 0.25 s | no splinters | flash only | pooled | exists (`Gates.client.luau:209` to `:213`) |
| Break | doors swing in 70 degrees, dust wall, banners drop, 16 splinters. New: the roof ghost splits at the ridge and each half slides out and down 3 studs. The tower ghosts sink 2 studs and lean 6 degrees. Rubble pieces rise 0.5 into place from 500 ms | gone by 1,000 ms | no splinters, no roof slide | parts fade out over 300 ms. Rubble fades in | ghosts of at most 24 parts | break exists (`Gates.client.luau:275` to `:278`). Roof, towers and rubble rise are new. A67's worry does not apply: these are ghosts, not the hidden parts |
| Rebuild | today: the gate stands at once, white flash, dust, pale ring. New build-up: bases rise (0 to 200 ms), towers (150 to 350), doors swing shut from 70 degrees (300 to 500), lintel and roof drop in from 2 studs with a Back ease (450 to 600), banners unroll top to bottom (550 to 800) | 800 ms | flash only | the gate fades in over 300 ms | ghosts, at most 30 parts | flash exists (`Gates.client.luau:396`). Build-up new |
| Fortify, any level | gold ring 3 to 12 studs, the new pieces pop from 0.6 in 200 ms, white flash, 8 gold sparks | 400 ms | no sparks | new pieces fade in over 200 ms | pooled | exists (`Gates.client.luau:357` to `:359`) |
| Level 1, corner plates | slam in from 1.5 studs out, 120 ms, 2 white sparks each | | pop only | fade | 4 | new |
| Level 2, door bands | each band wipes on from the hinge side (scale X 0 to 1), 40 ms apart | | pop only | fade | 6 | new |
| Level 3, second roof | drops from 4 studs up, lands with a dust ring and a 3 degree rock that settles in 400 ms | | pop only | fade | 7 | new |
| Level 4, lanterns | swing in on a 12 degree pendulum that dies over 1.2 s. The light fades up over 300 ms | | pop only | fade | 2 | new |
| Level 5, gold | ridge caps spin once in 400 ms. Gold bars flash to white and back in 200 ms. Banners sway at 3 times the amplitude for 1 s | | pop only | fade | 6 | new |

### 3.6 Posts and units

Posts are M6 S9 and are not built yet [R8 section 8]. Their motion is added to S9.

| Object | What moves | Timing | Side | Low | RM | Status |
|---|---|---|---|---|---|---|
| Post built (Tier 1) | the mat unrolls from the centre | 200 ms | C | pop | fade | new. The 0.6 to 1 pop is in m6-spec 8 |
| Tier 2, mantlet | the 3 uprights rise from the ground, 50 ms apart | 250 ms | C | pop | fade | new |
| Tier 3, footing and stakes | the footing fades in. Stakes drop from 1.5 studs and rock 2 degrees | 250 ms | C | pop | fade | new |
| Tier 4, tower | legs grow from 0 to 3 studs, braces snap in at 200 ms, the banner unrolls. The ninja is moved up by the server at once, as the spec says | 300 ms | C | pop | fade | new |
| Post idle | Tier 4 banner sways (kind `tail`) | loop | C | still | still | new |
| Post sold | pieces sink 1 stud and fade with the unit | 250 ms | C | fade | fade | new. Unit sell exists (`Fx.client.luau:684` to `:686`) |
| Unit place | white beam, ink slash, ring | 400 ms | C | fewer sparks | ring fades in place | exists (`Fx.client.luau:593` to `:609`) |
| Unit upgrade | element ring rises feet to head, 10 sparks | 300 ms | C | half sparks | ring fades | exists (`Fx.client.luau:660` to `:663`) |
| Unit sell | smoke, sink, ring shrinks, gold number | 250 ms | C | on | fade | exists (`Fx.client.luau:684`) |
| Unit ring | none. A steady cyan circle | | C | | | exists (`Fx.client.luau:541`) |
| Unit idle | Roblox's stock R15 idle loop. Cloth tails sway | loop | S plays, C sways | no sway | no sway | exists (`Towers.luau:216`, `Rig.luau:13`, `Sway.client.luau`) |
| Unit aim | the waist turns toward the target, at most 45 degrees, and eases back 0.6 s after the last shot | 120 ms in | C | on | none | new |
| Unit attack and throw | a pose over the idle, per element, 320 ms: wind up 80, strike 90, settle 150. Kaen (Fire): overhand cast. Soyo (Wind): flat side sweep. Iwao (Earth): two-hand slam down. Shizuku (Water): two-palm push | on each `Shot` | C | on | none | new. The shuriken arc exists (`Fx.client.luau:279`) |

Pose rules [R12]:

- Poses are client-only offsets on joint `Transform`, set in a `RunService.PreSimulation` handler, as `joint.Transform = offset * joint.Transform`. Skip a rig while `Animator.EvaluationThrottled` is true.
- Find joints by name with `FindFirstChild(name, true)`. Never test `IsA("Motor6D")`. Never write `C0` or `C1`. From 2027-02-18 every R15 rig has `AnimationConstraint` joints, and `C0` writes will error.
- Pose curves are data: `src/shared/Poses.luau`, rows of `{ joint, axis, degrees, t0, t1 }`.
- No animation assets. An uploaded animation would break the no-uploads rule [R9 M3-9].
- Budget: at most `Config.MOTION.poses` 12 rigs posing at once, nearest the camera first. The rest fire with no pose.

### 3.7 Oni

| Object | What moves | Timing | Side | Low | RM | Status |
|---|---|---|---|---|---|---|
| Walk | stock R15 walk, speed 1.1, brutes 0.8. Cloth tails sway | loop | S | no sway | no sway | exists (`Enemies.luau:256`, `Rig.luau:14`) |
| Turning on a curve | the body turns smoothly with the road | per frame | S | on | on | new, 2.10 |
| Spawn | rift light flash, purple puff | 400 ms | C | half | light only | exists (`FxWorld.client.luau:78` to `:81`) |
| At a gate | today the oni keeps its walk loop while it stands. New: the server sets attribute `AtGate` and slows the walk track to 0. The client plays a two-arm overhead swing every `gateEvery` seconds, timed to `GateHit` | 300 ms per swing | S flag, C pose | on | none | new |
| Hit | a flinch: the torso leans back 8 degrees and returns. Counted inside the hit effect budget of 12 per 0.5 s (`Config.PERF.hitEffects`) | 120 ms | C | none | none | new. Hit stars and numbers exist (`Fx.client.luau:341`, `:402` to `:451`) |
| Leap (Tobi) | a 3.5 stud arc over a standing gate. New: knees tuck 40 degrees while `Leaping` | by `d` | S arc, C pose | arc only | arc only. The arc is position, not an effect | arc exists (`Enemies.luau:37`, `:547`, A146 [R9]). Tuck new |
| Tailwind (Arashi) | wind streaks | 4 bursts a second | C | half | none | exists (`Oni.client.luau:20`) |
| Death | white flash, shrink to 0.6, smoke, ink flecks, gold number | 350 ms | C | fade only past the budget | fade | exists (`Fx.client.luau:744` to `:746`, `:809`) |
| Boss preview, arrival, death | shards lift, ink ring, FOV dip, slashes | | C | half | no FOV dip, rings fade | exists (`FxWorld.client.luau:103`, `:152`, `Fx.client.luau:750`) |

### 3.8 The lobby (Crow Pine Hold)

Built by `src/server/Lobby/World.luau`. It has a floor disc, a path, an edge wall, a banner wall, and party gates with rings.

| Object | What moves | Amount | Period | Side | Low | RM | Status |
|---|---|---|---|---|---|---|---|
| Gate rings | colour pulse by state | | 0.4 to 1.2 s | C | on | colour holds | exists (`src/client/lobby/Gates.client.luau:3`, `:108`) |
| Gate torii posts and beams | none | | | | | | wood |
| New: a cloth strip on each party gate's beam (2 Parts) | sway | 4 degrees | 2.4 s | C | still | still | new |
| Banner wall | new: 4 hanging clan banners (2 Parts each) sway | 3 degrees | 2.6 s | C | still | still | new |
| Floor, path, edge wall | none | | | | | | stone |
| New: 4 stone lanterns from the map recipe along the path | flicker | 12% | noise | C | steady | steady | new |
| New: 3 trees from section 4 outside the edge wall | canopy sway, leaves | as 3.2 | | C | still | still | new |
| Clouds | drift with `GlobalWind` | | | S | on | on | new |

The lobby runs the same runner. WS9 moves `Ambient.client.luau` from `src/client/match/` to `src/client/core/`, so it loads in both places.

---

## 4. Trees

### 4.1 The recipe

The owner does not like circular trees [R1]. Aether's trees are a bent trunk under stacked, faceted leaf masses with a broken edge [R2 `v2_0053`, `v1b_0637`]. Ours:

| Piece | Recipe | Source |
|---|---|---|
| Trunk | the 3 stacked blocks and 2 branches we have | `MapArt.luau:381`, [R6 2.4] |
| Leaf clump | the boulder recipe in leaf colours, flattened: one core Block tilted 10 to 20 degrees, with 2 Wedges and 1 CornerWedge sunk 40% into it at 20 to 50 degree turns. No two faces parallel. The clump's Y size is 55% of its width | `MapArt.luau:342` `boulder`. The art direction allows blocks for leaves when balls look wrong [R6 2.4 Trees] |
| Layers | 2 or 3 clumps per tree, stepped up and to one side, each smaller than the one below | the layered read [R2] |
| Colour | the lowest clump in the map's shade colour, the rest in its sun colour | [R6 2.5] |
| Material | core LeafyGrass, facets SmoothPlastic, so each facet is one flat tone | [R6 2.4 Rocks: flat tones give the faceted look] |
| Leaf tufts | 3 per tree: a pair of thin Wedges 1.4 x 0.2 x 0.9 on a clump's edge | these are the leaves that flutter |
| Shadows | the core of each clump casts. Facets and tufts do not | [R7 4.5] |
| No Ball, no Cylinder | in any tree, on any map. Check WT1 counts them | [R1] |
| Data | `src/shared/Trees.luau`: each variant is a list of `{ kind, size, cf, colourKey, cast, group }`. `MapArt.kit.tree(variant, item)` builds it and tags it `Ambient` | recipes as data, like `UnitLooks` and `Posts` |

### 4.2 Variants

Palette keys are the `PAL` names in `MapArt.luau:21` and the per-map colours in [R6 2.5].

| Map | Variant | Build | Parts | Triangles [R10] | Colours |
|---|---|---|---|---|---|
| Crow Pine Pass | A, crown broadleaf | trunk 5. 3 clumps of 4. 3 tufts of 2 | 23 | 216 | `trunk`, `leafShade`, `leafSun` |
| | B, wind-leaned broadleaf | trunk 5. 2 clumps of 4 pushed down the wind. 3 tufts | 19 | 184 | same |
| | C, sapling | trunk 1. 2 clumps of 4. 1 tuft | 11 | 92 | same |
| | Pine (replaces the 3 disc layers) | trunk 3. 3 pads, each a Block 0.9 thick with a Wedge at each end, so the pad is a long hexagon from above | 12 | 120 | `trunk`, `pine` |
| Bamboo Marsh | A, tall clump | 7 stalks. A stalk is 2 square Blocks 0.45 wide (lower 60%, upper 40%, bent 3 to 6 degrees at the node) and 2 leaf Wedges | 28 | 280 | stalk 148, 190, 84. Leaf 120, 176, 72 [R8 4.3] |
| | B, young clump | 5 stalks of 2 Blocks and 1 leaf | 15 | 160 | same |
| | C, leaning pair | 2 stalks of 2 Blocks and 2 leaves | 8 | 80 | same |
| Ember Pass | A, ember maple | variant B's build in maple colours | 19 | 184 | trunk 60, 44, 36. Shade clump 214, 84, 48. Sun clumps 232, 170, 60 [R6 2.5] |
| | B, charred snag (dead tree) | trunk 3. 4 bare branch Blocks. 1 gold tuft | 9 | 100 | 60, 44, 36. Tuft 232, 170, 60 |
| | C, maple sapling | variant C in gold | 11 | 92 | as A |

Today a broadleaf is 5 trunk parts and 6 Balls: 11 parts and about 2,640 triangles. A pine is 3 trunk parts and 3 Cylinders: about 336 [R10, `MapArt.luau:389`, `:400`]. The parked Marsh grove used 8 Cylinder stalks, about 860 triangles a grove [R16].

Square bamboo: a 0.45 Block turned 45 degrees reads as a stalk at match zoom and costs 12 triangles, not 100 [R10]. If the art loop rejects it, the fallback is Cylinder stalks on variant A only.

### 4.3 How leaves move

Rows in 3.2. In short: each clump is one motion group about the trunk top, the higher the wider, with a lag going up so the crown whips a little late. Three tufts per tree flutter fast on their own phase. Bamboo bends at the node. The gust wave makes a whole stand lean in turn. Falling leaves come from the pool.

### 4.4 Counts and budget

| Map | Trees | Tree parts | Was | Tree triangles | Was |
|---|---|---|---|---|---|
| Crow Pine Pass | 3 A, 3 B, 3 C, 4 pines (13) | 207 | 140 [R7 4.5] | 1,960 | about 22,500 (8 broadleaf, 4 pines) |
| Bamboo Marsh | 5 A, 5 B, 2 C (12 clumps) | 231 | 192 [R8 4.3] | 2,360 | about 10,300 |
| Ember Pass | 4 A, 3 B, 3 C (10) | 136 | 120 [R8 5.3] | 1,310 | about 26,400 if built with Balls |

Map totals after this pass (static parts; budget 1,800, cap 2,500 [R9 M3-7]):

| Map | Plan before | Roads | Trees | Other new (rope and strips, cloth, vents, glints) | New total |
|---|---|---|---|---|---|
| Crow Pine Pass | 1,180 [R7 4.5] | +138 | +67 | +30 | about 1,415 |
| Bamboo Marsh | 1,260 [R8 4.3] | +142 | +39 | +30 | about 1,470 |
| Ember Pass | 1,310 [R8 5.3] | +268 | +16 | +36 | about 1,630 |

Client-made parts (leaves, birds, ghosts) are pooled and capped by `Config.MOTION`: at most 28 on top.

Render budget [R9 A84, A148]: the pass line stays 900 draw calls and 500,000 triangles at the evaluation camera. A148 measured 445k to 466k triangles and 764 to 875 calls on map 1. This pass removes about 20,500 triangles of tree on map 1 and adds about 1,900 of road, so I expect about 426k to 447k. Draw calls are the open risk: more parts, and parts that move. WS10 measures. If calls pass 900, cut in this order: kerbs to every 6 studs, tree tufts, grass tuft motion, canopy shadow cores. Ember Pass has the least room in parts (170 under the budget); its first cut is kerbs to every 6 (53 parts).

---

## 5. Checks

Pure checks run in `DevChecks` like the M6 ones. Capture checks use the evaluation camera [R6 2.7] and the art loop [R6 6.2].

| Id | Kind | Test | Pass when |
|---|---|---|---|
| WD1 | pure | `Road.check` on every lane of every map | no failure. Largest turn per sample 10 degrees or less. Smallest radius 12 or more |
| WD2 | pure | `Road.check` on the old map 1 polyline, resampled at 2 studs | fails, with 4 turns of 90 degrees |
| WD3 | pure | lengths and anchors | lengths 205, 284, 200, 200 within 0.5. Each gate `pos` within 0.1 of `Road.pose(d)`. Each pad 10 studs from the lane within 0.1. Heading change inside `gateStraightBefore` and `gateStraightAfter` of each gate is 0.5 degrees or less. Each lane ends on the shrine point within 0.1, heading 90 |
| WD4 | pure | Ember merge | both lanes share every sample from `d` 115. Heading at the fork equal within 0.1 degree |
| WD5 | pure | crossings | for every pair of lane passes that cross: angle 60 or more, 14 studs from any gate line. No crossing today, so it passes empty. A test road with a 40 degree crossing fails |
| WD6 | pure | spots | every starter spot (2.10) passes `Placement.check`. D3's pass lines hold |
| WP1 | capture | each map from the evaluation camera | the road is one clear ribbon at 160 x 90 [R6 rule 3]. No strip gap, no flicker in two frames 0.5 s apart. Chevrons sit on the road on bends |
| WP2 | play | one Gaki on each lane, `timeScale` 1 | reaches the shrine in length / 7 s within 2%. Facing changes by at most 12 degrees between frames at 30 fps |
| WP3 | play | P5 to P13 of m6-spec | as written |
| WM1 | client | `DevClient motion` on each map, Full | parts 320 or fewer. Mean 0.5 ms, p95 1.0 ms |
| WM2 | client | Low detail on | 0 CFrame writes. Chevron pulse still runs |
| WM3 | client | Reduce motion on | 0 CFrame writes. No flicker. A gate break, rebuild and fortify show fades only (three captures each, 150 ms apart: no part changes position) |
| WM4 | client | 60 s soak | instance count flat within 20. Memory growth under 2 MB |
| WM5 | capture | two frames 0.8 s apart per map | canopy, bamboo, banners and glints differ between frames. Rocks, road and fences do not |
| WG1 to WG6 | capture | gate hit, break, rebuild, and fortify levels 1 to 5 on map 1, Full | each matches its row in 3.5. All ghosts gone 1.2 s after the trigger. Real parts visible again |
| WT1 | pure | walk each map's Art folder | 0 Parts with `Shape = Ball` in trees. 0 Cylinders in trees. Tree part counts match 4.4 |
| WT2 | capture | trees at match zoom and close | no round canopy. Two leaf tones. The art loop score does not fall [R6 6.5] |
| WU1 to WU4 | capture | unit throw per element, oni gate swing, flinch, Tobi tuck | poses show. With Reduce motion: none. No `C0` or `Motor6D` in `src/client` (grep) |
| WB1 | perf | A148's stress run on map 1 with motion on: viewport 666 x 353, 4 players' units at Tier 4, 45 oni | 900 calls or fewer. 500k triangles or fewer. Record `shadowDrawcalls` against a run with `MOTION.maxParts = 0` |
| WB2 | perf | P15 on each map | static parts under 1,800. Lights 10 or fewer. Shadow casters under 400 |

---

## 6. Build slices

Each is half a day or less. Each ends as m6-spec 14 says: all `rojo build` commands pass, Play starts clean, the listed checks pass, one local commit [R8 14].

| # | Slice | Files | Checks |
|---|---|---|---|
| WS1 | **Road data.** `Road.luau`. `Config.ROAD`. `road` and `roads` in the three map files with the new gates, pads, `noBuild`, `ground`, `spawn`, `chevrons`. `Maps.data` fills points and runs the check. No art | `src/shared/Road.luau`, `Config.luau`, `Maps.luau`, `maps/*.luau`, `src/server/Dev/WorldRoad.luau` | WD1 to WD5, D2 |
| WS2 | **Road readers.** `Enemies` step index and smooth facing. `Map.buildGate` by `Road.pose`. Graybox lanes on the curve. `Placement.laneDistance`. Test spots through `Road.beside`. Map 1 dressing data regenerated against the new lane | `src/server/Match/Enemies.luau` (`makeLane`, `sample`, the facing line), `Map.luau`, `src/shared/Placement.luau`, `Dev/Checks.luau`, `M6Maps.luau`, `M5Squad.luau`, `M4Match.luau`, `art/studio-world/gen_map_art.py`, `shared/MapArtData.luau` | WD6, WP2, WP3, D3, P1 to P4. M2 to M5 regression on map 1 |
| WS3 | **Road art.** Strips, bands, kerbs, curved chevrons in `MapArt.kit`. Map 1 rebuilt on it. Chevron slide by `D` | `src/server/Match/MapArt.luau`, `src/client/match/FxWorld.client.luau` (chevron block only) | WP1 on map 1, WB2 |
| WS4 | **The runner.** `Ambient.client`, `Motion.luau`, `Config.MOTION`, `wind` rows and `GlobalWind`. Sway and chevrons move in. `DevClient motion`. `BulkMoveTo` measured against per-part writes | `src/client/match/Ambient.client.luau`, `Sway.client.luau` (removed), `FxWorld.client.luau`, `src/shared/Motion.luau`, `LightingData.luau`, `src/client/dev/Client.client.luau` | WM1 to WM4. Cloth tails still sway (M3 capture) |
| WS5 | **Trees.** `Trees.luau`. `MapArt.kit.tree`. Map 1's 13 trees. Leaf pool | `src/shared/Trees.luau`, `MapArt.luau`, `gen_map_art.py` (variant per item), `Ambient.client.luau` | WT1, WT2, WM5 |
| S7 | **Bamboo Marsh art**, on the curved walkway. Reuse `art/parked-s7/` for water, banks, rims, rocks, lilies, cliffs, docks [R16]. Replace its walkway with the 2.9 deck, its groves with 4.2 bamboo. Add reeds, glints, ripples, rope sag, dragonflies rows | as m6-spec S7, plus `Motion.luau` rows | P15, P16, D3 with dressing, WP1, WM5, WT1 |
| S8 | **Ember Pass art**, on the lyre. Lava breath, vents, snags, ash crows | as m6-spec S8 | the same |
| WS6 | **Map 1 life.** Banners tagged and welded. Lantern flicker. Torii rope and strips. Hut cloth. Grass tufts. Portal shard idle. Birds | `MapArt.luau`, `Motion.luau`, `Ambient.client.luau` | WM5, WM1 again |
| WS7 | **Gate motion.** Idle, hurt, break additions, rebuild build-up, the five fortify signatures | `src/client/match/Gates.client.luau`, `Motion.luau` | WG1 to WG6, WM3 |
| S9 | **Posts**, with the motion rows of 3.6 | as m6-spec S9 | T1 to T5, plus one capture per Tier change |
| WS8 | **Poses.** `Poses.luau`. Unit aim and throw. Oni gate swing, flinch, tuck. Server `AtGate` | `src/shared/Poses.luau`, `src/client/match/Pose.client.luau` (new), `src/server/Match/Enemies.luau` (one attribute and the track speed), `Gates.luau` (clear it on break) | WU1 to WU4 |
| WS9 | **Lobby life.** Runner moved to `client/core`. Cloth, banners, lanterns, 3 trees, wind | `src/server/Lobby/World.luau`, `src/shared/LobbyData.luau`, `src/client/core/Ambient.client.luau` | WM1 and WM3 in the lobby. Touch audit still passes (`DevClient pixels 667x375`, A149 [R9]) |
| S14 | **Balance runs.** As m6-spec, plus M2 A23, M11 and M5's map 1 runs. Spot lists as `{ lane, d, side, off }` | as m6-spec S14 | B1 to B12 and the rows in 2.8 |
| WS10 | **World perf and acceptance.** WB1, WB2, every W check, results in `docs/testing.md` | `docs/testing.md`, `Dev/Checks.luau` | all of section 5 |
| S15 | **Acceptance**, as m6-spec | | full list |

Order: WS1, WS2, WS3, WS4, WS5, S7, S8, WS6, WS7, S9, WS8, S10 to S13, WS9, S14, WS10, S15.

What changes in slices already planned:

| Slice | Change |
|---|---|
| S7, S8 | built on the road strip and the tree data, not on straight legs, corner decks or a fork square. Dressing generators take the sampled lane. Their motion rows are part of the slice |
| S9 | adds 3.6's post motion |
| S14 | adds map 1 re-runs and the new spot list form |
| S15 | adds section 5 |

What can go on meanwhile: S10 to S13 (forge server, gear in the match, the Forge panel, other screens) touch no map file and no world code [R8 14]. A helper can build them beside WS1 to WS8. `Enemies.luau` is touched by WS2 and WS8 only: keep them in that order.

Notes for the builder:

- WS1 is the risky one. After it every lane has 100 to 143 points. Anything that loops over waypoints per oni per frame will show up in the server heartbeat. Read `Stats.HeartbeatTimeMs` before and after WS2.
- Keep `Placement.check`'s order and codes as A143 set them [R9].
- Do not hand-edit a gate position. Change a piece, then read the new position from `Road.pose`.
- Map 1's old `lane` literal goes into the WD2 check as its test input. That is its only home.
- A moved part must be anchored, `CanCollide` off or unchanged, `CanTouch` and `CanQuery` off, so nothing in the rules can see it move.

---

## 7. Decisions made in this spec

For the orchestrator to copy into `decisions.md`. W1, W3, W16 come straight from the owner's words; the rest are **Auto**.

| Id | Decision | Why | Source |
|---|---|---|---|
| W1 | No lane may turn tighter than radius 12 studs, or more than 10 degrees between two samples 2 studs apart. A pure check enforces it on every map at load | the owner wants no sharp turn, ever. A rule in data cannot regress | [R1], 2.5 |
| W2 | A lane is a `road`: start, heading, and straight or arc pieces in whole studs and whole degrees | length and radius are exact by sum. A spline moved gate `d` and broke the radius | [R15, R17], 2.2 |
| W3 | Roads may cross and loop. A crossing is visual only: an oni follows its own lane by `d` | oni already move by distance | [R1], `Enemies.luau:83` |
| W4 | Crossings meet at 60 degrees or more and stay 14 studs of path from a gate line. A merge is tangent and shares samples | readable, and one meaning for `d` | [R8 M6-5], 2.6 |
| W5 | The first three layouts have no crossing or loop | a loop costs 79 studs and no stretch has it without moving a gate's `d` | [R8 4.2, 5.2], 2.6 |
| W6 | Lane lengths and every gate `d` stay as they are. Gates, pads, isles and lava move to follow the road | walk times and the Load tables depend only on length and `d` | [R8 11.1], 2.8 |
| W7 | Every gate stands on a straight: 9 studs before the line, 4 after | the queue rows and a square gate model | `Config.luau:34`, [R7 4.3] |
| W8 | Supersedes M3-4. The visual fillet is gone: the gameplay lane is the curve | one shape for art and rules | [R9 M3-4] |
| W9 | Supersedes "map 1 data stays as it is" for the lane, gates and pads of Crow Pine Pass | the owner's request covers every map | [R1, R8] |
| W10 | Ember Pass's rifts stand side by side, 29 apart, and the branches bow out and swing back to a tangent merge | the only smooth way for two branches to reach one stem on one heading with radius 12 | [R17], 2.7 |
| W11 | Ember Pass's side lava pools move to each side of the stem | keeps the count of spots that see both branches at 34, against 33 | [R17], 2.8 |
| W12 | Road strips turn at most 12 degrees each. Curve edges are short facets | Aether's edges are faceted. One Part per strip | [R2 `v2_0053`] |
| W13 | Kerb stones every 4 studs each side. No kerb inside another lane | the cobble edging the owner asked for, within the part budget | [R1], 4.4 |
| W14 | One client runner moves all ambient parts, with a part budget, a distance cut and tiers. Sway and chevrons fold into it | one connection and one ceiling | `Sway.client.luau`, [R7 7.2] |
| W15 | Ambient motion is client-only on anchored server parts. The server never moves dressing | no replication cost. Rules cannot see it | `FxWorld.client.luau:290` |
| W16 | Everything that could plausibly move gets a motion row. Rock, road, staked fences and stone do not move | the owner asked for a moving world. Things that should be still stay readable | [R1, R6 rule 3] |
| W17 | Reduce motion stops every CFrame kind and every pose. Fades and the chevron pulse stay. Rig walk and idle loops stay | fades only, as M3 set. Walk loops are not effects | [R7 6.1] |
| W18 | Low detail stops every CFrame kind and empties the pools | M3 already turns sway off in Low detail | [R7 6.1] |
| W19 | One gust wave per map, and `workspace.GlobalWind` set from the same wind row | plants lean together and clouds drift the same way, for no script cost in the sky | [R13] |
| W20 | No tree has a Ball or a Cylinder. Canopies are flattened boulder-recipe clumps in two leaf tones | the owner dislikes round trees. The boulder recipe already gives facets | [R1], `MapArt.luau:342` `boulder` |
| W21 | Bamboo stalks are square Blocks, 2 per stalk, bent at a node | 12 triangles, not 100, and the upper part can sway | [R10] |
| W22 | Trees, poses and motion kinds are data in `src/shared/` (`Trees`, `Poses`, `Motion`) | tunable without touching builders | [R8 rules] |
| W23 | Poses use joint `Transform` in `PreSimulation`. No `Motor6D` test, no `C0`, no animation assets | the joint upgrade lands 2027-02-18. Uploads are not allowed | [R12, R9 M3-9] |
| W24 | Gate rebuild and the new break pieces animate ghost copies while the real parts are hidden locally | the server swaps parts in one frame and stays simple | `Gates.client.luau:260` |
| W25 | Ember vents use the pooled emitters with `Emit`, not a Rate | keeps "emitters with Rate above 0" at 2 | [R7 7.2] |
| W26 | The static part budget stays 1,800 per map. Ember Pass's first cut is kerbs to every 6 studs | Ember has 170 parts of room | [R9 M3-7], 4.4 |
| W27 | Test spots and reference-build spots are stored as lane, `d`, side, offset | they survive any later road change | 2.10 |

---

## 8. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default |
|---|---|---|
| 1 | Do you want a real crossing or loop on one of these three maps now? It needs about 80 more studs of road on that map, so its waves must be retuned | no. The rules and the check are ready. A loop map is in the ideas list |
| 2 | Gates and pads moved to follow the curves: up to 13 studs on map 1, 9 on the Marsh, 13 on Ember. Ember's rifts now stand side by side. Is that fine? | yes. Lengths and gate `d` did not move |
| 3 | Birds, dragonflies and falling leaves: wanted, or too busy? | on, small counts, off in Low detail |
| 4 | With Reduce motion on, walk and idle loops still play. Should units and oni stand fully still? | keep the loops |

---

## 9. Ideas for later

For the orchestrator to copy to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| A fourth map built on a loop: the lane circles an island, crosses itself once, and one tower on the island sees it three times | the owner allowed loops. It is the strongest "windy road" shape and needs its own wave table |
| A crossing on Ember Pass where the branches swap sides before the merge | makes "which branch is next" a real read. Needs branch lengths raised together |
| The layout script in `scripts/`: draws a road from its pieces, prints gate positions and spot counts | every later road edit needs it. Pairs with the parked balance script |
| A waterfall on the Marsh cliff ring with a mist puff | the one water motion this pass has no place for |
| Trees shake and drop leaves when a boss walks past | ties ambient motion to play |
| Oni kick up a small dust puff on the outside of tight bends | sells the curve. Needs a budget row |
| Canopy leaf colour by season as a live event swap | the trees are data now, so it is one palette key |
| Wind as sound: a gust bed that rises with the gust wave | the gust has a clock already |
| Destructible dressing: a boss knocks down a fence it passes | more world reaction, visual only |
| Unit marks by distance (A148's parked saving) | pays for the new moving parts if draw calls run high |
| A photo mode camera that follows the road by `d` | shows the roads off. `Road.pose` makes it trivial |
