# Detail log

Sources of every asset id the game uses, newest at the bottom.

## Sounds (M3 S10, 2026-12-11)

All are free Creator Store audio, inserted by id (no Scripts). `src/shared/Sounds.luau` holds volume, pitch, voices, delay and trims. Loaded on the client with `ContentProvider:PreloadAsync`: all 37 ids `IsLoaded`. Rows longer than the art-direction target are cut short by `stop` (60 ms fade) instead of being refused.

| Row (art-direction 5.2) | Sounds key | Id | Name on the store | Creator | Length |
|---|---|---|---|---|---|
| 2 UI click | `click` | 15675059323 | Roblox_UI_Bright_Click | Roblox | 0.37 s |
| 3 Panel open | `panelOpen` | 80984744279155 | Fast Whoosh - Daily Sounds | DailySoundsFX (self-made, no samples) | 0.92 s, stop 0.35 |
| 4 Panel close | `panelClose` | 15675059323 | Roblox_UI_Bright_Click at 0.9 | Roblox | 0.37 s |
| 5 Hotbar select | `hotbarSelect` | 9126283592 | Wood Swish Ruler Whoosh Fast Movement In Air | ProSoundEffects | 0.65 s, stop 0.3 |
| 6 Place | `place` + `placeShimmer` | 9116618323 + 9119447936 | Metal Drops Clanking Impacts 26 + Sparkle Bell Tree Wind Chimes 1 | ProSoundEffects | stop 0.9 |
| 7 Invalid | `invalid` | 91501650514390 | Error Buzz - Daily Sounds | DailySoundsFX | 0.68 s, stop 0.3 |
| 8 Upgrade | `upgrade` + `upgradeDrum` | 112485797063762 + 9125514674 | UI - Level Up + Drum Tom Tom Single Hits 2 | SodaBreadle + ProSoundEffects | stop 0.6 / 0.5 |
| 9 Sell | `sell` | 9117246569 | Pay Phone Dropping Quarters Into Coin Slot 5 | ProSoundEffects | 1.65 s, stop 0.6 |
| 10 Fire attack | `attackFire` | 9114446852 | Fire Whoosh 15 | ProSoundEffects | 0.83 s, stop 0.35 |
| 11 Wind attack | `attackWind` | 9120972444 | Wood Whoosh Slicing Air Quick Swings 1 | ProSoundEffects | 0.65 s, stop 0.3 |
| 12 Earth attack | `attackEarth` | 9118617342 | Rock Impact Large Hit Scrape 1 | ProSoundEffects | 0.86 s, stop 0.4 |
| 13 Water attack | `attackWater` | 9125702803 | Mud Puddle Splash Shallow Water Impacts 13 | ProSoundEffects | 0.77 s, stop 0.4 |
| 15 Strong hit | `strongHit` | 132504023010884 | Punch Impact 1 | NickySergal | 0.61 s, stop 0.25 |
| 16 Oni death | `oniDeath` | 106984966606682 | Cartoon Pop - Daily Sounds | DailySoundsFX | 0.15 s |
| 17 Brute death | `bruteDeath` | 9113481839 | Body Fall Wood 2 | ProSoundEffects | 0.83 s, stop 0.7 |
| 18 Coin gain | `coinGain` | 130378474223829 | Coin Pickup - Daily Sounds | DailySoundsFX | 0.49 s, stop 0.2 |
| 19 Pad tick | `padTick` | 130378474223829 | same, shorter and rising faster | DailySoundsFX | stop 0.12 |
| 20 Fortify | `fortify` | 9114756916 | Hammer Nail Into Wood 25 | ProSoundEffects | 1.71 s, stop 0.8. No gong layer yet |
| 21 Gate hit | `gateHit` + `gateHitCrack` | 9113647302 + 9120964098 | Bust Door Open 3 + Wood Splinter 4 (bright layer) | ProSoundEffects | stop 0.45 / 0.4 |
| 22 Gate low HP | `gateLow` | 132163421525060 | Fast Heartbeat - Daily Sounds | DailySoundsFX | 2.47 s loop |
| 23 Gate break | `gateBreak` | 9120963881 | Wood Splinter 1 | ProSoundEffects | 4.07 s, stop 1.2 |
| 24 Vote | `vote` | 15675059323 | click at 1.1 | Roblox | |
| 25 Wave start | `waveStart` | 9125514674 | Drum Tom Tom Single Hits 2 | ProSoundEffects | 3.46 s, stop 0.8 |
| 26 Wave clear | `waveClear` | 9120917813 | Wood Impacts Soft Impacts On Temple Blocks 6, played twice 140 ms apart | ProSoundEffects | 0.5 s |
| 27 Boss banner | `bossBanner` | 6875748361 | Viking War Horn | Noskur | 3.23 s, stop 1.6 |
| 28 Boss arrival | `bossArrival` + `bossArrivalBright` | 9125484367 + 9118612665 | Deep Hits Big Reverberant Booms 2 + Rock Impact 7 (bright layer; no roar yet) | ProSoundEffects | stop 1.2 / 1.0 |
| 29 Boss death | `bossDeath` | 9125484743 | Deep Hits Big Reverberant Booms 3 | ProSoundEffects | 5.32 s, stop 1.6. No gong layer yet |
| 30 Victory | `victory` | 1836473422 | Victory Fanfare Sting | APMOfficial | 9.97 s, stop 3 |
| 31 Defeat | `defeat` | 9045918379 | Seconds Til Defeat (sting) | APMOfficial | 3.65 s, stop 2.5 |
| 32 Results | `results` | 80984744279155 | Fast Whoosh, twice 770 ms apart | DailySoundsFX | stop 0.35 |
| 34 Lobby music | `musicLobby` | 76684747203407 | Japanese Koto Bamboo Story | DistrokidOfficial | 134.9 s loop (M4 lobby) |
| 35 Match music | `musicMatch` | 114866759876150 | Taiko Drum Pulse | DistrokidOfficial | 191.6 s loop |
| 36 Boss music | `musicBoss` | 74553068502659 | Taiko Battle March | DistrokidOfficial | 89.1 s loop, 0.5 s crossfade |

