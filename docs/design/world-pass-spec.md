# Shadow Clan Defense: world pass spec (winding roads, a world that moves, new trees)

Written 2026-12-12 by the design lead. Model: Fable. Every rule cites a reference id from section 1 or a file path.

## Amendment 1 (2026-12-12, after owner playtest 1 and the v1 grill)

Sources: [R18] `docs/playtest-1.md` (G0 to G11) and [R19] `docs/v1-grill.md` (Q1 to Q16). The grill wins over anything older in this file. Changed text is marked "A1". Balance numbers live in [R20] `docs/design/v1-balance-spec.md`.

| # | Change | Source | Where |
|---|---|---|---|
| 1 | Map 1 gets a real loop, the Crow's Knot: the lane circles a pine and crosses itself once, with build ground inside. Lane 205 to 245 studs (+40). Outer Gate stays at `d` 85. Inner Gate moves from `d` 150 to 205. Map 1 waves retune in [R20] | Q5, Q1 | 2.1, 2.6, 2.7, 2.8, 2.9, 2.10 |
| 2 | Trees are a mix: faceted broadleaf clumps as filler, plus a few big layered pines with twisted trunks as landmarks. Per map variants and counts | Q7 | 4.1.1, 4.2, 4.4 |
| 3 | Ambient life stays on, smaller: one flock, fewer leaves, only 14 studs or more from a lane. Off in Low detail | Q6 | 3.1, 3.2, 3.3 |
| 4 | Reduce motion keeps walk, idle and action poses. It stops decorative motion only | Q8 | rules, 3.1, 3.6, 3.7, W17 |
| 5 | Defense posts are cut. Post motion and slice S9 are removed. m6-spec section 8 and its tests T1 to T5 are dropped. Tier shows on the ninja | Q11 | 3.6, 6 |
| 6 | The step-on gate pads are cut. The gate is the tap target. A small panel opens above it. One new remote, `GateAction` | Q3, G1 | 2.7, 3.4, 3.5.1 to 3.5.3 |
| 7 | Every oni shows its bar from spawn, with an element icon beside it, and wears a glow outline in its element colour. Cheap builds for both | Q9, G2, G5 | 3.7.1 |
| 8 | The build slices are re-cut into three parallel streams with owned files and a merge order | Q13 | 6 |

Not in this file: unit prices, income, the team limit and its counter, wave and boss numbers (all in [R20]). The Mission screen's enemy list (G6) and the gate block bug (G8) belong to their own fixes.

---

The owner asked for three things [R1]:

1. Only windy roads. Roads may cross and may loop. Never a 90 degree turn.
2. Everything in the world moves: gates breaking and being upgraded, and the rest, down to tree leaves.
3. No ball-canopy trees.

Rules this spec keeps:

- Original art only. Aether is for feel. Parts only. No meshes, no uploads, no catalog ids [R6 2.3, R9 A4, M3-9].
- Server owns oni positions and placement checks [R8 section 10].
- All tunable numbers live in `src/shared/`. Config keys are named in each section.
- Touch first. A1: the gate is the one new tappable thing (3.5.1). The step-on pads are gone [R19 Q3]. Unit tap targets keep their sizes [R7 2.6, 2.8].
- A1: Reduce motion stops decorative motion only. Bodies keep walk, idle and action poses [R19 Q8]. Effects still fade, as M3 set [R7 6.1]. Low detail cuts counts and distances.
- No ground coin pickup. Art styles A to G stay declined.

State of the build when this was written: M6 S1 to S6 are committed (`b6122a5`). S7 (Bamboo Marsh art) was started on straight legs and is parked in `art/parked-s7/` [R16].

---

## 0. What changes

| Area | Today | After this pass |
|---|---|---|
| Lane data | 6 to 8 hand waypoints, right-angle corners (`src/shared/maps/*.luau`) | a `road`: start, heading and a list of straight and arc pieces. Sampled to waypoints 2 studs apart |
| Turn limit | none. M3-4 hides corners under a radius 4 fillet (`MapArt.luau:211`) | no turn tighter than radius 12, in the gameplay lane itself. A pure check fails the build of any map that breaks it |
| Path length and gate `d` | 205, 284, 200 and 200 | A1: map 1 is 245, with its Inner Gate at `d` 205 (the loop, 2.7). The other three lanes are the same. Pieces sum to the old lengths by construction |
| Gate positions | hand literals, two step-on pads per gate | follow the road by `d`. Ember Pass's rifts move about 30 (section 2.7). A1: pads are cut. The gate itself is tapped (3.5.1) |
| Road art | long boxes, fillets, chevrons | curved strips, an edge band, kerb stones, chevrons that follow the curve |
| World motion | chevron pulse, portal swirl, cloth tails | every object has a motion row (section 3). One client runner |
| Trees | Ball canopies (`MapArt.luau:400`), disc pines (`MapArt.luau:389`) | layered faceted clumps from data as filler. A1: plus a few big layered pines as landmarks (4.1.1). No Ball, no Cylinder in any tree |
| Oni read (A1) | a bar after the first hit, nearest 20 only. Element by skin colour and a 14 px disc | a bar on every oni from spawn with an element icon, and an element glow outline (3.7.1) |
| M6 slices | S7, S8 art on straight legs | A1: three parallel streams (section 6). S9 is dropped. S7, S8, S14, S15 change |

This pass overrides one line of m6-spec: "Map 1 data stays as it is" [R8 rules]. The owner's request moves map 1's lane [R1]. A1: it also overrides m6-spec section 8 (posts, cut [R19 Q11]) and m2-spec 8.2 and 8.3 (pads, cut [R19 Q3]).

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
| R18 | `docs/playtest-1.md`, the owner's first play, gripes G0 to G11 | A1: pads, bars, element read |
| R19 | `docs/v1-grill.md`, the owner's answers Q1 to Q16 | A1: every change in Amendment 1 |
| R20 | `docs/design/v1-balance-spec.md` | A1: map 1 wave retune, team limit, prices |
| R21 | Roblox docs, `Highlight` class page (`create.roblox.com/docs/reference/engine/classes/Highlight`), read 2026-12-12 | A1: the page lists `Adornee`, `DepthMode`, `FillTransparency`, `OutlineColor`. It states no instance limit and no cost |

### Gaps

- `BulkMoveTo` speed is not stated in the docs [R14]. WS4 measures it. The fallback is one `CFrame` write per part, as `FxWorld.client.luau:275` does today.
- Moving parts may break draw-call batching. No source gives a number. WS10 measures it with A148's method [R9].
- Phone frame cost of the runner is not measured. The owner's phone test stays the proof [R7 7.1].
- A1: the docs do not say how many `Highlight` instances may show at once, what one costs, or that one `Highlight` on a `Model` outlines every rig inside it [R21]. m3-spec budgets 4 and caps 6 [R7 7.2]. WO1 proves the grouped build before anything depends on it. 3.7.1 has a parts-only fallback.
- A1: the draw call cost of one `ScreenGui` holding 60 bars is not in any source. WO2 measures it with A148's method [R9].
- A1: the gate's pixel size at 667 x 375 is worked out from the map camera, not captured. WG7 measures it with `DevClient pixels` [R9 A149].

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
| A spiral that wraps an island. Every unit stands inside it and covers two rings | `v2_0403` [R2] | A1: the feel is taken on map 1, as one loop that crosses itself with build ground inside [R19 Q5]. This overrides the art direction's path line [R6 2.4 Path]. No layout is copied: ours is a single knot round a pine, not a spiral to a boss. The other maps keep a serpentine and a lyre |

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

A1: map 1 now has one loop (2.7). Ember Pass has one merge. Bamboo Marsh has neither. The first draft had no loop because a loop of radius 12.5 costs 79 studs and no stretch between gates had that to spare without moving a gate's `d` [R8 4.2, 5.2]. The owner chose the loop and accepted the longer path and a wave retune [R19 Q5]. The rules above were written for this and did not change.

Loop rules added by A1:

| Rule | Detail | Why |
|---|---|---|
| Build ground inside | the ground inside a loop is legal ground. It is the point of the shape: one ninja there covers the lane twice or more | [R2 `v2_0403`], [R19 Q5] |
| A keep-out at the centre | every loop has one `noBuild` circle at its centre, under a landmark tree (4.1.1). Map 1: radius 4.5 | without it one spot covers 84 studs of lane. With it the best spot covers 63, against 45 on the old map [R17] |
| Queue clear of the crossing | the last queue row (10 studs behind a gate line) is 4 studs or more past the crossing's road edge | `crossGateClear` 14 gives 5.8 from the crossing centre on map 1 |
| Oni on two passes | oni on the two passes of a crossing overlap for a moment. No rule reads it | as any crossing |

### 2.7 Layouts

Each table is the full road. Each gate stands on a straight: 9 studs or more before the gate line and 4 or more after. A1: pad rows are removed from every table. Map files lose `fortifyPad` and `rebuildPad` [R19 Q3]. Positions are X, Z in studs, worked out by [R17]. The builder's WD3 check must reproduce them within 0.1.

#### Map 1, Crow Pine Pass (A1: the Crow's Knot)

