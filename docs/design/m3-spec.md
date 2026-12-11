# Shadow Clan Defense: M3 design spec (mobile and art direction)

Written 2026-12-11 by the designer. Covers milestone M3 of `docs/06-autonomous-plan.md`.

Scope: (1) touch and mobile pass for every M1 and M2 interaction, (2) `art-direction.md` applied to map 1, units, oni, hero and lighting with Part-built pieces only, plus a catalog shortlist for the owner, (3) VFX and SFX pass, (4) a phone performance budget and how to measure it in Studio.

Not in scope: lobby, saving, recruit, new maps, new units, gamepad, catalog items in shipped code (decision A4), custom uploads.

How to read:

- Reference ids like [R12] point to section 1. Every major choice cites one.
- **M** = measured or stated by a source. **S** = my starting value. Tune S values. Do not change M values without a new measurement.
- `art-direction.md` owns the look. `ui-system.md` owns UI sizes. `m2-spec.md` owns rules and numbers. This spec says what M3 builds from them, in what order, and what changes. Where this spec changes one of them, the change is listed in section 10.
- du = design unit from `ui-system.md` 1.1. px = real pixels.

---

## 0. What changes from M2

| After M2 | After M3 |
|---|---|
| Built and tested with mouse and keys | Every action works by touch alone, checked at 667 x 375 and 1920 x 1080 |
| Touch ghost exists but confirm is a small world menu | Tap ground to move the ghost, PLACE and CANCEL in the right thumb arc |
| HUD has one size set | Regular and compact sets, safe areas, live thumb reserves |
| Graybox lane | Map 1 "Crow Pine Pass" built from the art direction recipes |
| Box-hood characters | Look sheet from the art direction, fallback Part pieces only (A4) |
| Default lighting | Lighting, Atmosphere, Sky, post effects from the art direction |
| Flashes and numbers only | Full VFX table, pooled, with a Low detail tier |
| Silent | SFX and music from the Creator Store, two volume sliders |
| No budget | Counted budgets, a stress command, a frame sampler |
| Units can stand anywhere off the lane | Rocks, trees, fences and buildings block placement (new code `BLOCKED`) |

Owner rules kept: hotbar with a ghost, tap to manage, pads only for gates (D2). Bank coins (D7). Results beat (D8). Tests through the Studio MCP (D10). References cited (D11). Part pieces only until catalog approval (A4). Panel words UPGRADE, TARGET, SELL (A5). No screen shake. 13+ tone, no blood.

---

## 1. References