Not found or left for later (id 0): 1 hover (mouse only, tier 3), 33 loading sting (M4), 37 ambience (optional). Rows 20, 28 and 29 ship without their second layer (gong, roar); see `waiting-on-you.md` custom audio.

Rejected on sight: uploads named after other games (ULTRAKILL, Zelda, One Piece, Celeste, Silksong, Final Fantasy, Taiko no Tatsujin, Warhammer "Warlord Titan") and meme uploads.

## 2026-12-12, M3 S5 and S6: Crow Pine Pass art

- **Built:** plateau, 13 patches, cobble path with radius 4 fillets on all 4 bends and a slate edge band, widened ends, 6 chevron sets, a 37-block cliff ring (lower on the camera side), 16 boulders, 3 ledges, 30 pebbles, 8 trees and 4 black pines, 9 fence runs (rail, picket, bamboo, spike), 24 tufts, the clan torii, shrine yard with low wall, shoji hut and 2 stone lanterns, the broken-torii oni portal with rift and shards, and both gates with fortify pieces, rubble and disc pads. All Part-built, no Creator Store assets.
- **Data:** `src/shared/MapArtData.luau` from `art/studio-world/gen_map_art.py` (seed 3), 107 items and 63 blocker circles. `Placement.check` refuses within block + 1.
- **Loop:** 8 scored passes, rows in `art/studio-world/LOOP.md`. Final 9/9 and 7/9.
- **Fixed on the way:** roofs were built as valleys (a WedgePart is full height at +Z), the same mistake on lantern caps and gate base slopes; the spike barricade log stood upright; gate lanterns sat in the doorway.

## Characters (M3 S7, 2026-12-12)

- `Looks.luau` rewritten to the look sheet: hero 14 pieces, ninja 13 to 14 (11 shared plus the element weapon), grunt 14, runner 9, brute 14, boss 22. All catalog ids 0 (A4), each wear slot carries its search text for S12.
- `Rig.luau`: Async `CreateHumanoidModelFromDescriptionAsync` with a blank-description retry, Humanoid trims (no neck kill, no break joints, states off), pieces cast no shadow, sway pieces on a named `Weld` with the `Sway` tag.
- Piece offsets in `at` are fractions of the parent part's size. A 1.6 offset on a 6-stud staff put its band 9.6 studs up; fixed to 0.27.
- `Sway.client.luau`: 1.6 s rock about the top edge, per-piece phase, 120 stud cut-off, off with Low detail or Reduce motion.
- Fixes found by the lineup: oni stock faces under the Neon eyes (A57), clubs sunk into the ground (A56), ninja element unreadable at phone size (A55), three ninja silhouettes the same (A60).

## Effects core (M3 S8, 2026-12-12)

- `FxPool.luau` (new): one effect clock with `timeScale`, pooled emitters, debris Parts, ink slash Beams and SurfaceGui ground rings. Low detail halves counts and drops debris.
- `Fx.client.luau`: four element hits, strong and weak, place flash (beam, ink slash, ring and sparks, unit ring fade in), upgrade, sell, oni death with brute and runner sizes, gold "+N" numbers.
- Server: oni get `Dying` or `Leaked` and units get `Sold`, then linger (A63). HUD and Deploy skip sold units.
- Fixed on the way: a pooled Beam drew at its old place until its Attachments were parented before moving; emitters with an empty texture draw nothing; a SurfaceGui ring stroke was clipped by the canvas until the frame was inset by twice its thickness.

## World set pieces (M3 S9, 2026-12-12)

- `FxWorld.client.luau` (new): portal idle swirl (Rate 8, Low 4), spawn light pulse and puff, boss preview (shards rise, rift pulses in the element colour), boss arrival (white flare, ink ring to 30 studs, smoke ring, ember aura, FOV dip unless Reduce motion), shrine hit flash and lanterns that go dark per 25% HP lost, chevron pulse and slide.
- `Gates.client.luau`: gate hit, break, fortify and rebuild as colour tweens, pooled debris and emitters instead of Highlights and loose Parts.
- `Fx.client.luau`: boss death with three ink slashes, burst, ring and a large gold number.
- `FxPool`: `tint` for colour flashes, `setTimeScale`, slash width, rings fade in place with Reduce motion.

## Performance on the art map (M3 S11, 2026-12-12)

- Oni bars: only the 20 nearest the camera show (bosses always). 60 bars were about a third of the stress draw calls.
- Oni heads: classic `Head` mesh on a Part instead of the dynamic head, 846 triangles in place of 1,800. Horns, eyes and tusks sit where they did (`docs/testing/m3/s11-oni-classic-heads.jpg`).
- Stress scene: 1,043 draw calls and 552k triangles before, 760 and 495k after.

## Acceptance (M3 S13, 2026-12-12)

- Effect runners (shuriken and coin arcs, `FxPool` jobs) moved from `RenderStepped` to `Heartbeat`. While the window was minimized, the pools grew with every shot.
- T15, T16, F5, F7 pass. T19 and T20 pass as a game flow; the real taps wait for the window.