Idea [R19 Q5]: one lane, two gates, and one loop between them that a single ninja can cover twice. The feel is Aether's spiral map, where the squad stands inside the path [R2 `v2_0403`]. Shape: a bowl at the portal, a wave to the Outer Gate, a run-in, a full loop to the left round a landmark pine, the lane crossing its own run-in at 90 degrees, the Inner Gate, an S into the shrine. The old hairpin fold is gone. The loop replaces it.

`start = V(-59.40, 0, -60.69)`, `heading = 90`.

| # | len | turn | Ends at `d` | Note |
|---|---|---|---|---|
| 1 | 10 | 0 | 10 | out of the portal |
| 2 | 10 | 25 | 20 | swing right |
| 3 | 28 | -115 | 48 | the bowl, radius 13.9 |
| 4 | 15 | -20 | 63 | drift left |
| 5 | 13 | 20 | 76 | back to east |
| 6 | 13 | 0 | 89 | Outer Gate at `d` 85. Pieces 1 to 6 are the first draft's, moved as one |
| 7 | 25 | 0 | 114 | the run-in. First pass over the crossing at `d` 100.84 |
| 8 | 62 | -270 | 176 | the Knot: three quarters of a circle to the left, radius 13.16 |
| 9 | 33 | 0 | 209 | heading 90. Second pass over the crossing at `d` 189.16. Inner Gate at `d` 205 |
| 10 | 14 | 60 | 223 | radius 13.4 |
| 11 | 14 | -60 | 237 | back to heading 90 |
| 12 | 8 | 0 | 245 | Clan Shrine |

`Road.check` on this road [R17]: 123 samples (step 1.992). Largest turn per sample 8.75 degrees, limit 10. Smallest radius 13.16, limit 12. Outer Gate: 9 straight before the line, 29 after. Inner Gate: 29 before, 4 after. One crossing, at 90 degrees, 15.84 studs of path from each gate line (limits 60 and 14). The last piece is a straight of 8, heading 90. It passes.

| Thing | Old (X, Z) | New (X, Z) | `d` | Heading |
|---|---|---|---|---|
| Portal | (-40, -90) | (-59.40, -60.69) | 0 | 90 |
| Outer Gate | (5, -50) | (-12.47, -26.00) | 85, unchanged | 0 |
| Crossing | none | (3.37, -26.00) | 100.84 and 189.16 | 0 and 90 |
| Knot centre, the Knot Pine | none | (16.53, -39.16) | | |
| Inner Gate | (10, -10) | (3.37, -10.16) | 205, was 150 | 90 |
| Clan torii | (-10, 14) | `Road.pose(d = 240)` = (-10, 20) | 240 | 90 |
| Clan Shrine | (-10, 25) | (-10, 25) | 245 | 90 |
| `noBuild` | (-10, 29) r 9, (-40, -92) r 6 | (-10, 29) r 9, (-59.40, -62.69) r 6, (16.53, -39.16) r 4.5 | | |
| `spawn` | (0, 0) by default | new field `V(22, 0, 10)`. It is 22 studs from the lane | | |
| `camera` | the default | new field `{ focus = V(-14, 0, -18), offset = V(0, 44, 52) }`. The road now spans x -63 to 30 and z -61 to 25. The builder sets the focus by capture | | |
| `bounds` | `Config.PLACE.bounds` | unchanged | | |
| Chevron sets | `d` 20, 60, 77, 120, 142, 185 (`MapArt.luau:284`) | `d` 20, 60, 77, 120, 150, 172, 228. None within 8 studs of the crossing (2.6) | | |

Total turning 570 degrees, against 360 in four corners. 89 of 245 studs are straight. The map is 30 studs shorter north to south than before, so map 1's dressing and cliff ring are regenerated from the sampled lane (2.10).

What the Knot gives, counted on a 3 stud grid before dressing, with no pads [R17]:

| Measure | Old map 1 | The Knot |
|---|---|---|
| Legal spots | 1,693 | 1,625 |
| Most lane one spot covers at range 16 | 45 studs | 63 studs (84 without the Knot Pine keep-out) |
| Spots that cover 60 studs or more | 0 | 5 |
| Legal spots inside the loop | none | 17 |
| Spots within 16 of both gate queues | 0 | 11 |

So the best ground is easy to find: stand inside the loop, or in the corner between the two gates. That is the lesson map 1 should teach a new player [R19 Q1].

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
| Mist Gate | (-12, -32) | (-20.78, -28.75) | 163 | 180 |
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
| East Gate | (20, -55) | (32.66, -52.40) | 55 | 90 |
| Fork | (-5, -20) | (-7.44, -25.24) | 115 | 90 |
| Last Gate | (-5, -5) | (-7.44, -10.24) | 130 | 90 |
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

The Anvil [R8 5.2] is now the ground inside the lyre, below the pool: rect x -21 to 6, z -54 to -42. It is a check region, not a data field, as before. The side pools take away the ground beside the stem, where a spot would see both branches and the Last Gate queue.

Total turning 674 degrees per lane, against 540. 47 of 200 studs are straight.

### 2.8 Length change and balance

| Lane | Old length | New length | Change | Gate `d` |
|---|---|---|---|---|
| Crow Pine Pass (A1) | 205 | 245 | +40 (+19.5%) | Outer 85: unchanged. Inner 150 to 205. Gates are 120 apart, was 65. The shrine is 40 past the Inner Gate, was 55 |
| Bamboo Marsh | 284 | 284 | 0 | 73, 163: unchanged |
| Ember Pass west | 200 | 200 | 0 | 55, 130: unchanged. Fork 115 |
| Ember Pass east | 200 | 200 | 0 | 55, 130: unchanged. Fork 115 |

Walk times, windows and the Load tables in m6-spec 11 use only lengths and gate `d` [R8 11.1], so they stand for Bamboo Marsh and Ember Pass.