Roblox docs were read on 2026-12-11 from the docs source (`github.com/Roblox/creator-docs`, `main`), which is what create.roblox.com publishes. Web search results are marked **search summary** and carry low weight.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/design/art-direction.md` | Everything in sections 4, 5 and 6 here: recipes, lighting values, look sheet, VFX table, SFX table, evaluation loops, part and emitter limits |
| R2 | `docs/design/ui-system.md` sections 1.1, 2.2, 2.6, 3, 4.1 to 4.4, 4.12, 5, 7 | du and scale, compact switch at 500 px, all HUD positions, 50 du targets, thumb zones, layers and `ScreenInsets`, kit API, Settings layout |
| R3 | `docs/design/m2-spec.md` sections 3, 6 to 9, 11, 12, 15 | Map coordinates, oni types, wave counts, votes, gates and pads, remotes and attributes, HUD parts, Debug hooks |
| R4 | `docs/decisions.md`, `docs/06-autonomous-plan.md` | D2, D5, D7, D8, D10, D11, A4, A5, A6. Standing rules. M3 accept line: "full match by simulated touch at phone size; screenshots per screen; frame time stable" |
| R5 | `docs/testing.md` | What the Studio MCP can do. DevChecks bridge. `execute_luau` does not share the `require` cache, so tests need a bridge |
| R6 | `docs/04-aether-teardown.md` sections 6 to 8 | Hotbar, ghost, Place / Rotate / Cancel, toast, no shake, timings |
| R7 | `docs/aether/v4-audio.md` | SFX hierarchy, latencies, no ducking |
| R8 | Aether frames `docs/aether/frames/v2_0053_place_ghost_menu.jpg` and `v1b_0658_placement_ghost.jpg` (both opened for this spec), `v1b_0702_placement_invalid_red.jpg`, `v2_0236_invalid_placement_red.jpg` | Ghost is solid green, about one avatar tall. Dashed ring is wide (about 1/3 of the frame). The Place / Rotate / Cancel menu is about 60 px wide with 24 px rows at 1280 x 720. That is a mouse menu. It is too small to tap, so ours moves to the thumb arc |
| R9 | `docs/testing/m1-normal-play.jpg`, `src/client/Deploy.client.luau`, `Fx.client.luau`, `src/server/Rig.luau`, `src/server/Match/Enemies.luau` (read only) | What exists: `TouchTap` already moves the ghost, the confirm menu is a `BillboardGui` with 30 px rows, selection uses a 3.5 stud near-miss, oni are R15 Humanoid rigs with an anchored root moved by `PivotTo` on the server, `Fx` makes `Highlight`s |

### Roblox platform

| Id | Source | Facts used |
|---|---|---|
| R10 | Mobile input. https://create.roblox.com/docs/input/mobile | Most sessions are on mobile. Landscape is the default (`LandscapeSensor`). `PreferredInput` decides what UI to show. `HapticEffect` exists |
| R11 | Cross-platform. https://create.roblox.com/docs/projects/cross-platform | Support touch, mouse and gamepad. A touch device with a gamepad connected reports gamepad as primary. `GuiService.ViewportDisplaySize` (Small, Medium, Large) exists. Use a text size floor |
| R12 | UI position and size, "Reserved zones" and "Thumb zones". https://create.roblox.com/docs/ui/position-and-size | Default controls take the bottom-left and bottom-right corners. Keep UI out. Frequent buttons belong near the jump button. Read the live `JumpButton` from `PlayerGui` and place relative to it. Show only vital info on phones |
| R13 | `ScreenInsets` enum and on-screen containers. https://create.roblox.com/docs/reference/engine/enums/ScreenInsets , https://create.roblox.com/docs/ui/on-screen-containers | `CoreUISafeInsets` for interactive UI. `None` only for backgrounds. `TopbarSafeInsets` is dynamic, sized by `GuiService.TopbarInset` |
| R14 | `UserInputService`. https://create.roblox.com/docs/reference/engine/classes/UserInputService | `TouchTapInWorld` fires only when the tap is on the 3D world, not on a `GuiObject`. `TouchTap`, `TouchLongPress`, `TouchPinch`, `TouchEnabled`, `PreferredInput`, `GetLastInputType`, `CreateVirtualInput()` |
| R15 | `ContextActionService`. https://create.roblox.com/docs/reference/engine/classes/ContextActionService | `BindAction(name, fn, createTouchButton, ...)` makes an `ImageButton` in a `ContextActionGui`. Not used here: our kit draws its own buttons so they follow du and the 50 du rule [R2] |
| R16 | Device Simulator. https://create.roblox.com/docs/studio/device-simulator | Beta toolbar (File > Beta Features > New Device Simulator). Phone category simulates touch input. Custom devices: width 1 to 7680, height 1 to 4320, density 72 to 10,000. Phone groups: Flagship, Mid-range, Entry level. Alt + drag is pinch |
| R17 | `StudioDeviceSimulatorService`. https://create.roblox.com/docs/reference/engine/classes/StudioDeviceSimulatorService | Scriptable device simulation "from a plugin or from an external tool connected through the MCP server". `CreateDeviceAsync`, `SetDeviceAsync`, `SetResolutionAsync`, `SetOrientationAsync`, `GetDeviceListAsync`, `GetResolutionAsync`. Works in Edit and Play Client, errors on Play Server. Plugin security |
| R18 | `VirtualInput`. https://create.roblox.com/docs/reference/engine/classes/VirtualInput | Simulated mouse, keys, wheel and pinch, "processed exactly like real hardware". No touch method. Throws if the point is on CoreGui |
| R19 | Testing modes. https://create.roblox.com/docs/studio/testing-modes | `StudioTestService` can start a server with up to 8 simulated clients. Not needed for M3. Noted for the orchestrator (section 13) |
| R20 | MicroProfiler. https://create.roblox.com/docs/performance-optimization/microprofiler | 16.67 ms is 60 FPS. Consistent frame times matter more than the average. Ctrl+F6 in Studio. On a phone: Settings > MicroProfiler On, then open the shown IP and port in a browser on the same network. Dumps save as HTML. "The mobile client is the best place to profile" |
| R21 | Identify performance issues. https://create.roblox.com/docs/performance-optimization/identify | Server heartbeat is capped at 60. Shift+F5 shows the stats summary. Developer Console F9 |
| R22 | Improve performance. https://create.roblox.com/docs/performance-optimization/improve | Fewer draw calls. Decals, textures and particles batch badly. Transparent layers cause overdraw. Turn off `CastShadow` and light `Shadows` where not needed. Anchor parts. Disable unused Humanoid states on NPCs. Avoid frequent create and destroy of Humanoid models. No hard numbers are given |
| R23 | Test on hardware. https://create.roblox.com/docs/performance-optimization/test-on-hardware | Android is about 65% of players. About 60% of those have 2 to 4 GB of RAM. Studio emulation is not accurate for memory or frame rate. Test 10 to 15 minutes for thermal throttling. Phone speakers lose low and quiet sounds |
| R24 | `Stats`. https://create.roblox.com/docs/reference/engine/classes/Stats | `FrameTime`, `HeartbeatTimeMs`, `RenderCPUFrameTime`, `RenderGPUFrameTime`, `SceneDrawcallCount`, `SceneTriangleCount`, `ShadowsDrawcallCount`, `InstanceCount`, `GetTotalMemoryUsageMb()` |
| R25 | `Highlight`. https://create.roblox.com/docs/reference/engine/classes/Highlight | The cap is 255 on the client. A disabled Highlight still takes a slot. This corrects the "about 31" in `art-direction.md` 4.1 |
| R26 | `GuiService`. https://create.roblox.com/docs/reference/engine/classes/GuiService | `TopbarInset`, `GetGuiInset()`, `GetInsetArea()`, `TouchControlsEnabled`, `ReducedMotionEnabled`, `ViewportDisplaySize` |

### Outside Roblox docs

| Id | Source | Facts used |
|---|---|---|
| R27 | Apple, UI Design Dos and Don'ts. https://developer.apple.com/design/tips (search summary of the page) | Controls measure at least 44 x 44 points. This is the project's 44 px floor |
| R28 | Android guidance, via the same search (search summary) | 48 x 48 dp minimum. Our 50 du gives 44.6 px at the smallest screen and more everywhere else |
| R29 | DevForum threads on touch placement. https://devforum.roblox.com/t/how-should-i-make-build-controls-for-mobile-and-console-devices/3301082 , https://devforum.roblox.com/t/placement-system-help-for-mobile/2568013 , https://devforum.roblox.com/t/cant-stop-mouse-click-through-gui-into-world-space-on-mobile-device/1970733 , https://devforum.roblox.com/t/is-there-an-event-for-when-a-player-on-a-touch-device-clicks-on-the-world-and-not-a-gui-object/3221636 (search summary) | The pattern that tested best: tap to position the preview, then a confirm button. Known traps: a tap on the confirm button also lands in the world, and a camera swipe gets read as a placement tap. Fix named there: `TouchTapInWorld` plus a confirm button |
| R30 | Tower Defense Simulator and ArenaTD control lists (fan wikis, **search summary, unverified**) | Both place by double tap on mobile. We do not copy this: `ui-system.md` section 5 bans double tap, and a confirm button shows the reason when a spot is bad |

### Gaps

- No screenshot of another Roblox tower defense game on a phone was found. R29 and R30 are text. The touch flow here is built from our own rules [R2], the Roblox zone guidance [R12] and the DevForum pattern [R29].
- Roblox gives no numbers for touch size, part count, draw calls or particles [R12][R22]. Every budget number in section 7 is **S** and must be confirmed on a real phone (section 9).
- The stock thumbstick and jump button rectangles are not in the docs. Section 2.2 gives values from memory. Slice S0 measures them.
- Apple's page was read through a search summary only.

---

## 2. Touch and mobile pass

### 2.1 Input mode

| Rule | Detail | Source |
|---|---|---|
| Mode | `Ui.input()` returns Touch, Mouse or Gamepad from `UserInputService.PreferredInput`, live | [R2 7.3][R10][R11] |
| Gamepad | Treated as Mouse layout with no key caps. Not tested in M3 | [R2 section 5] |
| Size set | Compact when the shorter screen side is under 500 px. Else regular | [R2 1.1] |
| Touch on a big screen | Regular set plus thumb reserves (tablets, 1920 x 1080 phones) | [R12] |
| Orientation | `StarterGui.ScreenOrientation = LandscapeSensor` (the default). Set it in code so it is explicit | [R10], D3 |
| No hover anywhere | Every hover-only fact is also printed on the control or shown on tap. Table in 2.9 | [R2 section 5] |

### 2.2 Stock controls: stick, jump, camera

| Choice | Value | Why |
|---|---|---|
| Move stick | `StarterPlayer.DevTouchMovementMode = Thumbstick` (the classic fixed stick) | The dynamic stick listens on a large left area. Our players must tap the world there to move a ghost and to pick units. A fixed stick keeps one small known rectangle [R12][R29]. Decision M3-1 |
| Jump button | Stock. Kept | Players expect it. Pads need walking only |
| Camera | Stock follow camera. One finger drag turns, pinch zooms. Start zoom 30, pitch 38 degrees, min 12, max 70 | [R1 2.7] |
| Camera on spawn | Set zoom and pitch once when the character spawns. Never move it again | [R1 2.7] |

Stock control rectangles, from memory of the default control scripts. **Unverified.** S0 reads the real ones from `PlayerGui.TouchGui` and writes them into `docs/testing.md`.

| Control | Small screens (side under 500 px) | Other touch screens |
|---|---|---|
| Stick | 120 x 120 px at x 50 to 170, bottom gap 20 | 250 x 250 px |
| Jump | 70 x 70 px, right gap about 25, bottom gap 20 | 120 x 120 px |

### 2.3 Reserves and safe areas

Reserves are read live: `Ui.reserve("Left")` is the stick rectangle plus 12 du, `Ui.reserve("Right")` is the jump rectangle plus 12 du [R2 section 5][R12]. If `TouchGui` is missing, use the table.

| Zone | 667 x 375 (s 0.893) | 1920 x 1080 touch (s 1.5) | 1920 x 1080 mouse |
|---|---|---|---|
| Left reserve | 190 x 200 du = 170 x 179 px, bottom left | 300 x 300 px | none |
| Right reserve | 130 x 130 du = 116 x 116 px, bottom right | 190 x 190 du = 285 x 285 px | none |
| Roblox buttons | first 160 x 60 du, top left | same | same |
| Edge margin | 8 du = 7 px inside the safe area | 12 px | 12 px |

Rules:

- Nothing persistent and nothing tappable sits in a reserve.
- World taps that start inside a reserve are ignored by placement and selection. This stops a stick touch from moving a ghost [R29].
- Layers and `ScreenInsets` are exactly `ui-system.md` 7.2: Hud, Panels and Overlay use `CoreUISafeInsets`. Topbar uses `TopbarSafeInsets`. Backdrop and Curtain use `None` [R13].
- No `IgnoreGuiInset` in new code [R2 section 5].

### 2.4 Match HUD sizes

Positions are `ui-system.md` 4.1. This table adds real pixels so a builder can check a screenshot.

| Part | 667 x 375 compact (px) | 1920 x 1080 regular (px) | Notes |
|---|---|---|---|
| Shrine bar | 250 x 20, in the top bar strip. Falls back to y 4 on the Hud layer when the free strip is under 430 du | 720 x 39, y 9 | Read only |
| Wave pill / line | pill 59 x 20, left of the bar, "W 5/12" | line under the bar | Read only |
| Timer | pill 54 x 20, right of the bar | under the bar, right | Read only |
| Hotbar | 5 cards 57 x 57, gap 5. Bar 307 wide, x 180 to 487, bottom gap 5 | 5 cards 144 x 144, gap 15. Bar 780 wide | Clear of both reserves by 10 px or more |
| Hotbar card content, compact | portrait, element mark 16, cost 12 px or larger. No level tag, no rarity word, no key cap | all M2 content, key cap only in Mouse mode | [R12] vital info only |
| Cash pill | 116 x 25, 68 px above the bottom | 300 x 51 | Read only |
| Vote card | 134 x 89 on the right edge, centre at 42% height. Button 134 x 45 | 495 x 87, top centre y 105. Button 225 x 75 | See 2.7 |
| Boss bar | 232 x 13, top centre y 4 | 540 x 24 | Read only |
| Toasts | top centre y 20, at most 2 shown on compact | y 111 or y 201, at most 4 | Never block taps |
| Bank list | hidden. Shown in Settings as "Team" | top right, 225 wide | [R2 4.1] |
| System button | in the top bar strip, right end, 45 x 45 hit | 69 x 69 | Opens Settings |
| Action cluster (placing) | PLACE 116 x 50 and CANCEL 50 x 50, stacked, gap 7, right edge, centre at 45% height (y 115 to 222) | PLACE 195 x 84, CANCEL 84 x 84, touch only | Jump button top is near y 285. Gap 63 px |

Text floor: no text under 11 px on any screen [R2 7.4][R11].

### 2.5 Placing a unit by touch

Aether's menu beside the ghost is a mouse menu [R8]. M1 copied it as a `BillboardGui` with 30 px rows [R9]. On touch it is too small and it sits under the finger. M3 replaces it on touch and keeps it for mouse.

Flow:

| Step | Player does | Game does |
|---|---|---|
| 1 | Taps a hotbar card | Card lifts 6 du. The manage panel closes. On compact the vote card hides. A ghost and its dashed range ring appear on the ground under the screen point (50% x, 42% y). If that ray misses the map, 8 studs in front of the hero (M1 rule). The action cluster slides in. Sound 5 |
| 2 | Taps the ground | The ghost jumps to the tap point. Ring and ghost turn red when the spot is bad. PLACE turns `disabled` and reads the reason |
| 3 | Walks or turns the camera | The ghost stays where it is in the world |
| 4 | Taps PLACE | The request goes to the server. PLACE shows busy pips. On success: place flash, sound 6, placing ends. On refusal: toast with the server's text, placing continues |
| 5 | Taps CANCEL, or the lifted card again | Placing ends. Nothing is charged |

Rules:

| Rule | Value | Source |
|---|---|---|
| Move event | `UserInputService.TouchTapInWorld`. It does not fire for taps on our buttons, so PLACE can never also move the ghost | [R14][R29] |
| Camera drags | A drag is not a tap. It never moves the ghost | [R29] |
| Confirm | Only the PLACE button. A ground tap never confirms on touch. No double tap, no long press | [R2 section 5][R30] |
| Drag the ghost | Not in M3. Tap to move covers it and a drag fights the camera. Decision M3-3 | [R2 4.2] says drag "is never needed" |
| TURN button | Not shown on touch. Facing is cosmetic: units turn to their target. `R` still turns the ghost with a keyboard. Decision M3-2 | [R2 7.6 question 4] |
| PLACE reasons | "ON THE PATH", "ON A PAD", "TOO CLOSE", "BLOCKED", "OUT OF BOUNDS", "NO COINS", "UNIT LIMIT", "TEAM LIMIT". Client pre-check with `Placement.check`. The server decides | [R3 11.1] |
| Ghost off screen | Nothing special. The next ground tap brings it back | |
| Ghost look | Green Highlight fill 0.35 when good, red when bad. One Highlight | [R8][R9] |
| Ring | 40 Neon blocks, white, red when bad | [R1 4.1] |
| Mouse mode | Unchanged from M2: ghost follows the cursor, click places, R turns, Q cancels, hint strip of key caps. The world menu from M1 is removed in both modes | [R2 4.2] |
| State change | Placing ends when the match state leaves Vote, Wave or Break | [R9] |

### 2.6 Tap to manage

| Rule | Value |
|---|---|
| Event | `TouchTapInWorld` while not placing. Mouse: left click as today |
| Pick | Raycast to the Towers folder first. On a miss, take the unit whose screen position is within 44 px of the tap. Nearest wins. Own units beat teammates' units at equal distance. This replaces the 3.5 stud near-miss, which shrinks on a zoomed-out phone [R9][R27] |
| Empty ground tap | Closes the manage panel |
| Panel, regular | `ui-system.md` 4.3 regular layout, left centre, 440 x 262 du |
| Panel, compact | 320 x 206 du = 286 x 184 px, top right (x 370 to 656, y 7 to 191). Off the stick [R2 4.3] |
| Words | UPGRADE, TARGET, SELL (A5). `ui-system.md` 4.3 says RANK UP, AIM, RECALL. A5 wins |
| Buttons, compact | Three buttons 150 x 50 du = 134 x 45 px, gap 6 du |
| Close | Seal, 50 du hit, 34 du visual |
| Not your unit | Stats show. The three buttons are hidden. One line reads the owner's name |
| Range ring | Shows while the panel is open |
| Selected mark | The unit ring turns white. No Highlight (budget, section 7) |
| Long press on a hotbar card | 0.4 s shows a tooltip card with damage, range, cooldown and matchup. Same content as the mouse hover card [R2 section 5] |

### 2.7 Votes

| Rule | Value |
|---|---|
| Card | `ui-system.md` 2.6. Regular top centre. Compact right edge at 42% height, in the right thumb arc [R2][R12] |
| Button | Regular Medium 150 x 50 du. Compact 150 x 50 du = 134 x 45 px |
| One tap | Votes cannot be taken back [R3 7.5]. The button turns steel and reads WAITING |
| While placing, compact | The card is hidden. The start vote still passes on its 30 s timer [R3 7.1] |
| While the manage panel is open, compact | The card docks to the left edge at 30% height (y 68 to 157), above the left reserve. Decision M3-12 |
| Replay vote | Lives on the results card as the AGAIN button, bottom right [R2 4.4] |

### 2.8 Gate pads by walking

No new UI. A pad is paid by standing on it [R3 8.2]. The touch pass checks that it works with the stick.

| Rule | Value |
|---|---|
| Pad size | 8 x 8 studs. About 1.6 avatar widths. No change [R3] |
| Pad look | Flat disc with a ring that fills as coins are paid. Element of the look is section 4.2 |
| Label | World billboard. Title, level, coins left. Text never under 12 px: `BillboardGui` uses offset size with `MaxDistance` 90 and a `UIScale` that follows `Ui.scale()` |
| Feedback | Coin arc from the hero to the pad per tick, sound 19 rising in pitch, the label counts down |
| Leaving | Step off. Partial payment stays [R3 8.2] |

### 2.9 What replaces hover and keys

| Mouse and keys | Touch |
|---|---|
| Key caps on cards, hint strip | hidden |
| Keys 1 to 5 | tap the card |
| Hover highlight | pressed state only |
| Hover a card for stats | long press 0.4 s |
| Hover a unit for an info card | tap the unit |
| E to upgrade the selected unit | UPGRADE button |
| R to turn, Q to cancel | no turn, CANCEL button |
| Esc closes a panel | close seal or tap the backdrop |

This is `ui-system.md` section 5 with the TURN row changed.

### 2.10 Other screens

| Screen | Compact | Regular | Notes |
|---|---|---|---|
| Wave banner | 520 x 64 du scaled, centre at 24% height. Never blocks input (`Active = false`) | same | [R3 section 12] |
| Boss banner | lands at 30% height, docks to the boss bar slot | same | [R3 section 12] |
| Results | 700 x 330 du card. RETURN and AGAIN 150 x 50 du, bottom right | 760 x 420 du | [R2 4.4]. RETURN is hidden until the lobby exists (M4) |
| Settings | full sheet, rows 56 du | 560 x 530 du, rows 64 du | List below |
| Oni and gate bars | billboards with a `UIScale` from `Ui.scale()`. Oni bar never under 40 x 6 px | | [R3 section 12] |
| Hit numbers | at most 8 on compact, 12 on regular | | [R3 section 12] |

Settings rows in M3 [R2 4.12]:

| Section | Row | Control | Default |
|---|---|---|---|
| SOUND | Music | 10 step slider | 6 |
| SOUND | Effects | 10 step slider | 8 |
| SCREEN | Reduce motion | toggle | off (follows the Roblox setting) |
| SCREEN | Damage numbers | toggle | on |
| SCREEN | Low detail | toggle | on for compact touch at first run, else off |
| CONTROLS | Key hints | toggle, Mouse mode only | on |
| TEAM | names and coins | read only, co-op only | |

Settings are kept for the session in M3. Saving them is M4 (DataStore).

---

## 3. What "applying the art direction" means under A4

`art-direction.md` 3.1 says the fix for blocky heads is catalog hair, hoods and masks. Decision A4 says no catalog items on NPCs until the owner approves. So M3 ships the **fallback** side of the look sheet and prepares the catalog side for a yes.

| Part of the art direction | M3 ships | Waits |
|---|---|---|
| World (section 2) | all of it, Parts and built-in materials | custom `MaterialVariant` textures |
| Lighting (2.2) | all values. `LightingStyle` if the MCP can set it | two owner clicks if not |
| Characters (section 3) | new proportions, three tones, one accent, every piece with `unless` built as a Part, one rounded hood instead of five boxes, weapons, sway | every `wear`, `shirt`, `pants`, `face` id stays 0 |
| VFX (section 4) | all of it | none |
| SFX (section 5) | free Creator Store audio | custom audio |
| Catalog shortlist | a doc with screenshots, 2 or 3 per slot | owner picks |

---

## 4. Map 1: Crow Pine Pass

### 4.1 Layout

Gameplay coordinates do not change [R3 section 3]. Art is laid on top.

| Thing | Position (X, Z) | Art recipe from `art-direction.md` 2.4 |
|---|---|---|
| Plateau | centre (-10, -30), 200 x 220 | Ground |
| Cliff ring | 6 to 10 studs outside the placement bounds (-70 to 50, -100 to 40) | Cliff wall |
| Lane | the 6 waypoints, 205 studs | Path, 7 wide |
| Oni portal | (-40, -90), faces +Z | Oni portal |
| Outer Gate | (5, -50), lane runs along X | Gate, see 4.3 |
| Inner Gate | (10, -10), lane runs along X | Gate, see 4.3 |
| 4 pads | as M2 | Pad, see 4.3 |
| Clan torii | (-10, 14), across the last leg | Torii |
| Clan Shrine | waypoint (-10, 25). Yard centre (-10, 37), 30 x 24. Hut at (-10, 42) | Base yard, shoji hut, 2 stone lanterns |
| Player spawn | (0, 0) | bare grass, 10 stud clear circle |
| Evaluation camera | focus (5, 0, -30). Position = focus + (0, 38, 46). FOV 70 | [R1 2.7] |

Choices:

| Choice | Detail | Why |
|---|---|---|
| Round bends, same lane | Each of the 4 bends gets a visual fillet of radius 4 built from 5 short runs. The gameplay polyline stays sharp. The gap between the two is at most 1.7 studs, inside the 3.5 stud half width and the oni side offset of 2 | `art-direction.md` asks for real curves. `m2-spec.md` fixes the lane and its tests. Decision M3-4 |
| Chevrons | 6 sets of 3, one per leg plus one before each gate | [R1 2.4] |
| Path width | 7 visual, `laneWidth` 6 for rules. Widens to 10 for the last 8 studs before the portal and the shrine | [R1 2.4] |

### 4.2 Dressing blocks placement

A unit must not stand inside a rock. Dressing is data, so the client preview and the server agree.

| Rule | Detail |
|---|---|
| Data | `src/shared/MapArtData.luau` returns the dressing list for map 1: `{ kind, x, z, rot, scale, block }`. `block` is a radius in studs, or nil. Positions come from one seeded `Random.new(3)` run and are then stored as literals, so they never shift |
| Blocks | Boulders, ledges, trees (trunk radius 1.5), fence posts (radius 1 per 4 studs of run), gates, torii pillars, the hut, the yard walls, stone lanterns, the portal ring |
| Not blocking | Pebbles, tufts, patches, chevrons |
| Check | `Placement.check` refuses a spot within `block` + 1 stud of any blocker. Code `BLOCKED`, text "Something is in the way". Logged as normal play in `Guard` [R3 11.2] |
| Keep-out when generating | No blocker within 3 studs of the lane edge, 8 of a pad centre, 10 of spawn. At least 55% of the area inside the cliff ring stays free grass [R1 2.6] |
| Kill zones | The two stretches before each gate (d 50 to 85 and d 115 to 150) keep at least 6 legal unit spots within 16 studs of the lane on each side. A check counts them |
| Collision | Blockers that are taller than 2 studs have `CanCollide` on for the hero. Everything else off. All dressing has `CanTouch` and `CanQuery` off |

### 4.3 Pieces that differ from the art direction recipes

The art direction was written before M2 split the base into two gates and a shrine. These fit its recipes to M2.

| Piece | Recipe |
|---|---|
| Gate (both) | The 2.4 gate recipe at 11 wide, 10 tall, 4 deep: bases 2 x 3.4 x 4.6 flanking a 7 stud opening. 11 wide keeps 0.5 studs between the gate and its pads at 10 studs from the lane centre |
| Outer Gate | Plaster towers 4 tall. Vermilion banners |
| Inner Gate | Plaster towers 5.5 tall and a wider roof (overhang 1.6). It must read as the stronger gate [R3 8.1] |
| Fortify levels 1 to 5 | One new visible piece per level: 1 iron corner plates, 2 double door bands, 3 second roof tier, 4 two lanterns (PointLight range 10, brightness 0.6, `Shadows` off), 5 gold ridge caps and a gold bar on each banner [R1 2.4][R3 8.1] |
| Broken gate | Swap to rubble: 8 Parts, the 2 bases at half height, 3 leaning beams, 3 plank pieces flat on the path. Blocks nothing |
| Fortify pad | Disc 8 across, 0.2 thick, colour 214, 204, 184, with a vermilion rim 0.4 wide. A gold fill disc grows from the centre as `Paid` rises |
| Rebuild pad | Same disc with a charcoal rim (44, 40, 48) and a hammer mark from the kit |
| Clan Shrine | The 2.4 base yard, low wall, shoji hut and 2 stone lanterns. The shrine bar is the top HUD bar |
| Shrine hit | The hut's paper panels flash vermilion-white 80 ms. One lantern goes dark per 25% HP lost |

### 4.4 Lighting

Apply every value in `art-direction.md` 2.2 from one table in `src/shared/LightingData.luau`, on the server at load. S0 tries to set `Lighting.LightingStyle` and `PrioritizeLightingQuality` through `execute_luau` and reads them back. If that fails, it is the owner's two clicks (section 9).

Phone note: all `PointLight`s have `Shadows` off. At most 8 lights on the map (4 gate lanterns, 2 stone lanterns, hut, portal) [R22].

### 4.5 Part plan for map 1

Counted from the recipes. This is the budget the builder holds.

| Group | Parts |
|---|---|
| Ground, patches | 20 |
| Path, edge bands, fillets, chevrons | 110 |
| Cliff ring (about 660 studs) | 150 |
| Boulders 16, ledges 3, pebbles 30 | 110 |
| Trees 12 (4 pines) | 140 |
| Fences and barricades, 10 runs | 130 |
| Grass tufts 24 | 120 |
| Two gates with all fortify pieces, rubble sets | 190 |
| Shrine yard, wall, hut, lanterns, torii | 150 |
| Portal | 40 |
| Pads 4 | 16 |
| **Total** | **about 1,180** |

Budget: 1,800 target, 2,500 hard cap. This is under the 4,500 in `art-direction.md` 2.3 on purpose, for phones. Decision M3-7. `CastShadow` on for at most 400 of them: cliffs, boulders, trees, gates, hut, torii. Off for everything under 2 studs tall [R1 2.3][R22].

---

## 5. Characters

### 5.1 What M3 builds

| Item | Detail | Source |
|---|---|---|
| Look sheet | The 3.5 sheet becomes `Looks.luau`: Hero, `Ninja(element)`, `OniGrunt`, `OniRunner`, `OniBrute`, `OniBoss`, with `avatar`, `wear`, `unless`, `sway` fields | [R1 3.5] |
| Ids | Every `wear`, `shirt`, `pants` and `face` id is 0 in the repo. So every `unless` fallback piece builds. Decision M3-9 | A4 |
| Head | One rounded hood (Ball) plus a mask band on ninjas. Kasa hat cylinder on the hero. No five-box hood, no box eyes | [R1 3.4] |
| Face | The stock Roblox face stays (it is not a catalog pick). The mask covers the mouth | |
| Proportions | The 3.3 table through `HumanoidDescription` scales and `Model:ScaleTo` | [R1 3.3] |
| Names | Kaen, Soyo, Iwao, Shizuku use `Ninja("Fire" / "Wind" / "Earth" / "Water")`. Gaki, Kakeri, Dozan use the grunt, runner and brute looks. Gan and Homura use `OniBoss` | [R3 section 2] |
| Piece budget | 14 Parts per unit or oni, 24 for a boss. Counted by a check | [R1 3.4] |
| Rules | No bare box over 1 stud. One outline-breaking piece per look. Three tones plus skin. No Neon except oni eyes and the boss sigil | [R1 3.4] |
| Rig call | `Players:CreateHumanoidModelFromDescriptionAsync` in `pcall`. On failure, retry with a blank description | [R1 3.5] |
| Sway | Client side. Pieces with `sway` rotate plus and minus their degrees over 1.6 s. Off in Low detail and with Reduce motion | [R1 3.4] |
| Oni cost | On every oni and unit Humanoid: `SetStateEnabled` false for Climbing, Swimming, Jumping, FallingDown, Ragdoll, GettingUp, Seated, Flying, Freefall, PlatformStanding. `BreakJointsOnDeath` false. `RequiresNeck` false. `DisplayDistanceType` None. Piece parts: `CastShadow` off | [R22] |

### 5.2 Readability check at phone size

`art-direction.md` 6.3 checks looks at 64 px tall. At 667 x 375 an avatar at zoom 30 is about 60 px tall, and oni far down the lane are about 20 px. Add one check: on a 667 x 375 capture from the evaluation camera, the four elements can be told apart by the sash and band colour alone, and the three oni types by size and outline alone.

### 5.3 Catalog shortlist for the owner

Goal: when the owner says yes, the swap is one edit of `Looks.luau`.

| Step | Detail |
|---|---|
| Slots | From the look sheet: Hero 5 wear + shirt, pants, face. Ninja 2 wear + shirt, pants, face. Grunt 2 + pants, face. Runner 2 + pants, face. Brute 3 + pants, face. Boss 4 + shirt, pants, face. 33 slots |
| Find | Use each slot's `search` text with the MCP `search_asset` tool or `AvatarEditorService:SearchCatalogAsync` in a Play session [R1 3.2] |
| Filter | Free. On sale. Prefer creator "Roblox". No brand logos, no text, no copyrighted characters. Dark or bone colours per the sheet |
| Try on | In Studio only, on the `Lookbook` lineup, through a temporary override table in `Lookbook.server.luau` that is not committed. The repo keeps id 0 |
| Capture | For each candidate: `screen_capture` of front, back and match camera. Save as `art/catalog-shortlist/<look>_<slot>_<n>.jpg` |
| Count | 2 or 3 candidates per slot. If a slot has none, write "none found" |
| Doc | `docs/design/catalog-shortlist.md`: one table per look with slot, candidate name, asset id, creator, price, the three image paths, and a note. Top of the doc: one lineup image per "set" (all first picks, all second picks) beside the Part-only lineup |
| Output check | Every listed id loaded with no Output error in Studio. Say plainly that loading in a published place is untested |

---

## 6. VFX and SFX

### 6.1 VFX: what to build

Build every row of `art-direction.md` 4.2 and 4.3 as written. This section adds wiring, pooling and the phone tier.

Triggers. No new remotes [R3 11.3]:

| Effect | Trigger on the client |
|---|---|
| Element hit, strong, weak | `Hits` entries (`pos`, `amount`, `matchup`) plus the element from the last `Shot` of that unit |
| Place flash | `Placed` |
| Upgrade | the unit's `Level` attribute rises |
| Sell | the unit's `Sold` attribute turns true. The server sets it, then destroys the model 0.3 s later |
| Oni death | the oni's `Dying` attribute turns true. The server sets it, stops the oni, and destroys the model 0.4 s later (0.6 for Dozan, 1.1 for a boss). A leak sets `Leaked` instead and has no death effect. Decision M3-10 |
| Oni spawn, portal idle | child added to the Enemies folder |
| Boss preview, arrival, death | `BossWarn`, boss model added, boss `Dying` |
| Gate hit, break, rebuild, fortify | `GateHit`, `GateBroken`, `GateRebuilt`, `Fortified` |
| Shrine hit | `BaseHit` |
| Pad pay arc | `Pay` |
| Chevron pulse, unit rings | always, client side |

Pooling and limits:

| Rule | Full | Low detail |
|---|---|---|
| Emitter pool | 8 invisible anchor Parts. Each holds 6 emitters at Rate 0: ember, streak, droplet, smoke, white spark, gold spark. Round robin. `Emit(n)` only | same pool |
| `Emit` counts | as the art direction | half, rounded up |
| Hit effects | at most 12 started per 0.5 s. Extra hits show the number only | at most 6 |
| Debris Parts (chips, flecks, splinters) | at most 40 alive, pooled | none |
| Always-on emitters | portal idle (Rate 8), boss aura (Rate 10) | portal Rate 4, no aura |
| Highlights | at most 4 alive: the ghost, a pool of 3 for the boss hit flash. Oni white flash is a colour tween on the body parts, not a Highlight. Pool entries are parented to nil when idle, since a disabled Highlight still takes a slot [R25] | same |
| Ink slashes | Beams from a pool of 6 | same |
| Ground rings | pool of 6 SurfaceGui rings | pool of 3 |
| Sway, chevron slide, banner sway | on | off |
| Bloom, sun rays | as the art direction | unchanged (the engine scales these by device) |
| Screen shake | none | none |
| Reduce motion | FOV dip off, rings fade in place, no sway | same |

Texture probe (S0): load `rbxasset://textures/particles/sparkles_main.dds`, `smoke_main.dds`, `fire_main.dds` on an emitter and capture. If one fails, use the default sparkle and shape with size, colour and squash [R1 4.1].

