# Shadow Clan Defense: UI system

Status: design spec, 2026-12-11. Owner: Designer. Builders read section 7 first.
Scope: every screen through M7. Code-drawn only (Frames, UICorner, UIStroke, UIGradient, text). No uploaded images yet.
Update 2026-12-12: `ui-v2-gap-report.md` (U2-1 to U2-8) extends this kit. It allows owner-uploaded images (Path A) and adds spring motion; this kit's identity stays.

Kit name: **Ink and Seal**. The feel is Aether's (dark panels, chunky stroked type, bright block buttons, red/yellow/blue stat chips, toasts, stripe wipe). The specifics are ours (brush banners, seal stamps, hanging-scroll panels, element marks, a bottom belt instead of a side grid).

Reference ids like [R4] point to section 0. Every major choice cites what it is grounded in.

---

## 0. References

How to read: the first frame in each Aether row was opened for this spec. The other frames in the row are covered by the teardown text [R1].

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/04-aether-teardown.md` | All measured timings and sizes: panel 74% x 74%, open 270 ms, close 1 frame, toast 2.9 s, cash ease 170 to 230 ms, results beat |
| R2 | `docs/aether/frames/v2_0003_lobby_hud.jpg`, `v1b_0547_lobby_hud.jpg`, `v1a_0010_lobby_hud.jpg` | Lobby HUD to differ from: 2x4 left tile grid, currency row, 5-slot hotbar, XP bar, quest tracker |
| R3 | `docs/aether/frames/v2_0018_towers_panel.jpg`, `v1a_0206_towers_list.jpg`, `v1a_0233_towers_detail.jpg` | Roster panel to differ from: grid left, detail right, tool column, 3 stat chips, EQUIP |
| R4 | `docs/aether/frames/v2_0046_vote_start_hud.jpg`, `v1b_0657_match_hud_prewave.jpg`, `v2_0211_skip_wave_vote.jpg`, `v1b_0742_skip_wave_pill.jpg` | Match HUD: top HP bar, wave line, timer, vote card, cash above hotbar |
| R5 | `docs/aether/frames/v2_0053_place_ghost_menu.jpg`, `v1b_0658_placement_ghost.jpg`, `v1b_0702_placement_invalid_red.jpg`, `v2_0236_invalid_placement_red.jpg` | Placement: ghost, dashed ring, Place / Rotate / Cancel menu, red invalid state |
| R6 | `docs/aether/frames/v2_0075_upgrade_panel.jpg`, `v1b_0950_unit_panel_upgrade.jpg` | Manage panel: left anchor, before > after rows, upgrade, target, sell, count |
| R7 | `docs/aether/frames/v2_0410_results_final.jpg`, `v2_0408_results_wipe.jpg`, `v1b_1056_defeat_panel_white.jpg` to `v1b_1058_results_final.jpg` | Results beat and the layout to differ from |
| R8 | `docs/aether/frames/v2_0031_party_select.jpg`, `v1b_0535_party_raid.jpg`, `v1b_0537_party_invite_popup.jpg` | Party screen content: mode, map, difficulty, reward, players, start |
| R9 | `docs/aether/frames/v1a_0257_shop.jpg`, `v1b_0608_dreamite_shop.jpg` | Shop content and its springy open |
| R10 | `docs/aether/frames/v1a_0325_quest.jpg` | Quest list, reward tiles, claim flow |
| R11 | `docs/aether/frames/v1a_0139_summon_panel.jpg`, `v1a_0141_summon_librarian.jpg`, `v1a_0144_summon_reveal.jpg` | Recruit content: featured units, 1x and 10x, pity text, reveal length |
| R12 | `docs/aether/frames/v2_0001_loading.jpg`, `v1a_0005_title_loading.jpg`, `v1b_0532_loading_logo.jpg` | Loading: logo, glint beat at +1.0 s, spinner, tip line |
| R13 | `docs/aether/frames/v3_0012_settings_visuals.jpg`, `v3_0004_settings_open_midway.jpg`, `v3_0020_settings_audio.jpg` | Settings content and cascade open |
| R14 | `docs/aether/frames/v1a_0359_crafting.jpg` | Crafting content: tabs, item grid, ingredient strip, quantity stepper |
| R15 | `docs/aether/frames/v2_0141_drop_toast.jpg`, `v2_0186_hit_numbers.jpg`, `v2_0403_boss_necromancer.jpg`, `v1b_0940_wave5_enemies_hp.jpg` | Toast strip, hit numbers, enemy HP bars and name plates (covered by R1 text) |
| R16 | `art/aether-match/final_match.png`, `art/aether-match/hud.py` | The owner-loved mockup: fonts (Luckiest Guy, Fredoka), gate badge, chip rows, cash pill, card anatomy, sizes at 1920 px |
| R17 | `art/aether-match/final_lobby_panel.png` | The roster mock that mirrored Aether. Used as the "do not ship this layout" baseline |
| R18 | `src/client/Ui.luau`, `src/client/Hud.client.luau`, `src/client/Deploy.client.luau` | Owner-approved M1 values: colours, fonts, button press, toast, results timings, panel sizes |
| R19 | `docs/02-interview.md`, `docs/decisions.md`, `docs/06-autonomous-plan.md` | Tone, element wheel, co-op rules, D2, D7, D8, A2, standing rules |

### Roblox platform guidance

| Id | Source | What it informed |
|---|---|---|
| R20 | https://create.roblox.com/docs/production/game-design/ui-ux-design | Hierarchy of information, minimal mobile HUD, consistent close button, grey disabled, red price when short, one colour per meaning, buttons in containers with a 3D lip, animation in moderation, write a style guide |
| R21 | https://create.roblox.com/docs/ui/on-screen-containers | `ScreenInsets` default `CoreUISafeInsets` for interactive UI, `DisplayOrder` layering, `ResetOnSpawn` |
| R22 | https://devforum.roblox.com/t/notched-screen-support-full-release/2074324 | `None` for full-screen backgrounds, `DeviceSafeInsets`, `ClipToDeviceSafeArea = false` for UI that animates on and off screen, `IgnoreGuiInset` mapping |
| R23 | https://create.roblox.com/docs/reference/engine/classes/GuiService | `TopbarInset`, `GetGuiInset()`, `ReducedMotionEnabled`, `PreferredTransparency`, `PreferredTextSize`, `ViewportDisplaySize` exist |
| R24 | https://create.roblox.com/docs/reference/engine/classes/UserInputService | `PreferredInput` (Touch, Gamepad, KeyboardAndMouse) exists and fires a changed signal |
| R25 | https://create.roblox.com/docs/reference/engine/classes/UIStroke | `StrokeSizingMode` (FixedSize, ScaledSize) and `BorderStrokePosition` exist |
| R26 | https://devforum.roblox.com/t/can-i-change-the-mobile-jump-ui-size-or-move-its-position-if-so-how/2535239 and https://devforum.roblox.com/t/the-correct-way-to-design-mobile-buttons/2494558 (read through search summaries) | Roblox touch controls have two presets. The switch is at 500 px on a screen dimension. Jump button is 70 px on small screens and 120 px otherwise. Read the live jump button from PlayerGui instead of hardcoding |

### Other games and pattern libraries

| Id | Source | What it informed |
|---|---|---|
| R27 | https://www.creation.dev/blog/roblox-ui-design-best-practices | 44 px minimum touch target, actions at bottom centre, persistent stats in top corners, at most five persistent HUD elements, one menu open at a time, transitions 0.2 to 0.3 s, press 0.1 s, number count about 0.5 s, hover needs a touch alternative |
| R28 | Tower Defense Simulator "How to Play" wiki, https://breezewiki.discard.no/tds/wiki/How_to_Play (text, via search summary; the page blocked direct fetch) | Five loadout slots is the genre norm. A Play button sits with the loadout in the lobby. Party members show beside it |
| R29 | https://www.gamezebo.com/walkthroughs/anime-defenders-pity-guide/ (text) | Pity progress is shown on the recruit screen under the featured units. Banner rotates on a timer |
| R30 | https://allthings.how/anime-vanguards-on-roblox-how-to-get-and-equip-units/ (text) | A direct Play button in the lobby HUD is common in the genre, beside walking to zones |
| R31 | Mobbin, Gojek daily rewards: https://mobbin.com/screens/69636218-21de-476d-94c2-34cf28b68889 | 7-day strip, today outlined, one Claim button |
| R32 | Mobbin, Trust Wallet daily check-in: https://mobbin.com/screens/290ce671-8b39-4ce0-aa74-d94126b0127b | Check-in as linked dots with a count "1/7", and a "back in" countdown on the disabled button |
| R33 | Mobbin, stoic badges list: https://mobbin.com/screens/cdac23ad-0402-4063-adf0-619120f32867 | List row anatomy: icon, title, one line of help, "n/m" with a thin bar on the right |
| R34 | Mobbin, BitePal shop: https://mobbin.com/screens/3e7ff7e7-6f80-423d-b078-db43ac597b69 | Shop grid: 3 columns, icon tabs with a badge dot, price pill on each tile, balance top right |
| R35 | Mobbin, Discord shop: https://mobbin.com/screens/2303daaa-ed28-4def-81a6-ba306082c834 | Balance pill in the shop header. Section banners above horizontal card rows |
| R36 | Mobbin, AllTrails stamps: https://mobbin.com/screens/81ec75c8-b268-47ff-af3c-13294ff1fd5f | Stamp collection: earned stamps in colour, unearned in grey, count in the header |
| R37 | Mobbin, Discord voice settings: https://mobbin.com/screens/36de31de-20b3-4f44-bba5-fc28136239b4 | Settings as one scrolling list with section headers, toggles right aligned, one line of help under a control |

### Gaps

- No usable screenshots were found for Tower Defense Simulator, All Star Tower Defense, Anime Defenders, Pet Simulator 99 or Blox Fruits. Fandom pages refused automated fetch. Only text guides were read (R28 to R30). Nothing in this spec leans on a layout from those games.
- Roblox publishes no thumb-zone or touch-size numbers (R20 has none). The 44 px floor comes from R27 and the project plan (R19). Thumb reserves in section 5 come from R26 plus the stock control positions, and must be checked in the device emulator.
- Mobbin has apps, not Roblox games. Its screens ground list, shop, streak and settings patterns only.

---

## 1. Identity

### 1.1 Units and scaling

All sizes in this document are **du** (design units). One root `UIScale` per layer converts du to pixels.

| Mode | When | Scale `s` | Canvas you can count on |
|---|---|---|---|
| Regular | shorter screen side is 500 px or more | `clamp(min(vw/1280, vh/720), smin, 2)`. `smin` is 0.88 on touch, 0.6 otherwise | 1160 x 650 du |
| Compact | shorter screen side is under 500 px | `clamp(min(vh/420, vw/740), 0.8, 1.1)` | 720 x 340 du below the top bar |

- 1920x1080 gives `s = 1.5`. The M1 gate bar (480 du) becomes 720 px, which matches the mockup's 730 px [R16].
- 667x375 gives `s = 0.893`. A 50 du control is 44.6 px.
- The 500 px switch is the same line Roblox uses for its own touch control presets [R26].
- M1 offsets are already du. Nothing approved changes size at 1280x720 [R18].

Rule: **every tappable thing is at least 50 x 50 du**, or has an invisible 50 du hit pad [R27, R19].

### 1.2 Palette

Existing `Ui.luau` values stay as they are [R18]. New tokens are marked new.

| Token | RGB | Use |
|---|---|---|
| `INK` | 12, 12, 16 | text stroke, bar tracks, dark chips |
| `PANEL` | 18, 18, 22 | panel body base |
| `PANEL_HI` (new) | 30, 31, 42 | raised rows, tiles, unselected tabs |
| `PANEL_LO` (new) | 8, 8, 10 | inset boxes (already used raw in M1 results) |
| `LINE` | 70, 70, 80 | panel border, dividers |
| `STEEL` (new) | 150, 158, 178 | secondary icons, scroll rods, key caps |
| `STEEL_DK` (new) | 86, 92, 112 | rod shading, disabled marks |
| `WHITE` | 255, 255, 255 | primary text |
| `MUTE` (new) | 200, 200, 210 | secondary text (already used raw in M1) |
| `PAPER` (new) | 244, 236, 220 | selected tabs, seal marks, recruit scroll, wipe edge |
| `GOLD` | 255, 196, 48 | coins, cash, reward text |
| `LIME` | 120, 230, 40 | go, win, healthy |
| `RED` | 230, 40, 60 | danger, loss, cannot afford |
| `SEAL` (new) | 214, 48, 38 | seal stamps only (close button, badges, verdict) |
| `GREY` | 120, 120, 128 | disabled |
| `DIM` (new) | 0, 0, 0 at 0.45 transparency | backdrop behind panels |

Three working accents (lime go, red danger, gold reward) on neutrals, as R27 advises. Each colour keeps one meaning everywhere [R20].

**Button fills** (vertical gradient top to bottom, plus a lip colour under the face). Aether's fills are horizontal two-hue gradients [R3, R7]. Ours are one hue, vertical, with a hard lip [R16 `.btn-green` box shadow, R20 "highlights or shadows give a 3D feel"].

| Kind | Top | Bottom | Lip | Text |
|---|---|---|---|---|
| `go` | 150, 245, 40 | 60, 190, 20 | 24, 110, 16 | white |
| `gold` | 255, 222, 96 | 240, 150, 20 | 150, 84, 8 | white |
| `danger` | 250, 84, 72 | 196, 24, 44 | 112, 10, 28 | white |
| `steel` | 120, 128, 150 | 62, 68, 88 | 32, 35, 48 | white |
| `info` | 84, 150, 255 | 40, 84, 220 | 20, 44, 130 | white |
| `disabled` | 150, 150, 156 | 96, 96, 104 | 60, 60, 66 | 210, 210, 214 |

**Stat chips** (kept from M1 [R18], genre standard [R1 section 10]).

| Stat | Top | Bottom |
|---|---|---|
| Damage | 190, 40, 50 | 110, 20, 30 |
| Range | 190, 160, 30 | 110, 90, 10 |
| Cooldown | 40, 110, 200 | 20, 60, 120 |

**Health fills.**

| State | Top | Bottom |
|---|---|---|
| Healthy (over 50%) | 120, 240, 60 | 40, 170, 30 |
| Hurt (25 to 50%) | 255, 208, 64 | 214, 130, 16 |
| Critical (under 25%) | 255, 92, 92 | 196, 16, 30 |
| Oni | 255, 92, 92 | 196, 16, 30 |
| Clan XP | 96, 170, 255 | 44, 96, 230 |

**Category colours** (panel banner, belt seal, row spine). None repeats Aether's pairing except Forge, where fire is the natural read [R2].

| Panel | RGB | Aether's nearest panel and colour |
|---|---|---|
| Ninjas | 232, 52, 78 crimson | Towers, purple |
| Recruit | 48, 200, 220 spirit cyan | Summon, purple |
| Forge | 255, 120, 40 ember | Crafting, amber |
| Orders | 70, 210, 120 jade | Quests, yellow |
| Clan | 84, 120, 255 indigo | no match (Index is cyan, Battle Pass violet) |
| Market | 255, 196, 48 gold | Shop, magenta |
| Mission (party) | 160, 104, 255 violet | Party, green |
| Settings | 150, 158, 178 steel | Setting, grey |

**Element colours for UI.** World colours live in `Looks.Element`. These are brighter for dark panels [R19 wheel: Fire > Wind > Earth > Water > Fire].

| Element | Bright | Dark | World (`Looks`) |
|---|---|---|---|
| Fire | 255, 112, 48 | 178, 52, 20 | 226, 98, 42 |
| Wind | 60, 214, 170 | 18, 128, 104 | 52, 178, 150 |
| Earth | 232, 176, 62 | 148, 98, 22 | 201, 150, 52 |
| Water | 72, 150, 255 | 28, 78, 190 | 54, 118, 214 |
| Shade (reserved, not in the rules yet) | 170, 104, 255 | 92, 44, 176 | none |

**Rarity colours** (kept from M1 [R18]).

| Rarity | RGB | Pips |
|---|---|---|
| Common | 200, 200, 205 | 1 |
| Rare | 80, 150, 255 | 2 |
| Epic | 190, 90, 255 | 3 |
| Legendary | 255, 190, 40 | 4 |

Rule that keeps the two systems apart: **card border is the element. Rarity is pips plus the rarity word.** Aether borders by rarity [R3]. Elements decide every wave in our game, so they own the strongest channel [R19, R16].

Card frame treatment by rarity (no hue change): Common plain. Rare adds a 2-stop sheen on the portrait backing. Epic adds an inner line 3 du inside the border. Legendary adds a gold inner line and a slow sheen sweep (2.4 s loop, off under reduced motion).

### 1.3 Type

Fonts: `Enum.Font.LuckiestGuy` (display, caps) and `Enum.Font.FredokaOne` (body) [R16, R18]. `Enum.Font.GothamBlack` only for a glyph the other two lack. Two families, as R27 advises. Aether's display face is a rounded sans, so Luckiest Guy already separates our titles [R3].

| Token | Size du | Font | Use |
|---|---|---|---|
| `D1` | 48 | Luckiest | verdict stamp, boss name, loading title |
| `D2` | 34 | Luckiest | panel title, wave banner |
| `D3` | 26 | Luckiest | primary button, cash, unit name in detail |
| `D4` | 20 | Luckiest | small button, card name, chip value |
| `D5` | 15 | Luckiest | tags, section caps, tab labels |
| `B1` | 20 | Fredoka | wave line, toasts, timers |
| `B2` | 16 | Fredoka | body, row titles |
| `B3` | 13 | Fredoka | captions, card cost. Smallest size allowed |

No `TextScaled`. Long strings truncate with `TextTruncate = AtEnd`. If `GuiService.PreferredTextSize` is above Medium, add 2 du to B2 and B3 [R23].

### 1.4 Stroke rules

Text stroke is a `UIStroke`, colour `INK`, `LineJoinMode = Round` [R18].

| Text size du | Thickness du |
|---|---|
| 40 and up | 4 |
| 26 to 39 | 3 |
| 18 to 25 | 2.5 |
| 13 to 17 | 1.6 |

- Strokes must scale with the layer. Set `StrokeSizingMode = ScaledSize` if it behaves so in Studio. If not, the kit multiplies thickness by `s` and updates on resize [R25].
- Text on `PAPER` uses `INK` text and no stroke.
- Border strokes: panels 2 du `LINE`. Cards 2.5 du element colour. Buttons 2.5 du `INK`. Chips 2 du `INK`.

### 1.5 Radii and spacing

| Radius du | Use |
|---|---|
| 4 | bars, pips, tiny tags |
| 6 | seals |
| 8 | chips, tiles, rows, inputs |
| 10 | buttons |
| 14 | panels, cards, results |
| full | pills, coins, round icon buttons |

Spacing grid is 4 du. Steps: 4, 8, 12, 16, 24, 32. Panel padding 16 (compact 10). Gap between cards 8 to 10. Gap between rows 8.

### 1.6 Motifs (all code-drawn)

| Motif | Build | Where |
|---|---|---|
| **Brush banner** | Frame, rotation -3, category gradient (bright to 70% dark, left to right). Right end is a dry-brush tail: 3 bars, each a third of the height, lengths 100%, 88%, 72%, radius 4 on the right, last two at 0.25 transparency | panel headers, wave banner |
| **Seal** | Square, radius 6, rotation +5, fill `SEAL` or a category colour, 2 du `PAPER` inner line inset 3 du, a mark in `PAPER` | banner icon, close button, badges, verdict, "owned", daily stamps |
| **Hanging scroll** | Panel body plus two rods: bars 6 du tall, 12 du wider than the panel each side, `STEEL` to `STEEL_DK` gradient, full radius | every full panel, regular mode only |
| **Spine** | 4 du bar on the left edge in the category or element colour | list rows, toasts, tooltips |
| **Ink slash** | 3 bars at rotation -24, widths 120, 40, 16 du, `PAPER` 2 du leading edge | results wipe, curtain wipe |
| **Enso ring** | Circle, transparent fill, 8 du `PAPER` UIStroke with a UIGradient on the stroke fading to clear over 300 degrees. Rotate the gradient | loading spinner, ring fill on zone entry |
| **Pips** | Squares 6 du, rotation 45, radius 1 | rarity, vote count, squad size |
| **Clan strokes** | Decorative marks from 3 to 5 bars. Not text. See below | panel corners, empty slots, paper cards |

Clan strokes on a 24 du grid. Each bar is `x, y, w, h, rotation`, radius 2, `PAPER` at 0.85 transparency on dark, `INK` at 0.85 on paper.

| Mark | Bars |
|---|---|
| S1 | 4,3,16,3,0 / 11,3,3,18,0 / 5,12,14,3,-18 |
| S2 | 3,5,18,3,-8 / 3,12,18,3,-8 / 14,2,3,20,12 |
| S3 | 6,2,3,20,8 / 15,2,3,20,-8 / 4,18,16,3,0 / 8,9,8,3,0 |
| S4 | 3,3,18,3,0 / 3,3,3,18,0 / 9,10,12,3,-30 / 18,12,3,9,0 |

### 1.7 Marks (icons) for code-drawn UI

Built on a 24 du grid, scaled by the kit. One colour per mark. All marks share bar weight 3 to 4 and radius 2 so they read as one family [R20 "icons for related stats share shapes"].

**Elements.**

| Mark | Build |
|---|---|
| Fire | three tongues: centre bar 6x18 at (9,3); left bar 5x12 at (4,10) rotation -20; right bar 5x12 at (15,10) rotation +20. Radius 3 |
| Wind | three streaks: bars 18x4 at (3,3), 14x4 at (7,10), 10x4 at (2,17). Full radius |
| Earth | square 13x13 rotation 45 centred at (12,10), over a base bar 20x5 at (2,18) |
| Water | circle 14 at (5,9), plus a square 9x9 rotation 45 centred at (12,8) as the tip |
| Shade | circle 16 at (4,4), cut by a circle 13 at (9,2) in the background colour |

**Stats.** Aether uses a sword, a bow sight and a stopwatch [R3]. Ours:

| Mark | Build |
|---|---|
| Damage (kunai) | square 10x10 rotation 45 at (4,4), handle bar 4x12 rotation 45 from centre toward (19,19), ring 5 with 2 du stroke at the end |
| Range (rings) | circle 20 with 3 du stroke, dot 6 in the centre |
| Cooldown (hourglass) | bars 14x3 at (5,3) and (5,18), plus two bars 3x14 crossed at rotation +32 and -32 through the centre |

**Currency and progress.**

| Mark | Build |
|---|---|
| Match coin | existing `Ui.coin`: gold circle, lighter inner circle. Add a 5x5 `INK` square hole [R16] |
| Clan koban | rounded bar 14x22, radius 7, rotation 20, `GOLD`, two score lines 8x2 in 150,96,10 |
| Clan XP | square 12x12 rotation 45 in XP blue, 2 du `PAPER` inner square |

**Navigation and actions.**

| Mark | Build |
|---|---|
| Ninjas (hood) | circle 18 at (3,3), `INK` band 18x5 at (3,9) for the eye slit, two dots 3 in `PAPER` |
| Recruit (scroll) | body bar 14x16 at (5,4), rods 18x3 at (3,3) and (3,18) |
| Forge (hammer) | head 12x8 at (3,4) rotation -30, handle 4x16 at (12,6) rotation -30 |
| Orders (tag) | rounded bar 16x20 at (4,2), hole dot 3 at (12,5) in background colour, two lines 10x2 |
| Clan (crest) | Shade crescent plus one slash bar 3x22 rotation 35 |
| Market (lantern) | body 12x14 radius 5 at (6,5), caps 8x3 at (8,2) and (8,19) |
| Mission (torii) | posts 3x16 at (6,7) and (15,7), beams 20x3 at (2,3) and 14x3 at (5,9) |
| Settings (sliders) | three bars 18x3 at y 5, 11, 17, each with a knob dot 6 at x 6, 14, 9 |
| Oni | face 16x14 radius 5 at (4,8), horns 3x8 at (6,2) rotation -20 and (15,2) rotation +20, eye slits 4x2 |
| Close | two bars 18x4 rotation 45 and -45, `PAPER` |
| Check | bars 4x8 rotation -45 at (5,12) and 4x14 rotation 40 at (12,6) |
| Lock | body 14x11 at (5,11), shackle ring 10 with 3 du stroke at (7,3) |
| Plus, minus, chevron | bars 14x4, crossed or single, or two bars at rotation +40 and -40 |
| People | pip row. One 6 du pip per player |

Text glyphs allowed without a Studio check: A to Z, 0 to 9, `+ - x / ! ? > % : .`. Any other glyph needs a Studio screenshot in all three fonts first. The M1 results tile uses the kanji for oni in `GothamBlack`. Replace it with the Oni mark so nothing depends on font fallback.

---

## 2. Components

Sizes are du. "Compact" column only where it differs.

### 2.1 Panel chrome

Grounding: one template with a colour per category and a fixed close spot is the main thing to take from Aether [R1 section 10]. A consistent close in the top right is also Roblox's own example [R20].

| Part | Regular | Compact |
|---|---|---|
| Body | 940 x 530, anchor centre, position `{0.5, 0, 0.53, 0}`, radius 14, gradient 24,26,40 to 12,13,20, stroke 2 `LINE` | fills the core-UI safe area with 8 margin: `{1, -16, 1, -8}`, radius 10 |
| Scroll rods | top and bottom, 6 tall, 964 wide | none |
| Category spine | 4 wide down the left inner edge | same |
| Brush banner | 360 x 64, position `{0, -20, 0, -34}`, rotation -3 | flat header strip 40 tall inside the body, no overhang |
| Banner seal | 60 x 60 at the banner's left, rotation +5, holds the panel mark at 36 | 34 x 34 |
| Title | `D2`, left at x 76 in the banner | `D4`, left at x 50 |
| Header slot | right of the banner, 44 tall: counters, currency pill, tabs | same row as the title |
| Close | seal button 50 x 50, inside the top right corner, inset 10. Fill `SEAL`, Close mark 26, lip 4 | 50 x 50, inset 4 |
| Backdrop | `DIM` over the world, plus `BlurEffect` size 12 | `DIM` only |
| Content area | 908 x 440 below the header | about 700 x 290 |

States: opening, open, swapping (content only), closed. One panel open at a time [R27]. Opening a panel hides the belt, currency and trackers. The clan plate stays [R1 section 4: Aether hides the hotbar and keeps the nav].

### 2.2 Buttons

Block buttons: a lip frame with a face on top. Aether's are flat gradients [R3]. The lip comes from the mockup [R16] and R20.

| Size | Face | Lip | Radius | Label |
|---|---|---|---|---|
| Large | 220 x 56 | 4 | 10 | `D3` |
| Medium | 150 x 50 | 4 | 10 | `D4` |
| Small | 96 x 50 | 3 | 10 | `D5` |
| Icon | 50 x 50 | 3 | 10 or full | mark 26 |

| State | Look |
|---|---|
| Rest | face at y 0, gradient by kind, 2.5 `INK` stroke, 1 du top highlight in white at 0.75 transparency |
| Hover (mouse only) | face brightens: overlay white at 0.9 transparency |
| Pressed | face moves down by the lip height minus 1, scale 0.98 |
| Disabled | `disabled` fill. Tap gives a small shake (4 du, 2 cycles, 0.18 s) and a toast with the reason. Never silent [R20 feedback] |
| Busy | label swaps to three pips pulsing. Input ignored |
| Cost | label left, coin mark and number right. Number turns `RED` when short [R20, R1 section 6] |

Kinds map to meaning: `go` proceed, `gold` spend or claim, `danger` destroy or leave, `steel` neutral or back, `info` toggle or cycle.

### 2.3 Stat chips

| Variant | Size | Content |
|---|---|---|
| Value chip | 96 x 40, radius 8 | mark 20 at left 10, value `D4` right aligned |
| Compare row | 272 x 28, radius 8 (M1 size [R18]) | mark 18, label `B2`, then "now > next" with next in 157,255,90 |
| Mini | 56 x 24, radius 4 | mark 14, value `B3` |

Colours from 1.2. Stroke 2 `INK`. A stat that does not change on upgrade shows the value once, no arrow.

### 2.4 Cards

**Unit card.** Anatomy differs from Aether's (level top left, key top right, rarity word, name, cost [R4]).

| Zone | Hotbar 96 x 96 | Grid 112 x 132 | Compact hotbar 64 x 64 |
|---|---|---|---|
| Border | 2.5, element bright | same | 2 |
| Backing | gradient element dark to `PANEL` | same | same |
| Portrait | ViewportFrame, full card | top 96 | full card |
| Element mark | 20 in a 26 `INK` disc, top left 4 | 22 | 16 |
| Key cap | top right, `STEEL` on `INK`, 20 x 18, mouse only | none | none |
| Footer | `INK` at 0.25 transparency, bottom 40% | bottom 36 | bottom 26 |
| Rarity pips | footer top left | same | none |
| Name | `D5` | `D4` | `B3` in Luckiest |
| Cost | coin 12 plus `B3` number | same | same |
| Meta level | "LV 3" `B3` at footer right | same | none |

| State | Look |
|---|---|
| Rest | as above |
| Selected | border `PAPER` 3, card lifts 6 du |
| Cannot afford | cost `RED`, portrait at 0.4 transparency |
| At cap | "MAX" tag over the cost, portrait dimmed |
| Empty slot | `PANEL_HI`, dashed look from clan stroke S1 at 0.85, plus mark in the centre |
| Locked | Lock mark 28, `GREY` |
| In squad (grid only) | small seal 22 top right with the slot number |

**Reward tile.** 72 x 72, radius 8, gradient by kind (coins gold, XP blue, unit by rarity colour), 2 `INK` stroke, mark 36 centred, amount `D5` at the bottom right with stroke. Aether puts the count top left and a label bottom left [R7]. Claimed state: `PAPER` Check seal 28 over the centre, tile at 0.5 transparency.

### 2.5 Toasts

Position and stacking follow Aether and M1 [R1 section 6, R18]. Shape and kinds are ours.

| Property | Value |
|---|---|
| Strip | 420 x 32 (compact 300 x 30), radius 6 |
| Shape | hard left edge with a 4 du spine, right 30% fades to clear (one-sided brush fade). M1 fades both ends |
| Fill | kind colour at 0.3 transparency |
| Text | `B1` regular, `B2` compact, stroked |
| Origin | `{0.5, 0, 0, 74}`. Moves to y 134 while a vote card shows. Compact `{0.5, 0, 0, 6}` |
| Stack | newest on top, gap 4, at most 4 |
| Life | 2.9 s total |

| Kind | Colour | Example text (ours) |
|---|---|---|
| `error` | 200, 30, 40 | "Short on coins" |
| `info` | 60, 66, 90 | "Wave 4 is ready" |
| `reward` | 190, 130, 10 | "+120 clan coins" |
| `team` | 110, 70, 200 | "Aki sent a team boost" |

### 2.6 Vote card

Aether shows a count as text and a small "Ready?" button [R4]. Ours shows one pip per player.

| Part | Regular | Compact |
|---|---|---|
| Card | 330 x 58 at `{0.5, 0, 0, 70}`, anchor top centre, `INK` at 0.2 transparency, radius 14, stroke 2 `LINE` | 150 x 100 on the right edge at `{1, -12, 0.42, 0}`, anchor right centre |
| Title | `D4` gold at left 16: "READY UP" or "NEXT WAVE EARLY" | `D5` top |
| Pips | one 10 du pip per player, lit `LIME` when voted | same |
| Button | Medium `go`, right 4: "READY" or "SEND IT" | 150 x 50 bottom |
| Voted | button turns `steel` and reads "WAITING" | same |

### 2.7 Wave banner and boss banner

Aether has neither [R1 section 6]. Adopted in `ideas.md` and required by the interview (boss element shown 10 s early) [R19]. R27 keeps the screen centre for short alerts only.

**Wave banner.**

| Property | Value |
|---|---|
| Shape | brush banner 520 x 64 (compact 360 x 48), `INK` at 0.1 transparency with a `PAPER` 2 du top edge |
| Position | `{0.5, 0, 0.24, 0}`, anchor centre |
| Text | "WAVE 5" `D2`. Under it, the element marks of this wave's oni at 20 du |
| Life | in 0.22 s, hold 1.2 s, out 0.18 s |
| Final wave | fill `SEAL` at 0.1, text "LAST WAVE" |

**Boss banner.**

| Property | Value |
|---|---|
| Card | 440 x 84 (compact 320 x 64), `PANEL`, radius 14, stroke 3 in the boss element colour |
| Left | seal 60 in the element colour with the element mark 36 |
| Lines | "BOSS INCOMING" `D5` in `MUTE`. Boss name `D3`. "WEAK TO" plus the counter element's mark and name `B2` |
| Timer | bar 6 tall along the bottom, drains over 10 s |
| Path | lands at `{0.5, 0, 0.3, 0}`, holds 1.6 s, then shrinks to 0.7 and docks at `{0.5, 0, 0, 70}` for the rest of the 10 s |
| After | becomes the boss health bar (2.8) |

### 2.8 Health bars

| Bar | Size | Detail |
|---|---|---|
| **Base gate** (top HUD) | 480 x 26, radius 8 (M1 uses 13 [R18]) | track `INK`, fill by state, ticks at 25, 50, 75% (2 du, `INK` at 0.6). Text "300 / 300" `B2` centred. Gate seal 40 in `STEEL` with the Mission mark overlaps the left end. Damage ghost: a `PAPER` segment at 0.3 transparency waits 0.35 s then shrinks in 0.4 s |
| Base gate, compact | 280 x 22 | same, text `B3` |
| **Path gate** (world, M2) | BillboardGui 120 x 14 | healthy fill, Mission mark 14 at left, level pips at right. Hidden at full HP unless the hero is within 30 studs |
| **Oni** (world) | 64 x 8 grunt, 88 x 10 brute | oni fill, track 43,16,21. Element disc 14 at the left end with the element mark. Bar shows after first damage. The element disc always shows. No name plates on grunts. Aether shows a name and numbers on every enemy [R15] |
| **Boss** (screen) | 360 x 16 at `{0.5, 0, 0, 70}` (compact 260 x 14) | element seal 28 left, name `D5` above, "18,400" `B3` right |
| **Clan XP** | 150 x 8 | XP fill, track `INK` |
| **Progress** (orders, forge) | 120 x 8 | category colour fill |

All fills tween 0.2 s Quad Out [R18].

### 2.9 Hit numbers

Base hit reads 30, 20 or 15 by the wheel [R19].

| Case | Size | Colour | Extra |
|---|---|---|---|
| Strong (1.5x) | `D3` | `GOLD` | the attacker's element mark 14 beside it |
| Normal | `D4` | white | none |
| Weak (0.75x) | `D5` | `MUTE` | none |

Pop scale 0 to 1 in 0.13 s Back Out, rise 2 studs in 0.9 s, fade last 0.3 s [R18 `Fx.client.luau`]. Aether turns numbers red [R15]. Ours colour by matchup.

### 2.10 Tooltips

| Property | Value |
|---|---|
| Box | max 240 wide, padding 10, `PANEL_HI`, radius 8, stroke 1.5 `STEEL_DK`, spine in context colour |
| Nub | square 10, rotation 45, same fill |
| Text | title `D5`, body `B3` |
| Place | above the target, 8 gap. Flips below or sideways if clipped |
| Mouse | shows after 0.35 s hover |
| Touch | long press 0.4 s shows it, release hides it. Never the only way to learn something [R27] |

### 2.11 Tabs

Aether's tabs are grey buttons with a lime selected state [R10, R13]. Ours are paper tags.

| Property | Value |
|---|---|
| Tab | 40 tall visual, 50 hit, min width 96, padding 16, radius 8 on the top corners |
| Unselected | `PANEL_HI`, label `D5` in `STEEL` |
| Selected | `PAPER` fill, label `INK`, no stroke, 3 du category underline |
| Badge | seal pip 12 in `SEAL` at the top right |
| Element filter | icon tabs 50 x 40 with the element mark. Selected fills with the element colour |
| Limit | at most 5 tabs per panel [R27] |

### 2.12 List rows

Anatomy from R33.

| Property | Regular | Compact |
|---|---|---|
| Row | full width x 64, `PANEL_HI`, radius 8, spine 4 | height 56 |
| Icon tile | 48 x 48 at left 12 | 40 |
| Title | `B2` white | same |
| Sub | `B3` `MUTE`, one line | same |
| Right slot | Small button, or progress bar 120 x 8 with "2 / 5" `B3` | same |
| Done | row at 0.4 transparency, Check seal 24 in the right slot | same |

### 2.13 Currency pills

Balance sits top right and in the header of spending panels [R27, R34, R35]. Aether puts it bottom centre [R2].

| Property | Value |
|---|---|
| Pill | height 34 (compact 30), `INK` at 0.25 transparency, full radius, padding 10 |
| Mark | 22 at left |
| Value | `D4`. Match cash and coins `GOLD`. XP white |
| Plus | optional round button 28 visual, 50 hit. Opens Market |
| Short form | 12,340 then 12.3K from 100,000 then 1.2M |
| Match cash | the large form: `D3` value, coin 26, 200 x 34, faded ends (M1 [R18]) |

### 2.14 Count-up numbers

| Case | Duration | Easing |
|---|---|---|
| Match cash gain | 0.17 s | Exponential Out [R1 section 7] |
| Match cash spend | 0.23 s | Exponential Out [R1 section 7] |
| Rewards, claims, results | `clamp(0.4 + delta / 2000, 0.4, 1.2)` s | Quart Out. About half a second for normal amounts [R27] |

End of a reward count: scale 1.15 to 1 in 0.18 s Back Out, colour flash `PAPER` to rest. Claims also fly 6 coin marks from the button to the pill over 0.5 s, 40 ms apart (ours, Aether has no claim juice [R1 section 10]).

### 2.15 Small parts

| Part | Spec |
|---|---|
| Badge | seal 20, `SEAL`, rotation +5, count `B3` in `PAPER`, at the host's top right, offset (6, -6). Aether uses a red circle with "!" [R2] |
| Stepper | Icon `steel` minus, value box 64 x 50 `PANEL_LO` `D4`, Icon `steel` plus |
| Toggle | 84 x 50 hit, track 64 x 30 full radius. Off `PANEL_LO`, on `LIME` dark. Knob 24 `PAPER` |
| Level slider | 10 segments 18 x 22, gap 4, lit `PAPER`, between minus and plus Icon buttons. No drag needed [R19 no precision gestures] |
| Confirm dialog | 420 x 220, panel chrome without rods, title `D3`, body `B2`, two Medium buttons. Destructive choice is `danger` on the left, safe choice `steel` on the right |
| Key cap | 20 x 18, `INK`, 1.5 `STEEL` stroke, `B3`. Mouse only |
| Empty state | clan stroke at 64, one `B2` line in `MUTE`, one button |

---

## 3. Motion

All tweens use `TweenService`. Names are `Enum.EasingStyle` and `Enum.EasingDirection`. Values marked [R1] match the measured Aether timings. Values marked [R18] are already in M1.

| Motion | Duration s | Easing | Detail |
|---|---|---|---|
| Panel open | 0.27 | Quad Out | slide up 36 du (5% of height) plus fade. Content fades in 0.133 s [R1] |
| Panel to panel | 0 | none | instant swap, open replays, no close on the old one [R1] |
| Panel close | 0 | none | one frame cut. Backdrop and blur relax over 0.2 s Quad Out [R1] |
| Market open | 0.35 | Back Out | starts rotated -3, scale 0.96 [R1 shop: tilt, overshoot] |
| Detail sheet, manage panel | 0.25 | Quad Out | fade only [R1 section 7, R18] |
| Recruit, forge result cards | 0.16 | Quad Out | scale 0.94 to 1, slide up 8 du [R1 trait panels] |
| Settings rows | 0.05 stagger, 0.3 each | Back Out | rows grow from 40% [R1]. Cap the cascade at 8 rows |
| Popup, toggle | 0.06 | Linear | 1 to 3 frames [R1] |
| Button press | 0.06 down | Quad Out | face drop plus scale 0.98 [R18] |
| Button release | 0.18 | Back Out | [R18] |
| Disabled shake | 0.18 | Sine InOut | 4 du, 2 cycles |
| Toast in | 0.12 | Quad Out | slide down 8 du plus fade |
| Toast hold and out | 2.6 hold, 0.3 out | Linear | 2.9 s total [R1, R18] |
| Wave banner | 0.22 in, 1.2 hold, 0.18 out | Quart Out in, Quad In out | sweeps in from the left, leaves to the right |
| Boss banner land | 0.2 | Back Out | scale 1.2 to 1 |
| Boss banner dock | 0.3 | Quart InOut | to the top slot, scale 0.7 |
| Health fill | 0.2 | Quad Out | [R18] |
| Damage ghost | 0.35 wait, 0.4 | Quad In | |
| Match cash | 0.17 gain, 0.23 spend | Exponential Out | [R1] |
| Reward count | 0.4 to 1.2 | Quart Out | see 2.14 |
| Card select | 0.1 | Quad Out | lift 6 du |
| Place flash | 0.4 | Quad Out | [R1, R18] |
| Results pop | 0.17 | Back Out scale, Quad Out tilt | scale 0.94 to 1, tilt -3 to 0, card `PAPER` at 0.35 transparency [R1, R18] |
| Results hold | 0.6 | none | card turns dark and sits empty [R1, D8] |
| Results wipe | 0.29 | Quad InOut | ink slash, content appears at 0.13 s [R1, R18] |
| Verdict stamp | 0.12 | Back Out | scale 1.6 to 1, rotation -10 to -6, at wipe end |
| Results close | 0.4 | Quad In | wipe back, tilt -4, scale 0.85, slide down [R1, R18] |
| Curtain in | 0.3 | Quad In | ink slash covers the screen |
| Curtain logo | 0.25 | Quad Out | fade plus scale 0.85 to 1 [R1: 125 to 280 ms] |
| Curtain seal | at +1.0 s, 0.12 | Back Out | seal slams, scale 1.8 to 1. Replaces Aether's glint at the same beat [R1] |
| Curtain out | 0.3 | Quad Out | slash uncovers. World first, HUD fades 0.25 s after [R1] |
| Enso spinner | 1.1 per turn | Linear | loops |
| Zone ring fill | 0.6 | Linear | then the mission screen opens |
| Legendary sheen | 2.4 loop | Sine InOut | |

Rules:

- Opens are quick and eased. Closes are instant. Only the Market gets a tilt [R1 takeaway].
- Every tween is interruptible. A new tween on the same property cancels the old one and starts from the current value.
- At most 8 objects animate at once in a cascade [R20 moderation, R27 low-end devices].

**Reduced motion.** When `GuiService.ReducedMotionEnabled` is true, or the Settings toggle is on [R23]:

| Normal | Fallback |
|---|---|
| any slide, scale, tilt, stamp, shake | fade 0.15 s Linear |
| ink slash wipes | cross-fade 0.2 s |
| count-ups | final value at once, one 0.15 s colour flash |
| coin fly | none |
| wave and boss banners | fade in place, same hold |
| loops (sheen, enso) | sheen off. Enso becomes three pips fading in turn |

Also multiply panel and pill transparency by `GuiService.PreferredTransparency` [R23].

---

## 4. Screen map

Position format: anchor `A(x, y)`, position `{scaleX, offsetX, scaleY, offsetY}`, size `w x h`. Offsets in du. Regular is checked against 1920x1080 (`s` 1.5, canvas 1280 x 720). Compact is checked against 667x375 (`s` 0.893, canvas 747 x 420, about 355 below the top bar).

Layers (section 7.2): `Topbar`, `Hud`, `Panels`, `Overlay`, `Curtain`.

| # | Screen | Milestone | Layer |
|---|---|---|---|
| 4.1 | Match HUD | M2, M3 | Hud, Topbar |
| 4.2 | Placement | M2, M3 | Hud, world |
| 4.3 | Manage panel | M2, M3 | Hud |
| 4.4 | Results | M2, M4 | Panels |
| 4.5 | Lobby HUD and belt | M4 | Hud, Topbar |
| 4.6 | Ninjas (roster and squad) | M5 | Panels |
| 4.7 | Recruit | M5 | Panels |
| 4.8 | Forge | M6 | Panels |
| 4.9 | Orders and daily gift | M7 | Panels |
| 4.10 | Clan (level, training, ranks) | M7 | Panels |
| 4.11 | Market | M7 | Panels |
| 4.12 | Settings | M3 | Panels |
| 4.13 | Mission (party) | M4 | Panels |
| 4.14 | Loading curtain | M4 | Curtain |

### 4.1 Match HUD

Grounding: Aether's skeleton (HP top centre, wave left, timer right, cash above a 5-card hotbar) is approved in M1 [R4, R18]. Five slots is the genre norm [R28]. Persistent elements stay at five: gate bar, wave line, cash, hotbar, system buttons [R27].

```
Regular 1280 x 720
+--------------------------------------------------------------------------+
| (roblox)            [T]====== 300 / 300 ======           [bank list] (S) |
|                      WAVE 5/20 . 12 oni         00:52                     |
|                     [ READY UP  o o o    (READY) ]                        |
|                      [ toast ]                                            |
|                                                                           |
| [manage panel]                                                            |
|                                                                           |
|                             ( coin 358 )                                  |
|                      [card][card][card][card][card]                       |
+--------------------------------------------------------------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Gate bar | Hud. A(0.5, 0) `{0.5, 0, 0, 6}` 480 x 26 | Topbar layer. A(0.5, 0.5) `{0.5, 0, 0.5, 0}` 280 x 22. If the free top bar width is under 430, fall back to Hud `{0.5, 0, 0, 4}` |
| Gate seal | 40 x 40, left end, offset (-14, -7) | 30 x 30 |
| Wave line | A(0, 0) under the bar at (16, 30), `B1`: "WAVE 5/20 . 12 oni" | `INK` pill 66 x 22 left of the bar, `B3`: "W 5/20" |
| Timer | under the bar, right aligned at (-16, 30), `B1` | `INK` pill 60 x 22 right of the bar |
| Vote card | A(0.5, 0) `{0.5, 0, 0, 70}` 330 x 58 | A(1, 0.5) `{1, -12, 0.42, 0}` 150 x 100 |
| Boss bar | same slot as the vote card | A(0.5, 0) `{0.5, 0, 0, 4}` 260 x 14 |
| Toasts | A(0.5, 0) `{0.5, 0, 0, 74}` or y 134 | A(0.5, 0) `{0.5, 0, 0, 22}` |
| Bank list (co-op) | A(1, 0) `{1, -70, 0, 8}` 150 wide, 22 per player: name `B3`, coin, amount | hidden. Shown inside Settings as "Team" |
| System button | A(1, 0) `{1, -12, 0, 6}` round Icon 46 visual: Settings mark | Topbar layer, right end |
| Cash pill | A(0.5, 1) `{0.5, 0, 1, -118}` 200 x 34 | `{0.5, 0, 1, -76}` 130 x 28 |
| Hotbar | A(0.5, 1) `{0.5, 0, 1, -10}` 5 cards 96, gap 10: 520 x 96 | `{0.5, 0, 1, -6}` 5 cards 64, gap 6: 344 x 64 |

