# UI v2 spec: Aether's richness and motion, our own look

Status: spec, owner approved 2026-12-12 (Path A, section 7). Decisions U2-1 to U2-8 are in section 12 and in `docs/decisions.md`. This extends `docs/design/ui-system.md` (the Ink and Seal kit): it keeps that kit's identity and replaces its "code-drawn only, no uploaded images" scope.

Written in the side chat from the Aether frames and logs, our UI code and captures, and the Roblox docs. No code changed.

The owner's ask: "It doesn't animate at all. It's pretty pixelated, not detailed. I want something almost exactly like Aether, but our own version."

## 1. Verdict

- **Layout is already close.** Our match HUD, hotbar, manage panel and results panel copy Aether's structure almost box for box (compare `docs/testing/m3/m2-desk-a24-manage-panel.jpg` with `docs/aether/frames/v2_0075_upgrade_panel.jpg`, and `docs/testing/m3/m2-desk-a20-won.jpg` with `docs/aether/frames/v1b_1058_results_final.jpg`). Layout is not the gap.
- **The gap is surface and motion.** Aether's surfaces are painted: raster icons with shading, patterned fills, glossy buttons, a slanted header ribbon with streaks. Ours are flat fills and icons built from rotated bars.
- **The pixelated feel** comes from the code-drawn icons (`src/ui/Marks.luau:1`: each icon is 2 to 6 rotated Frames on a 24-unit grid) and the flat fills, not from the fonts. Our fonts are fine: Luckiest Guy and Fredoka One with an ink stroke (`src/ui/Tokens.luau:61-62`, `src/client/core/Ui.luau:240`).
- **Motion is missing where Aether spends it:** panel opens, tile pop-ins, button presses and counters. The lobby belt, the lobby HUD and the Ninjas panel have zero tweens. No file uses springs. Panels appear by `Visible = true` (95 sites in `src/ui` and `src/client/lobby`).
- **The main lever** is a small motion module with named springs plus a painted asset kit of about 40 images. Both are cheap compared to M6. Neither needs a new UI framework.

## 2. What makes Aether's UI read as rich

From the frames, ranked by impact:

1. **Painted raster icons.** The lobby tiles (helmet, cart, scroll, anvil, book, shield), the currency (coin, crystal, moon), the rewards (coin, XP scroll) and the crafting items are all painted images with a highlight, a core shadow and a dark rim (`v1b_0547_lobby_hud.jpg`, `v1b_1058_results_final.jpg`, `v1a_0359_crafting.jpg`). This is the biggest single difference.
2. **Patterned fills everywhere.** There are halftone dots and diagonal speed streaks in the header ribbon, a faint sparkle pattern inside the lobby tiles, a dot grid on the results side pane, and a shuriken and cloud pattern in the empty hotbar slots (`v2_0018_towers_panel.jpg`, `v1b_1058_results_final.jpg`).
3. **A header ribbon on every panel.** It's a slanted parallelogram that breaks out of the panel's top-left corner, with a coloured gradient per panel (purple Towers, gold Crafting, pink Shop), white slash streaks, an icon, and a big white title (`v1a_0139_summon_panel.jpg`, `v1a_0359_crafting.jpg`, `v1a_0257_shop.jpg`).
4. **Glossy buttons.** Each has a two-tone vertical gradient, a lighter top band and an icon inside (the coin on Summon, the Robux mark on Buy) (`v1a_0139_summon_panel.jpg`, `v1a_0257_shop.jpg`).
5. **Rarity cards.** The item tile has a coloured gradient frame per rarity, a patterned backdrop, a count tag at top left, an info "i" badge at top right, and a name at the bottom with an outline (`v1a_0359_crafting.jpg`).
6. **3D renders in panels.** Big character renders sit on a teal halftone backdrop (`v2_0018_towers_panel.jpg`). The summon shows three rendered units (`v1a_0139_summon_panel.jpg`).
7. **Stat pills.** Each has an icon, a colour block and a big number (`v2_0018_towers_panel.jpg`).
8. **A glossy red circle close button** with a white X and speed lines (every panel).
9. **Background blur** behind open panels, with the bottom HUD hidden (`docs/aether/v1a-log.md:83`).
10. **Constant small motion**: tiles pop in after the panel, counters tick, glints and banners animate (section 5).

## 3. Our UI today