### 6.2 SFX: how to get the sounds

All 37 rows of `art-direction.md` 5.2 stand, with their volume, pitch range and timing. Order of work:

| Tier | Rows | Why first |
|---|---|---|
| 1, must ship | 2 click, 5 hotbar select, 6 place, 7 invalid, 8 upgrade, 9 sell, 10 to 13 element attacks, 16 oni death, 18 coin gain, 19 pad tick, 20 fortify, 21 gate hit, 23 gate break, 25 wave start, 28 boss arrival, 30 victory, 31 defeat | The core loop is audible |
| 2 | 3, 4 panel, 15 strong hit, 17 brute death, 22 low HP loop, 24 vote, 26 wave clear, 27 boss banner, 29 boss death, 32 results, 35 match music, 36 boss music | Depth |
| 3 | 1 hover (mouse only), 33 loading, 34 lobby music, 37 ambience | Needs M4 screens or is optional |

Process per sound, through the Studio MCP:

1. `search_asset` with the row's search text, asset type audio.
2. Keep candidates that are free and usable in any experience. Prefer creator "Roblox".
3. `insert_asset` the best 2 into `ServerStorage.SfxTrial`. Never keep a Script that comes with an asset.
4. Check in a Play session on the client: `ContentProvider:PreloadAsync` succeeds, `Sound.IsLoaded` is true, `TimeLength` is within the row's target length x 0.5 to x 1.5 (loops: at least 20 s).
5. Write the winner into `src/shared/Sounds.luau`: `{ id, volume, pitchMin, pitchMax, maxVoices, delay, group }`. Log name, id and creator in `docs/detail-log.md`.
6. Delete `SfxTrial` before committing the place.