Compact check: hotbar spans x 201 to 545 of 747. Left reserve ends at 190. Right reserve starts at 617. Clear.

### 4.2 Placement

Aether floats a Place / Rotate / Cancel list beside the ghost with key caps [R5]. M1 copies that. Ours splits by input.

```
Mouse                                 Touch (compact)
        ( ghost + ring )                      ( ghost + ring )
                                                                [TURN]
 [LMB place] [R turn] [Q cancel]                               [PLACE ]
      [card][CARD^][card]...                                   [  X   ]
```

| Element | Mouse | Touch |
|---|---|---|
| Ghost | follows the cursor | appears at the ground point under screen centre. Tap ground to move it. Drag also works but is never needed |
| Range ring | dashed white, red when invalid [R5, R18] | same |
| Hint strip | A(0.5, 1) `{0.5, 0, 1, -160}`: three key-cap chips, 28 tall | none |
| Action cluster | none | A(1, 0.5) `{1, -12, 0.45, 0}`: TURN Icon `steel` 56, PLACE Medium `go` 130 x 56, CANCEL Icon `danger` 56, stacked, gap 8 |
| Invalid | ring red, toast with the reason | PLACE turns `disabled` and reads the reason: "TOO CLOSE", "ON THE PATH", "NO COINS" |
| Selected card | lifted, `PAPER` border | same. Tap it again to cancel |
| While placing | manage panel closed, vote card hidden on compact | same |

