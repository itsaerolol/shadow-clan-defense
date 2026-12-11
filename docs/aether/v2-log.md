# Aether Tower Defense: reference log for files (2) and (3)

Sources: `ref/AetherReference (2).mp4` (7:05, called F2) and `ref/AetherReference (3).mp4` (0:34, called F3). 1920x1080, 30 fps.
Purpose: design reference only. Describe, do not copy. UI labels are quoted short.

## 0. Method notes and caveats (read first)

- AUDIO IS SILENT. Both files carry an AAC track but it is digital silence (ffmpeg volumedetect: mean -91 dB, max -91 dB for the whole of both files). No SFX or music can be measured. Section 5 lists only cues that the visuals imply, marked "inferred".
- Time base. All times below are real video seconds measured on direct frame pulls and 30 fps bursts. The 0.5 fps overview sheets are labeled about 1.0 s early (fps filter rounding), and the 2 fps sheets of F3 about 0.25 s early. I corrected these by image matching against direct pulls. Wave start times in 3.3 are from the 0.5 fps sheets plus the 1 s correction, so treat them as +/- 1.5 s.
- "observed" = measured from frames (30 fps, 20 fps or 10 fps bursts, step stated). "estimated" = judged by eye or inferred from fewer frames.
- Percent positions are of the 1920x1080 frame. Colors are hex estimates read off frames.
- Both files are a single player (name Aero, display "Level 1", avatar in black ninja outfit) on desktop (mouse cursor, hover cursor is a pointing hand). Roblox top bar sits at top left (logo, menu, chat, mic). Roblox native dialogs (Favorite Item, teleport screen) appear and are not part of the game's own UI.
- Game version name seen on the Roblox teleport card: "Aether Tower Defense [ATLANTIS]".

## 1. Timestamped breakdown, F2