If no fit is found after 3 searches, leave the id 0. The audio module skips id 0 silently. List the row in `waiting-on-you.md` under custom audio.

Playback rules:

| Rule | Value | Source |
|---|---|---|
| Module | `src/client/Audio.client.luau`. One `play(name, pos?)` | |
| Groups | `SoundGroup` Music and SFX under `SoundService`. Sliders set group volume in 10 steps | [R1 5.2][R2 4.12] |
| Voices | 12 SFX at once. Per row caps as the art direction (attacks 4, deaths 3). Over the cap: skip, never queue | [R1 5.2] |
| Pooling | 12 pooled `Sound` instances on anchor Parts. No `Instance.new` per play | [R22] |
| Latency | Use each row's delay: click 65 ms is natural, place +130 ms, upgrade +150 ms, panel open +120 ms | [R7] |
| Pitch | Random `PlaybackSpeed` in the row's range per play. Coin and pad ticks rise as specced | [R1 5.2] |
| Ducking | none | [R7] |
| Roll-off | Linear, max 120 studs. Gate, boss and results sounds are not positional | [R1 5.2] |
| Phone speakers | Tier 1 sounds must be heard at volume 0.3 or more, or be layered with a mid or high sound. Rows 21 and 28 lean on low thuds, so each gets its bright layer (wood crack, roar) at equal volume | [R23] |
| Haptics | none in M3. See section 13 | [R10] |