A1, map 1: they do not stand. A Gaki now walks the lane in 35 s, was 29. Homura walks it in 70 s, was 59. The walk to the first gate is the same 12 s. The loop adds 88 studs of lane that 17 inside spots can reach. So map 1 gets easier by shape, which is what the owner asked for [R19 Q1]. How the waves retune is in [R20] section 4. In short: counts, elements, gaps, the HP curve and both bosses stay as they are. Wave timers rise by 5 s (10 on Gan's wave) to match the longer walk. The owner's playtest ran with no working gates, so nothing is softened until map 1 is measured again with gates. The dials and the runs are [R20] sections 6 and 7.

What can move is how much ground sees the lane. Counted by [R17] on a 3 stud grid, before dressing, old data against new with one method:

| Map | Measure | Old | New |
|---|---|---|---|
| Crow Pine Pass | A1: see the Knot table in 2.7. The first draft's rows no longer apply | | |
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

These counts use my own stretch definitions, so compare old with new, not with the numbers printed in m6-spec D3. On Bamboo Marsh and Ember Pass every measure is within 13% of the old one. I expect their `E` to stay inside the estimates of m6-spec 11.5, before the changes in [R20]. That is an estimate until the runs below pass.

Checks to run again:

| Check | Why | Pass line |
|---|---|---|
| D2 [R8 13.2] | lanes are rebuilt | 284. 200 and 200. Branches 115. Both Ember lanes share every sample from the fork. Tolerance 0.5 |
| D3 [R8 13.2] | isles and the Anvil moved | the same pass lines: 30, 18, 10, 100 on Bamboo Marsh. 36 legal spots in the new Anvil rect and 8 that reach both branches at 16 |
| P2, P3, P4 [R8 13.3] | coordinates moved | P2: place at (-12, -42) and (0, -10), refuse `WATER` at (25, -42). P3: place at (-6, -48), refuse `LAVA` at (-7, -70). P4: one Kaen at (-12, -42) hits a dummy in each queue |
| P5 to P13 [R8 13.3] | oni sampling changes (2.10) | as written. P7's stop at `d` 70.5 does not move |
| M2 A23 and M11, M5's balance runs on map 1 (`src/server/Dev/M5Balance.luau`) | map 1's lane, length and numbers moved | A1: their pass rules are restated in [R20] section 8. Record shrine HP, gate breaks and time beside the old results |
| M6 B1 to B12 [R8 13.7] | all maps | A1: restated in [R20] section 8. These run in S14, after dressing is regenerated |

First dials if a run moves, all in `src/shared/`:

| Sign | Dial |
|---|---|
| A1: the Knot is the only plan (wins on Hard with every unit inside it) | raise the Knot Pine keep-out from 4.5 to 6. Inside spots drop from 17 to about 9 |
| A1: the gate corner is too strong (the 11 spots that see both queues carry a run) | one boulder blocker at about (-5, -19) in the map 1 dressing data |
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
| Crow Pine Pass (A1) | 55 | 55 | 118 kerbs | 42 | 270 | 110 [R7 4.5] | about 3,200 |
| Bamboo Marsh | 81 | 15 (over land) | 72 posts, 72 rails, 24 seams | 48 | 312 | 170 [R8 4.3] | about 3,700 |
| Ember Pass | 113 | 113 | 158 kerbs | 54 | 438 | 170 [R8 5.3] | about 5,300 |

A1, the crossing on map 1: piece 9's strip is built after piece 7's and sits `crossLift` higher. Kerbs stop 4.1 studs each side of the crossing centre on both passes (8 stones skipped). The edge bands of both passes run through.

Chevron `d` lists (`shared/maps/*`, new field `chevrons`): Crow Pine Pass 20, 60, 77, 120, 150, 172, 228 (A1). Bamboo Marsh 12, 44, 62, 100, 140, 152, 190, 232. Ember Pass 12, 44, 88 on each branch and 119, 150, 185 on the tail.

### 2.10 Code changes

| File | Today | Change |
|---|---|---|
| `src/shared/Maps.luau:96` `M.data` | returns the map file | fills `lane` or `lanes[i].points`, `.step`, `.total` from the road with `Road.build`, runs `Road.check`, caches |
| `src/shared/maps/*.luau` | `lane` waypoints, literal gate and pad points | `road` or `roads`. Gate `pos`, `noBuild`, `ground` as the tables in 2.7. WD3 checks each gate `pos` against `Road.pose(d)` within 0.1. A1: stream A still writes `fortifyPad` and `rebuildPad`, as `Road.beside(lane, d, -1, 10)` and `Road.beside(lane, d, 1, 10)`, so the pads keep working until stream B's gate panel lands. Stream B deletes both fields (section 6) |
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
| Crow Pine Pass (A1) | main 70 R 7. main 72 L 7. main 110 L 8, main 132 L 7 and main 158 L 7 (inside the Knot: 63, 47 and 47 studs of lane at range 16). main 178 R 8 (outside the Knot, by the second pass). main 196 R 8 (the gate corner: sees both queues, 56 studs). main 214 L 8 |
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

A1, what Reduce motion covers [R19 Q8]. It stops decorative motion: every ambient CFrame kind (leaves, banners, ropes, birds, glints, shards), shakes and rocks, the hit flinch, the FOV dip. It keeps what a body is doing: walk, idle, aim, throw, the oni gate swing and the Tobi tuck. Effects that mark a state change (gate break, rebuild, fortify, place, sell) still fade, as M3 set [R7 6.1].

`Config.MOTION` (new): `hz = { mouse = 30, touch = 20 }`, `fadeHz = 10`, `maxParts = { mouse = 320, touch = 160 }`, `cullDistance = 110`, `gustPeriod = 9`, `gustSpan = 60`, `leaves = { full = 6, touch = 4 }`, `birds = { full = 3, touch = 3 }`, `dragonflies = { full = 4, touch = 2 }`, `edgeClear = 14`, `poses = 12` (A1: smaller life counts, and the lane keep-out for life [R19 Q6]).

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
| Falling leaves (A1) | a pool of wedge leaves 0.5 x 0.05 x 0.3. One drops every 2.5 s from a canopy that stands `MOTION.edgeClear` 14 studs or more from every lane: falls 8 studs in 3 s, drifts 3 studs down the wind, spins, fades in the last 0.5 s. Green on map 1, bamboo green on the Marsh, red and gold on Ember | | | random | C | none | none | 6 (`MOTION.leaves`) | new. Subtle and at the edges [R19 Q6] |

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
| Birds (map 1), dragonflies (Marsh), ash crows (Ember) (A1) | client-built. Birds and crows: 3 Parts each, body and two wing wedges. One flock of 3 per map flies a slow oval 40 studs up, outside the cliff ring, never over the road. Wings flap 35 degrees at 3 Hz. Dragonflies: 2 Parts, at most 4, only over lilies 14 studs or more from the walkway, dart 4 studs every 2 s | | oval 24 s | | C | none | none | 9 for a flock, 8 for dragonflies | new. Subtle and at the edges [R19 Q6] |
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
| Pads (A1) | cut. The pad parts, the gold fill (`Map.luau` `drawFill`), the pad labels (`Gates.client.luau:38`) and the coin arcs to a pad (`Fx.client.luau:296`) are removed with them [R19 Q3] | | | | | | | 0 | removed in stream B |

### 3.5 The gate in every state

Triggers are the remotes that exist: `GateHit`, `GateBroken`, `GateRebuilt`, `Fortified` (`Gates.client.luau:408` to `:411`). No new remote for motion. A1: one new remote, `GateAction`, replaces the pad pay loop (3.5.1). The server keeps swapping parts in one frame (`Map.luau` `view.show`). The client hides the real parts for the length of an animation with `LocalTransparencyModifier` and animates ghost copies, as the break does now (`Gates.client.luau:260`).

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

### 3.5.1 The gate is the tap target (A1)

The owner did not know what the pads were [R18 G1]. Tapping or clicking the gate opens its options, the same way a placed ninja does [R19 Q3].

| Rule | Detail | Source |
|---|---|---|
| What is tapped | the gate, standing or broken. Not a pad, not a button in the world | [R19 Q3] |
| Size on a phone | the gate model is 11 x 9 x 4.6 studs. At the map camera (offset 0, 44, 52, so about 68 studs away, FOV 70) a 667 x 375 screen shows about 3.9 px per stud. The model is about 43 x 35 px. That is under 44, so the model alone is not the target | worked out, see Gaps. [R7 2.6] |
| The pick area | screen space, like unit picking (`Config.UI.pickRadius`, `Deploy.client.luau:921`). A tap selects the gate when it lands within `Config.UI.gatePick` of the line from the gate's base centre to its roof ridge, both projected to the screen. `gatePick = 30` px. The area is at least 60 x 95 px at 667 x 375, and never under 60 x 60 at any zoom | 44 px floor [R6, R7 2.6]. 30 px each side leaves room for the camera pulling back |
| Gate against ninja | placement keeps ninjas 5 studs from a gate (`Config.GATE_CLEAR`), about 20 px. When a tap is inside both a ninja's 44 px radius and a gate's area, the nearer projected centre wins. A tie goes to the ninja | one rule, no dead taps |
| While placing | a tap on the gate does nothing while a ghost is up. Placing wins | as unit taps today (`Deploy.client.luau:522`) |
| Mouse | hover tints the gate 10% toward white and shows the pointing hand. Click opens the panel | hover needs a touch twin: the tap is it |
| The hint | the gate bar (120 x 14, m2-spec 12) is now always shown, at any distance, with a small hammer mark at its left end. The mark turns gold and pulses once every 2 s while the player can afford the gate's next action. Reduce motion: gold, no pulse | the pads had no label [R18 G1]. The bar is the label |
| First time | the first time a gate drops under 70% in a player's first match, one coach line shows for 4 s: "Tap a gate to fortify it." Saved as a profile flag, like `flags.firstCall` | teaches the tap once |
| Server | new remote function `GateAction(gateId: string, action: "fortify" or "repair" or "rebuild")`. Checks, in order: rate limit (`Guard`), state is `Vote`, `Wave` or `Break`, the gate exists, the action fits the gate's state (standing and under level 5: fortify. Standing at level 5: repair. Broken: rebuild), the player's bank holds the full price. Then it charges and does what a completed pad did (m2-spec 8.2, 8.3). It answers `{ ok, code, gate }` | server authority [R8 section 10]. The client never sets HP or coins |
| One payer, full price | one tap pays the whole price from the tapper's bank. Partial payment and pooled paying are gone with the pads. Prices still do not scale with team size | simpler, and a tap cannot half pay. Co-op keeps its reward: fixed prices against scaled HP (m2-spec 8.5) |
| Removed | `fortifyPad`, `rebuildPad` in map files. Pad parts and `drawFill` in `Map.luau`. The pad pay loop in `Gates.luau`. `Config.PAY`, `Config.PAD_SIZE`. `Placement`'s `ON_PAD` refusal (`Placement.luau:143`). Gate attributes `Paid` and `RebuildPaid`. Player attribute `GatePaid` stays: it is still the coins a player spent on gates | [R19 Q3] |
| Placement near a gate | with no pads, the 8 stud pad keep-outs are free ground. `Config.GATE_CLEAR` 5 still holds | D3 counts rise a little. Record them |

### 3.5.2 The gate panel (A1)

One small panel in screen space, anchored above the gate. Same family as the ninja manage panel (`Deploy.client.luau:605`). New file `src/ui/panels/GatePanel.luau`. Opened and fed by `Gates.client.luau`.

| Part | Detail |
|---|---|
| Size | 216 x 128 du regular. 200 x 124 du compact. Scaled by `Ui.scale()` as every panel |
| Row 1 | the gate's name, left. Level as pips and text, right: "Level 2 / 5" |
| Row 2 | HP bar 184 x 10 du with "310 / 400". Green above 50%, amber to 25%, red under |
| Row 3 | one line, what the next action gives. Standing: "Next: +100 max HP and a full repair". At level 5: "Repairs to full". Broken: "Stands again at 400 HP" |
| Button | 184 x 52 du, so 44 px or more at the compact floor scale 0.8 [R9 A149]. Label and price: "FORTIFY 250", "REPAIR 970", "REBUILD 300", with the coin mark |
| Cannot afford | the button dims to 50%, the price turns red, the line under it reads "Need 120 more". A tap on it shakes the price 4 px (Reduce motion: no shake) and plays the refuse sound. No toast |
| Live | HP, level and price follow the gate's attributes while the panel is open. If the gate breaks, the button turns to REBUILD in place |
| Where | bottom edge 14 du above the gate's projected roof. If that leaves the safe area, the panel flips under the gate. It never covers the hotbar or the wave banner: it slides sideways to stay clear |
| Closing | a tap or click anywhere off the panel. Selecting a ninja. Starting to place. `Esc`. The match ending. The tap that closes does nothing else |
| One at a time | opening it closes the ninja manage panel, and the other way round |
| Co-op | each player has their own panel. After any player's action every open panel updates from the attributes |

Motion (bubbly springs, interruptible, all through `Ui`'s existing spring helpers [R7 6.1]):

| Beat | Motion | Reduce motion |
|---|---|---|
| Open | grows from the gate's screen point: scale 0.6 to 1 and fade in, spring with response 0.28 s and damping 0.8. The origin is the bottom centre, so it reads as coming out of the gate | fade in 0.12 s, no scale |
| Close | scale to 0.85 and fade out in 0.14 s. A re-open during the close picks up from the current scale | fade out 0.1 s |
| Press | the button sinks to 0.96 in 0.08 s and springs back | colour press only |
| Paid | the button flashes gold, the price rolls to the next price over 0.3 s, a pip fills with a 1.15 pop. The panel stays open, so a player can fortify twice | numbers swap at once |
| HP change | the bar eases to the new value in 0.2 s. On a hit it also flashes white for 60 ms | bar steps |

### 3.5.3 The gate's own motion on a tap (A1)

The trigger for fortify, repair and rebuild is still the `Fortified` and `GateRebuilt` remotes, now fired by `GateAction`. The table above (3.5) is unchanged for break, rebuild and the five fortify signatures. Three things are added because the pad's coin stream is gone:

| Beat | What moves | Timing | Low | RM |
|---|---|---|---|---|
| Tap accepted | the gate dips 0.15 studs and springs back, doors rattle 2 degrees. It answers the finger before the server does | 120 ms, client only | on | none |
| Coins | 6 pooled gold coin sparks fly from the panel's button to the gate's lintel in an arc (the old pad arcs, re-aimed, `Fx.client.luau:296`) | 250 ms, starts when the server says ok | 3 sparks | none |
| Fortify lands | the level's signature from 3.5 plays as the last coin lands. The gate's HP bar fills left to right in 300 ms | as 3.5 | pop only | fade |
| Repair at level 5 | a pale ring 3 to 10 studs and a white flash. Leaning doors and the dropped eave (the hurt state) swing back in 200 ms | 300 ms | flash only | fade |
| Refused | nothing on the gate. The panel shows why | | | |

### 3.6 Units (A1: posts are cut)

A1: defense posts are cut [R19 Q11]. Ninjas stand on the ground at every Tier. The post motion rows, slice S9, m6-spec section 8 and tests T1 to T5 are dropped. `src/shared/Posts.luau` is deleted in stream B (it is data only, and nothing else reads it). A Tier now shows on the ninja:

| Tier | On the ninja (data: `UnitLooks.luau`, new field `tiers`) | Parts added | Motion |
|---|---|---|---|
| 1 | the base look | 0 | |
| 2 | a headband tail in the element colour | 1 | sways, kind `tail` |
| 3 | two shoulder guards in the element's dark tone with a pale edge | 2 more | none |
| 4 | a back banner (pole and cloth, 3.2 studs tall) with the element mark, and a gold edge on the guards | 2 more | the cloth sways, kind `tail` |

At most 5 parts and 60 triangles more per ninja at Tier 4 [R10]. With 30 ninjas a player that is 150 parts. WB1 counts them.

| Object | What moves | Timing | Side | Low | RM | Status |
|---|---|---|---|---|---|---|
| Unit place | white beam, ink slash, ring | 400 ms | C | fewer sparks | ring fades in place | exists (`Fx.client.luau:593` to `:609`) |
| Unit upgrade | element ring rises feet to head, 10 sparks. A1: the new Tier pieces pop from 0.6 in 200 ms as the ring passes them | 300 ms | C | half sparks | ring fades, pieces fade in | ring exists (`Fx.client.luau:660` to `:663`). Pieces new |
| Unit sell | smoke, sink, ring shrinks, gold number | 250 ms | C | on | fade | exists (`Fx.client.luau:684`) |
| Unit ring | none. A steady cyan circle | | C | | | exists (`Fx.client.luau:541`) |
| Unit idle | Roblox's stock R15 idle loop. Cloth tails sway | loop | S plays, C sways | no sway | idle plays, no sway | exists (`Towers.luau:216`, `Rig.luau:13`, `Sway.client.luau`) |
| Unit aim | the waist turns toward the target, at most 45 degrees, and eases back 0.6 s after the last shot | 120 ms in | C | on | on (A1) | new |
| Unit attack and throw | a pose over the idle, per element, 320 ms: wind up 80, strike 90, settle 150. Kaen (Fire): overhand cast. Soyo (Wind): flat side sweep. Iwao (Earth): two-hand slam down. Shizuku (Water): two-palm push | on each `Shot` | C | on | on (A1). It shows who is shooting | new. The shuriken arc exists (`Fx.client.luau:279`) |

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
| At a gate | today the oni keeps its walk loop while it stands. New: the server sets attribute `AtGate` and slows the walk track to 0. The client plays a two-arm overhead swing every `gateEvery` seconds, timed to `GateHit` | 300 ms per swing | S flag, C pose | on | on (A1) | new |
| Hit | a flinch: the torso leans back 8 degrees and returns. Counted inside the hit effect budget of 12 per 0.5 s (`Config.PERF.hitEffects`) | 120 ms | C | none | none (decorative) | new. Hit stars and numbers exist (`Fx.client.luau:341`, `:402` to `:451`) |
| Leap (Tobi) | a 3.5 stud arc over a standing gate. New: knees tuck 40 degrees while `Leaping` | by `d` | S arc, C pose | arc only | on (A1) | arc exists (`Enemies.luau:37`, `:547`, A146 [R9]). Tuck new |
| Tailwind (Arashi) | wind streaks | 4 bursts a second | C | half | none | exists (`Oni.client.luau:20`) |
| Death | white flash, shrink to 0.6, smoke, ink flecks, gold number | 350 ms | C | fade only past the budget | fade | exists (`Fx.client.luau:744` to `:746`, `:809`) |
| Boss preview, arrival, death | shards lift, ink ring, FOV dip, slashes | | C | half | no FOV dip, rings fade | exists (`FxWorld.client.luau:103`, `:152`, `Fx.client.luau:750`) |

### 3.7.1 Oni bars and element read (A1)

The owner could not tell what element an oni was, and wants a health bar over every oni [R18 G2, G5]. The answer he chose: a glow outline in the element colour, and an element icon next to the bar [R19 Q9]. Today a bar is one `BillboardGui` per oni, shown after the first hit, and only for the nearest 20, because 60 of them were a third of the stress scene's draw calls (`Oni.client.luau:1` to `:5`, [R7 7.4 fix 4]). Both parts need a cheap build so a 60 oni wave stays inside A148's budget: 900 draw calls and 500,000 triangles [R9 A148].

**Bars: one layer, no billboards.**

| Rule | Detail | Why |
|---|---|---|
| One `ScreenGui` | `OniBars`, built by `Oni.client.luau`. `ResetOnSpawn` off, `IgnoreGuiInset` on, display order under the HUD. It holds a pool of 64 bar frames, made once | 60 oni is the cap (`Config.PERF.maxOniAlive`), plus bosses. Flat frames in one `ScreenGui` are drawn together. The expected cost is a handful of calls for all 60. Not stated in any source: WO2 measures it |
| A bar frame | an element icon, a dark back, a fill. 3 Frames and 1 glyph. No stroke, no gradient, no image | each extra style splits batches |
| From spawn | a bar is taken from the pool when the oni's model arrives and shows at once, at full | [R18 G2] |
| Every oni | no nearest-20 rule. `Config.PERF.maxOniBars` is deleted | [R18 G2] |
| Position | each render frame, for each live oni: `camera:WorldToViewportPoint(head.Position + Vector3.new(0, 2.2, 0))`, then one `Position` write on the bar frame. Off screen or behind the camera: `Visible = false` | 60 projections and 60 writes a frame. No instance is made or destroyed in a wave |
| Fill | written only when the `Hp` attribute changes. Width steps, no tween. Under 30% the fill turns red | writes only on change |
| Sizes | Gaki, Kakeri, Tobi: icon 12, bar 40 x 5 px. Dozan, Kanabo: icon 14, bar 60 x 7. Compact layout: 10 and 32 x 4, 12 and 48 x 6. Bosses keep their HUD bar and also get a pooled bar of 88 x 10 | 60 bars must not hide the road at 667 x 375. The old 64 x 8 would |
| The element icon | a disc in the element's colour with the element glyph in white, at the bar's left end, touching it (`Ui.elementDisc`, as today). Always shown with the bar | [R19 Q9]. The icon and the outline use the same four colours, `Tokens.element` |
| Status marks | Slow, Burn, Stun, Soak, Leap, Haste: at most 2 shown, 8 px, right of the bar, only on the 20 oni nearest the camera | the old budget rule now limits the marks, not the bars |
| Never hidden by the world | the layer is 2D, so a bar shows through trees and gates | what "see all health bars" needs |
| Overlap | bars are sorted by `d` once a second. The oni furthest along the lane draws on top | the leader is the one that matters |
| Low detail | bars stay. Status marks: nearest 10 | bars are information |
| Reduce motion | no change. Nothing here moves on its own | |
| Removed | the per-oni `BillboardGui` named `OniBar`, the budget pass (`Oni.client.luau:135` to `:153`). m3-spec 7.2's row "`BillboardGui` visible 100" falls to unit marks and gate bars only | |

**Outline: four highlights for the whole wave.**

| Rule | Detail | Why |
|---|---|---|
| Group by element | the server parents each oni under one of four Models: `workspace.Oni.Fire`, `.Wind`, `.Earth`, `.Water`. One line in `Enemies.luau` where the oni is parented. Anything that lists oni walks the four Models, or uses the `Oni` tag | one outline object can then cover every oni of an element |
| One `Highlight` per element | the client makes 4 `Highlight` instances, one in each Model. `FillTransparency = 1`, `OutlineTransparency = 0`, `OutlineColor` the element's bright tone, `DepthMode = Occluded` | 4 instances for up to 60 oni. m3-spec's budget is 4 alive and its cap is 6 [R7 7.2]. With the placement ghost's own highlight (`Deploy.client.luau:552`) the count is 5: the budget row becomes 5, the cap stays 6 |
| What it looks like | every oni of an element wears one bright rim in that colour. Where two of the same element overlap, their rims join into one outline | joined rims on a pack still read as "a Fire pack" |
| Occluded | the rim hides behind gates and trees | an always-on-top rim would show through the whole map |
| Dying oni | stay in their Model for the death effect, then go | no move, no flicker |
| Low detail | no highlights. The icon and the skin colour carry the element | Low is for weak phones |
| Reduce motion | no change | static |
| Proof first | WO1: put 20 rigs in one Model with one `Highlight`. All 20 show a rim. Read draw calls and triangles with and without it. If one `Highlight` does not cover a Model of rigs, or WO2 fails because of the rims, use the fallback | [R21] does not state this behaviour or its cost |
| Fallback: a rim part | each oni gets one more Part, welded to its upper torso: a Block 15% larger than the torso, Material Neon, the element's bright tone, Transparency 0.55, `CastShadow` off, no collision. It reads as a soft halo round the body from any side. 60 parts and 720 triangles for a full wave [R10]. One material and four colours | parts only, no engine feature in doubt |

Budget, to be measured by WO2: A148's stress scene with 60 oni alive (solo, the cap), bars and rims on. Pass at 900 draw calls or fewer and 500,000 triangles or fewer. Record the same scene with `OniBars` off and with the highlights off, so each one's cost is known. If it fails, cut in this order: status marks to the nearest 10, rims off on Gaki and Kakeri (they move to a fifth Model with no highlight), the fallback rim part in place of highlights.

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

### 4.1.1 The landmark pine (A1)

The owner wants a mix [R19 Q7]: the faceted clumps above as filler, plus a few big stylised Japanese pines as landmarks, with flat stacked layers and a twisted trunk. A landmark is something a player steers by: "inside the loop, by the big pine".

| Piece | Recipe | Parts |
|---|---|---|
| Twisted trunk | 5 Blocks stacked, each 15% thinner than the one below (1.8 down to 0.9 wide), each leaning 12 to 18 degrees a different way and turned 25 degrees about its own axis, so the trunk reads as an S that twists. Total height 12 studs | 5 |
| Roots | 2 Wedges at the foot, on opposite sides | 2 |
| Arms | 2 Blocks, 4 and 5 studs long, reaching out level from the third and fourth trunk blocks, on opposite sides | 2 |
| Cloud pads | 5 flat pads: one on each arm end, two on the upper trunk, one crown. A pad is a Block 0.8 thick (5 to 7 studs long, 3 to 4 wide), a Wedge at each long end, and a smaller Block 0.6 thick on top, set off centre. From above it is a long hexagon with a second step. Pads sit level, never tilted more than 4 degrees | 20 |
| Needle tufts | 3 pairs of thin Wedges on pad edges | 6 |
| Colour | pads in the map's pine tone, top steps in its sun tone. Trunk in the map's trunk tone with one block a shade redder | |
| Material | pad Blocks LeafyGrass, Wedges SmoothPlastic, trunk Wood | as 4.1 |
| Shadows | trunk and the 5 pad cores cast. Nothing else | 10 casters |
| Size | 16 to 18 studs tall, 12 across. A filler clump tree is 8 to 9 tall | big enough to be the landmark at match zoom |
| Placement | a landmark is a blocker of radius 3 for placement. It never stands within 10 studs of a lane, except the Knot Pine | it must not hide the road [R6 rule 3] |
| Motion | each pad is one group and tips 1.2 degrees about the trunk, period 4.0 s, 0.4 rad lag per pad going up (the "Pine pads" row in 3.2). Tufts flutter as on clumps. The trunk does not move | 26 parts per pine while in budget |
| No Ball, no Cylinder | as every tree | [R1] |

35 parts and 348 triangles per landmark pine [R10]. The great dead tree on Ember Pass is the same trunk, roots and arms with 4 more bare branch Blocks and no pads: 13 parts, 148 triangles.

### 4.2 Variants

Palette keys are the `PAL` names in `MapArt.luau:21` and the per-map colours in [R6 2.5].

| Map | Variant | Build | Parts | Triangles [R10] | Colours |
|---|---|---|---|---|---|
| Crow Pine Pass | A, crown broadleaf | trunk 5. 3 clumps of 4. 3 tufts of 2 | 23 | 216 | `trunk`, `leafShade`, `leafSun` |
| | B, wind-leaned broadleaf | trunk 5. 2 clumps of 4 pushed down the wind. 3 tufts | 19 | 184 | same |
| | C, sapling | trunk 1. 2 clumps of 4. 1 tuft | 11 | 92 | same |
| | A1: the small pine is dropped. Landmark: meadow pine, 4.1.1 | trunk 5, roots 2, arms 2, 5 pads of 4, 3 tufts of 2 | 35 | 348 | `trunk`, `pine`, top steps `leafSun` |
| Bamboo Marsh | A, tall clump | 7 stalks. A stalk is 2 square Blocks 0.45 wide (lower 60%, upper 40%, bent 3 to 6 degrees at the node) and 2 leaf Wedges | 28 | 280 | stalk 148, 190, 84. Leaf 120, 176, 72 [R8 4.3] |
| | B, young clump | 5 stalks of 2 Blocks and 1 leaf | 15 | 160 | same |
| | C, leaning pair | 2 stalks of 2 Blocks and 2 leaves | 8 | 80 | same |
| | A1, landmark: marsh pine, 4.1.1, leaning 8 degrees over the water | as the meadow pine | 35 | 348 | trunk 86, 70, 58. Pads 74, 128, 96. Top steps 120, 176, 72 |
| Ember Pass | A, ember maple | variant B's build in maple colours | 19 | 184 | trunk 60, 44, 36. Shade clump 214, 84, 48. Sun clumps 232, 170, 60 [R6 2.5] |
| | B, charred snag (dead tree) | trunk 3. 4 bare branch Blocks. 1 gold tuft | 9 | 100 | 60, 44, 36. Tuft 232, 170, 60 |
| | C, maple sapling | variant C in gold | 11 | 92 | as A |
| | A1, landmark: ember pine, 4.1.1 | as the meadow pine | 35 | 348 | trunk 60, 44, 36. Pads 150, 58, 40. Top steps 232, 170, 60 |
| | A1, landmark: the great dead tree, 4.1.1 | trunk 5, roots 2, arms 2, 4 bare branches | 13 | 148 | 60, 44, 36, one block 92, 86, 96 |

Today a broadleaf is 5 trunk parts and 6 Balls: 11 parts and about 2,640 triangles. A pine is 3 trunk parts and 3 Cylinders: about 336 [R10, `MapArt.luau:389`, `:400`]. The parked Marsh grove used 8 Cylinder stalks, about 860 triangles a grove [R16].

Square bamboo: a 0.45 Block turned 45 degrees reads as a stalk at match zoom and costs 12 triangles, not 100 [R10]. If the art loop rejects it, the fallback is Cylinder stalks on variant A only.

### 4.3 How leaves move

Rows in 3.2. In short: each clump is one motion group about the trunk top, the higher the wider, with a lag going up so the crown whips a little late. Three tufts per tree flutter fast on their own phase. Bamboo bends at the node. The gust wave makes a whole stand lean in turn. Falling leaves come from the pool.

### 4.4 Counts and budget (A1)

| Map | Filler | Landmarks | Tree parts | First draft | Tree triangles | First draft |
|---|---|---|---|---|---|---|
| Crow Pine Pass, meadow | 4 A, 4 B, 3 C broadleaf clumps (11) | 3 meadow pines: the Knot Pine at (16.53, -39.16), one behind the shrine hut, one on the rise west of the portal | 306 | 207 | 2,920 | 1,960 |
| Bamboo Marsh, bamboo | 5 A, 5 B, 2 C bamboo (12 clumps) | 2 marsh pines: north bank by the portal, south bank east of the shrine. None on an isle: isle ground is build ground | 301 | 231 | 3,056 | 2,360 |
| Ember Pass, ember pine or dead tree | 4 A ember maple, 3 B charred snags, 3 C saplings (10) | 2 ember pines flanking the Last Gate, 12 studs off the lane, and the great dead tree between the rifts | 219 | 136 | 2,154 | 1,310 |

Where a landmark goes is in the map's dressing data, as `{ variant, x, z, yaw }`. The Knot Pine is also the `noBuild` circle of 2.7.

Map totals after this pass (static parts; budget 1,800, cap 2,500 [R9 M3-7]):

| Map | Plan before | Roads | Trees | Other new (rope and strips, cloth, vents, glints) | Pads removed | New total |
|---|---|---|---|---|---|---|
| Crow Pine Pass | 1,180 [R7 4.5] | +160 | +166 | +30 | -6 | about 1,530 |
| Bamboo Marsh | 1,260 [R8 4.3] | +142 | +109 | +30 | -6 | about 1,535 |
| Ember Pass | 1,310 [R8 5.3] | +268 | +99 | +36 | -9 | about 1,705 |

Client-made parts (leaves, birds, ghosts) are pooled and capped by `Config.MOTION`: at most 23 on top (A1, was 28).

Render budget [R9 A84, A148]: the pass line stays 900 draw calls and 500,000 triangles at the evaluation camera. A148 measured 445k to 466k triangles and 764 to 875 calls on map 1. This pass removes about 22,500 triangles of old trees on map 1 and adds about 2,900 of new trees and 3,200 of road, so I expect about 429k to 450k before the changes below. Three A1 changes move the scene and are not in A148's numbers: the team limit of 30 a player ([R20] section 4.1: up to 120 ninjas in a team of 4, against 28), bars on every oni, and the element rims (3.7.1). WB1 and WO2 measure them. Draw calls are the open risk. If calls pass 900, cut in this order: kerbs to every 6 studs, tree tufts, grass tuft motion, canopy shadow cores, then [R20]'s unit savings. Ember Pass has the least room in parts (95 under the budget); its first cut is kerbs to every 6 (53 parts).

---

## 5. Checks

Pure checks run in `DevChecks` like the M6 ones. Capture checks use the evaluation camera [R6 2.7] and the art loop [R6 6.2].

| Id | Kind | Test | Pass when |
|---|---|---|---|
| WD1 | pure | `Road.check` on every lane of every map | no failure. Largest turn per sample 10 degrees or less. Smallest radius 12 or more |
| WD2 | pure | `Road.check` on the old map 1 polyline, resampled at 2 studs | fails, with 4 turns of 90 degrees |
| WD3 | pure | lengths and anchors | lengths 245 (A1), 284, 200, 200 within 0.5. Each gate `pos` within 0.1 of `Road.pose(d)`. A1: no pad test once stream B has removed the pads. Heading change inside `gateStraightBefore` and `gateStraightAfter` of each gate is 0.5 degrees or less. Each lane ends on the shrine point within 0.1, heading 90 |
| WD4 | pure | Ember merge | both lanes share every sample from `d` 115. Heading at the fork equal within 0.1 degree |
| WD5 | pure | crossings | for every pair of lane passes that cross: angle 60 or more, 14 studs from any gate line. A1: it finds exactly one crossing, on map 1, at (3.37, -26.00), `d` 100.84 and 189.16, 90 degrees, 15.84 from each gate line. A test road with a 40 degree crossing fails |
| WD7 (A1) | pure | the Knot | 17 legal grid spots (3 stud grid) inside the loop, give or take 2. The best spot covers 60 to 66 studs of lane at range 16. No legal spot within 4.5 of (16.53, -39.16). 9 or more spots lie within 16 of both gate queues |
| WD6 | pure | spots | every starter spot (2.10) passes `Placement.check`. D3's pass lines hold |
| WP1 | capture | each map from the evaluation camera | the road is one clear ribbon at 160 x 90 [R6 rule 3]. No strip gap, no flicker in two frames 0.5 s apart. Chevrons sit on the road on bends |
| WP2 | play | one Gaki on each lane, `timeScale` 1 | reaches the shrine in length / 7 s within 2% (map 1: 35.0 s). A1: on map 1 it passes the crossing twice and never changes pass. Facing changes by at most 12 degrees between frames at 30 fps |
| WP3 | play | P5 to P13 of m6-spec | as written |
| WM1 | client | `DevClient motion` on each map, Full | parts 320 or fewer. Mean 0.5 ms, p95 1.0 ms |
| WM2 | client | Low detail on | 0 CFrame writes. Chevron pulse still runs |
| WM3 | client | Reduce motion on | 0 ambient CFrame writes. A1: walk, idle, aim, throw, gate swing and tuck still play. No flinch, no shake. No flicker. A gate break, rebuild and fortify show fades only (three captures each, 150 ms apart: no part changes position) |
| WM4 | client | 60 s soak | instance count flat within 20. Memory growth under 2 MB |
| WM5 | capture | two frames 0.8 s apart per map | canopy, bamboo, banners and glints differ between frames. Rocks, road and fences do not |
| WG1 to WG6 | capture | gate hit, break, rebuild, and fortify levels 1 to 5 on map 1, Full | each matches its row in 3.5. All ghosts gone 1.2 s after the trigger. Real parts visible again |
| WT1 | pure | walk each map's Art folder | 0 Parts with `Shape = Ball` in trees. 0 Cylinders in trees. Tree part counts match 4.4. A1: landmark counts are 3, 2 and 3. No landmark within 10 studs of a lane except the Knot Pine |
| WT2 | capture | trees at match zoom and close | no round canopy. Two leaf tones. A1: each landmark pine reads as flat stacked layers on a twisted trunk at 160 x 90, and is the tallest thing near it. The art loop score does not fall [R6 6.5] |
| WU1 to WU4 | capture | unit throw per element, oni gate swing, flinch, Tobi tuck | poses show. A1, with Reduce motion: throw, swing and tuck show, flinch does not. No `C0` or `Motor6D` in `src/client` (grep) |
| WU5 (A1) | capture | Tier 2, 3 and 4 on each starter | the Tier pieces of 3.6 show and pop on upgrade. No post under any ninja. `Posts.luau` is gone (grep) |
| WB1 | perf | A148's stress run on map 1 with motion on: viewport 666 x 353, 4 players' units at Tier 4 with their Tier pieces (A1: 28 units as A148, then the counts of [R20] check VP1), 45 oni | 900 calls or fewer. 500k triangles or fewer. Record `shadowDrawcalls` against a run with `MOTION.maxParts = 0` |
| WB2 | perf | P15 on each map | static parts under 1,800. Lights 10 or fewer. Shadow casters under 400 |
| WG7 (A1) | client | `DevClient pixels 667x375` and `1920x1080` on each map, extended to gates | every gate's pick area is 60 x 60 px or more, standing and broken. The panel's button is 44 px or more tall. The panel is inside the safe area for every gate on every map, and clear of the hotbar |
| WG8 (A1) | play, by taps | on map 1: tap the Outer Gate, FORTIFY with enough coins, then with too few. Break it, tap the rubble, REBUILD. Reach level 5, REPAIR. Tap off | each action charges the full price once and changes the gate as m2-spec 8.2 and 8.3. Too few coins: nothing changes, the button shows "Need n more". A double tap sends one request. Tap off closes and selects nothing. No pad part, pad label or `ON_PAD` refusal exists (grep and a walk of the map folder) |
| WG9 (A1) | server | `GateAction` with a bad gate id, a wrong action for the state, 0 coins, in `Won`, and 20 calls in a second | refused each time with its code. Coins and gate unchanged. The rate limit holds |
| WG10 (A1) | capture | panel open, press, paid, close, at 667 x 375, Full and Reduce motion | matches 3.5.2. Reduce motion: fades only. A re-open during the close does not jump |
| WO1 (A1) | client | 20 rigs in one Model with one `Highlight` | all 20 show a rim. Draw calls and triangles recorded with and without. Decides the rim build (3.7.1) |
| WO2 (A1) | perf | A148's stress scene with 60 oni alive, bars and rims on, viewport 666 x 353 | 900 calls or fewer, 500k triangles or fewer. The same scene with `OniBars` off and with rims off is recorded. 0 `BillboardGui` named `OniBar` |
| WO3 (A1) | capture | a wave with all four elements at 667 x 375 and 1920 x 1080 | every oni has a bar and an icon from its first frame. Each element's rim colour is told apart at 160 x 90 [R6 rule 3]. Bars do not hide the road's centre line |
| WO4 (A1) | client | 60 s with 60 oni | 64 bar frames exist before and after. Instance count flat within 20. Frame time of the bar pass: mean 0.3 ms or less on the dev PC |
| WL1 (A1) | capture | two frames 2 s apart per map, Full, then Low | Full: at most 6 leaves, 3 birds, 4 dragonflies. None within 14 studs of a lane. Low: none |

---

## 6. Build streams (A1: re-cut to run in parallel)

Builders write on their own branches at the same time. One tester owns Studio, runs each branch's checks in turn, captures, and merges what passes into main [R19 Q13, Q14]. So the slices are grouped into three streams that share as few files as they can. Each slice is still half a day or less and ends as m6-spec 14 says: all `rojo build` commands pass, Play starts clean, the listed checks pass, one local commit [R8 14].

### 6.0 Step 0, on main, before any branch is cut (the tester)

No behaviour change. It exists so that the three streams do not edit the same file.

| Do | Why |
|---|---|
| Split the kit in `src/server/Match/MapArt.luau` into four modules under `src/server/Match/MapArt/`: `Roads.luau` (`run`, `path`, chevrons), `Flora.luau` (trees, grass, pebbles), `Clan.luau` (gate, torii, shrine, lanterns, fences, banners), `Common.luau` (palette, `boulder`, helpers). `MapArt.luau` stays as the index that builds a map from them | today every stream would edit `MapArt.luau` |
| Add empty blocks `Config.ROAD = {}` and `Config.MOTION = {}`, and the keys `Config.UI.gatePick = 30`. Add empty `src/shared/Motion.luau`, `Trees.luau`, `Poses.luau`, each returning `{}` | later edits land in different lines and files |
| Commit the working tree first: `Map.luau`, `MapArt.luau`, `LightingData.luau`, `Placement.luau`, `M6Art.luau` and `art/parked-s7/` are modified or new today [R16] | branches must start from one clean state |
| Run the full suite | the split must change nothing |

### 6.1 The three streams

| Stream | Slices, in order | What it delivers |
|---|---|---|
| **A. Roads** | A1 road data (was WS1). A2 road readers (was WS2). A3 road art and the map 1 Knot (was WS3) | `Road.luau`, the three roads, oni on curves, curved strips and kerbs, map 1 rebuilt on the loop with its dressing regenerated |
| **B. World motion and trees** | B1 the runner (was WS4). B2 trees, with the landmark pine (was WS5). B3 map 1 life (was WS6). B4 gate tap, panel, `GateAction`, pads out, gate motion (was WS7, plus 3.5.1 to 3.5.3). B5 oni bars and rims (3.7.1). B6 poses and Tier looks, `Posts.luau` deleted (was WS8, plus 3.6). B7 lobby life (was WS9) | everything that moves, the trees, the gate as a tap target, the oni read |
| **C. Map 2 and 3 art** | C1 Bamboo Marsh (S7). C2 Ember Pass (S8) | both maps dressed on the new roads |

After the streams: S14 balance runs (as restated in [R20]), then WS10 world perf and acceptance, then S15. S10 to S13 (forge) run beside all three, as before: they touch no map file and no world code [R8 14]. [R20]'s own stream (prices, income, team limit, counter, waves) is a fourth branch. It owns `Units.luau`, `Oni.luau`, `Difficulties.luau`, `waves/*.luau` and the cap code in `Towers.luau`, none of which a world stream touches.

**Stream A owns**

| File | Slice |
|---|---|
| `src/shared/Road.luau` (new), `src/shared/Maps.luau`, `src/shared/maps/*.luau` | A1 |
| `src/server/Dev/WorldRoad.luau` (new: WD1 to WD7) | A1 |
| `src/server/Match/Map.luau` (gate direction, graybox lanes) | A2 |
| `src/shared/Placement.luau` (`laneDistance`) | A2 |
| `src/server/Dev/Checks.luau` test spots, and the literal points in `M6Maps.luau`, `M5Squad.luau`, `M4Match.luau` | A2 |
| `art/studio-world/gen_map_art.py`, `src/shared/MapArtData.luau` (map 1 dressing, regenerated on the Knot) | A2, A3 |
| `src/server/Match/MapArt/Roads.luau` | A3 |

Checks: A1: WD1 to WD5, WD7, D2. A2: WD6, WP2, WP3, D3, P1 to P4, regression on map 1 (expect the failures [R20] section 8 lists, and no others). A3: WP1 on map 1, WB2.

**Stream B owns**

| File | Slice |
|---|---|
| `src/client/match/Ambient.client.luau` (new), `Sway.client.luau` (removed), `src/shared/Motion.luau`, `src/client/dev/Client.client.luau` (`motion` hook) | B1 |
| `src/shared/Trees.luau`, `src/server/Match/MapArt/Flora.luau` | B2 |
| `src/server/Match/MapArt/Clan.luau` | B3 |
| `src/client/match/Gates.client.luau`, `src/server/Match/Gates.luau`, `src/ui/panels/GatePanel.luau` (new) | B4 |
| `src/client/match/Oni.client.luau` | B5 |
| `src/shared/Poses.luau`, `src/client/match/Pose.client.luau` (new), `src/shared/UnitLooks.luau` (`tiers`), `src/shared/Posts.luau` (deleted) | B6 |
| `src/server/Lobby/World.luau`, `src/shared/LobbyData.luau`, the move of `Ambient.client.luau` to `src/client/core/` | B7 |

Checks: B1: WM1 to WM4, cloth tails still sway. B2: WT1, WT2, WM5. B3: WM5, WM1 again, WL1. B4: WG1 to WG10, WM3. B5: WO1 to WO4. B6: WU1 to WU5. B7: WM1 and WM3 in the lobby, the touch audit (`DevClient pixels 667x375`, A149 [R9]).

**Stream C owns**

| File | Slice |
|---|---|
| `src/shared/mapart/bamboo_marsh.luau`, `src/server/Match/MapArt/Marsh.luau` (new: water, banks, plank deck, posts, rope rails, lilies, docks) | C1 |
| `src/shared/mapart/ember_pass.luau`, `src/server/Match/MapArt/Ember.luau` (new: lava, vents, basalt, flagstone) | C2 |
| `art/parked-s7/` (reused, then removed) | C1 |

Checks, each slice: P15, P16, D3 with dressing, WP1, WM5, WT1, WL1.

**Files shared by two streams.** Each has one rule that keeps the edits apart.

| File | Who | Rule |
|---|---|---|
| `src/shared/Config.luau` | A: the `ROAD` block. B: the `MOTION` block, `UI.gatePick`, and the removal of `PAY`, `PAD_SIZE`, `PERF.maxOniBars`. [R20]'s stream: `START_COINS`, `TEAM_LIMIT`, `CAPS` | each stream edits only its own block. Step 0 made the blocks |
| `src/server/Match/Enemies.luau` | A2: `makeLane`, `sample`, the facing line (`:47`, `:83`, `:562`). B5: the one line that parents an oni. B6: the `AtGate` attribute and the track speed | A merges first. B touches only the named lines |
| `src/client/match/FxWorld.client.luau` | A3: the chevron slide by `D` (`:269` to `:296`). B1: moves the chevron loop into the runner | A3 merges before B1 is rebased. B1 moves A3's code, it does not rewrite it |
| `src/shared/maps/*.luau` | A1 writes them, with pad fields kept (2.10). B4 deletes `fortifyPad` and `rebuildPad` | B4 only deletes two fields per gate |
| `src/server/Match/Map.luau` | A2: gate direction and graybox. B4: removes pad parts and `drawFill` | different functions. A2 first |
| `src/shared/Placement.luau` | A2: `laneDistance`. B4: removes the `ON_PAD` block (`:141` to `:145`) | different blocks |
| `src/shared/LightingData.luau` | B1: the `wind` field on every row. C1, C2: each map's own row | B1 first. C edits only its own map's row |
| `src/shared/Motion.luau` | B: all kinds. C1, C2: add rows for reeds, glints, ripples, rope sag, lava breath, vents | C appends rows under its own map's heading. It changes no row of B's |
| `src/shared/Trees.luau` | B2: every variant, the Marsh and Ember ones too. C only places them | C does not edit it. A variant C needs is asked of B |
| `src/server/Match/MapArt.luau` (the index) | A3, B2, B3, C1, C2 each add calls | one line per module call, appended. Conflicts are trivial |
| `src/server/Dev/Checks.luau` | all | each stream adds its checks in its own Dev module (`WorldRoad`, `WorldMotion`, `WorldArt`) and one line in `Checks.luau` to register it |
| `docs/testing.md` | the tester only | builders report results. The tester writes them |

**Merge order**

| # | Merge | Needs | Then |
|---|---|---|---|
| 0 | step 0 | | all three streams branch |
| 1 | A1 + A2 | 0 | B and C rebase. Every reader now sees curved lanes. [R20]'s stream rebases too: map 1 is 245 long from here |
| 2 | B1 + B2 | 1 (wind and trees do not need roads, but `Enemies.luau` and `Config` do) | C rebases: trees and motion kinds exist |
| 3 | A3 | 1 | map 1 is on the Knot with its art. B rebases for `FxWorld` |
| 4 | C1 | 2, 3 | |
| 5 | B3, B4, B5 | 3 | pads are gone, bars and rims are in. [R20]'s counter and Mission changes do not depend on these |
| 6 | C2 | 2, 3 | |
| 7 | B6, B7 | 5 | |
| 8 | S14, WS10, S15 on main | all, and [R20]'s stream | |

What each stream can do before the merge it waits for: B starts B1 and B2 at once, they need nothing from A. C starts at once on what the parked S7 work already has (water, banks, rims, rocks, lilies, cliffs, docks [R16]) and on Ember's lava and basalt, then lays walkway, flagstone, bamboo and landmarks after merges 2 and 3. A never waits.

What changes in slices already planned:

| Slice | Change |
|---|---|
| S7, S8 | are C1 and C2. Built on the road strip and the tree data, not on straight legs, corner decks or a fork square. Dressing generators take the sampled lane. Their motion rows are part of the slice. No pads |
| S9 | dropped [R19 Q11]. Tests T1 to T5 are dropped. The Tier look of 3.6 is in B6 |
| S14 | runs the rules of [R20] sections 7 and 8, with the new spot list form |
| S15 | adds section 5 |

Notes for the builders:

- A1 is the risky one. After it every lane has 100 to 143 points. Anything that loops over waypoints per oni per frame will show up in the server heartbeat. Read `Stats.HeartbeatTimeMs` before and after A2.
- Keep `Placement.check`'s order and codes as A143 set them [R9], less `ON_PAD`.
- Do not hand-edit a gate position. Change a piece, then read the new position from `Road.pose`.
- Map 1's old `lane` literal goes into the WD2 check as its test input. That is its only home.
- A moved part must be anchored, `CanCollide` off or unchanged, `CanTouch` and `CanQuery` off, so nothing in the rules can see it move.
- B4 changes how a gate is paid. Every check that walks a character onto a pad (M2 A-tests, `m4match`, the reference runner's gate step) must call `GateAction` through the dev hook `DevChecks gate <id> <action>`. List each changed check in the commit.
- B5 moves oni under four Models. Search for every `workspace.Oni:GetChildren()` and every count of oni, server and client, before the change.

---

## 7. Decisions made in this spec

For the orchestrator to copy into `decisions.md`. W1, W3, W16 come straight from the owner's words; the rest are **Auto**.

| Id | Decision | Why | Source |
|---|---|---|---|
| W1 | No lane may turn tighter than radius 12 studs, or more than 10 degrees between two samples 2 studs apart. A pure check enforces it on every map at load | the owner wants no sharp turn, ever. A rule in data cannot regress | [R1], 2.5 |
| W2 | A lane is a `road`: start, heading, and straight or arc pieces in whole studs and whole degrees | length and radius are exact by sum. A spline moved gate `d` and broke the radius | [R15, R17], 2.2 |
| W3 | Roads may cross and loop. A crossing is visual only: an oni follows its own lane by `d` | oni already move by distance | [R1], `Enemies.luau:83` |
| W4 | Crossings meet at 60 degrees or more and stay 14 studs of path from a gate line. A merge is tangent and shares samples | readable, and one meaning for `d` | [R8 M6-5], 2.6 |
| W5 | Superseded by W28 for map 1. First draft: the first three layouts have no crossing or loop | a loop costs 79 studs and no stretch has it without moving a gate's `d` | [R8 4.2, 5.2], 2.6 |
| W6 | Lane lengths and every gate `d` stay as they are on Bamboo Marsh and Ember Pass. Gates, isles and lava move to follow the road. A1: map 1 changes, see W28 | walk times and the Load tables depend only on length and `d` | [R8 11.1], 2.8 |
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
| W17 | Superseded by W33. First draft: Reduce motion stops every CFrame kind and every pose. Fades and the chevron pulse stay. Rig walk and idle loops stay | fades only, as M3 set. Walk loops are not effects | [R7 6.1] |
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
| W28 | A1. Map 1's lane is the Crow's Knot: 245 studs, one loop of radius 13.16 to the left, crossing its own run-in at 90 degrees. Outer Gate `d` 85, Inner Gate `d` 205. Supersedes W5 and, for map 1, W6 | the owner asked for a loop one ninja can cover twice, on map 1, and accepted a longer path | [R19 Q5], [R2 `v2_0403`], 2.7 |
| W29 | A1. The ground inside a loop is build ground, with one keep-out of radius 4.5 at its centre under a landmark pine | inside spots are the point of the shape. The keep-out cuts the best spot from 84 studs of lane to 63 | [R17], 2.6 |
| W30 | A1. Map 1's first six pieces and its Outer Gate `d` are kept from the first draft | the walk to the first gate, and so the opening waves, do not move with the shape | 2.7 |
| W31 | A1. Trees are a mix: clump trees as filler, and 3, 2 and 3 landmarks on the three maps. A landmark pine is a twisted 5 block trunk with 5 flat two-step pads: 35 parts, 348 triangles. The small pine variant is dropped | the owner's choice. A few big shapes give each map a thing to steer by | [R19 Q7], 4.1.1 |
| W32 | A1. Ambient life is one flock of 3, at most 6 leaves and 4 dragonflies, never within 14 studs of a lane, none in Low detail | subtle, at the edges | [R19 Q6], 3.2, 3.3 |
| W33 | A1. Reduce motion stops decorative motion: ambient kinds, shakes, the flinch, the FOV dip. It keeps walk, idle, aim, throw, the oni gate swing and the Tobi tuck. State-change effects still fade. Supersedes W17 | the owner's answer names walk and idle and says only decorative motion stops. An action pose shows what a body is doing, so it is kept on the same ground | [R19 Q8], 3.1 |
| W34 | A1. Posts are cut. A Tier shows on the ninja: headband tail, shoulder guards, back banner. At most 5 parts more | the owner's answer | [R19 Q11], 3.6 |
| W35 | A1. Gate pads are cut. A gate is selected by a screen-space pick area of 30 px round its projected height line, at least 60 x 60 px. A tie with a ninja goes to the ninja | the model alone is about 43 x 35 px at 667 x 375, under the 44 px floor | [R19 Q3], [R18 G1], 3.5.1 |
| W36 | A1. One remote, `GateAction(gateId, action)`, pays the full price from the tapper's bank. Partial and pooled payment are gone. Prices stay fixed across team sizes | a tap cannot half pay. The server still owns coins and gate HP | [R8 section 10], 3.5.1 |
| W37 | A1. The gate panel grows out of the gate's screen point on a spring and stays open after a payment | same pattern as the ninja panel. A second fortify is one more tap | [R19 Q3], 3.5.2 |
| W38 | A1. The gate bar is always shown, with a hammer mark that turns gold when the player can afford the next action. One coach line in the first match | the pads had no label. Nothing else tells a new player the gate can be tapped | [R18 G1], 3.5.1 |
| W39 | A1. Oni bars are pooled frames in one `ScreenGui`, placed by projection each frame. Every oni has one from spawn. `maxOniBars` is deleted | a `BillboardGui` per oni cost a third of the stress scene. The owner wants every bar | [R18 G2], [R7 7.4], 3.7.1 |
| W40 | A1. Each bar carries the element icon at its left end. Status marks are limited to the nearest 20 | the owner's answer. The budget rule moves to the marks | [R19 Q9], 3.7.1 |
| W41 | A1. Element rims are 4 `Highlight` instances, one per element Model that the server groups oni under. Off in Low detail. A Neon rim part per oni is the fallback | 4 instances fit m3-spec's cap of 6. The docs do not state the grouped behaviour or its cost, so WO1 proves it first | [R21], [R7 7.2], 3.7.1 |
| W42 | A1. The work is three streams, A roads, B motion and trees, C map 2 and 3 art, after a step 0 that splits `MapArt.luau` and makes the shared blocks | parallel branches with one tester. The split removes the one file all three would edit | [R19 Q13], 6 |
| W43 | A1. Stream A keeps the pad fields in the map files. Stream B deletes them with the pad code | main is never without a way to fortify between two merges | 2.10, 6 |

---

## 8. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default |
|---|---|---|
| 1 | Closed by the grill: a loop on map 1 [R19 Q5] | done, 2.7 |
| 2 | Gates moved to follow the curves. Ember's rifts now stand side by side. Is that fine? | yes. Still open. On map 1 everything but the shrine moved |
| 3 | Closed by the grill: ambient life on, subtle [R19 Q6] | done, 3.2, 3.3 |
| 4 | Closed by the grill: walk and idle stay [R19 Q8] | done, W33 |
| 5 | A1. With Reduce motion on, ninjas still play their throw pose and oni still swing at gates. The grill named only walk and idle | keep them. They show what a body is doing |
| 6 | A1. Gate payment is now one tap, full price, one payer. The old pads let a team pool coins into one gate | one payer. A "chip in" button is in the ideas list |
| 7 | A1. The Knot's inside ground is the strongest ground on map 1 by design. Is "everyone stands in the loop" the map 1 you want? | yes. It is Aether's spiral feel, and map 1 should teach good ground. The keep-out radius is the dial |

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
| A1: a "chip in" button on the gate panel in co-op: pay any part, the gate fortifies when the team has paid it all | brings back the pads' pooled paying without the pads |
| A1: an oni's rim brightens when the selected ninja counters its element | the rim already carries the element. This would teach the wheel in play |
| A1: a second loop map where the loop is a figure of eight with two keep-out pines | the rules and checks already allow it |