Rotate may be dropped by the M3 spec if facing has no gameplay effect. The slot then stays empty.

### 4.3 Manage panel

Content matches Aether's needs (stats before and after, upgrade, target, sell, count) [R6]. Layout, words and dock side differ. Own words: RANK UP, AIM, RECALL. Ninjas never die, so "recall" fits [R19]. These replace M1's UPGRADE, TARGET, SELL when the M2 spec confirms.

```
Regular 440 x 262                              Compact 320 x 206
+--------------------------------------------+ +------------------------------+
| IWA   [earth] EARTH . oo RARE        [X]   | | IWA [earth] oo  LV 1>2   [X] |
| +--------+  RANK 1 > 2                     | | [dmg   20 > 30 ] [ RANK UP ] |
| |portrait|  [dmg    20 > 30      ]         | | [rng   16 > 18 ] [  200    ] |
| |        |  [range  16 > 18      ]         | | [cd   0.9 > 0.8] [AIM FIRST ] |
| |        |  [cool   0.9 > 0.8 s  ]         | | strong WIND      [RECALL 125]|
| | (2/8)  |  strong vs WIND . weak vs FIRE  | +------------------------------+
| +--------+  [   RANK UP   coin 200   ]     |
|             [AIM: FIRST ] [RECALL +125]    |
+--------------------------------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Panel | A(0, 0.5) `{0, 16, 0.5, 0}` 440 x 262 | A(1, 0) `{1, -12, 0, 8}` 320 x 206. Right side keeps it off the move stick |
| Chrome | `PANEL` at 0.08 transparency, radius 12, stroke 2 `LINE`, spine in the unit's element colour | same |
| Header | name `D3`, element mark 20, element word and rarity pips `B3` | name `D4` |
| Portrait | 150 x 170 at (4, 54), count chip "2/8" with pips mark | none |
| Compare rows | 272 x 28 at x 160, y 40, 72, 104 | 150 x 28, three rows |
| Matchup line | `B3` at y 138: strong and weak element marks with words | strong only |
| RANK UP | 272 x 50 `go` with cost. `disabled` when short. Reads "MASTERED" at cap | 150 x 50 |
| AIM | 132 x 50 `info`, cycles First, Last, Strongest | 150 x 50 |
| RECALL | 132 x 50 `danger` with refund | 150 x 50 |
| Close | seal 50 hit, 34 visual, top right | same |
| Dismiss | tap empty ground, or close | same |

### 4.4 Results

The beat is fixed by D8: pop, dark hold, stripe wipe [R19, R1]. The arrangement differs from Aether's (info box, reward box, Replay and Exit on the left, unit EXP list on the right [R7]).

```
Regular 760 x 420
+--------------------------------------------------------------------+
|            ( VICTORY )  <- seal stamp, tilted -6            [X]    |
| +-- MISSION ------+ +-- SPOILS ---------+ +-- BEST NINJAS -------+ |
| | Bamboo Pass     | | [coins]  [xp]     | | [p] IWA    1,240 === | |
| | Hard            | |  +600     +100    | | [p] KAEN     980 ==  | |
| | Time 05:47      | | (count up)        | | [p] MIZU     410 =   | |
| | Gate 7 / 10     | | friend bonus +10% | |                      | |
| | Waves 12 / 12   | |                   | |                      | |
| +-----------------+ +-------------------+ +----------------------+ |
|                              [ RETURN ]  [   AGAIN   ]             |
+--------------------------------------------------------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Card | A(0.5, 0.5) `{0.5, 0, 0.47, 0}` 760 x 420, radius 14, border 4 in win `LIME` or loss `RED` | 700 x 330 |
| Verdict stamp | seal 220 x 64, rotation -6, A(0.5, 0.5) at `{0.5, 0, 0, 34}`. `LIME` dark on win, `SEAL` on loss. "VICTORY" or "DEFEAT" `D1` in `PAPER` | 180 x 50, `D2` |
| Mission box | `PANEL_LO` 220 x 250 at (24, 80). Map `D4`, difficulty `D5`, three `B2` lines | 210 x 190 at (12, 62) |
| Spoils box | 220 x 250 at (270, 80). Reward tiles 72, counts `D3` count up, bonus line `B3` | 210 x 190 |
| Best ninjas | 220 x 250 at (516, 80). Rows 58: portrait 52, name `D5`, damage `B3` gold, share bar 8 tall (M1 row [R18]) | 240 x 190, rows 50 |
| Buttons | bottom right. RETURN Medium `steel`. AGAIN Large `go`. Gap 12, inset 24 | both 150 x 50 |
| Close | seal 50, top right. Same action as RETURN | same |
| Order of reveal | wipe, then stamp, then counts, then bars | same |