---

## 7. Performance budget for phones

### 7.1 Target

| Device class | Target | Why |
|---|---|---|
| Android phone with 3 GB RAM (entry level) | 30 FPS or better through a full 4 player wave 11, no crash | About 65% of players are on Android and about 60% of those have 2 to 4 GB [R23] |
| Recent iPhone or flagship Android | 60 FPS | |
| Frame pacing | no single frame over 100 ms after the first 5 s | Consistency matters more than the average [R20] |

Studio on a dev PC cannot prove these [R23]. So the budget is **counts** the builder can read in Studio, plus a PC frame-time guard to catch regressions. The real proof is the owner's phone test (section 9). All numbers are **S**.

### 7.2 Budget

| Thing | Budget | Hard cap | How it is held |
|---|---|---|---|
| Static map parts | 1,800 | 2,500 | section 4.5 |
| Shadow-casting map parts | 400 | 600 | `CastShadow` rule |
| Oni alive | 60 | 60 | server soft cap, below |
| Parts per oni | 29 (15 body + 14 pieces) | 39 for a boss | piece budget |
| Units placed | 28 | 28 | M2 team cap [R3 9.4] |
| Moving parts in the worst case | 60 x 29 + 5 heroes = about 1,850 | 2,200 | product of the rows above |
| `ParticleEmitter` instances | 60 | 80 | pool of 8 x 6, plus portal, aura, spares |
| Emitters with Rate above 0 | 2 | 3 | portal, boss aura |
| Particles alive at peak | 300 Full, 150 Low detail | 400 | `Emit` caps in 6.1. One emitter tops out at 100 per second on mobile [R1 4.1] |
| Debris Parts alive | 40 | 40 | pool |
| `Highlight` alive | 4 | 6 | pool. Engine cap is 255 [R25] |
| `BillboardGui` visible | 100 | 130 | oni bars show after first hit, `MaxDistance` 120, unit marks 60 |
| Hit numbers | 12 regular, 8 compact | | M2 cap |
| Lights | 8, no shadows | 10 | section 4.4 |
| Beams and trails alive | 8 | 12 | pool |
| SFX voices | 12 | 12 | section 6.2 |
| `Hits` remote | 10 per second | | M2 [R3 11.3] |
| Draw calls at the evaluation camera, stress scene | 600 | 900 | `Stats.SceneDrawcallCount` [R24] |
| Triangles, same | 350,000 | 500,000 | `Stats.SceneTriangleCount` |
| Client memory growth over one full match | under 50 MB | 100 MB | `Stats:GetTotalMemoryUsageMb()` start and end. A leak guard, not a phone number [R22] |
| Instances created per second in a wave | under 30 | | pools. `Stats.InstanceCount` slope |

Soft cap on oni (decision M3-6): `Config.PERF.maxOniAlive = 60`. While 60 are alive the wave spawner waits. Spawn order and totals do not change. The wave timer still runs. Solo never reaches it (largest wave is 41). Four players can reach it only when a gate holds a full pack.

### 7.3 How to measure in Studio

Two Studio-only bridges, because `execute_luau` does not share the game's `require` cache [R5]:

- Server: the existing `ServerStorage.DevChecks`, with one new command.
- Client: new `ReplicatedStorage.DevClient` (a `BindableFunction` created by `src/client/Dev/Client.client.luau` only when `RunService:IsStudio()`).

