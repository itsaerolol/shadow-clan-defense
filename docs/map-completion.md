# Map completion: Crow Pine Pass, Bamboo Marsh, Ember Pass

2026-12-13. The owner: the three maps must be finished before any new or rethemed map.
Read against `design/world-pass-spec.md`, `design/m6-spec.md` 4.3 and 5.3, `design/art-direction.md` 2.4 to 2.6, and
the captures in `art/v1/captures/` (the `m2-*` set of 2026-12-13 and the `*-oni-eval-camera` shots).

**Fixed here** means written and built with `rojo build`, not seen in Studio. The owner has since stopped playtesting
and stress tests (2026-12-13), so no check or capture below was run. Rock and cliff shapes were checked
with a flat-shaded Python preview of the same maths, not with Roblox lighting or materials.

## All three maps

| What looked prototype | State |
|---|---|
| Cliffs read as a row of plain boxes: one face each, square to each other, about 4 parts per 40 studs where 2.4 asks 6 to 9 | **Fixed here.** Neighbours turn against each other; each has a sloped foot and a buttress |
| Rocks read as cubes with small bumps | **Fixed here.** A small tilted core, sloped wedges on three sides, a low peak |
| Yard had no border of flat stones (2.4) and no clan props (2.6: banner, weapon rack) | **Fixed here.** Stone border, two swaying banners, a spear rack |
| Rock and cliff faces are one flat colour. The Aether frames have a stone texture | **Fixed (ART-6).** Our own painted stone (`art/v1/scenery/make_stone.py`, `shared/SceneryStone`), uploaded under ART-4. Seen in Studio |
| Ground is one flat tone with round patches | By spec (flat, "empty space is part of the look"). Change only if the owner asks |
| Beyond the cliff ring there is only sky | By spec (the ring fills the top of the frame). Not looked at |
| Clump trees read as stacked flat slabs, most on Ember Pass | **Fixed (ART-6).** Pointed-leaf clumps and needle pads (`shared/SceneryLeaves.rbxm`) on boughs; the pines keep their layered pads. Seen in Studio, motion not seen in Play |

## Map 1, Crow Pine Pass

In place: the Crow's Knot and its landmark pine, two more landmark pines, ledges, fences, tufts, patches, chevrons,
torii, shrine, portal with shards, gates with every state, birds, falling leaves, swaying banners and strips.

Missing or weak after this pass: no further code that a spec asks for.

## Map 2, Bamboo Marsh

In place: water, bed, banks, isles and mud rims, plank walkway with seams, posts and ropes, docks, gate wings,
lilies, glints, ripples, reeds, dragonflies, two marsh pines.

| What looked prototype | State |
|---|---|
| The map is not a bamboo marsh: the tallest stalk was 9.5 studs against 22 to 30 (m6 4.3), so no grove showed in the overview | **Fixed here.** Each clump is scaled up to 2.4 (about 23 studs) as far as it can be without hiding road or isle from the match camera. South clumps stay low |
| Isles and banks are flat rectangles with straight edges | **Fixed here.** 19 rounds of land and 29 low rocks along the edges and on the isle corners. Nothing blocks; placement counts are unchanged |

## Map 3, Ember Pass

In place: ash ground and scorch, lava run and pools in basalt lips with lights and a slow glow, flagstone roads,
columns, vents with embers, spike barricades, two rifts, braziers, ash crows.

| What looked prototype | State |
|---|---|
| Lava read as dark cobble from the match camera | **Fixed here.** Short Neon streaks that breathe with the lava (art-direction 2.5) |
| The great dead tree, the map's landmark, read as a stick | **Fixed here.** 1.5 times the size |
| Maples are flat red and gold slabs | **Fixed (ART-6)**, as above |

## Budgets (estimates, not measured)

| | Last measured | Added by this list | Limit |
|---|---|---|---|
| Art parts a map | about 1,300 to 1,350 with gates (`m6art`) | about 100 to 125, and 96 more on the Marsh | 1,800 |
| Draw calls, 120 ninjas at Full detail | 889 | expected 0 to 3: same shapes and materials | 900 |
| Triangles, same scene | 466k | about 7k at most | 500k |
| Triangles, WO2 (60 oni) | 488k | the same parts | 500k |
| WM1 motion time, map 1 | 0.33 ms mean, 0.74 p95 | 4 banner cloths a map; about 15 lava streaks on map 3 | 0.5 and 1.0 |

The field is now capped at 80 ninjas (PF-1), under the 120 these draw calls were measured at.

## Not checked

If Studio checks are allowed again: part counts and shadow casters on all three maps; sky showing between turned cliff
blocks; a cliff foot inside the build bounds; bamboo hiding the road or an isle; the hero catching on rock skirts or
the edge of a land round; lava streaks floating above their pools.

## After the tester's last run (main 7a3eec0, taken before the order; 1920 captures)

It passed `m6art`, `farPerf` on map 1, WO2 and WM1 on map 3, and found no way out of any map at eye level. Fixed from
it, built with `rojo build`, not run:

- The hero snagged on a cliff foot in the Marsh's west channel. No cliff part now reaches into the build bounds, and
  the feet and buttresses have no collision.
- WM1 on map 1 failed (0.52 to 0.55 ms mean, limit 0.5; p95 1.08 to 1.21, limit 1.0). The two yard banners now hang
  still. That is 4 of the 9 new motion groups, so it may not be enough on its own.
- The Marsh pine by the portal hid the hero. Moved 10 studs east. Reed Gate spots in D3 go from 60 to 57 (limit 45).
- Bamboo hid part of the far road. The two water clumps by the portal road are back to their first height.
- Pebbles read as loose cubes. They are wedges now, one part each as before.

Seen in the captures and left as is: from high overhead the cliff ring reads as tumbled blocks. From the match camera
it reads as rock.