Aether's buttons are lime REPLAY and red-magenta EXIT at bottom left. Ours sit bottom right for the right thumb, and leaving is neutral steel, not red.

### 4.5 Lobby HUD and the belt

Aether: a 2x4 grid of square tiles on the left, currency and a hotbar at the bottom, an XP bar under it, a quest card top right [R2]. Ours: one row at bottom centre, so the main bar sits in the same place in lobby and match. Bottom centre is where actions belong [R27], and Roblox's own backpack bar lives there. Balance goes top right [R27, R34]. A direct play button is a genre norm [R28, R30].

```
Regular 1280 x 720
+--------------------------------------------------------------------------+
| (roblox) [crest 7] Clan Lv 7                    ( koban 12,340 +) (S)    |
|          [===xp====] 340/900                    +- CLAN ORDERS -------+  |
|                                                 | Hold the gate 5 waves| |
|                                                 | [=====     ] 2 / 5   | |
|                                                 +----------------------+ |
|                                                                          |
|                                                                          |
|                                                           [  DEPLOY  ]   |
|      [NINJAS][RECRUIT][FORGE]  |  [ORDERS][CLAN][MARKET]                 |
+--------------------------------------------------------------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Clan plate | Hud. A(0, 0) `{0, 12, 0, 8}` 220 x 56. Crest seal 48 with the level `D4`. Name `B2`. XP bar 150 x 8. "340 / 900" `B3`. Tap opens Clan | 150 x 44. Seal 40, bar 96 x 6, no name |
| Currency pill | Hud. A(1, 0) `{1, -70, 0, 10}` | Topbar layer, right end |
| System button | A(1, 0) `{1, -12, 0, 6}` Icon round 46 | Topbar layer, far right |
| Orders tracker | A(1, 0) `{1, -12, 0, 62}` 240 x 76, `INK` at 0.2 transparency, radius 12, jade spine. "CLAN ORDERS" `D5` gold, task `B3`, bar and "2 / 5". Tap opens Orders | pill A(1, 0) `{1, -8, 0, 6}` 110 x 44: Orders mark and "2/5" |
| Belt | A(0.5, 1) `{0.5, 0, 1, -12}`. 6 tiles 96 x 84, gap 10, group gap 26: 652 x 84 | `{0.5, 0, 1, -6}`. 6 tiles 56 x 52, gap 6, group gap 10: 376 x 52 |
| DEPLOY | A(1, 1) `{1, -16, 1, -16}` 200 x 64 `go`, Mission mark 28 at left | A(1, 1) `{1, -12, 1, -142}` 130 x 56. Above the jump reserve |
| Zone prompt | A(0.5, 1) `{0.5, 0, 1, -112}` pill 44 tall: enso ring 28 filling, "MISSION GATE" `D5` | `{0.5, 0, 1, -66}` |

**Belt tiles, our set and order.** Squad group first, clan group second.

| # | Tile | Opens | Colour | Ships in |
|---|---|---|---|---|
| 1 | NINJAS | roster and squad | crimson | M5 |
| 2 | RECRUIT | recruit screen | spirit cyan | M5 |
| 3 | FORGE | forge | ember | M6 |
| 4 | ORDERS | quests and daily gift | jade | M7 |
| 5 | CLAN | level, training, ranks | indigo | M7 |
| 6 | MARKET | shop | gold | M7 |

Aether's eight: Towers, Inventory, Shop, Quests, Trading, Crafting, Index, Battle Pass [R2]. We have no Inventory, Trading, Index or Battle Pass tile. A tile that is not built yet is not shown. No "coming soon" tiles. The belt re-centres.

Tile build: slab `PANEL` at 0.1 transparency, radius 12, stroke 2 `LINE`. A seal 44 (compact 32) in the category colour, rotation +5, holds the mark. Label `D5` under it (compact: no label under 56 wide, tooltip on long press). Badge seal top right. No glow border. Aether's tiles are squares with a glowing category border [R2].

The lobby shows no unit hotbar. The squad lives in the Ninjas panel and on the Mission screen. Aether keeps the hotbar in the lobby [R2].

Compact check: belt spans x 185 to 561 of 747. It crosses the left reserve by 5 du. Tiles are along the bottom edge and sink input, which is the same trade Roblox's backpack makes. Confirm in the emulator.

### 4.6 Ninjas (roster and squad)

This is the panel that mirrored Aether in the mock [R17, R3]: same grid left, detail right, tool column, three chips, big UNEQUIP. Changes: the squad strip is always visible, detail moves to the left, filters are element tabs, there is no tool column, and the button talks about the squad.

```
Regular content 908 x 440
(seal) NINJAS ~~~~~~                               12 / 60            [X]
+-- SQUAD ------------------------------------------------------------+
| [1 IWA][2 KAEN][3 MIZU][4  +  ][5 lock]      covers [F][W][E][ ]    |
+----------------------------------------------------------------------+
+-- detail 280 ------+  [ALL][fire][wind][earth][water]     (sort: RANK)
| +----------------+ |  +-----+ +-----+ +-----+ +-----+ +-----+
| |   portrait     | |  |card | |card | |card | |card | |card |
| |                | |  +-----+ +-----+ +-----+ +-----+ +-----+
| +----------------+ |  +-----+ +-----+ +-----+ +-----+ +-----+
| IWA   [earth] ooo  |  |card | |card | |     | |     | |     |
| [dmg 20][rng 16][cd 0.9]      (scrolls)
| strong WIND . weak FIRE
| [  ADD TO SQUAD   ] |
+--------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Squad strip | top, 908 x 104, `PANEL_LO`, radius 8. 5 slots 84 x 84, gap 10, from x 12 | bottom of the sheet, 700 x 62, slots 54 |
| Element cover | right of the strip: 4 element marks 24. Lit when the squad has that element. Label "COVERS" `D5` | marks 18, no label |
| Detail | 280 x 320 at (0, 120). Portrait 248 x 150 on an element dark gradient. Name `D3`. Element mark and pips. Three value chips 84 x 40. Matchup line `B3`. Button Large full width | hidden until a card is tapped. Then a sheet 260 wide slides over the right of the grid |
| Filter tabs | at (296, 120): ALL plus four element icon tabs | same, 50 x 40 |
| Sort | Small `steel` at the right: cycles RANK, COST, ELEMENT, NEW | Icon button |
| Grid | at (296, 172), 612 x 268, 5 columns of 112 x 132, gap 10, scrolls | 4 columns of 96 x 112 (card scaled), area about 430 wide |
| Count | header slot: "12 / 60" `D5` in an `INK` pill | same |