| Time (s) | Player does | Screen / flow | UI change | Animation / VFX | Sound |
|---|---|---|---|---|---|
| 0.0 | Recording starts | Loading screen with an OBS window floating over it | none | none | silent |
| 0.25-1.3 | waits | Loading screen "AETHER TOWER DEFENSE" wordmark, "Loading..." text, spinner ring | spinner (ring of swirl glyphs) rotates under the logo | purple spotlight cone from top center, small stars, a cursor dot | silent |
| 1.4 | none | Hard cut to lobby (Story hub) | lobby HUD fully present on first frame (no HUD intro) | none seen | silent |
| 1.5-3.8 | stands next to another player (nameplate "Level 31", "VIP") | Lobby | nameplate stack: "Level 1"/"VIP", level, name | blue energy dome around the player (aura) | silent |
| 3.8-14 | walks the hub | Lobby: yellow portal gate, "AFK Area" sign, Story torii and stairs | HUD static | world only | silent |
| 14.5 | clicks Inventory | Inventory panel (Material tab, item "Fin", Epic, Owned 2x) | panel opens, left tabs MATERIAL/CRATE/SKIN/EMOTE/EMOJI/ARTIFACT | panel rises about 54 px and fades in over about 270 ms, world blurs | silent |
| 15.5-16.4 | clicks tabs | Inventory: Crate, Skin ("NO SKINS OWNED"), Emote ("Look Out", NOT EQUIPPED, green EQUIP) | active tab turns green, pressed tab darker, content swaps in one frame | none | silent |
| 16.45 | clicks Towers | Towers panel opens (replaces Inventory) | search bar, "3/100" capacity, list of 3 cards, empty detail | same open slide | silent |
| 17.5 | selects Elenia | Towers: detail pane shows Elenia (Rare) portrait, stats 5 / 13 / 1.8, green EQUIP | portrait is a live 3D model | none | silent |
| 18.5-19.5 | presses EQUIP | Towers: button flips to UNEQUIP, hotbar slot 3 fills with Elenia | hotbar (behind panel) gains a third card | none | silent |
| 23.5 | clicks Fighter then Elenia | Towers: detail swaps (Fighter Common stats 2 / 7.5 / 1) | detail swap is instant | none | silent |
| 25.2 | closes panel | Towers closes | panel gone in 1 frame (33 ms), blur releases | cut | silent |
| 25.3-27.0 | walks onto bridge toward purple ring (Story entrance) | Lobby, Story Area | HUD static | ring pulses purple, orange ground rings | silent |
| 27.1-28.9 | none | Loading screen (teleport into party scene) | wordmark fades up, star flare sweeps over the "A" (28.0-28.3), "Loading..." + spinner appear 28.15 | spotlight fade, thin light streak 28.5-28.9 | silent |
| 28.9-29.1 | none | Party / Story select panel fades in over dark | letterbox bar at bottom, panel, 4 pad slots | scene fades up from black in about 150-250 ms | silent |
| 29.1-37.8 | hovers, looks at Story mode, Goblin Cave, difficulty NORMAL, rewards | Party panel (see 3.5) | "Chapter 1 / 20 waves / 1-4 players" | none | silent |
| 37.8 | presses START | Party panel | cut to black next frame (37.98) | none | silent |
| 38.0-38.5 | none | Loading screen again | black, two thin horizontal lines, spotlight, wordmark fades up in about 250 ms (38.1 gray, 38.35 full) | star flare at top-left of the "A" | silent |
| 39.5-40.2 | none | Loading with spinner | "Loading..." and spinner | rotation | silent |
| 40.2-42.8 | none | Roblox teleport screen (gray, icon + "Game" + tiny text, rotating translucent square) | Roblox native | slow rotating card | silent |
| 43.5-44.4 | none | Loading again with spinner | same | same | silent |
| 44.4-45.2 | none | Loading exits into match | wordmark and spinner vanish in 1 frame (44.4 to 44.5), spotlight fades about 300 ms, thin light streak at about 50 percent height 44.6-45.0 | match scene fades up from black 44.9 to 45.2 (about 300 ms) | silent |
| 45.2 | none | Match, pre-wave: top HP bar "300/300", "Wave: 0/20", "01:00", card "Vote Start 0/1" with green "Ready?" | match HUD (see 3.7) | player has dark ring at feet | silent |
| 46-52 | walks | Match, wave 0 | camera orbits to a high 3/4 view | cyan arrow decals on the enemy path pulse and slide | silent |
| 52-57 | picks card 3 (Elenia 450) | Placement | green translucent ghost, white dashed range circle, small menu "Place / Rotate / Cancel" next to ghost | ghost follows cursor | silent |
| about 56.3 | places Elenia | money 800 to 350 | tower appears with cyan ring | placement flash (see 4) | silent |
| 56.6-58.4 | picks card 1 (Fighter 300), moves ghost | Placement | same | existing tower discs turn red-brown during placement (grid hint) | silent |
| 58.47-58.9 | places Fighter | money 350 to 50 | stat card "Fighter [Aero] Lv.0 / CLT 1 / RNG 7.5 / STR 2" floats above tower for about 270 ms | white light-beam burst and slash streak, thin expanding ring with sparkles, about 400 ms | silent |
| about 59.5 | presses Ready? | Wave 1 begins (counter 1/20, timer 01:00 then counts down) | card disappears | goblins (green) walk the path | silent |
| 61-75 | waits, collects income | Wave 1-2 | money climbs 58, 66, 192 | enemy red HP bars with names ("Goblin 4/4"), red damage numbers | silent |
| 73.5-75.75 | clicks placed tower | Upgrade panel opens left | panel fades in (translucent 73.5, solid 73.75); stats Elenia 5 -> 8 damage, upgrade button $300 | stat card above tower | silent |
| 74.75-75 | clicks another tower | Panel swaps content to Fighter | content swap in one frame, panel stays | none | silent |
| 77-185 | places and upgrades repeatedly (Elenia, Harvester, Fighter), waves 3-9 | Match loop | upgrade button green when affordable, grey when not | each hit: white number then red number, yellow-white star burst | silent |
| 140-143 | none | Wave 7: drop toast under HUD "Goblin Blood x1" (Epic, purple) | strip slides in 140.2, holds about 2.7 s | fade-in about 250 ms | silent |
| 186-189 | none | Wave 9-10: green translucent AoE dome ring around a tower cluster | pulses with light shafts about every 0.7 s | persistent while buff/attack active | silent |
| 211 | none | Wave 10: "Skip Wave? 0/1 [Skip?]" card appears (about 40 s left) | same slot as Vote Start | none seen | silent |
| 226.7-227.3 | none | Wave 11: big explosion at enemy pack | none | yellow-orange starburst, orange shard streaks, smoke and embers, about 0.5 s | silent |
| 232-241 | drags ghost over path | Invalid placement | range circle turns RED dashed, tower discs red | red state while invalid | silent |
| 265 | upgrades Fighter | Upgrade panel shows MAX LEVEL at Lv.4 (Damage 11, RNG 8, CLT 0.45, Total 3,722$) | grey disabled button | none | silent |
| 345 | none | Roblox native "Favorite Item" dialog pops over the game (not game UI) | native | none | silent |
| 357-408 | waits | Wave 19 drop toast "Golden Goblin's Bag x1"; wave 20 boss "Necromancer Goblin" (402/3,000 shown) | big HP bar with name, snowflake status icon "99%" | many hit sparks | silent |
| 407.63 | last enemy dies | Results panel pops in | panel frame appears tilted and translucent, settles in about 5 frames | see 4 | silent |
| 407.77-408.37 | none | Results panel is EMPTY (black rounded box, white border) for about 0.6 s | placeholder only | none | silent |
| 408.40-408.67 | none | Results content reveals | content fades in while a lime green slanted stripe wipe sweeps left to right (about 8 frames) | stripe wipe, then green border and red X appear | silent |
| 408.7-411.8 | hovers REPLAY / EXIT | Results: "Chapter 1 - Goblin Cave / NORMAL / Playtime: 05:47 (05:47)", REWARD 600x Coins, 100x Exp, tower EXP list | hover darkens buttons | none | silent |
| 411.9 | clicks EXIT | "Return To Lobby / Are you sure to go back to lobby?" popup with Return (red) and Decline (grey) | popup pops in | small scale-in | silent |
| 414.8-415.25 | clicks X (closes results) | Results closes | green stripe wipe again, panel tilts, shrinks and slides down-left, gone in about 400 ms | stripe wipe | silent |
| 416-417 | leaves | Roblox teleport card with game thumbnail "Aether Tower Defense [ATLANTIS]" | native | none | silent |
| 418-419 | none | Loading screen with spinner | same as before | same | silent |
| 420-422 | none | Lobby again: coins 1,136, hotbar cards now "Level 3 / Level 3 / Level 5", bar "LV.2(68/200xp)" | numbers updated on first frame | none | silent |
| 424+ | none | Recording software and Roblox launcher visible | none | none | silent |