| Command | Side | Does |
|---|---|---|
| `stress oni units seconds` | server | New match. Gates get 1,000,000 HP. Spawns `oni` oni (60% Gaki, 30% Kakeri, 10% Dozan, mixed elements) at 4 per second up to the cap, so they pile at the Outer Gate. Places `units` units at max level in the legal spots nearest the Outer Gate, mixed elements. Sets unit damage to 0 so nothing dies, with hit effects still firing. Runs `seconds`, then a normal new match |
| `perf start seconds` | client | Samples `RenderStepped` dt for `seconds` |
| `perf report` | client | JSON: `fps`, `dtMean`, `dtP95`, `dtMax` (ms), `drawcalls`, `tris`, `shadowDrawcalls`, `instances`, `memMb`, and counts made by walking the DataModel: `mapParts`, `shadowParts`, `movingParts`, `emitters`, `emittersOn`, `highlights`, `billboardsVisible`, `lights`, `beams`, `soundsPlaying` |
| `counts` | client | The count half of `perf report`, at once |

Standard run: `stress 60 28 40`, then `perf start 30` after 8 s, at the evaluation camera, with the Phone-S device (section 8.1) and Low detail **off**. Repeat with Low detail on. Server: read `Stats.HeartbeatTimeMs` every second during the run.

PC guard (regression only): `dtP95` 16.7 ms or less, `dtMax` 50 ms or less after the first 5 s, server heartbeat mean 4 ms or less. If the dev PC cannot hold 60 FPS on the empty art map, record the empty-map numbers as the baseline and require the stress run to stay within 1.5 x of them.

Extra, by hand when someone is at the keyboard: MicroProfiler with Ctrl+F6, pause with Ctrl+P, dump to HTML [R20]. Stats summary with Shift+F5 [R21].

### 7.4 If a budget fails

Fix in this order. Stop when the run passes.

| # | Fix | Cost |
|---|---|---|
| 1 | `CastShadow` off on more dressing. Fewer tufts and pebbles | none |
| 2 | Oni pieces from 14 to 10: drop cuffs and wraps first | small look loss |
| 3 | Low detail on by default for all touch devices | none on PC |
| 4 | Oni bars only on the 20 oni nearest the camera | small |
| 5 | Server moves oni at 20 Hz and the client eases between updates | half a day. Needs a client mover |
| 6 | Oni cap 60 to 45 | gameplay change. Log in `decisions.md` |

Not in M3: client-owned oni models, instance streaming, mesh merging. See section 13.

---

## 8. Acceptance tests

All through the Studio MCP [R5]: `start_stop_play`, `execute_luau` (Server or Client), `get_console_output`, `screen_capture`, `user_mouse_input`, `user_keyboard_input`, `character_navigation`, `search_asset`, `insert_asset`. One client only.

### 8.1 Devices

Set with `StudioDeviceSimulatorService` from `execute_luau` in Edit mode or on the Client [R17]. Needs the "New Device Simulator" beta on [R16]. If the service is not reachable from the MCP, it is an owner task: pick the device by hand once per test block (section 9).

| Name | How | Size | Use |
|---|---|---|---|
| Phone-S | `CreateDeviceAsync({ Name = "SCD Phone-S", Width = 667, Height = 375, PixelDensity = 326, DeviceForm = Enum.DeviceForm.Phone })` | 667 x 375 | every compact check |
| Phone-N | first built-in phone preset with a camera cutout from `GetDeviceListAsync`. Record its name and size | as reported | safe areas |
| Tablet | built-in tablet preset, or custom 1024 x 768 at 132 | 1024 x 768 | regular set with touch reserves |
| Desk-HD | custom 1920 x 1080 at 96, `DeviceForm` Desktop | 1920 x 1080 | every regular check |
| Entry | first preset in the Entry level phone group | as reported | one layout pass |

After `SetDeviceAsync`, confirm on the client: `workspace.CurrentCamera.ViewportSize` matches, and `screen_capture` returns that aspect.

### 8.2 The UI audit

`DevClient:Invoke("audit")` walks every visible `GuiObject` under `PlayerGui` (not CoreGui) and returns JSON lists. An empty list passes.

| List | Rule |
|---|---|
| `small` | a `GuiButton` whose `AbsoluteSize` is under 44 px on either axis, unless it has a hit pad child that is 44 or more |
| `inReserve` | a tappable or persistent object that overlaps `Ui.reserve("Left")` or `("Right")`. Touch mode only |
| `offSafe` | an object outside its layer's safe rectangle by more than 1 px, except on the Backdrop and Curtain layers |
| `tinyText` | visible text under 11 px |
| `clipped` | a `TextLabel` or `TextButton` with `TextFits` false |
| `overlap` | two tappable objects whose rectangles intersect, with neither an ancestor of the other |
| `tooMany` | more than 5 persistent HUD groups visible |

It also returns `rects`: name, centre x and y, width and height of every tappable. Tests use these centres for `user_mouse_input`.

`DevClient:Invoke("input", "Touch" | "Mouse" | "auto")` forces `Ui.input()` for layout checks when the simulator is not available.

### 8.3 Probes (run first, results go in `docs/testing.md`)

| Id | Question | Pass or fallback |
|---|---|---|
| P1 | Can `execute_luau` call `StudioDeviceSimulatorService`? | yes: tests switch devices. no: owner picks devices, tests use `audit` with forced input |
| P2 | On Phone-S, is `UserInputService.TouchEnabled` true and does `PlayerGui.TouchGui` exist? | no: stock control rects come from the table in 2.2 |
| P3 | Does `user_mouse_input` on Phone-S arrive as touch (`TouchTap`, `TouchTapInWorld` fire, `PreferredInput` is Touch)? | no: taps on buttons still work as clicks. World taps are sent with `DevClient:Invoke("tapWorld", x, z)`, which calls the same handler `TouchTapInWorld` calls. Write down that the OS touch path is untested until the phone test |
| P4 | Real stick and jump rectangles on Phone-S, Tablet and Desk-HD touch | record them. Update 2.2 if they differ |
| P5 | Does `TouchTapInWorld` fire for a tap just outside the fixed stick? Inside it? | outside must be yes. Inside may be either |
| P6 | Are `Lighting.LightingStyle` and `PrioritizeLightingQuality` settable from `execute_luau`? | no: owner clicks |
| P7 | Do the three built-in particle textures load? | no: default sparkle |
| P8 | Are the `Stats` properties in 7.3 readable from a LocalScript, or only from `execute_luau`? | only MCP: `perf report` returns timing only and the test reads `Stats` itself |
| P9 | Free top bar width on Phone-S and Phone-N (`GuiService.TopbarInset`) | under 430 du: shrine bar uses the Hud fallback |
| P10 | Does `Humanoid.EvaluateStateMachine = false` keep the walk animation playing on an anchored, pivoted rig? | yes: set it on oni and units. no: leave it |

### 8.4 Touch tests

On Phone-S unless noted. "Tap X" means `user_mouse_input` at the centre of X from `audit` rects.

| Id | Test | Steps | Pass when |
|---|---|---|---|
| T1 | Audit, match HUD | fresh match, state Vote | all audit lists empty on Phone-S, Phone-N, Tablet, Entry and Desk-HD. Screenshot each |
| T2 | Audit, every state | repeat with: placing, manage panel open, vote card + manage panel, boss bar + toasts, results won, results lost, Settings | all lists empty on Phone-S and Desk-HD. Screenshot each (14 images) |
| T3 | Card to ghost | tap hotbar card 1 | a ghost exists within 1 stud of the ground point under (50%, 42%). PLACE and CANCEL are visible. No key caps. No world menu. Screenshot |
| T4 | Move the ghost | tap a legal ground point (world tap) | ghost within 0.5 studs of the tapped point. PLACE enabled |
| T5 | Bad spots | world tap on the lane centre, on a pad, on a boulder, 1 stud from a unit | PLACE disabled and reads "ON THE PATH", "ON A PAD", "BLOCKED", "TOO CLOSE". Ring red. Screenshot of one |
| T6 | Confirm | tap PLACE on a legal spot | one unit placed there. Bank fell by the cost. Placing ended. Place flash seen in a capture within 300 ms |
| T7 | PLACE does not move the ghost | record the ghost position, tap PLACE with 0 coins | position unchanged. Toast "Short on coins". No unit |
| T8 | Cancel two ways | tap CANCEL. Then card, then the same card | no ghost both times. Bank unchanged |
| T9 | Stick zone is inert | while placing, world tap inside `Ui.reserve("Left")` | ghost did not move |
| T10 | Tap to manage | not placing. Tap a placed unit | compact manage panel open at top right with UPGRADE, TARGET, SELL. All three 44 px or more |
| T11 | Near miss | tap 30 px beside a unit, then 60 px beside it | first opens the panel. Second closes it |
| T12 | Upgrade, target, sell by tap | tap each button with 5,000 coins | level 2, target mode changed, unit gone with the refund. No keyboard used |
| T13 | Vote by tap | tap READY on the vote card | state Wave within 1 s |
| T14 | Vote card moves | compact, vote open, open a manage panel | card rectangle is on the left edge and overlaps nothing |
| T15 | Pad by walking | `character_navigation` to the Outer fortify pad with 1,000 coins | `Paid` rises, the gate fortifies, the bank fell by 250. Then walk off |
| T16 | Rebuild pad by walking | break the Outer Gate with `Debug.damageGate`, walk to the rebuild pad | gate stands again |
| T17 | Long press | press and hold a card 0.5 s (mouse down, wait, up) | tooltip shows stats. No ghost starts |
| T18 | Input switch | force `input Mouse`, then `Touch` | key caps and the hint strip appear and vanish. No error in Output |
| T19 | **Full match by touch** | Phone-S. `Debug.setSpeed(4)`, `Debug.godUnits(true)`. Using only taps and `character_navigation`: vote start, place 2 Kaen by card, ground tap, PLACE, upgrade one, fortify the Outer Gate by walking, vote each skip when offered | state Won after wave 12. No keyboard input was sent. No new Output errors. Results screenshot |
| T20 | Lost match by touch | no units, speed 4 | state Lost. Tap AGAIN. State Vote |
| T21 | Mouse still works | Desk-HD, M2 tests A3, A4, A17 | pass as in M2 |