Button states: "ADD TO SQUAD" `go`. "BENCH" `steel` when the ninja is in the squad. "SQUAD FULL" `disabled`, and tapping a squad slot then swaps. Tapping a filled squad slot selects that ninja. Tapping an empty slot with a ninja selected fills it. No drag needed.

Not included unless the M5 spec adds them: search field, lock, mass sell, skins. Aether has all four in the tool column and detail card [R3].

### 4.7 Recruit

Aether: three featured units in a wide stage, SUMMON 1X and 10X, three pity lines as text, a skip toggle, a 7.4 s cut-scene [R11]. Pity shown under the featured units is common across the genre [R29]. Ours: a paper wanted-scroll, and pity as a stamp card you can count [R36]. Costs are coins only until the owner decides (A2) [R19].

```
Regular content 908 x 440
(seal) RECRUIT ~~~~~                    changes in 02:14:09   (koban 12,340)  [X]
+-- CALLING SCROLL (paper) ---+   +-- ALSO ANSWERING ----------------------+
|  S2            LEGENDARY    |   | [card][card][card][card]               |
|      +--------------+       |   | [card][card][card][card]               |
|      |   portrait   |       |   +----------------------------------------+
|      +--------------+       |   +-- OATH CARD --------------------------+
|  KAGE      [shade] oooo     |   | (o)(o)(o)(o)(o)( )( )( )( )( )  5/10  |
|  "one line of flavour"      |   | 10 calls seal a RARE or better        |
+-----------------------------+   +----------------------------------------+
   (ODDS)                            [ CALL 1  koban 100 ] [ CALL 5  koban 450 ]
```