## 2. Timestamped breakdown, F3 (settings tour, lobby, level 2)

| Time (s) | Action | Screen | UI change | Animation | Sound |
|---|---|---|---|---|---|
| 0.0-1.9 | idle, blue aura around player | Lobby (Level 2 hotbar, coins 1,136) | none | aura fades at 1.0 | silent |
| 1.95 | holds the wheel key | Emote wheel (4 quadrants, all "Empty") | background blur plus darken engages in 1 frame, HUD dims | wheel scales about 0.36 to 1 in about 230 ms (2.03 to 2.27) | silent |
| 2.85-3.1 | releases key | Wheel closes | blur releases in 1 frame (2.88), wheel shrinks about 1 to 0.4 over about 0.25 s | scale-out | silent |
| 3.97 | clicks gear | Settings opens | blur on at 4.05 (1 frame), panel rises, tab buttons cascade | about 0.45-0.5 s total (see 4) | silent |
| 4.5-5.75 | idle | Settings, GAMEPLAY tab, magenta "code" ticket icon at bottom left of the tab column | none | none | silent |
| 5.78 | closes | Settings closes | panel gone in 1 frame (at 20 fps), blur releases over about 100 ms | cut | silent |
| 6.27-6.8 | reopens | Settings opens again | same cascade but ribbon already present | about 0.45 s | silent |
| 8.0-9.5 | GAMEPLAY | toggles: Auto Skip Wave, Trade Enabled, Skip Summon Animation, Party Invites from Friends Only | green check / red X swap | swap in 1 frame (see 4) | silent |
| 10.5-14.5 | VISUALS | Show Shadows, Set Night, Visual Effects (Off / Minimal / On), Damage Indicators | selected segment green | toggles flip in 1 frame; "Set Night" turns the lobby sky dark live (about 15.5) | silent |
| 18.5-22.0 | AUDIO | Music Volume and SFX Volume sliders, default 50 percent | big white percent readout left of the track, white square handle | handle drags with pointer, percent updates live (13, 28, 98, 86, 74 seen) | silent |
| 22.3-25.9 | UI | "UI Scale" slider 100 percent, dragged down to 89, 79, 97, 77 | whole HUD (menu grid, currency, hotbar, panel) rescales live | live rescale, no easing visible | silent |
| 26-29.5 | AUTO SELL | toggles Auto Sell Common, Rare, Epic, Legendary, Mythic (all X) | one flips to check at 27.4 | instant swap | silent |
| 29.6 | clicks the code ticket | "Input Code for Gift!" popup | parent panel dims in 1 frame, popup contents appear within about 3 frames | near-instant | silent |
| 30-32.5 | idle | popup: hint "Like, Favorite & Join the Group to redeem codes!", text box "Input your code..", blue REDEEM | none | none | silent |
| 32.6-33.0 | closes settings | Lobby | none | cut | silent |
| 33.5-34.5 | none | Recording software window appears | none | none | silent |

## 3. Screen inventory