### 8.5 Art tests

| Id | Test | Pass when |
|---|---|---|
| V1 | World score | evaluation camera, Play mode, HUD on, Desk-HD capture cropped to 16:9, `python art/aether-match/gap.py`: 9 of 9 on the 7-frame band and 7 of 9 or more on the grass band, or a logged stop reason per `art-direction.md` 6.5 |
| V2 | Five rules | each rule in `art-direction.md` section 1 checked and written down for the final capture |
| V3 | Side by side | `compare.py` image against `v2_0053` and `v2_0403` saved as `art/studio-world/final_compare.jpg` |
| V4 | Part counts | `counts`: `mapParts` 2,500 or less, `shadowParts` 600 or less, lights 10 or less |
| V5 | Placement still fair | each kill zone has 6 or more legal spots per side within 16 studs of the lane. The M2 reference build positions are all still legal, or the scripted build is updated and A23 re-run |
| V6 | Blocked | `PlaceUnit` on a boulder centre returns `false`, `BLOCKED`. Coins unchanged |
| V7 | Lane unchanged | M2 tests A9, A10, A16 pass. Lane length reads 205 |
| V8 | Lineup | `Lookbook` front, back and match camera captures. Checklist of `art-direction.md` 6.3 all yes, with "every catalog id loads" replaced by "every wear id is 0 and no Output error" |
| V9 | Phone readability | Phone-S capture from the evaluation camera with one of each unit and oni: 5.2 check passes |
| V10 | Piece budget | a server check counts Part pieces per look: 14 or fewer, boss 24 or fewer |
| V11 | Gate states | captures of each gate at fortify 0, 3 and 5, broken, and rebuilt |
| V12 | Lighting read-back | every value in `art-direction.md` 2.2 reads back from the DataModel. `LightingStyle` result recorded |

### 8.6 VFX and SFX tests

| Id | Test | Pass when |
|---|---|---|
| X1 | Each effect fires | trigger each row of `art-direction.md` 4.3 once with `Debug` hooks. Capture the peak frame. 22 captures saved in `art/studio-vfx/` |
| X2 | Timelines | for place flash, hit star and oni death: captures at 0, 60, 120, 200, 300, 400, 500 ms using `timeScale` 0.2. **M** values within one frame (33 ms) [R1 6.4] |
| X3 | Glow limit | `gap.py` on the peak frames of place flash, boss arrival and boss death: `bright_clip` under 0.077 |
| X4 | Nothing left running | 5 s after a stress run ends: `emittersOn` 1 (portal), debris 0, highlights 0, beams 0 |
| X5 | Low detail | toggle on. `Emit` counts halve, debris 0, sway off. Capture one hit in each tier |
| X6 | Reduce motion | toggle on. No FOV change on boss arrival. No sway |
| A1 | Every tier 1 sound has an id | `Sounds.luau` has a non-zero id for all tier 1 rows, or the row is listed in `waiting-on-you.md` |
| A2 | Sounds load | on the client, each non-zero id: `IsLoaded` true and `TimeLength` in range |
| A3 | Sounds fire | a client hook counts `play(name)` calls. Run a speed 4 match: every tier 1 name was played at least once. Place fires 130 ms after `Placed`, within 35 ms |
| A4 | Voice caps | stress run: `soundsPlaying` never over 12 |
| A5 | Sliders | set Effects to 0: SFX group volume 0. Music to 0: Music group volume 0 |

Nobody can hear the mix through the MCP. A2 to A5 prove wiring only. The mix is an owner check (section 9).

### 8.7 Performance tests

| Id | Test | Pass when |
|---|---|---|
| F1 | Counts | `stress 60 28 40` on Phone-S, Low detail off: every row of 7.2 at or under its hard cap, at or under budget for at least 16 of the 21 rows. Write the table into `docs/testing.md` |
| F2 | Frame time | same run: PC guard in 7.3 holds |
| F3 | Low detail | same run with Low detail on: `particles` and `debris` at their Low values. `dtMean` not worse than F2 |
| F4 | Oni cap | team of 4 bots, `Debug.gotoWave(11)`, gates at 1,000,000 HP: oni alive never over 60. All 115 oni still spawn in the end |
| F5 | Full match memory | T19 run: memory growth under 100 MB. `instances` at the end within 5% of the start |
| F6 | Server | F1 run: `HeartbeatTimeMs` mean 4 or less, max 16 or less |
| F7 | Regression | M2 suite (A1 to A25, F1 to F19, M1 to M11) still passes after the art map and the oni cap |

---

## 9. What must wait for the owner

Add these to `docs/waiting-on-you.md`. Work does not stop for any of them.

| # | Item | Why it cannot be automated | What to do |
|---|---|---|---|
| 1 | **Real phone test** | Studio emulation is not accurate for frame rate, memory, heat or touch feel [R23] | After the place is published: play one full match on a phone. Turn on Settings > Performance Stats. Note FPS at wave 1 and at the busiest wave, any stutter, any missed tap, whether the stick and PLACE feel reachable, and whether the phone gets hot in 10 to 15 minutes. A low-end Android is the best test [R23] |
| 2 | **MicroProfiler on the phone**, optional | needs the device on the same network [R20] | Roblox Settings > MicroProfiler On, open the shown address on the PC, save the HTML into `docs/testing/` |
| 3 | **Lighting style clicks** | not scriptable if probe P6 fails [R1 2.2] | Lighting properties: `LightingStyle` Realistic, `PrioritizeLightingQuality` on |
| 4 | **Device Simulator beta** | a Studio setting | File > Beta Features > New Device Simulator, restart Studio. Only if probe P1 shows it is off |
| 5 | **Catalog approval** | licensing for NPC catalog items is unverified (A4) | Read `docs/design/catalog-shortlist.md`. Say yes or no to catalog items. Pick one per slot |
| 6 | **Listen to the mix** | no audio through the MCP | Play one match with sound. Say what is too loud, too quiet or wrong. A phone speaker check is best [R23] |
| 7 | **Look sign-off** | the scorer measures tone, not taste (D5) | Look at `art/studio-world/final_compare.jpg` and the lineup |
| 8 | **Custom audio**, only if listed | Creator Store had no fit | Upload, or accept the gap |
| 9 | **Touch feel calls** | taste | Fixed stick or dynamic stick (M3-1). TURN button or none (M3-2) |

---

## 10. Decisions made in this spec

For the orchestrator to copy into `docs/decisions.md`. All **Auto**, all reversible.

| Id | Decision | Reason |
|---|---|---|
| M3-1 | Touch move stick is the fixed classic stick (`DevTouchMovementMode = Thumbstick`) | world taps must work on the left half of the screen [R12][R29] |
| M3-2 | No TURN button on touch. `R` still turns with a keyboard | facing is cosmetic. One less button on a phone [R2 7.6] |
| M3-3 | Touch placing is tap to move, PLACE to confirm. No drag, no double tap, no long press | [R29] pattern, [R2 section 5] gesture rule. Differs from TDS [R30] and from `ui-system.md` 4.2 "drag also works" |
| M3-4 | Lane bends get a visual fillet of radius 4. The gameplay lane is unchanged | art direction wants curves, M2 tests need the lane [R1][R3] |
| M3-5 | Dressing blocks placement. New refusal code `BLOCKED` | units inside rocks look broken |
| M3-6 | At most 60 oni alive. The spawner waits | phone budget. Solo never hits it |
| M3-7 | Map part budget 1,800, cap 2,500 | phones. Stricter than `art-direction.md` 2.3 |
| M3-8 | At most 4 Highlights. Oni flash is a colour tween | the real cap is 255 [R25], but Highlights are costly and 60 oni can die close together |
| M3-9 | All catalog ids stay 0 in the repo. Shortlist ids live in a doc | A4 |
| M3-10 | Death, sell and leak are signalled by `Dying`, `Sold`, `Leaked` attributes with a short delay before destroy. No new remotes | client needs time to play the effect |
| M3-11 | Low detail defaults on for compact touch devices | small phones are the weakest devices [R23] |
| M3-12 | On compact, the vote card docks left while the manage panel is open | both want the right edge |
| M3-13 | Both gates use the gate recipe at 11 wide. The shrine uses the base yard recipe | art direction predates M2's two gates |
| M3-14 | The M1 world menu (Place / Rotate / Cancel billboard) is removed. Mouse uses the hint strip | `ui-system.md` 4.2 |
| M3-15 | `ContextActionService` touch buttons and the Input Action System are not used | the kit draws its own buttons [R15] |