| Area | How it's built | Motion today |
|---|---|---|
| Helpers | `src/client/core/Ui.luau`: `Ui.new`, `Ui.text` (stroke 1.6 or 2.5 by size, line 240), `Ui.button` (line 246), `Ui.gradient` (221), `Ui.place` regular and compact (137) | none in the helper |
| Icons | `src/ui/Marks.luau`: code-drawn from rotated bars and circles. Fire, Wind, Earth, Water, Oni, Gate and the trait marks | none |
| Coin, oni and reward icons | a yellow circle with a ring for the coin; the oni reward is a kanji on a red square (`m2-desk-a20-won.jpg`) | none |
| Lobby belt | `src/ui/Belt.luau`: flat tiles, 6 entries, 3 disabled until M6 and M7 | 0 tweens |
| Lobby HUD | `src/client/lobby/LobbyHud.client.luau` | 0 tweens |
| Ninjas panel | `src/ui/panels/Ninjas.luau` | 0 tweens, 4 gradients |
| Recruit and reveal | `src/ui/panels/Recruit.luau`, `RecruitReveal.luau` | 2 tweens each |
| Mission | `src/ui/panels/Mission.luau:510` `openScreen`, `:540` `closeScreen` | 3 tweens, the only panel that opens with motion |
| Match HUD | `src/client/match/Hud.client.luau` | 14 tweens (bars, toasts) |
| Banners | `src/client/match/Banners.client.luau` | 12 tweens |
| Hotbar and manage panel | `src/client/match/Deploy.client.luau` | 2 tweens |
| Images | none. No `rbxassetid` image in `src/` outside sounds and animations | |
| Springs | none anywhere | |

Captures: `docs/testing/m3/t1-desk-hd.jpg` (match HUD), `m2-desk-a24-manage-panel.jpg`, `m2-desk-a20-won.jpg`, `t2-desk-settings.jpg`, `art/m6/u7-mission-hard-compact.jpg`.

## 4. Gap table