| Element | Regular | Compact |
|---|---|---|
| Calling scroll | 300 x 360 at (0, 12). `PAPER` fill, rods top and bottom, `INK` text without stroke, clan stroke S2 in a corner. Portrait 200 x 170. Name `D3`. Rarity word in rarity colour with `INK` stroke 1.6 | 230 x 270 |
| Pool grid | at (324, 12) 584 x 180. Mini cards 64 x 76 with rarity pips | horizontal scroll row, 64 tall |
| Oath card | at (324, 206) 584 x 110, `PANEL_LO`. Ten seal slots 40. Stamped slots are `SEAL` with a clan stroke. Count `D4`. Rule text `B3` | slots 28 |
| Timer | header slot, `B2` in `MUTE` | same |
| Balance | currency pill in the header [R35] | same |
| ODDS | Small `steel` at bottom left. Opens a list of every rarity with its percent. Always present | same |
| CALL 1, CALL 5 | bottom right. Large `gold` each, with cost. `disabled` when short | 150 x 50 each |

Numbers (cost, batch size, guarantee) come from the M5 spec. The figures above are placeholders.

Reveal, 3.2 s for one call, tap anywhere to skip: backdrop dims 0.1 s. A paper strip unrolls downward 0.25 s. The ninja shows as an `INK` silhouette. A seal in the rarity colour slams at 0.9 s (0.12 s Back Out). The silhouette fades to colour over 0.3 s. Name and pips fade in. One new stamp lands on the oath card. A batch shows five strips in a row with 0.12 s stagger, then one RETURN button. Build the stage at lobby load so the first open has no pop-in [R1 section 10].

### 4.8 Forge

Aether's crafting: tabs, item grid on the left, big item and an ingredient strip with counts and a quantity stepper on the right [R14]. Ours: three columns that read left to right as pick, see the change, pay.

```
Regular content 908 x 440
(seal) FORGE ~~~~~     [ CRAFT ][ TEMPER ]                    (koban 12,340) [X]
+-- GEAR 260 ----------+  +-- ANVIL 340 ---------------+  +-- NEEDS 276 -------+
| [tile] Storm Kunai  >|  |        +--------+          |  | [i] Iron   12 / 8  |
| [tile] Stone Wraps  >|  |        |  item  |          |  | [i] Ash     3 / 5  |
| [tile] Tide Charm   >|  |        +--------+          |  | [i] Coins 400      |
| ...                  |  |   STORM KUNAI   +2 > +3    |  |                    |
|                      |  |  [dmg +4 > +6][rng +0]     |  | Short 2 Ash        |
+----------------------+  |  worn by: [p] KAZE         |  | [    TEMPER     ]  |
                          +----------------------------+  +--------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Tabs | header slot: CRAFT, TEMPER. A third tab only if the M6 spec adds salvage | same |
| Gear list | 260 x 420. Rows 64 with tile 48, name `B2`, level `B3` | 220 wide, rows 56 |
| Anvil | 340 x 420 `PANEL_LO`. Item tile 120. Name `D3`. Level "now > next". Compare chips. "Worn by" portrait 40 | 240 wide, tile 80 |
| Needs | 276 x 420. Rows 48: tile 36, name `B2`, "have / need" `B2`. Need turns `RED` when short. Summary line `B3` | 220 wide |
| Action | Large `gold` at the bottom of Needs: CRAFT or TEMPER | 150 x 50 |

Result: three hammer flashes on the item tile (white overlay, 0.12 s each), then a seal lands and the level counts up. Reduced motion: one fade.

No quantity stepper in the first version. Aether has one [R14]. Add the stepper part (2.15) only if the M6 spec has stackable crafts.

### 4.9 Orders and daily gift

Aether: tabs on top, quest list on the left, a description panel on the right with one CLAIM, and no reward juice [R10, R1]. Ours: one column, claim on the row, claim all in the header, coins fly and count [R33, R27]. The daily gift is a 7-day stamp strip [R31, R32, R36].

```
Regular content 908 x 440
(seal) ORDERS ~~~~~    [ GIFT ][ DAILY ][ WEEKLY ][ CLAN PATH ]   (CLAIM ALL) [X]

GIFT tab
+----------------------------------------------------------------------------+
|  [day1][day2][day3][day4][day5][day6][ DAY 7 ]            streak 3 days    |
|   done   done  TODAY                    big                                |
|                         [     CLAIM DAY 3     ]     next gift in 09:14:05  |
+----------------------------------------------------------------------------+

DAILY tab
| [mark] Hold the gate for 5 waves        [=====   ] 3 / 5   [tile][tile] ( GO ) |
| [mark] Win with a Wind ninja            [========] 1 / 1   [tile]     (CLAIM) |
| [mark] Recruit 2 ninjas                 done                           (seal) |
```

| Element | Regular | Compact |
|---|---|---|
| Tabs | 4 tabs in the header slot. Badge on any tab with a claim | same, `D5`, min width 80 |
| CLAIM ALL | Small `gold`, right of the tabs. Hidden when nothing is claimable | Icon with a count badge |
| Gift strip | 7 tiles 104 x 120, gap 10, day 7 is 150 wide. Each: "DAY 3" `D5`, reward tile 72, state | tiles 84 x 96, horizontal scroll |
| Gift states | done: Check seal, 0.5 transparency. Today: `PAPER` border 3. Later: Lock mark, `GREY` | same |
| Gift button | Large `gold`. After claiming: `disabled` with "NEXT IN 09:14:05" [R32] | 220 x 50 |
| Order row | list row 64. Right slot holds reward tiles 44, then GO `steel` (opens the right screen) or CLAIM `gold` | row 56, tiles 36 |
| Claim | button reads the amount, coins fly to the pill, pill counts up, row goes to done. Under 0.8 s | same |

Tab names and count come from the M7 spec. CLAN PATH is the one-time milestone list.

### 4.10 Clan

No Aether screen matches this one. Structure follows the interview: clan level and unlocks, permanent upgrades with prestige, leaderboards [R19]. Row and progress patterns from R33.

```
Regular content 908 x 440
(seal) CLAN ~~~~~      [ HALL ][ TRAINING ][ RANKS ]            (koban 12,340) [X]

HALL
+-- crest 200 --+  CLAN LEVEL 7                  +-- NEXT UNLOCKS ------------+
|   (crest 7)   |  [=========        ] 340/900   | Lv 8   Squad slot 5        |
|               |  Oaths renewed: 0              | Lv 10  Map: Ember Shrine   |
+---------------+  [ RENEW THE OATH ] (locked)   | Lv 12  Forge tier 2        |
                                                 +----------------------------+
TRAINING
| [mark] Sharper Steel   Lv 12   +24% > +26% damage      ( koban 1,800 ) |
| [mark] Deep Pockets    Lv 4    +8% > +10% coins        ( koban   900 ) |
```

| Element | Regular | Compact |
|---|---|---|
| Crest | seal 160, indigo, rotation 0, level `D1` in `PAPER`, clan stroke S4 behind | seal 96 |
| Level block | title `D3`, XP bar 300 x 12, numbers `B2` | bar 200 |
| Unlock list | 360 x 300, rows 48: level tag `D5`, text `B2`. Passed rows show a Check seal | full width under the crest |
| Prestige | Medium `danger`, own words "RENEW THE OATH". `disabled` with a Lock mark and the rule until allowed. Opens a confirm dialog that lists what resets and what is kept. Two taps, no hold | same |
| Training rows | list row 64. Right slot: effect "now > next" `B2`, then Small `gold` with cost. Levels are uncapped, so the row never shows a max | row 56. Effect moves under the title |
| Ranks | tabs inside: FRIENDS, SERVER, WORLD. Rows 48: place `D4`, headshot 36 (Roblox thumbnail), name `B2`, score `B2` gold. Own row pinned at the bottom with a `PAPER` border | same |

Names of upgrades and unlocks above are placeholders for the M7 spec.

### 4.11 Market

Aether: two wide cards per row with a 3D item, BUY with a Robux price, ODDS and a gift button, and section titles between rows [R9]. Ours: stall cards in rows per tab, a team tag on boosts, and an "owned" stamp [R34, R35]. Prices and products wait for the owner (A2). Until then every price reads from `MarketplaceService:GetProductInfo` on placeholder ids.

```
Regular content 908 x 440
(seal) MARKET ~~~~~     [ PASSES ][ BOOSTS ][ LOOKS ]                         [X]
+----------+ +----------+ +----------+ +----------+
|  (mark)  | |  (mark)  | |  (mark)  | |  (mark)  |
| 2X COINS | | FAST FWD | | BIG SQUAD| | ...      |
| one line | | one line | | one line | |          |
| (OWNED)  | | [R$ 149] | | [R$ 199] | |          |
+----------+ +----------+ +----------+ +----------+
```

| Element | Regular | Compact |
|---|---|---|
| Stall card | 208 x 260, gap 16, 4 per row, `PANEL_HI`, radius 14, gold spine on top (4 tall) | 160 x 200, horizontal scroll |
| Art | 176 x 110 `PANEL_LO` with one mark at 64 in gold | 136 x 80 |
| Name | `D4`, up to 2 lines | `D5` |
| Benefit | `B3` `MUTE`, one line | same |
| Team tag | on boosts: violet tag "WHOLE TEAM" `D5`, top left of the art [R19 boosts help the team] | same |
| Price button | Medium `go`. Label is the Robux glyph (`utf8.char(0xE002)`, verify in Studio) plus the number. Shows three pips until the price loads | 136 x 50 |
| Owned | seal 120 x 40, rotation -8, `SEAL`, "OWNED". Button hidden | smaller |
| Open | Market tilt (section 3) | fade only |

The purchase prompt is Roblox's own. On success: a `reward` toast, and for a team boost a `team` toast to everyone.

### 4.12 Settings

Aether: side tab buttons (Gameplay, Visuals, Audio, UI, Auto Sell) and large rows with a tick or cross button [R13]. Ours: one narrow scrolling list with section caps and standard toggles [R37]. Fewer taps on a phone, and nothing to cascade but rows.

```
Regular panel 560 x 530 (narrow)          Row 64 tall
(seal) SETTINGS ~~~~~            [X]
SOUND
| Music                 (-) [||||||    ] (+) |
| Effects               (-) [||||||||  ] (+) |
SCREEN
| Reduce motion                       ( on ) |
|   Follows your Roblox setting when off     |
| Damage numbers                      ( on ) |
| Low detail                          ( off) |
CONTROLS
| Key hints (mouse only)              ( on ) |
TEAM (in a match)
| Aki     coin 240        Bo     coin 95     |
```

| Element | Regular | Compact |
|---|---|---|
| Panel | 560 x 530, same chrome, steel banner | full sheet |
| Section cap | `D5` in `STEEL`, 28 tall | same |
| Row | list row 64 without icon tile. Control in the right slot | 56 |
| Level slider | part 2.15, 10 steps | same |
| Toggle | part 2.15 | same |
| Help line | `B3` `MUTE` under the title [R37] | same |
| In match | adds a `danger` Medium "LEAVE MISSION" at the bottom, with a confirm dialog | same |

The exact list of settings comes from each milestone spec. Every setting saves at once. No apply button.

### 4.13 Mission (party)

Aether: avatars on the left with plus slots, a panel on the right with mode list, map list, preview, difficulty skulls, reward tiles, START and CLOSE, and a bottom bar with BACK, INVITE, JOIN [R8]. Ours: a war table that reads left to right as where, how hard, who. It also shows which elements the map's oni use, because the wheel is our core read [R19]. Party members beside the play control is a genre norm [R28].

```
Regular, full screen over a dimmed lobby (Panels layer)
(seal) MISSION ~~~~~                                                    [LEAVE]
+-- WHERE 300 ---------+ +-- HOW HARD 420 --------------+ +-- WHO 380 ----------+
| [ Bamboo Pass    12w]| | (NORMAL) (HARD) (NIGHT)      | | [flag] [flag] [flag]|
| [ Ember Shrine   15w]| | Oni here: [fire][wind]       | |  you    Aki    (+)  |
| [ Tide Gate  locked ]| | Spoils: [coins 600][xp 100]  | |  ready  ...         |
|                      | | Best: wave 12                | | friend bonus +10%   |
+----------------------+ +------------------------------+ +---------------------+
  SQUAD [c][c][c][c][c] (CHANGE)                                  [   START   ]