Conflicts found between earlier docs, settled here:

| Conflict | Settled as |
|---|---|
| `ui-system.md` 4.3 words RANK UP, AIM, RECALL against A5 | A5: UPGRADE, TARGET, SELL |
| `art-direction.md` 4.1 "Highlight cap about 31" | 255 per the docs [R25] |
| `art-direction.md` 2.4 one gate with a pad against M2's two gates and a shrine | section 4.3 here |
| `art-direction.md` 3.1 catalog heads against A4 | fallback pieces now, shortlist for later |

---

## 11. Build slices

Each slice is half a day or less. One builder, in order. Every slice ends with: `rojo build` passes, Play starts with no new Output errors, the M2 quick suite still passes, the listed check passes, one local commit [R4].

File names assume the M2 layout. If M2 put a part elsewhere (for example under `src/ui/`), use that place.

| # | Slice | Files | Verify | Helper at the same time |
|---|---|---|---|---|
| S0 | **Probes and bridges.** Client dev bridge with `audit`, `input`, `tapWorld`, `counts`. Run P1 to P10. Create the test devices. Record results | `src/client/Dev/Client.client.luau`, `src/client/Dev/UiAudit.luau`, `docs/testing.md` | probes table filled in. `audit` returns JSON on the M2 HUD | none |
| S1 | **Layout core.** Compact switch, `Ui.input`, `Ui.reserve` from live controls, layers and `ScreenInsets`, `Ui.place`. Fixed stick. Orientation. Camera start | `src/ui/Layout.luau`, `src/client/Ui.luau`, `src/client/Controls.client.luau` (new), `default.project.json` only if `src/ui` needs it | `audit` on Phone-S and Desk-HD: `offSafe` empty. Reserves match P4 | Lighting table module `src/shared/LightingData.luau` |
| S2 | **HUD compact pass.** Every part of 2.4 with both sets. Hotbar card content by mode. Toast and number caps. Billboard scale | `src/client/Hud.client.luau`, `Deploy.client.luau` (hotbar, cash), `Banners.client.luau`, `Gates.client.luau` | T1 | `MapArtData.luau` generator script and data |
| S3 | **Touch placing and selection.** Action cluster, `TouchTapInWorld`, reserve guard, PLACE reasons, remove the world menu, 44 px pick, long press card, vote card rules | `src/client/Deploy.client.luau`, `Hud.client.luau` (vote dock), `src/shared/Strings.luau` | T3 to T11, T13, T14, T17, T18, T21 | none |
| S4 | **Panels on a phone.** Manage panel compact, results compact, Settings panel with the M3 rows, Low detail and Reduce motion flags | `src/client/Deploy.client.luau` or `src/ui/panels/Manage.luau`, `src/ui/panels/Results.luau`, `src/ui/panels/Settings.luau`, `src/client/Prefs.luau` (new) | T2, T12 | none |
| S5 | **Map ground.** Plateau, patches, path with fillets and edge band, chevrons, cliff ring. Lighting, Atmosphere, Sky, post effects. `BLOCKED` in `Placement` and `Guard` | `src/server/Match/Map.luau`, `src/server/Match/MapArt.luau` (new), `src/shared/MapArtData.luau`, `LightingData.luau`, `Placement.luau`, `src/server/Match/Guard.luau` | V6, V7, V12. First `gap.py` row in `art/studio-world/LOOP.md` | Look sheet data in `src/shared/Looks.luau` |
| S6 | **Map props.** Rocks, trees, fences, tufts, two gates with fortify pieces and rubble, pads, shrine yard and hut, torii, portal | `src/server/Match/MapArt.luau`, `src/server/Match/Gates.luau` (model swap hooks only), `src/shared/MapArtData.luau` | V4, V5, V11. Evaluation loop until V1 passes or stops by rule | none |
| S7 | **Characters.** Rig reads the new sheet, Async call with retry, `unless`, proportions, Humanoid state trims, client sway. Lookbook lineup | `src/server/Rig.luau`, `src/shared/Looks.luau`, `src/server/Lookbook.server.luau`, `src/client/Sway.client.luau` (new) | V8, V9, V10 | SFX search list: candidate ids per row into a scratch table in `docs/detail-log.md` |
| S8 | **VFX core.** Pools, four element hits, strong and weak, place flash, unit ring, upgrade, sell, oni death with `Dying`, `Sold`, `Leaked` | `src/client/Fx.client.luau`, `src/client/FxPool.luau` (new), `src/server/Match/Enemies.luau`, `Towers.luau` (attributes and delays only) | X1 for these rows, X2, X4 | none |
| S9 | **VFX set pieces and tiers.** Portal, spawn, boss preview, arrival, death, gate hit, break, rebuild, fortify, shrine hit, chevrons. Low detail and Reduce motion switches | `src/client/Fx.client.luau`, `Gates.client.luau`, `Banners.client.luau` | X1 complete, X3, X5, X6 | none |
| S10 | **SFX.** Search and insert, `Sounds.luau`, audio module, groups, sliders, play counter hook | `src/shared/Sounds.luau`, `src/client/Audio.client.luau`, `src/client/Fx.client.luau` (calls), `src/ui/panels/Settings.luau` (sliders), `docs/detail-log.md` | A1 to A5 | none |
| S11 | **Performance.** `stress` command, `perf` sampler, oni cap, fixes from 7.4 as needed | `src/server/Dev/Checks.luau`, `src/client/Dev/Client.client.luau`, `src/shared/Config.luau` (`PERF`), `src/server/Match/Waves.luau` (cap) | F1 to F6 | Catalog search: fill the candidate table for S12 |
| S12 | **Catalog shortlist.** Try on in Studio, capture, write the doc. Nothing committed to `Looks.luau` | `docs/design/catalog-shortlist.md`, `art/catalog-shortlist/` | 5.3 output check | none |
| S13 | **Acceptance.** T19, T20, F7, every test in section 8. Results and screenshots into `docs/testing.md` and `docs/testing/m3/`. Owner list into `waiting-on-you.md` | `docs/testing.md`, `docs/waiting-on-you.md`, `docs/detail-log.md` | all of section 8 recorded | none |

Notes for the builder:

- `Deploy.client.luau` is touched in S2, S3 and S4. `Fx.client.luau` in S8, S9 and S10. Keep those in order.
- S5 to S7 change how the game looks in every earlier screenshot. Re-capture T1 after S7.
- Screenshots go to `docs/testing/m3/` named `<test id>_<device>.jpg`.
- New ideas go to `docs/ideas.md`, not into a slice [R4].

---

## 12. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default in this spec |
|---|---|---|
| 1 | Fixed move stick, or Roblox's dynamic stick? | fixed (M3-1) |
| 2 | Should touch players be able to turn a unit before placing? | no (M3-2) |
| 3 | After a successful PLACE, keep the same card armed for another one? | no. Placing ends, as in Aether [R6] |
| 4 | Is a cap of 60 oni alive acceptable in 4 player matches? | yes (M3-6) |
| 5 | May rocks and trees block unit spots? | yes (M3-5) |
| 6 | Low detail on by default on small phones? | yes (M3-11) |
| 7 | Keep the jump button in a match? | yes, stock |
| 8 | Is free Creator Store audio from creators other than Roblox acceptable? | yes if free and usable in any experience. Roblox-made is preferred |
| 9 | Should the hero's stock Roblox face stay until catalog approval? | yes |
| 10 | Portrait phones | not supported. Landscape only (D3) |

---

## 13. Ideas for later

Out of M3 scope. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| Haptic taps on place, upgrade and gate break (`HapticEffect`) | cheap feel on phones [R10] |
| Drag the ghost with the finger, with the ghost offset above the thumb | faster fine placement, if the camera conflict is solved |
| Keep the card armed after a place ("multi place" toggle) | faster openings on touch |
| Two-player tests through `StudioTestService` (up to 8 simulated clients) | could close the M2 multi-client item on the owner's list, if the MCP can drive it [R19] |
| Client-owned oni models: the server sends path distance and speed, the client moves the rig | removes per-frame replication of up to 1,850 parts. The biggest phone win if F1 is tight |
| Merge static dressing into a few unioned or mesh pieces | fewer draw calls. Needs an upload or CSG checks |
| Instance streaming with SLIM avatars | helps bigger maps in M6 [R22] |
| Auto quality: drop to Low detail when FPS stays under 30 for 5 s | self-healing on weak phones |
| Move input to the Input Action System | one place for keys, touch buttons and a future gamepad [R10] |
| Gamepad layout | consoles and handhelds |
| A "focus gate" camera button that glides to the gate under attack | phones see less of the map |
| Minimap strip of the lane with oni dots | same reason |
| Colour-blind check of the four element marks on a phone capture | marks are shape plus colour, but small |
| Save Settings per player | needs M4 DataStore |
| Network Simulator pass (latency on place and pad pay) | mobile networks [R16] |
| Stats overlay in Settings for testers | makes owner phone reports exact |