### 3.1 Loading screen (all transitions, hub and match)
- Full screen near-black (#05020A). Wordmark "AETHER" (white serif display caps with a long sword-like A, subtle bevel), subtitle "TOWER DEFENSE" small spaced caps (#D8D0E0) under it. Wordmark centered at about 50% width, 33% height (frame 0.25: wordmark center y about 100/270 of 480 px tile = 37%). Purple ornamental swirl flourishes extend left and right of the wordmark (#7A2BB8 to #B04AE0 gradient lines, roughly 55% of width in total, thin tails).
- Backdrop: a violet spotlight cone from top center (#6B2A8E at 70 percent alpha fading to black at about 45 percent height) plus tiny white star dots and one drifting dot near the cursor.
- "Loading..." tiny text and a spinner ring at about 50% width, 65% height: ring of white swirl glyphs (8 cloud-swirl shapes) about 40 px wide that rotates; a faint tip line below it.
- Enters: black, 2 thin horizontal lines, spotlight fade-in, wordmark fade-up (about 250 ms), star flare crosses the "A".
- Exits: wordmark and spinner vanish in 1 frame, spotlight fades about 300 ms, a thin horizontal light streak holds about 400 ms, then the world fades up about 300 ms.
- Shown for: first load (about 1.3 s), entering party scene (about 1.8 s), match start (about 4.5 s including the Roblox gray teleport card), return to lobby.
- Frame: `frames/v2_0001_loading.jpg`.

### 3.2 Lobby HUD
- Left menu grid: 2 columns by 4 rows of square buttons, each about 140x135 px (7.3% W by 12.5% H), gutter about 12 px. Grid spans x 0.6% to 15.9%, y 23.6% to 76.4%. 44 pt rule met: each button is far larger than 44 pt.
  - Towers (purple #8E3BE0 rim, helmet icon), Inventory (brown/orange #C46A1A, satchel), Shop (crimson #D0245E, cart), Quests (yellow #E8C41C, scroll, red "!" badge #E02020 top right), Trading (green #22D060, two arrows), Crafting (amber #E08A10, anvil), Index (cyan #1CC8D0 rim, blue open book), Battle Pass (violet #8A3AD8 rim, winged shield).
  - Style: dark gradient tile (#150A25 to #2A1050), 4 px colored rim with soft glow, subtle star/sparkle texture, big icon, label bottom center in white rounded-bold with dark outline (about 26 px, Fredoka-like).
- Currency strip: y 74% to 78.7%, x 24.7% to 75%. Dark translucent gradient bar. Left to right: gold coin + "536", crystal gem + "5", blue moon orb + "0", small lavender pet/paint icon at the far right. Numbers white bold with dark outline, about 34 px.
- Hotbar (tower loadout): 5 cards, each about 155x150 px (8% W), y 80.4% to 94.6%, x 28.8% to 71.2%. Card: "Level 0" tab top left (black slash tab), rarity word tiny ("COMMON"), name bold white, cost "W300" in gold with won sign. Rarity color: common = light grey/white-pearl card (#CFCFCF), rare = blue card (#3AA0F0 border and art). Empty slots: dark charcoal rounded square with a faint cloud-swirl sigil.
- XP bar: x 24% to 76%, y 96.3% to 99%. Cyan-to-blue gradient fill with segment ticks, text "LV.1(118/150xp)" centered on top (white outline).
- Quest tracking: top right x 86% to 99.2%, y 4.8% to 16%. Header "QUEST TRACKING" with a white X (close) and a count "1". Card with 3 px lime-green border (#3FE35A), tag "GUIDE" in green, title "Clear Goblin Cave on Normal", sub "Clear Goblin Cave once on Normal difficulty.", progress bar "(0/1)". After closing, only the header remains.
- Top right small cluster (x 92.5% to 99.5%, y 0.5% to 3.7%): accessibility icon, gear, "PARTY" pill.
- Frame: `frames/v2_0003_lobby_hud.jpg`.

### 3.3 Inventory (F2 14.5 to 16.45)
- Frame x 12.9% to 87.1%, y 12.8% to 87.2% (about 74% W by 74% H). Black body (#050505), 3 px near-black border with a thin gold line.
- Title ribbon: slanted parallelogram plate at top left, x 9.9% to 49%, y 7.9% to 23.6%, orange-gold gradient (#E8A030 to #8A4A10) with halftone dots, bag icon, "INVENTORY" white bold.
- Left tab column: MATERIAL (green when active #5DEB2A), CRATE, SKIN, EMOTE, EMOJI, ARTIFACT as grey metallic buttons (#9A9A9A top, #5A5A5A bottom) with white caps text.
- Center: item grid (items are small squares with rarity tint, "2x" count). Search field on top ("ITEM NAME").
- Right: detail card: item name ("Fin"), rarity ("EPIC" in purple #C040E0), large item art, "Owned 2x", description line, grey button "None" (disabled state).
- Empty state: "NO SKINS OWNED" centered, detail "SELECT AN ITEM".
- Emote detail: static character portrait, "Status NOT EQUIPPED", green EQUIP.
- Close: red circle X (see 3.4 common), cut close.
- Frame: `frames/v2_0015_inventory.jpg`.

### 3.4 Towers (F2 16.45 to 25.2) and the shared panel chrome
- Same frame rect as Inventory. Ribbon purple (#8E2BE8 to #D060FF) with halftone dots, white slash line, helmet icon, "TOWERS".
- Row: search field (purple, x 15% to 43%, y 21.5% to 26.4%), magnifier button, capacity pill "3/100", "+" pill.
- Left grid: tower cards about 110x130 px. Card shows "Lv. 0" tab, art, name, "W300". A green rim means equipped.
- Right column icon buttons: sort/check list, lock, coins (pink), broom (red).
- Detail pane (x 58% to 86%): character portrait (live 3D model), name "Elenia" and "Rare" (blue), three stat chips: red sword (damage 5), yellow bow (range 13), blue stopwatch (cooldown 1.8), a person icon with placement limit "6", "skin" badge. Fighter shows limit "12".
- Action button full width of pane: green "EQUIP" or green "UNEQUIP" (#5DEB2A to #A8F03A, 56 px tall); grey when nothing selected.
- Shared close button: red circle (#E02020, 70 px, 6.5% of height) with white "X" and small white speed lines, hung over the top right corner of the frame. It is bigger than 44 pt.
- Panel open/close: see animation table (open = slide up and fade; close = cut).
- Frame: `frames/v2_0018_towers_panel.jpg`.

### 3.5 Party / Story select (F2 28.9 to 37.8)
- Different from lobby: a black letterbox strip fills the bottom 10% (y 90% to 100%). The Roblox topbar remains. Lobby HUD is hidden. Camera sits on a pad with 4 silhouette slots, each with a lime "+" square (invite). The player stands on slot 2.
- Main panel x 40.6% to 98.4%, y 17% to 75%. Black body, 3 px lime-green border (#4AD030). Ribbon: green (#2FE62F to #7BFF40) with arrows icon, "PARTY".
- Column A (x 41% to 55%): mode list: STORY MODE (selected, white 3 px border, sub "Clear chapters and follow the story", players "1~4"), INFINITE MODE ("Survive endless waves of monsters"), EVENT MODE ("Coming soon", dimmed), RAID MODE ("Up to 5 players"). Each row has a small people icon.
- Column B (x 56% to 69%): stages: Goblin Cave (Chapter 1, 20 waves, selected white border), Snow Field (Chapter 2, 20 waves), Atlantis (Chapter 3, 20 waves). Rows have dark image backgrounds.
- Column C (x 70% to 98%): stage image (screenshot of the map), "Goblin Cave", "Chapter 1", "20 waves", people "1~4". DIFFICULTY box: three square icons with skulls: NORMAL (green #30D060, selected white rim), HARD (gold #E8B020), EXPERT (purple #8A3AD8). REWARD box: coin tile "Coins" (600x) and blue "Exp" tile (100x).
- Buttons under panel: START (green gradient #52E030 to #9BFF3A, x 40.7% to 69%, 60 px tall) and CLOSE (crimson to pink #E0245E to #FF4080, x 69.5% to 98.4%).
- Bottom bar: BACK (grey rounded button, x 1.2% to 13.8%), hint text "Choose a stage and difficulty to play" (white small), INVITE PLAYERS (lime to yellow gradient button, x 71.5% to 84%), JOIN PARTY (purple #6A2AC8, x 86% to 98.7%). Button font: white bold sans caps about 18 px.
- Open: fades in from the loading screen (150-250 ms). Close: START ends in a hard cut to the loading screen.
- Frame: `frames/v2_0031_party_select.jpg`.

### 3.6 Settings (F3)
- Same rect as Inventory and Towers. Ribbon: brushed chrome metal (#E0E0E0 to #606060) with halftone dots, black gear icon, "SETTING" in grey-white.
- Left tab column x 14.6% to 31%, buttons about 310x76 px: GAMEPLAY, VISUALS, AUDIO, UI, AUTO SELL. Active = bright lime (#5DEB2A to #8EF03A, white text), inactive = grey metal gradient. Magenta/violet "ticket" icon button (code redeem) at the bottom of the column (x 15% to 20.5%, y 73% to 83%).
- Right: scrolling list of setting cards. Card = dark rounded box (#141414) with 2 px grey border, title bar (black strip, white bold 34 px: "Auto Skip Wave"), control at right or bottom.
- Toggle: 110x110 px rounded square, green check on lime gradient (#5BE92B to #B7E32D) for ON or white X on red-to-magenta gradient (#E8283C to #9B1FA8) for OFF, black outline.
- Segmented control (Visual Effects: Off / Minimal / On): three grey buttons, selected one lime.
- Slider (Music Volume, SFX Volume, UI Scale): large white percent text at left (44 px), track black with periwinkle fill (#7D86C8), white rounded square handle about 36 px.
- Items by tab: GAMEPLAY: Auto Skip Wave, Trade Enabled, Skip Summon Animation, Party Invites from Friends Only. VISUALS: Show Shadows, Set Night, Visual Effects, Damage Indicators. AUDIO: Music Volume, SFX Volume. UI: UI Scale. AUTO SELL: Common, Rare, Epic, Legendary, Mythic.
- Code popup: "Input Code for Gift!" in a dark rounded card with violet 2 px glow border (x 31% to 69%, y 37% to 63%), hint strip, text field "Input your code..", blue REDEEM button (#3A40D8), small red X close.
- Frames: `frames/v3_0012_settings_visuals.jpg`, `frames/v3_0020_settings_audio.jpg`, `frames/v3_0030_code_popup.jpg`.

### 3.7 Match HUD (F2 45.2 to 408)
- Roblox top-left cluster and a top-right icon cluster (accessibility, leave door, headset, gear) x 92.5% to 99.5%.
- Base HP bar: x 31.3% to 68.7%, y 1.2% to 4.3%. Bright green (#18D018 to #0AA80A) with a diagonal hatch pattern, thick black outline, text "300/300" white bold centered. Never changed in the run (no leaks).
- "Wave: 0/20": left under bar at x 32.4%, y 5.9%, white bold 26 px with black outline. Timer "01:00" right aligned x 66%, y 5.9%. Timer counts down per wave.
- Vote card (pre-wave) and Skip card (wave end): x 41.4% to 58.6%, y 9.3% to 14.6%. Dark translucent rounded box (#101010 at 85%). Text: "Vote Start" / "Skip Wave?" in gold-orange (#FFC933), count "0/1" white, button green (#18E018) with white bold "Ready?" / "Skip?".
- Drop toast: horizontal dark strip beneath the wave row, centered, x 32% to 68%, y 11% to 14%. Icon + colored item name + "x1". Name colors: purple for Epic ("Goblin Blood"), blue ("Copper x3"), orange ("Golden Goblin's Bag").
- Money: "W800" gold with black outline at x 49.5%, y 83%, above hotbar. Updates live.
- Hotbar: 5 cards at y 86.6% to 98.8%, x 30.5% to 69.5%, each 7% W by 12.2% H. Card layout: "Level 0" tab top left, "[1]" key hint top right, rarity word, name, cost. Cost number turns RED when the player cannot afford it (seen 75 to 100 s) and gold or white when affordable. Rare card has blue border. Empty slots show "[4]" and "[5]".
- Enemy overlay: world-anchored red HP bar (#D01818, black frame) with white name text above ("Goblin", "Heavy Goblin", "Boomer Goblin", "Vanguard Goblin", "Elite Goblin", "Tanker Goblin", "Necromancer Goblin") and "cur/max" text ("18/20", "258/350", "402/3,000"). Clumps stack bars vertically. Boss bar is wider.
- Damage numbers: bold, red (#E8283C) with thick white outline for normal; first frame white (see animation table).
- Player nameplate above avatar: "Level 1" orange, name "Aero" white.
- Tower ring: cyan (#20E0D0) thin ring on ground under each tower. Existing rings turn red-brown filled discs while placing.
- Frames: `frames/v2_0046_vote_start_hud.jpg`, `v2_0211_skip_wave_vote.jpg`, `v2_0141_drop_toast.jpg`, `v2_0403_boss_necromancer.jpg`.

### 3.8 Placement
- Pick a hotbar card (key 1-5 shown on the card) to spawn a green translucent ghost under the cursor. A white dashed circle shows the range. A mini menu sits to the right of the ghost: Place (green icon), Rotate (gold "R" key icon), Cancel (red X icon), each row about 28 px high, white labels, dark box (#101010).
- Invalid: range circle turns red dashed, existing tower rings become red discs.
- Frames: `v2_0053_place_ghost_menu.jpg`, `v2_0236_invalid_placement_red.jpg`, `v2_0058_place_flash.jpg`.

### 3.9 Upgrade panel and tower info card
- Panel anchored LEFT of screen regardless of tower location: x 1.2% to 32.3%, y 34.3% to 65.9%. Dark glass (#101820 at 85%) with 2 px blue-green border.
  - Left third: tower name ("Elenia" 30 px bold, rarity "Rare" blue below), 3D character portrait, hourglass badge "NUM 1/6" (placed count / limit).
  - Right two thirds: row "LEVEL  Lv.0 > Lv.1" in a header chip; three stat bars: red "Damge 5 > 8" (typo is in the game), yellow-green "RNG 13 > 13", blue "CLT 1.8 > 1.75"; section "UPGRADE" with "Total 450$" on the right, wide button "UPGRADE $ 300" (green when affordable, grey when not, "MAX LEVEL" when maxed), small key tag "E". Bottom row: "TARGET FIRST" (blue to purple gradient) and "SELL" (red to pink).
  - Red circle X at top right corner of the panel (about 40 px).
- Info card: world-anchored dark card above the selected tower: "Fighter [Aero]" with rarity "Common", "Lv.0" right, then three bars CLT (blue), RNG (yellow), STR (red) with values. Shown on hover/select.
- Frame: `v2_0075_upgrade_panel.jpg`.

### 3.10 Results
- Center panel x 25% to 75%, y 24.8% to 75%. Black body with 3 px border: white while building, then lime (#6BE030) after reveal. Rounded 20 px. Faint smoky swirl texture in black.
- Left: top box "Chapter 1 - Goblin Cave" (lime), "NORMAL" (yellow-green), "Playtime: 05:47 (05:47)" (white bold 30 px). Below: "REWARD" box with item tiles: gold "Coins" tile (rarity-card style, "600x" on its top) and blue "Exp" tile ("100x"). Buttons: REPLAY (lime gradient) and EXIT (crimson to pink), 240x56 px each.
- Right column (x 58% to 76%): halftone-dot dark box with a list of the 3 towers: portrait, name, "Lv. 0 -> 3", "+660 EXP (35%)" in gold, yellow progress bar (Fighter), Harvester "Lv. 0 -> 3 +780 EXP (67%)", Elenia "Lv. 0 -> 5 +2000 EXP (83%)".
- Red circle X close top right.
- Return To Lobby popup: black box with title icon, "Return To Lobby", body "Are you sure to go back to lobby?", buttons Return (dark red, pressed look) and Decline (grey), small red X.
- Frames: `v2_0408_results_wipe.jpg`, `v2_0410_results_final.jpg`, `v2_0413_return_lobby_popup.jpg`.

### 3.11 Emote wheel (F3)
- Circle about 610 px diameter (56% of height), center slightly above screen center (x 50%, y 48%). Black (#0A0A0A) disc with 4 equal quadrants separated by 6 px grey lines and a thin grey ring (#555). Each quadrant has a label ("Empty") in grey-white 24 px at the inner edge. While open: world blurred and darkened, left menu and HUD dimmed to about 40%.
- Frame: `v3_0002_emote_wheel.jpg`.

### 3.12 Not seen in F2 or F3
Shop, Quests, Trading, Crafting, Index, Battle Pass panels, summon/gacha, AFK area, wave start banner, defeat screen were not opened in these files. Another file covers some of them (see v1a/v1b frames).

## 4. Animation and juice spec

Durations are in ms. "observed" = measured on 30 fps unless stated. Percent of screen on 1080p.

| Trigger | Duration | Easing | Scale / offset values | Layering and notes | Basis |
|---|---|---|---|---|---|
| Inventory / Towers panel open | about 270 (9 frames) | ease-out (steps per frame in px: 13, 10, 10, 8, 5, 3, 3, 2, 0) | panel top edge moves 250 -> 196 px (54 px = 5% of H) upward; width constant, no scale, no overshoot | content (tabs, grid, detail) fades in over about 133 ms (4 frames) while body is already opaque; world blurs in the same frame | observed |
| Open another panel while one is open (Inventory -> Towers) | instant swap + replay of slide | n/a | n/a | no close animation on the first | observed (1 sample) |
| Towers panel close | 33 | cut | none | blur releases at the same frame | observed |
| Settings open | about 450-500 | ease-out, staggered | panel rises roughly 3-6% of H; tab buttons appear one every about 50 ms (GAMEPLAY and VISUALS first at 4.05, AUDIO and UI 4.15-4.20, AUTO SELL 4.25-4.30), each starts about 40% size and grows to full in about 150-200 ms; ribbon plate slides in last at 4.45 and the gear shows 4.40; a white diagonal glint line passes the ribbon 4.05-4.35 | blur ON in 1 frame at the first panel frame; second open (6.27) skips the ribbon intro | observed at 20 fps, easing estimated |
| Settings close | under 50 | cut | none | blur fades out over about 100 ms (5.80 partial, 5.85 clear) | observed at 20 fps |
| Emote wheel open | about 230 (7 frames) | ease-out | scale 0.36 -> 1.0 (diameter about 105 -> 290 tile px of 380, 160, 220, 235, 258, 280, 290) | blur + darken engage in 1 frame before the wheel finishes | observed |
| Emote wheel close | about 250 | ease-in/out, estimated | scale 1 -> 0.4 | blur releases first in 1 frame | observed (partial) |
| Toggle flip | 33 or less | cut | none visible | color and icon swap in one frame | observed at 15 fps |
| Settings code popup | about 100 | near cut | contents appear in about 3 frames; parent dims instantly | | observed (30 fps) |
| UI scale slider | live | none | whole HUD rescales continuously with the handle | | observed |
| Loading screen in | about 250 fade + flare | ease-out, estimated | wordmark fade from grey to white 38.1 -> 38.35 | spotlight first, then wordmark, then flare, then spinner | observed (8 fps) |
| Loading screen out | about 100 cut + 300 fade + 400 streak + 300 world fade | linear fades | | wordmark vanishes in one frame | observed (10 fps) |
| Party panel in | about 150-250 | linear fade | | fades from the dark loading exit | observed |
| Place tower (flash) | about 400 (58.47 -> 58.87) | quick in, linear out | white vertical beam plus horizontal slash streak peak 58.50-58.53 (frame 3-4), shrinks to diagonal streak 58.57-58.70, thin ring with 6 sparkles expands 58.63-58.77, gone by 58.87 | layered over the tower; tower appears inside the flash at 58.50; stat card shown 58.50-58.73 | observed |
| Info card (CLT/RNG/STR) | 270 visible | cut in, cut out | | world-anchored above tower | observed |
| Upgrade panel open | about 250 | fade + estimated scale 0.9 -> 1 | translucent (about 40% alpha) at 73.5, solid at 73.75 | left anchored | observed at 4 fps, rough |
| Upgrade panel content swap (select other tower) | 1 frame | cut | | panel stays | observed |
| Hit number | white spawn about 100 then red | pop then settle | spawn scale about 1.2x then 1.0x; red outline white; number stays about 0.6 s drifting little; white at spawn then red from the third frame | accompanied by a yellow-white starburst at the target for 3 frames (about 100 ms) | observed (30 fps) |
| Drop toast | in about 250, hold about 2.7 s | ease-out down | slides about 6-10 px down while fading | | observed (4 fps) |
| Explosion (pack kill) | about 500 (226.7 -> 227.3) | fast in, fade out | white flash (1 frame), yellow-orange starburst peak 226.8 about 280 px wide, orange shard streaks 226.9, smoke and embers 227.0-227.3 | | observed (10 fps) |
| Tower AoE dome | persistent, rim pulse about 700 | sine, estimated | green translucent flattened dome (#7CF0A0 at 35%), brighter rim, light shafts rising on each pulse | | observed |
| Results panel in | about 130 pop + 600 empty + 270 reveal | pop: ease-out; reveal: linear stripe | at 407.63 frame is tilted about -3 deg, translucent about 60%, white border; settles by 407.77 (5 frames); EMPTY black box 407.77-408.37; content fades in 408.40-408.67 while a lime slanted stripe (about 30 deg skew, 2 bands) sweeps left to right | red X and lime border appear at the end | observed (30 fps) |
| Results panel close | about 400 (414.8 -> 415.25) | ease-in, estimated | stripe wipe, then panel tilts, shrinks about 0.5 and slides down-left | | observed (8 fps) |
| Return To Lobby popup in | about 150 | scale-in, estimated | | | observed (10 fps) |
| Button hover | about 100 | | darkens (REPLAY -> dull green, EXIT -> dull red-brown) when pointer is over | | observed |
| Wave counter / timer | n/a | | timer text ticks each second, no tween | | observed |

## 5. SFX and music

The audio tracks of both files are digital silence (-91 dB). No SFX or music could be measured, aligned, or characterized. No tempo estimate is possible.

Inferred cue list from the visuals (design suggestions, not measurements):

| Visual moment | Time | Suggested cue |
|---|---|---|
| Panel open | F2 14.53, 16.45, F3 3.97 | short soft whoosh up, about 250 ms |
| Tab press / toggle flip | F2 16.1, F3 12.77 | tick or soft click, under 100 ms |
| Panel close (cut) | F2 25.2 | tiny down whoosh or none |
| Emote wheel open/close | F3 2.03, 2.88 | pop up / pop down, about 200 ms |
| Place tower flash | F2 58.50 | bright "shing" with sparkle tail, about 400 ms |
| Hit numbers | F2 186.8 | tiny impact tick per hit, high rate |
| Explosion | F2 226.75 | low thump plus bright crackle, about 500 ms |
| Results pop | F2 407.63 | stinger plus stripe whoosh at 408.43, about 400 ms |
| Loading star flare | F2 28.0 | short glint |

## 6. Numbers seen

- Player: name "Aero", Level 1 shown over head. XP bar "LV.1(118/150xp)" before match, "LV.2(68/200xp)" after (118 + 100 Exp = 218 = 150 + 68). Coins 536 before, 1,136 after (+600). Gems 5, moons 0 constant.
- Towers: Fighter (Common, cost W300, placement limit 12, Lv.0 stats Damage 2, RNG 7.5, CLT 0.75, level cap observed Lv.4: Damage 11, RNG 8, CLT 0.45). Harvester (Common, W550; economy-like, Lv.0 CLT 1, RNG about 8.5, Damage 3-4; Lv.2 Damage 8). Elenia (Rare, W450, limit 6, Lv.0 Damage 5, RNG 13, CLT 1.8; Lv.1 Damage 8, RNG 13, CLT 1.75; later Damage 15 / 26 / 37). Tower unit levels after the match: Fighter 3, Harvester 3, Elenia 5.
- Upgrade cost examples: Elenia first upgrade $300 (header "Total 450$"), later "$1,460", "$1,480" shown; Fighter first upgrade about $410 (blurry); Fighter at max Lv.4 "Total 3,722$". Upgrade panel shows "NUM 2/12".
- Match: Goblin Cave, Chapter 1, NORMAL, 20 waves, 1-4 players, vote 0/1 to start. Starting cash W800. Base HP 300/300 (no damage taken). Wave timer 01:00 counting down; skip vote shown with about 40 s left once a wave is cleared. Playtime 05:47.
- Cash after placing: 800 -> 350 (Elenia 450) -> 50 (Fighter 300). Income by end: W5,408 unspent.
- Enemies: Goblin (4 HP), Heavy Goblin (20), Boomer Goblin (30), Vanguard Goblin (50), Elite Goblin (350), Tanker Goblin, boss Necromancer Goblin (3,000 HP, status icon shows "99%").
- Drops: Goblin Blood x1 (Epic), Copper x3, Golden Goblin's Bag x1.
- Rewards: 600x Coins, 100x Exp, tower Exp: Fighter +660 (35%), Harvester +780 (67%), Elenia +2000 (83%).
- Wave start times (approx, +/-1.5 s real): W1 61, W2 69, W3 79, W4 87, W5 97, W6 121, W7 137, W8 155, W9 175, W10 191, W11 213, W12 237, W13 251, W14 265, W15 279, W16 303, W17 315, W18 331, W19 349, W20 361, results 407.6.
- Limits: 3/100 tower inventory capacity ("+" to expand). Raid up to 5 players. Party slots 4.
- Settings defaults: Music 50, SFX 50, UI scale 100, Auto Skip Wave off, Trade Enabled on, Skip Summon Animation off, Party Invites Friends Only off, Show Shadows on, Set Night off, Visual Effects On, Damage Indicators on, Auto Sell all off.

## 7. Key reference frames saved (`docs/aether/frames/`)

1. `v2_0001_loading.jpg` loading screen
2. `v2_0003_lobby_hud.jpg` lobby HUD
3. `v2_0015_inventory.jpg` inventory panel
4. `v2_0018_towers_panel.jpg` towers panel (equip)
5. `v2_0031_party_select.jpg` party / story select
6. `v2_0041_roblox_teleport.jpg` Roblox gray teleport card
7. `v2_0046_vote_start_hud.jpg` match HUD pre-wave
8. `v2_0053_place_ghost_menu.jpg` placement ghost and Place/Rotate/Cancel
9. `v2_0058_place_flash.jpg` place flash (peak frame)
10. `v2_0075_upgrade_panel.jpg` upgrade panel and info card
11. `v2_0141_drop_toast.jpg` drop toast strip
12. `v2_0186_hit_numbers.jpg` hit number and spark
13. `v2_0211_skip_wave_vote.jpg` skip wave card, AoE dome
14. `v2_0226_explosion_vfx.jpg` explosion
15. `v2_0236_invalid_placement_red.jpg` invalid placement
16. `v2_0403_boss_necromancer.jpg` boss bar
17. `v2_0408_results_wipe.jpg` results stripe wipe
18. `v2_0410_results_final.jpg` results final
19. `v2_0413_return_lobby_popup.jpg` return popup
20. `v3_0002_emote_wheel.jpg`, `v3_0004_settings_open_midway.jpg`, `v3_0012_settings_visuals.jpg`, `v3_0020_settings_audio.jpg`, `v3_0030_code_popup.jpg`

## 8. Unclear or not determinable

- All audio (silent tracks). Need another recording or another source for SFX and music.
- What decides when a wave ends early (timer reset at 54 s in wave 1, skip card only seen after wave 10). Looks like a wave auto-advances when cleared or on skip vote, but the rule is not clear.
- Whether first-wave start waits for the Ready? press or an automatic countdown. Press at about 59.5 is inferred from the wave counter change, the click itself was not seen.
- Meaning of the top-right match icons (headset, door, accessibility) and the lavender pet icon next to currency.
- Max tower level (Fighter Lv.4, Elenia shows MAX LEVEL near Lv.4 to 5) and exact upgrade cost curve; text was too small to read in several frames.
- Meaning of "Total 450$" (likely total money invested, used for sell value) and "NUM 1/6".
- Harvester role (income vs damage): money jumps while it is placed, but not proven.
- Exact easing curves of the settings cascade and the results panel scale pop (only 20-30 fps stepping, few frames).
- Whether the empty 0.6 s results panel is a deliberate beat or a data-fetch delay.
- Green AoE dome source (tower skill, buff, or Elenia attack).
- The "Look Out" emote item and cost of Crate/Skin items (not visible).