```

| Element | Regular | Compact |
|---|---|---|
| Frame | panel chrome at 1160 x 620, violet banner. No rods | full sheet |
| WHERE | 300 wide. Map cards 280 x 96: colour block 96 x 80 (map key colour, clan stroke), name `D4`, waves `B3`. Selected: `PAPER` border 3. Locked: Lock mark and the unlock rule | 200 wide, cards 190 x 64 |
| HOW HARD | 420 wide. Three difficulty seals 96 x 96 (steel, ember, crimson), name `D5`. Selected seal scales 1.08 with a `PAPER` inner line. Oni element marks 28. Reward tiles 56. Best result `B3` | 250 wide, seals 64 |
| WHO | 380 wide. Four flags 84 x 200: `PANEL_HI`, top bar in the player's colour, headshot 64 (Roblox thumbnail), name `B3`, ready seal. Empty flag: plus mark, opens Roblox's invite prompt. Friend bonus line `B3` gold | 230 wide, flags 52 x 120 |
| Squad row | bottom left. Five mini cards 64. CHANGE Small `steel` opens Ninjas, then returns here | cards 50 |
| START | bottom right. Large `go` for the leader. Members see READY `go`, then WAITING `steel`. `disabled` with the reason until everyone is ready | 150 x 56 |
| LEAVE | top right. Small `steel`. Replaces the close seal on this screen | same |

Open: ink slash wipe across the lobby (0.3 s), then the frame fades in. Aether uses a black fade, a light line and letterbox bars [R1]. Difficulty names and map names are placeholders for the M4 and M6 specs. No mode list until a second mode exists.

### 4.14 Loading curtain

Aether: starfield, a purple light cone, serif logo, a glint across the first letter at +1.0 s, "Loading..." with a ring of cloud glyphs, a tip line [R12, R1]. Ours keeps the beat and the one-screen-for-every-transition rule, with ink, paper and a seal.

```
Full screen, ScreenInsets None
+--------------------------------------------------------------------------+
|                                                                           |
|                     S3 (large, faint)                                     |
|                      SHADOW CLAN                                          |
|                    D E F E N S E     (seal)                               |
|                                                                           |
|                         ( enso )                                          |
|                  Counter fire oni with water ninjas.                      |
+--------------------------------------------------------------------------+
```

| Element | Regular | Compact |
|---|---|---|
| Backdrop | gradient 16,17,26 to 6,6,8. Clan stroke S3 at 420, `PAPER` at 0.94 transparency. No starfield | same, stroke 260 |
| Title | "SHADOW CLAN" `D1` at 72, `PAPER`, stroke 5. A(0.5, 0.5) `{0.5, 0, 0.38, 0}` | size 44 |
| Subtitle | "DEFENSE" `D3`, letter gap by spaces, `STEEL` | `D4` |
| Seal | 56, `SEAL`, rotation +8, Clan crest mark, at the subtitle's right | 40 |
| Enso | 56 ring at `{0.5, 0, 0.68, 0}` | 44 |
| Tip | `B2` `MUTE` at `{0.5, 0, 0.82, 0}`, max 560 wide, one tip per load | `B3`, max 420 |
| Order | slash in, title 0.25 s, seal slam at +1.0 s, enso and tip after the seal, slash out, HUD fades 0.25 s later | same |

Minimum show time 1.2 s so the seal beat always lands. Used for lobby to mission, mission to match, match to lobby [R1 section 2].

---

## 5. Touch rules

| Rule | Value | Grounding |
|---|---|---|
| Minimum target | 50 x 50 du, which is 44 px or more on every supported screen. Small visuals get an invisible hit pad | R27, R19 |
| Smallest supported screen | 667 x 375 landscape. Below that, `s` floors at 0.8 and targets shrink | R19 M3 accept test |
| Gap between targets | 6 du or more | |
| Gestures | tap and long press only. Drag and pinch are never required. No double tap. No hold-to-confirm | R19 standing rule |
| Persistent HUD | five elements at most per screen | R27 |
| One menu at a time | a panel replaces a panel | R27 |

**Thumb zones, landscape.** Positions of Roblox's own controls change by preset, so read them live [R26].

| Zone | Area (compact du) | Use |
|---|---|---|
| Left reserve | left 190 x bottom 200 | nothing persistent. This is the move stick. Stock control placement, check in the emulator |
| Right reserve | right 130 x bottom 130 | nothing. Jump button is 70 px on small screens and 120 px on large ones. On regular touch screens use 190 x 190 |
| Right thumb arc | right edge, 30% to 65% of height | the action of the moment: PLACE cluster, READY vote, DEPLOY |
| Bottom centre | between the reserves, bottom 70 | the main bar: hotbar in a match, belt in the lobby |
| Top centre | top bar row and just below | read-only status: gate, wave, timer, toasts |
| Top right | under the top bar | balance, system button, trackers. Rare taps |
| Top left | first 160 x 60 | Roblox's buttons. Ours stay out |

At start and on resize the kit finds `PlayerGui.TouchGui` jump button and uses its real rectangle plus 12 du for the right reserve. If it is missing, use the table.

**Safe areas.**

| Layer | `ScreenInsets` | Why |
|---|---|---|
| Hud, Panels, Overlay | `CoreUISafeInsets` | interactive UI stays clear of the top bar and cutouts [R21] |
| Topbar | `TopbarSafeInsets` | lets the gate bar and balance sit in the free top bar strip on phones. Size from `GuiService.TopbarInset`, which changes at runtime [R23] |
| Curtain, backdrop dim | `None` | full-screen backgrounds must cover notches [R22] |

- Any layer whose children slide in from off screen sets `ClipToDeviceSafeArea = false` [R22].
- Do not use `IgnoreGuiInset` in new code. Set `ScreenInsets` instead [R22]. M1's `IgnoreGuiInset = false` maps to `CoreUISafeInsets`, so nothing moves.
- Screen positions from `UserInputService` do not include the inset. Subtract `GuiService:GetGuiInset()` before comparing with `AbsolutePosition` [R23]. M1's manage-panel close button does this kind of math.
- Keep 8 du from every safe edge.

**What replaces hover and key hints on touch.** Input mode comes from `UserInputService.PreferredInput` and updates live [R24].

| Mouse and keyboard | Touch |
|---|---|
| Hover highlight | pressed state only |
| Hover tooltip | long press 0.4 s. Key facts are also printed on the control [R27] |
| Key caps on cards, hint strip | hidden |
| Keys 1 to 5 pick a card | tap the card |
| Ghost follows the cursor | ghost at screen centre, tap ground to move, PLACE button to confirm |
| R to rotate, Q to cancel | TURN and CANCEL in the right thumb arc |
| Hover a card to preview range | selecting the card shows the ring before paying |
| Hover a unit for its info card | tap the unit. The manage panel is the info card |
| Esc closes a panel | close seal, or tap the backdrop |
| Scroll wheel | native touch scroll. Scroll bars 6 du, `STEEL` |

Gamepad is out of scope through M7. The kit keeps `Selectable` true on buttons so it can be added.

---

## 6. What makes it ours vs Aether

Kept on purpose, because the owner asked for the feel: dark panels, chunky stroked type, bright buttons, red/yellow/blue chips, toast strip, quick-open and instant-close timing, results beat.

| Element | Aether [ref] | Ours |
|---|---|---|
| Display type | rounded sans, mixed case [R3] | Luckiest Guy, caps, heavier stroke |
| Panel body | pure black box, thin border in the category colour [R3] | ink gradient, steel border, category spine, hanging-scroll rods |
| Panel header | skewed parallelogram, halftone dots, white slash, icon [R3] | brush banner with a dry-brush tail, no dots, no slash, icon inside a tilted seal |
| Close | red round X hanging off the top right [R3] | square seal with crossed bars, inside the corner |
| Category colours | Towers purple, Shop magenta, Quests yellow, Crafting amber, Party green [R2] | Ninjas crimson, Market gold, Orders jade, Forge ember, Mission violet, Recruit cyan, Clan indigo |
| Buttons | flat, horizontal two-hue gradients (lime to yellow, red to magenta, blue to purple) [R3, R7] | block buttons: vertical one-hue fill, hard lip, face drops on press |
| Lobby menu | 2x4 grid of square tiles on the left, glowing borders [R2] | one bottom belt of 6 slabs with seals, in two groups |
| Menu set and order | Towers, Inventory, Shop, Quests, Trading, Crafting, Index, Battle Pass [R2] | Ninjas, Recruit, Forge, Orders, Clan, Market |
| Menu badge | red circle with "!" [R2] | tilted seal with a count |
| Lobby bottom | currency row, unit hotbar, segmented XP bar [R2] | belt only. Balance top right. Clan plate top left. Squad lives in panels |
| Play entry | walk into a ring, small PARTY button top right [R2, R8] | rings plus a large DEPLOY button in the right thumb arc |
| Quest tracker | "QUEST TRACKING" card with GUIDE tag [R2] | "CLAN ORDERS" card, a 44 px pill on phones |
| Roster layout | grid left, detail right, tool column between [R3] | squad strip on top, detail left, grid right, element tabs |
| Roster tools | search, lock, mass sell, broom, skin [R3] | element filter and one sort button |
| Equip action | lime EQUIP, crimson UNEQUIP [R3] | ADD TO SQUAD, BENCH (steel), tap a slot to swap |
| Card border | rarity colour [R3] | element colour. Rarity is pips |
| Card anatomy | "Level 0" top left, rarity word, name, cost [R4] | element mark top left, pips, name, cost in a dark footer |
| Stat icons | sword, bow sight, stopwatch [R3] | kunai, rings, hourglass, built from bars |
| HP bar | lime pill with diagonal hatch [R4] | steel-cornered bar, quarter ticks, colour by state, damage ghost, gate seal |
| Wave start | no banner [R1] | brush wave banner with the wave's element marks |
| Boss | no preview [R1] | 10 s boss banner with element and counter, docks into a boss bar |
| Vote | "Vote Start 0/1" and "Ready?" [R4] | "READY UP" with one pip per player, on the right thumb on phones |
| Enemy bars | name plate and numbers on every enemy [R15] | element disc always, bar after first hit, no names on grunts |
| Hit numbers | white turning red, starburst [R15] | size and colour by matchup: gold strong, white normal, grey weak |
| Placement UI | floating Place / Rotate / Cancel list with key caps [R5] | hint strip over the hotbar for mouse, thumb cluster for touch, reason on the button |
| Manage panel | left dock, UPGRADE, TARGET FIRST, SELL [R6] | adds the matchup line. RANK UP, AIM, RECALL. Docks right on phones |
| Toast | red strip faded at both ends [R1] | four kinds, colour spine, one-sided brush fade |
| Results layout | info and reward stacked left, buttons bottom left, EXP list right [R7] | verdict seal on top, three columns, buttons bottom right |
| Results wipe | two even stripes leaning right [R7] | three uneven ink slashes leaning left with a paper edge, then a stamp |
| Results buttons | lime REPLAY, red-magenta EXIT [R7] | AGAIN (go), RETURN (steel) |
| Claim | button text changes, no juice [R1] | coins fly to the pill, pill counts up |
| Quest layout | list plus a description pane and one CLAIM [R10] | one column, claim on the row, CLAIM ALL |
| Daily | none seen | 7-day stamp strip |
| Recruit | 3D line-up, pity as three text lines, 7.4 s cut-scene [R11] | paper calling scroll, oath stamp card, 3.2 s skippable scroll reveal |
| Crafting | grid plus ingredient strip and quantity stepper [R14] | three columns: gear, anvil with compare chips, needs with have / need |
| Shop | two wide cards per row, BUY, ODDS, gift [R9] | stall cards by tab, WHOLE TEAM tag, OWNED stamp |
| Settings | side tabs, tick and cross buttons, cascade [R13] | one list with section caps, toggles and step sliders |
| Party | avatars left, mode and map lists, skull difficulty, bottom bar [R8] | war table: where, how hard, who. Oni elements shown. Player flags |
| Tabs | grey buttons, lime when selected [R10] | paper tags, selected is paper with ink text |
| Loading | starfield, light cone, glint, cloud-glyph ring [R12] | ink wash, seal slam at the glint beat, enso ring |
| Transition | black fade with a light line [R1] | ink slash wipe |
| Currency | coin, gem, moon icons at bottom centre [R2] | square-holed match coin, koban for clan coins, top right |

---

## 7. Implementation notes for builders

### 7.1 Files

| Path | Holds |
|---|---|
| `src/client/Ui.luau` | the facade every client script already requires. Keeps all M1 names. Re-exports the modules below |
| `src/ui/Tokens.luau` | every colour, type size, radius, spacing step and category, element and rarity table from section 1 |
| `src/ui/Motion.luau` | named `TweenInfo`s from section 3 and the reduced-motion switch |
| `src/ui/Layout.luau` | layers, scale, compact switch, input mode, safe reserves |
| `src/ui/Marks.luau` | every mark and clan stroke from 1.6 and 1.7 as bar tables |
| `src/ui/kit/*.luau` | one module per component in section 2 |
| `src/ui/panels/<Name>.luau` | one module per screen in section 4 |

`src/ui/` is already mapped for native UI in the roadmap [R19]. The builder adds it to `default.project.json` if it is not there.

### 7.2 Layers

| Layer | `DisplayOrder` | `ScreenInsets` | Holds |
|---|---|---|---|
| `Hud` (existing `Ui.gui`) | 10 | CoreUISafeInsets | match HUD, lobby HUD |
| `Topbar` | 11 | TopbarSafeInsets | compact gate bar, compact balance |
| `Panels` | 20 | CoreUISafeInsets | panels, results, mission |
| `Overlay` | 30 | CoreUISafeInsets | toasts, banners, tooltips, confirm dialogs |
| `Backdrop` | 19 | None | dim behind panels |
| `Curtain` | 100 | None | loading |

All: `ResetOnSpawn = false`, `ZIndexBehavior = Sibling` [R21]. Each layer has one root Frame sized `fromScale(1 / s, 1 / s)` with a `UIScale` of `s`. Children then use fractions of the screen for scale and du for offset.

### 7.3 Kit API

Existing functions keep their signatures: `Ui.new`, `Ui.corner`, `Ui.stroke`, `Ui.gradient`, `Ui.text`, `Ui.button`, `Ui.setButtonColors`, `Ui.coin`, `Ui.portrait`, `Ui.toast`, `Ui.rangeRing`, `Ui.tintRing`, `Ui.fit`. `Ui.fit` becomes a no-op once a script moves onto a layer.

**Layout and state**

| Function | Returns | Notes |
|---|---|---|
| `Ui.layer(name: string)` | `Frame` | root of a layer from 7.2 |
| `Ui.scale()` | `number` | current `s` |
| `Ui.compact()` | `boolean` | true under the 500 px line |
| `Ui.onLayout(fn: (compact: boolean, s: number) -> ())` | `RBXScriptConnection` | fires on resize and mode change. Panels rebuild positions here |
| `Ui.input()` | `"Mouse" \| "Touch" \| "Gamepad"` | from `PreferredInput` |
| `Ui.onInput(fn)` | connection | show or hide key caps and hint strips |
| `Ui.reducedMotion()` | `boolean` | system flag or the setting |
| `Ui.reserve(side: "Left" \| "Right")` | `Rect` | thumb reserves in du, read from the live jump button when present |
| `Ui.place(obj, regular: {anchor, pos, size}, compact: {anchor, pos, size}?)` | none | applies the right set and re-applies on layout change |

**Primitives**

| Function | Parameters |
|---|---|
| `Ui.label(parent, style: "D1".."B3", text, props?)` | sets font, size and stroke from the table in 1.3 and 1.4 |
| `Ui.mark(parent, name: string, size: number, color: Color3, props?)` | any mark in 1.7 |
| `Ui.strokeMark(parent, id: "S1".."S4", size, color, transparency)` | clan strokes |
| `Ui.seal(parent, { mark: string?, text: string?, color: Color3?, size: number, rotation: number? })` | default colour `SEAL`, rotation 5 |
| `Ui.brush(parent, { color: Color3, size: UDim2, rotation: number? })` | brush banner body with tail |
| `Ui.spine(parent, color, side: "Left" \| "Top")` | 4 du bar |
| `Ui.pips(parent, { count: number, lit: number, size: number?, color: Color3? })` | returns `{ set(lit) }` |
| `Ui.tween(obj, motion: string, goals, opts?)` | `motion` is a row name from section 3. Swaps to the fallback under reduced motion. Cancels the running tween on the same property |

**Controls**

| Function | Parameters | Returns |
|---|---|---|
| `Ui.btn(parent, { text, kind, size: "Large" \| "Medium" \| "Small" \| "Icon", mark?, cost?, key?, onTap, whyDisabled?: () -> string? })` | kinds from 1.2 | `{ instance, setText, setKind, setCost, setEnabled, setBusy }` |
| `Ui.close(parent, onTap)` | seal close at the standard spot | `TextButton` |
| `Ui.tabs(parent, { items: { { id, label?, mark?, badge? } }, selected, onChange })` | | `{ select(id), setBadge(id, n) }` |
| `Ui.toggle(parent, { value, onChange })` | | `{ set(value) }` |
| `Ui.stepper(parent, { value, min, max, onChange })` | | `{ set(value) }` |
| `Ui.level(parent, { value, steps: 10, onChange })` | step slider | `{ set(value) }` |
| `Ui.tooltip(target, content: string \| () -> { title: string?, body: string })` | hover or long press | disconnect function |
| `Ui.badge(target, count: number \| boolean)` | 0 or false removes it | none |
| `Ui.confirm({ title, body, yes: { text, kind }, no: { text }, onYes })` | Overlay layer | none |

**Data display**

| Function | Parameters | Returns |
|---|---|---|
| `Ui.chip(parent, { stat: "Damage" \| "Range" \| "Cooldown", value, next?, variant: "Value" \| "Compare" \| "Mini" })` | | `{ set(value, next?) }` |
| `Ui.unitCard(parent, { unitId, variant: "Hotbar" \| "Grid" \| "Mini", key?, level?, cost?, onTap })` | | `{ instance, setState(state), setCost(n, affordable) }` with states from 2.4 |
| `Ui.slot(parent, { index, locked?, onTap })` | empty squad or hotbar slot | `{ fill(unitId), clear() }` |
| `Ui.rewardTile(parent, { kind: "Coins" \| "Xp" \| "Unit" \| "Item", amount?, id?, size? })` | | `{ setClaimed(bool) }` |
| `Ui.row(parent, { mark?, title, sub?, spine?, right: Instance? })` | list row | `{ instance, setDone(bool), setProgress(n, max) }` |
| `Ui.bar(parent, { kind: "Gate" \| "PathGate" \| "Oni" \| "Boss" \| "Xp" \| "Progress", size, element? })` | | `{ set(value, max) }` |
| `Ui.pill(parent, { currency: "Cash" \| "Coins" \| "Xp", value, onPlus? })` | | `{ set(value, animate: boolean?), anchor() }` where `anchor` is the fly-to point |
| `Ui.countUp(label: TextLabel, from, to, opts: { kind: "Gain" \| "Spend" \| "Reward", format? })` | durations from 2.14 | cancel function |
| `Ui.flyCoins(from: GuiObject, toPill, count: number?)` | | none |

**Feedback**

| Function | Parameters |
|---|---|
| `Ui.toast(message: string, kind: "error" \| "info" \| "reward" \| "team"?)` | default `error`, so M1 calls keep working |
| `Ui.setToastOffset(y: number)` | used by the vote card and boss bar |
| `Ui.banner.wave({ wave, total, elements: { string }, last: boolean? })` | Overlay layer |
| `Ui.banner.boss({ name, element, weakTo, seconds: 10 })` | returns `{ toBar(): BarHandle }` |
| `Ui.vote({ title, buttonText, players: number, onVote })` | returns `{ setVotes(n), setVoted(bool), destroy() }` |
| `Ui.curtain.show(tip: string?)` and `Ui.curtain.hide()` | `show` yields until covered. `hide` enforces the 1.2 s minimum |

**Panels**

| Function | Parameters | Returns |
|---|---|---|
| `Ui.panel({ id, title, category, size: "Full" \| "Narrow" \| "Wide", build: (body, header) -> (), onOpen?, onClose? })` | registers a panel. `Full` 940 x 530, `Narrow` 560 x 530, `Wide` 1160 x 620 | panel handle |
| `Ui.open(id, args?)` | closes or swaps the current one, plays the open, hides HUD groups | none |
| `Ui.close()` | instant close, restores HUD groups | none |
| `Ui.current()` | | `string?` |
| `Ui.hudGroup(name, obj)` | tags HUD parts so `Ui.open` can hide and restore them | none |

A panel module returns `{ id, title, category, size, build(body, header, ctx), refresh(state)? }`. It never creates a `ScreenGui` and never parents outside `body` and `header`.

### 7.4 Rules that keep many agents consistent

1. No raw `Color3.fromRGB`, `TweenInfo.new`, `Enum.Font` or `UDim.new(0, n)` radius outside `src/ui/Tokens.luau`, `Motion.luau` and the kit. A grep for these in `src/ui/panels/` and `src/client/*.client.luau` must come back empty for new code.
2. Positions go through `Ui.place` with a regular and a compact set. A panel that only has one set must say why in a comment.
3. Every tappable goes through `Ui.btn`, `Ui.unitCard`, `Ui.slot`, `Ui.tabs`, `Ui.toggle` or `Ui.close`. Those enforce the 50 du hit size.
4. Every disabled button has `whyDisabled`. The kit turns it into the shake and the toast.
5. All player-facing strings live in `src/shared/Strings.luau`, keyed. Section 6's own words are the starting set. Do not reuse Aether's strings.
6. Server owns state. A panel reads attributes or a state table and fires a remote. It never changes coins, squads or progress on its own [R19].
7. Heavy panels (Recruit stage, portraits) build at load, hidden, so first open is instant [R1 section 10].
8. After building a screen, capture it in Studio at 1920x1080 and at 667x375, and check: nothing in the reserves, nothing under 44 px, no text under 11 px, no clipped text.
9. Migration of M1 code, in order: move `Hud` onto layers and du. Swap raw colours for tokens. Replace the kanji tile with `Ui.mark(..., "Oni")`. Swap `Ui.button` calls for `Ui.btn`. Rebuild results and the manage panel to 4.3 and 4.4. Each step is its own commit.

### 7.5 Checks to run in Studio before relying on them

| Item | Why | Fallback |
|---|---|---|
| `UIStroke.StrokeSizingMode = ScaledSize` scales text strokes under `UIScale` | docs list it without behaviour [R25] | kit multiplies thickness by `s` |
| `UIGradient` under a `UIStroke` gives the enso fade | needed for the spinner | three pulsing pips |
| `TopbarSafeInsets` free width on a 667 px phone fits 430 du | top bar content varies [R23] | gate bar on the Hud layer at y 4 |
| Robux glyph `utf8.char(0xE002)` renders in Luckiest Guy and Fredoka One | font coverage | the text "R$" |
| Live jump button rectangle from `PlayerGui.TouchGui` | reserves depend on it [R26] | table in section 5 |
| Move stick area against the left reserve (190 x 200 du) | stock value taken from the default control scripts, not from a doc | widen the reserve, shift the belt right |
| `GuiService.ReducedMotionEnabled` readable from a LocalScript | marked hidden in the reference [R23] | the Settings toggle alone |

### 7.6 Open questions for the orchestrator

| # | Question | This spec assumes |
|---|---|---|
| 1 | Are match cash and clan coins one currency or two? | two values, two marks (holed coin, koban) |
| 2 | May M1's UPGRADE, TARGET, SELL become RANK UP, AIM, RECALL? | yes |
| 3 | Is the DEPLOY shortcut allowed beside walk-in rings? | yes, opens the same Mission screen |
| 4 | Does unit facing matter? If not, drop TURN | TURN exists |
| 5 | Is Shade a fifth element? | reserved colour and mark only |
| 6 | Recruit costs, batch size and guarantee count | placeholders, M5 spec decides |
| 7 | Gate bar radius changes from 13 to 8 and gains ticks. This alters an approved M1 look | yes, small change |