| Component | Aether | Ours today | v2 target (ours) | Method |
|---|---|---|---|---|
| Icons | painted raster, shaded, rimmed | rotated-bar marks | painted icon set in our ink-and-lacquer style, 256 px source | images (owner uploads), fallback: 3D part icons in ViewportFrames |
| Panel frame | black, thin coloured outline, drop shadow | black, coloured outline | lacquer black with a brass inner rim, a soft shadow, a faint washi texture | 9-slice image, fallback: primitives |
| Panel header | slanted ribbon, halftone, white streaks | plain title text (`t2-desk-settings.jpg`) | a hanging lacquer plaque, or a brush-stroke banner with a red hanko seal holding the icon | 1 image per colour, fallback: primitives plus gradient |
| Close button | glossy red circle, white X, speed lines | flat red circle, glyph X | a vermilion hanko seal stamp with an ink X; it presses in like a stamp | image, fallback: primitives |
| Buttons | two-tone gradient, gloss band, icon inside | flat fills with an outline | lacquer gradient, gold edge, a gloss band, an icon slot | primitives (UIGradient and a gloss Frame), no upload needed |
| Hotbar card | patterned bg, portrait, level tag with slashes, rarity, name, cost | dark flat card, element mark, portrait | element-tinted washi backdrop, a seigaiha wave pattern (not Aether's clouds), a brass level tab, and a painted element badge | tile image plus primitives |
| Empty slot | shuriken and cloud pattern | flat grey | a faint kamon crest of the slot number | 1 image |
| Item tile | rarity gradient frame, pattern, count tag, "i" badge | n/a yet (Forge is M6) | the same anatomy in our frame shape (cut corners like a wooden tag) | primitives plus pattern image |
| Stat pills | icon, colour block, number | coloured bars with text (`m2-desk-a24-manage-panel.jpg`) | keep the bars, add painted stat icons | icons |
| Currency row | painted coin and gem, dark fade band | yellow circle, number | painted koban (oval gold coin with a hole) and jade | icons |
| Lobby menu | 8 big painted tiles, 2 columns | bottom belt of flat tiles | keep the belt (the owner chose its layout), with painted icons and a rarity-style frame per tile | icons plus primitives |
| Backdrop | blur on, HUD hidden | none found | BlurEffect 0 to 12 on open, the bottom HUD hides | Lighting BlurEffect |
| Results | red diagonal wipe, white pop | static panel | ink-brush wipe left to right, then rows stamp in | primitives |

## 5. Motion spec

All UI motion goes through one module. Use the `spr` library: MIT, a single ModuleScript, `spr.target(obj, dampingRatio, frequency, props)`, which handles UDim2, Color3 and numbers and is interruptible by design ([spr](https://www.github.com/Fraktality/spr), [DevForum](https://devforum.roblox.com/t/spring-driven-motion-spr/714728)). Vendor the file into `src/shared/vendor/spr.luau`; no Wally. Note: one source says recent spr versions changed how they handle Position and Size, so test UDim2 targets on the version we vendor before building on them.

**Presets.** These come from the owner's bubblyui standard (`~/.claude/skills/bubblyui/SKILL.md`, presets table), converted for spr with mass 1: frequency = √stiffness / 2π. They go in `src/shared/Config.luau` as `UI_MOTION`.

| Preset | Use | Ratio | Frequency (Hz) | Looks done |
|---|---|---|---|---|
| morph | a panel opening from its belt tile or button | 0.82 | 2.17 | 225 ms |
| settle | a panel resizing, a tab swap | 0.88 | 2.47 | 214 ms |
| rise | rows and tiles entering | 0.80 | 2.60 | 183 ms |
| pop | a pressed button springing back from 0.96 | 0.50 | 4.50 | 76 ms |
| stamp | badges, NEW tags, seals, reward tiles from 0.3 | 0.50 | 3.37 | 101 ms |
| hop | a portrait or unit reacting | 0.55 | 2.68 | 133 ms |
| cheer | victory, a Legendary reveal | 0.50 | 2.53 | 134 ms |

Exits are tweens, not springs: `exit` 160 ms ease-in, `dismiss` 180 ms ease-in (bubblyui rule 3).

**Interactions,** with Aether's measured numbers for reference:

| Interaction | Aether measured | Our v2 |
|---|---|---|
| Panel open | 230 to 300 ms, starts +50 px x, +52 px y, 1.05 scale, near-critical (`v1a-log.md:146`) | `morph` from the tile that opened it, scale 0.92 to 1, blur 0 to 12 |
| Shop-style panel | 500 ms, -3 to -4 deg tilt, 20% overshoot (`v1a-log.md:148`) | Market (M7) only: `morph` plus a tilt from -3 deg, in ratio 0.6 |
| Tiles after open | scale 0.2 to 1 in ~170 ms, 70 ms after the panel (`v1a-log.md:147`) | `rise`, 30 ms stagger, cap 12 tiles, the rest instant |
| Rows in a panel | rows stagger (`v1b-log.md:42`) | `rise`, 40 ms stagger |
| Panel close | instant cut, blur relaxes 200 to 300 ms (`v1a-log.md:83`) | `dismiss` 180 ms fade and 0.96 scale, blur out 200 ms |
| Button press | soft click, ~60 ms | down to 0.96 on press, `pop` back on release |
| Counters | cash ticks in 170 to 230 ms (`v1b-log.md:63`, `:76`) | coins, koban and XP count up over 200 ms, with a `stamp` on the icon |
| Unit panel in match | fade and slide 170 ms (`v1b-log.md:69`) | `rise` from the hotbar side |
| Vote pill gone | 100 ms drop and fade (`v1b-log.md:66`) | `exit` 120 ms, 8 px drop |
| Results | white pop tilted, settles 170 ms, red stripe wipe 300 ms (`v1b-log.md:78-80`) | ink wipe 300 ms, panel `morph`, reward tiles `stamp` with 60 ms stagger |
| HUD after loading | fade up ~250 ms, slight stagger (`v1a-log.md:139`) | `rise` 250 ms, belt tiles 30 ms stagger |
| Idle | glints on rare items, shine on buttons | a shine sweep on the primary button every 4 s (UIGradient Offset), and a glint on Epic and Legendary tiles |

With Reduce motion on (bubblyui rule 21): fades of 150 to 200 ms only. No scale, slide, stagger, tilt, shine or glint. The setting already exists (`Ui.reducedMotion`, `Ui.luau:179`).

## 6. Sharpness ("pixelated")

1. Replace every `Marks.luau` icon with an image. Keep `Marks` only as the fallback while an image is loading.
2. Paint the source images at 256 px for icons and 512 px for 9-slice frames, and display them at their size or smaller. Roblox downscales uploads past 1024 px ([DevForum](https://devforum.roblox.com/t/why-is-the-max-image-resolution-1024x1024/1679078)). Leave `ResampleMode` on Default, so smooth art stays smooth. Pixelated is only for pixel art.
3. Frames and plates use 9-slice (`ScaleType.Slice` and `SliceCenter`) so the corners stay crisp at every size ([9-slice guide](https://create.roblox.com/docs/en-us/ui/9-slice), [ImageLabel](https://create.roblox.com/docs/en-us/reference/engine/classes/ImageLabel)).
4. Text strokes scale with text size: 1.6 under 24 px, 2.5 at or above (already in `Ui.text`). Add 3.0 above 40 px for titles.
5. Avoid CanvasGroup for whole panels. Reports describe blank or black groups and low-quality renders on some phones ([DevForum](https://devforum.roblox.com/t/canvasgroup-not-being-rendered-in-mobile-devices/4040119), [DevForum](https://devforum.roblox.com/t/canvasgroup-makes-its-content-low-quality-at-certain-sizes-and-graphics-level-3-or-below/2946471)). Fade panels by tweening each child's transparency through one helper instead.

## 7. Assets: how we get the painted look

**Path A, recommended: we make the images, you upload them.**
- About 40 PNGs:
  - icons: 4 elements, coin, koban, jade, XP scroll, oni, gate, 6 belt tiles, 8 stats and traits, 6 Forge materials
  - frames and patterns: 3 panel frames (9-slice), 5 header plates, 4 rarity tile frames, 2 patterns, the close seal and the gloss band
- We paint them ourselves as original art in our style. They're drawn as vectors (SVG) and rendered to PNG with a script, so they're consistent and easy to recolour. No Blender.
- You upload them. That's outward-facing, so it goes in `docs/waiting-on-you.md` with a one-step guide. Studio's Asset Manager bulk import takes the folder in one go. Then we paste the ids into one `src/shared/UiAssets.luau` table.

**Path B: no uploads, fallback.**
- Icons are small 3D objects built from parts and shown in ViewportFrames. They get real shading, which the flat marks don't.
- Patterns become UIGradients and a few thin Frames.
- This ships with zero uploads, but it looks less painted than Path A and costs a ViewportFrame render per icon. Cap the visible ViewportFrames on phones.

**EditableImage,** drawing images at runtime, is possible but not recommended for v1. It's still beta, has a per-device memory budget, and creation can return nil on low-memory phones ([EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage.md), [DevForum](https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293)).

## 8. Stack

Keep the plain `Ui.luau` instances. Add:
- `src/client/core/Motion.luau`: the presets, plus `Motion.open`, `close`, `press`, `stagger`, `count` and `shine`, with Reduce motion built in
- `src/shared/vendor/spr.luau`
- `src/shared/UiAssets.luau`: image ids, falling back to `Marks`

Why not React-lua now:
- Three panels work today.
- A builder is mid-M6 in `src/ui/panels`.
- The motion gap is solved by springs, not by a framework.

Revisit before the M7 panels (Market, Orders, Clan) if panel state bugs keep showing up.

## 9. Our own identity, so it's ours and not a copy

**Match:**
- Aether's density
- its gloss
- its pop-in rhythm
- its blur
- its rarity colours as a convention (green, blue, purple, gold)

**Change:**
- Header: a lacquer plaque or an ink-brush banner with a hanko seal, not Aether's slanted halftone ribbon with streaks.
- Patterns: seigaiha waves, asanoha, and paper grain, not halftone dots, sparkles, shurikens or cloud swirls.
- Close button: a seal stamp, not a glossy circle with speed lines.
- Icon style: ink outline, lacquer and brass, with our own subjects (koban, jade, scroll, torii, kunai).
- Wipes: ink brush strokes, not red diagonal stripes.
- Names: ours.

**Watch:** our results and manage panels already copy Aether's layout box for box. Keep the function, but restyle them with the parts above so they don't read as a reskin.

## 10. Build slices (for the builder, after M6 or alongside it outside `src/ui/panels`)

| # | Slice | Files | Check |
|---|---|---|---|
| UI1 | Motion module, spr vendored, presets in Config, Reduce motion | `core/Motion.luau`, `vendor/spr.luau`, `Config.luau` | unit test: every preset converges; Reduce motion gives fades only |
| UI2 | Wire motion: panel open and close, press, stagger, counters, blur. Belt, lobby HUD, Ninjas, Recruit, Mission, results, manage panel, vote pill | the listed files, one commit each | capture next to the matching Aether frame; 44 px at 667x375 unchanged |
| UI3 | Primitive surface pass: gloss buttons, lacquer plates, header plates, seal close, shine sweep | `Ui.luau`, `Tokens.luau` | before and after captures |
| UI4 | Art kit: paint the ~40 SVGs, render the PNGs, write the upload guide | `art/ui-kit/`, a render script, `waiting-on-you.md` | contact sheet for owner sign-off |
| UI5 | `UiAssets` wiring with `Marks` fallback (works before and after upload) | `UiAssets.luau`, icon call sites | runs with ids 0 and with real ids |
| UI6 | Patterns and tile frames on hotbar, empty slots, item tiles, currency | `Deploy.client.luau`, `Belt.luau`, `Hud.client.luau` | phone capture, draw-call delta under 10% |

UI1 and UI3 don't touch `src/ui/panels`, so they can run beside M6 S10 to S13. UI2 for the panels waits until the Forge panel (S12) lands.

## 11. Owner questions

1. Path A (you upload about 40 images once) or Path B (no uploads, less painted)? **Decided 2026-12-12: Path A.** An agent paints the images; the owner signs off a contact sheet, then uploads them in Studio. B ships first so nothing waits on the upload.
2. Header style: a lacquer plaque with a hanko seal, or an ink-brush banner? Recommended: the plaque. It reads cleaner on phones.
3. Panel open: the soft Aether open on every panel, or a stronger tilted entry like Aether's Shop on the Market only? Recommended: soft everywhere, tilted on the Market.
4. Approve the identity rules in section 9, or name what should stay closer to Aether?

Questions 2 to 4 are open. Until the owner answers, build with the recommended defaults.

## 12. Decisions

| Id | Decision | By | Why |
|---|---|---|---|
| U2-1 | UI v2 goal: match Aether's richness, density and motion feel, with our own Ink and Seal identity (`ui-system.md`). Layout stays as built | Owner | "almost exactly like Aether... but our own version" |
| U2-2 | Path A for art. An agent paints about 40 original images as SVG and renders them to PNG in `art/ui-kit/`. The owner signs off one contact sheet, then uploads the folder (Studio Asset Manager, Bulk Import) and sends the ids. Agents never upload. An Open Cloud key with asset upload rights is the owner's alternative | Owner | owner chose agent-made images plus their upload, 2026-12-12 |
| U2-3 | Path B ships first: primitive surfaces and the `Marks` fallback, so nothing waits on the upload. `UiAssets.luau` swaps in each image when its id is set | Owner | same answer; no blocking on uploads |
| U2-4 | Replaces `ui-system.md`'s "code-drawn only, no uploaded images" scope, for UI only | Owner | follows from U2-2 |
| U2-5 | All UI motion goes through `src/client/core/Motion.luau` on a vendored `spr` (MIT), with the bubblyui presets in `Config.UI_MOTION` (section 5). Exits are tweens. Reduce motion gives fades of 150 to 200 ms only | Auto | section 5; bubblyui rules 3 and 21 |
| U2-6 | Stay on plain `Ui.luau` instances. No React-lua or Fusion in v2; revisit before the M7 panels | Auto | section 8 |
| U2-7 | No CanvasGroup for whole panels. Fade children through one helper | Auto | section 6.5, mobile reports |
| U2-8 | Source sizes: icons 256 px, 9-slice frames 512 px, never above 1024 px. ResampleMode Default | Auto | section 6 |

## Sources

- Aether frames: `docs/aether/frames/` (files named above). Motion logs: `docs/aether/v1a-log.md`, `v1b-log.md`.
- Ours: the files and captures named in section 3.
- [Roblox 9-slice guide](https://create.roblox.com/docs/en-us/ui/9-slice), [ImageLabel](https://create.roblox.com/docs/en-us/reference/engine/classes/ImageLabel), [ScaleType](https://create.roblox.com/docs/reference/engine/enums/ScaleType.md), [CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup.md), [EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage.md).
- [spr on GitHub](https://www.github.com/Fraktality/spr), [spr on the DevForum](https://devforum.roblox.com/t/spring-driven-motion-spr/714728).
- [Max image resolution thread](https://devforum.roblox.com/t/why-is-the-max-image-resolution-1024x1024/1679078), [CanvasGroup on mobile](https://devforum.roblox.com/t/canvasgroup-not-being-rendered-in-mobile-devices/4040119), [CanvasGroup quality](https://devforum.roblox.com/t/canvasgroup-makes-its-content-low-quality-at-certain-sizes-and-graphics-level-3-or-below/2946471), [EditableImage beta](https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293).
- The owner's motion standard: `C:/Users/keaton/.claude/skills/bubblyui/SKILL.md`.
