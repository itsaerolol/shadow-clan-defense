# Aether Tower Defense reference, slice 1b (5:30 to 11:03)

Source: `ref/AetherReference (1).mp4`, 1920x1080, 30 fps. Times are video time (mm:ss.s). Frames are in `docs/aether/frames/v1b_*.jpg`.
Marks: (O) observed from frames, (E) estimated.

## 0. Audio finding (important)

The whole file is digital silence. ffmpeg volumedetect on the full file: mean -91.0 dB, max -91.0 dB, every sample in the -91 dB histogram bin. No music, no SFX, no voice anywhere in this slice. All sound notes below are (E) inferences from on-screen events, not measured. Ask the owner for a recording with game audio if sound design needs a reference.

Overview timeline of the slice:
- 5:30 to 5:43 loading screen, then Party room (Raid), invite popup
- 5:43 to 6:08 lobby, Trait panel, Dreamite shop
- 6:08 to 6:30 walk to Story area, ring zone
- 6:30 to 6:43 loading, Party room (Story Mode), pick Atlantis, Start
- 6:44 to 6:53 loading chain (Aether loading, Roblox teleport grey screen, Aether loading again)
- 6:54 to 10:55 match: Atlantis, 20 waves, played to wave 6
- 10:56 to 11:00 defeat results panel, Return To Lobby confirm
- 11:00 to 11:03 Roblox teleport screen (blurred key art), OBS window appears (recording tool, ignore)

## 1. Timestamped breakdown

| Time | Player does | Screen/flow | UI change | Animation/VFX | Sound (E) |
|---|---|---|---|---|---|
| 5:30.0 | Walks into purple Raid portal | Lobby | none | Big purple ring on floor, swirling portal | portal whoosh, rising |
| 5:30.37 | (auto) | Cut to black | Whole scene replaced in 1 frame | Hard cut, 2 black frames | cut/whoosh end |
| 5:30.47 to 5:30.75 | wait | Aether loading screen | Logo fades in | AETHER scales 0.85 to 1.0, ornaments slide inward, "TOWER DEFENSE" fades in 100 ms later | soft shimmer |
| 5:31.25 to 5:31.75 | wait | Loading | 4-point star glint travels from upper left onto the "A" | Sparkle sweep | tiny chime |
| 5:31.4 to 5:33.0 | wait | Loading | "Loading..." text, ring spinner | Spinner rotates | none |
| 5:33.0 | (auto) | Cut | Logo and spinner vanish in 1 frame | Purple spotlight decays 300 ms | none |
| 5:33.1 to 5:33.55 | | | Thin light horizontal line at 50% height | Line flicker while fading in | none |
| 5:33.4 to 5:33.65 | | Party room, Raid Mode pre-selected | Party panel and world fade in from black | 250 ms fade | none |
| 5:35.0 to 5:35.8 | Hovers | Party room | START text swaps to WAIT at 5:35.58 | none | UI tick |
| 5:35.88 | Presses Invite Players | Invitation popup | Popup appears in 1 frame, scene scrim | Instant, no tween | pop |
| 5:36 to 5:39.9 | Scrolls friend list | Invitation popup | Rows: Peanut, Asasin, tiendepzai, karnom, mastermax991, kamisama | Scroll | scroll tick |
| 5:39.2 to 5:39.7 | Clicks Invite on Asasin | Popup | Button lightens when pressed; toast "Invitation sent to Asasin." top center | Fade text | confirm blip |
| 5:40.5 | Closes popup | Party room | Popup gone in 1 frame; bottom buttons become Leave Party; CLOSE becomes DISBAND | Cut | click |
| 5:41.75 | Leaves party | Party room | Hint text "You left the party."; DISBAND back to CLOSE; LEAVE PARTY back to JOIN PARTY | Cut | click |
| 5:43.05 | Presses CLOSE | Cut to lobby | Panel gone in 1 frame, camera cuts back to portal | Purple dash trail on floor | click |
| 5:44 to 5:52 | Runs (dash) | Lobby | HUD: 8 icon grid left, currency row, 5 slot bar, XP bar | Blue/cyan ribbon dash trail | footsteps, whoosh |
| 5:46 | Passes Trading portal | Lobby | Billboard "Trading Portal"; small proximity "Enter" bubble at 5:48 | Yellow portal arch | none |
| 5:52 | Climbs stairs | Lobby | Billboard "Trait / Trait Area" | White disc on ground | none |
| 5:53.53 | Enters Trait zone | Trait panel | Panel pops in 1 frame | slide up and settle 150 ms; rows stagger | UI open whoosh |
| 5:53.87 | | Trait panel | Header banner (green) and infinity glyph appear | pop | none |
| 5:57.5 | Clicks unit slot | Select Unit sub panel | Swap in 1 frame; units Elenia, Fighter, Harvester | cut | click |
| 5:58.2 | Picks Fighter | Trait panel | Portrait of Fighter (Common) appears; Roll turns bright green | Portrait fade | confirm |
| 6:03.8 | Taps Roll | Trait panel | Roll darkens while pressed; text "You have to roll to get Trait" under None | press state | click, then roll/shuffle (E) |
| 6:04.2 to 6:04.5 | Taps Filters | Trait panel | "TRAIT FILTERS" popout on right with 7 traits | pop | click |
| 6:06.7 | Walks to next zone | Dreamite Shop | Trait panel replaced in 1 frame by shop | Panel starts tilted, untilts 200 ms; banner turns purple ~6:07.1 | shop open |
| 6:08 to 6:09.8 | Looks | Dreamite Shop | Goods: AFK Crate, Sleep emote | Emote icon loads | none |
| 6:10.3 | Closes | Lobby | Cut to lobby | none | click |
| 6:12 to 6:14 | Runs | Lobby | Billboards "AFK", "Summon" | none | none |
| 6:16 to 6:28 | Walks to Story zone | Lobby | Billboard "Story / Story Area" pink and yellow; orange concentric rings on floor | Rings glow | none |
| 6:30.0 | Steps in ring | Loading | Full screen loading logo | Same as 5:30 | whoosh |
| 6:32 | | Party room, Story Mode | Panel with Goblin Cave, Snow Field, Atlantis | Cut | none |
| 6:34 to 6:40 | Clicks modes and stages | Party room | Instant selection changes; right panel image, waves, difficulty, reward swap | No tween | UI tick per click |
| 6:42.5 | Selects Atlantis | Party room | START highlighted | none | click |
| 6:43.5 | Presses START (DISBAND hover) | Loading | Aether loading 6:44.5 to 6:46 | glint 6:45.8 | whoosh |
| 6:46.5 to 6:50.5 | wait | Roblox teleport screen | Grey screen, square placeholder then game icon | Roblox native | none |
| 6:51 to 6:53.4 | wait | Aether loading again | Glint 6:51.2, spinner | same | none |
| 6:53.4 to 6:53.65 | | Match | Loading fades into world | 250 ms fade | ambient underwater (E) |
| 6:54 to 6:57 | Idle | Match pre-wave | HP 300/300, Wave 0/20, 01:00, Vote Start 0/1 Ready?, cash 800, hotbar Fighter 300, Harvester 550 | none | none |
| 6:57.6 | Presses hotbar [1] | Placement | Green ghost, dashed white range ring, Place/Rotate/Cancel menu | ring dashes rotate | click |
| 7:01.0 | Places Fighter | Match | Unit appears 7:01.2 with cyan ring; cash 800 to 500 | cash ticks 230 ms; tooltip card Fighter [Aero] Common | place thud (E) |
| 7:02.4 to 7:03.2 | Tries second placement | Placement | Ghost red, red dashed ring (invalid) | color swap | error buzz (E) |
| 7:07.5 to 7:14.5 | Taps Ready repeatedly | Match | Red toast "You don't have enough 50 cash!" repeated, stacked | strip fade; stacks overlap pill | error blip |
| 7:18.0 | Presses Ready | Match | Vote Start pill drops away 7:18.4 | 100 ms drop and fade | confirm |
| 7:18.4 | | Wave 1 | Wave: 1/20, timer 01:00 counts down; enemy portal glows | Camera pulls back | horn/spawn (E) |
| 7:24 to 7:30 | | Wave 1 | Blue Mermen walk path, red HP bars with names | | none |
| 7:29.5 | Clicks placed Fighter | Unit panel | Panel opens bottom left (see section 2) | fade and slide 170 ms | open tick |
| 7:37.5 | | Wave 1 | "Skip Wave? 0/1 [Skip?]" pill at timer 00:40 | pop | none |
| 7:46 | Skips | Wave 2 | Wave 2/20 timer 01:00 | none | confirm |
| 7:49.5 | First leak | Base HP | 300 to 286 | bar shrinks, number snaps | hit thud (E) |
| 8:19.5, 9:03, 9:32, 10:26 | Skip and next wave | Waves 3, 4, 5, 6 | See section 5 | | |
| 9:50.2 | Selected Fighter panel | Unit panel | Upgrade 100, Target First, Sell, NUM 4/12 | | |
| 10:00 to 10:01 | Sharks leak | Base HP | 220 to 186 to 128 | white ghost chunk on bar | big hit (E) |
| 10:08.5 | Cash jump | Match | 37 to 456 in 170 ms; upgrade button turns green; hotbar un-dims | count up | coin ping (E) |
| 10:55.6 to 10:56.0 | | Base HP | 84 to 26 to 0 | bar ghost chunk, flash | big hit |
| 10:56.08 | (auto) | Defeat results | White translucent frame pops tilted, settles 170 ms | see section 3 | defeat sting (E) |
| 10:56.5 | | Results | Frame turns black, swirl emblem top right | cut | none |
| 10:56.85 to 10:57.15 | | Results | Red diagonal double stripe wipes left to right, revealing content | 300 ms | whoosh (E) |
| 10:57.2 | | Results | Content: chapter, playtime, reward, unit EXP; red border, red X | | none |
| 10:59.3 | Presses EXIT | Confirm | White popup pops, turns dark 300 ms; "Return To Lobby" Return / Decline | | click |
| 11:00.2 | Presses Return | Teleport | Popup collapses as dark tilted card 11:00.4 | | click |
| 11:01.4 | | Roblox teleport | Blurred key art, "Aether Tower Defense [ATLANTIS]" bar | Roblox native | none |

## 2. Screen inventory

Common style (E): chunky rounded font like Fredoka/Baloo for headers and HUD numbers, white with 2 px black stroke; small body text in a clean sans (Gotham-like) in light gray. Panels are near-black (#0b0b0b to #1d1d1d) with 2 px thin lighter border (#3a3a3a) and corners about 8 px. Buttons are glossy gradients with a diagonal light streak.

### Loading screen (screens at 5:32, 6:44)
- Full black (#030004) with purple spotlight cone from top center (#9f61b0 at the apex fading to black), drifting star dots.
- Logo center at 37% height: "AETHER" white serif small caps with violet glow, "TOWER DEFENSE" under it in spaced serif caps. Violet floral swirl ornaments left and right (span 17% to 83% of width).
- "Loading..." tiny text at 68% height; ornate white ring spinner at 80% height (about 5% of height); tiny tip text at 92%.
- Open: hard cut in from black, 280 ms fade. Close: hard cut out, glow decays 300 ms, world fades in 250 ms. Duration on screen 2.5 s (Party), 2.5 s + Roblox teleport 4.5 s + 2.5 s for match.
- Frame: `v1b_0532_loading_logo.jpg`.

### Party room (frames v1b_0535, v1b_0634, v1b_0637)
- Camera shows the hero standing on the left with 3 empty party slots (lime "+" squares).
- Panel: right side, x 42% to 98%, y 19% to 77%. Green banner tab at top left "PARTY" with arrows icon (gradient #2fe07a to #b5f5b0, white halftone dots, diagonal white stripes).
- Three columns: (1) modes list: Story Mode, Infinite Mode, Event Mode (Coming soon), Raid Mode (Up to 5 players), each with players icon and "1-4"; selected row has white 2 px outline. (2) stage list: Goblin Cave Ch1 20 waves, Snow Field Ch2 20 waves, Atlantis Ch3 20 waves (selected has white outline); Raid shows one entry "Raid 50 waves"; Infinite shows "Endless Mode - Cemetery". (3) detail: stage image banner, big name, subtitle, waves, players "1-4", DIFFICULTY row (skull icons: green Normal, gold Hard, purple Expert), REWARD row (item icons with counts).
- START (lime green gradient, #5cdc2a to #9bf53a) left and CLOSE (crimson to magenta gradient, #e0204a) right, full width of panel at y 74% to 80%. START text becomes WAIT during party sync. CLOSE becomes DISBAND while in a party.
- Bottom black bar (92% to 100%): grey BACK button left, hint text "Choose a stage and difficulty to play" (or party status like "PARTY 1/5 - Raid - Normal"), yellow-green "INVITE PLAYERS" and purple #5b2591 "JOIN PARTY" (becomes LEAVE PARTY) at right.
- Open: world and panel fade in 250 ms after loading. Close: instant cut. Selection changes: instant, no tween. Hand cursor shows on hover.

### Invitation popup (v1b_0537)
- Center-left, x 36% to 62%, y 22% to 84%, dark panel titled "Invitation", search field (grey "Search for names"), scrolling rows: avatar headshot, display name bold, @handle small grey, lime Invite button (#8be82a). Red round close button (X) at top right corner.
- Scrim ~55% black over the party panel. Open: 1 frame pop. Close: 1 frame cut.
- Toast "Invitation sent to <name>." tiny white text top center at 9% height, about 2 s.

### Lobby HUD (v1b_0547)
- Left grid 2x4 of square icon buttons (about 7% of width each, 8 total): Towers (purple helmet), Inventory (orange bag), Shop (magenta cart), Quests (yellow scroll), Trading (green arrows), Crafting (orange anvil), Index (blue book), Battle Pass (purple winged shield). Each: dark tinted tile with colored 3 px border, big icon, white label with black stroke at bottom. x 1% to 16%, y 24% to 77%.
- Bottom center: currency row at 76%: coin 500, Aether crystal 5, Dreamite moon 0, tiny mushroom shop button at far right of row. Translucent dark plates behind.
- Hotbar: 5 slots (each 8.3% wide, 15% tall), y 80% to 94.5%. Filled slots show unit art on pink-grey card, "Level 0" tab with black stripes, rarity "COMMON", name and cost in orange (Fighter W300, Harvester W550). Empty slots show a dark grey tile with faint swirl.
- XP bar at 96% to 98%, x 24% to 76%, blue segmented fill, label "LV.1 (100/150xp)".
- Top left Roblox cluster; top right accessibility, gear, white "PARTY" pill.
- Quest tracking card top right (x 86% to 99%, y 4% to 16%): X toggle, "QUEST TRACKING", green bordered card with GUIDE tag "Clear Goblin Cave on Normal", description, (0/1).
- World billboards: "Trait / Trait Area", "AFK / AFK Area", "Summon / Summon Area", "Story / Story Area" (pink and yellow outline text, floats and bobs), "Trading" neon sign.

### Trait panel (v1b_0602, v1b_0553)
- Center, x 13% to 87%, y 17% to 91%. Green banner tab "TRAIT" with a puzzle glyph. Black panel, X red circle top right.
- Left: circular "+" slot (becomes the unit portrait inside a ring), "Add Unit to Give a Trait", "Click to change Unit"; unit name and rarity bottom left.
- Center: "None" green box (shows current trait; subtext "You have to roll to get Trait"), cost chip "Aether 5/1" (have/cost, green).
- Right list of traits with icon, percent chance, effect text: Fantasy 0.1% (+30% damage, -15% cooldown, +15% range), Dragon 0.4% (+15% dmg, -10% cd, +10% range), Hunter 2% (+10% dmg, +10% range), Crystal 7% (+10% income), Speed 15.5% (-5% cooldown), Eye 30% (+7.5% range), Fighter 45% (+5% damage). Names colored by rarity (white, magenta, orange, purple, blue, white, white).
- Bottom bar: Index, Roll (turns lime when enabled), Filters; grey bevel buttons with diagonal highlight.
- Filters popout right side: title "TRAIT FILTERS", "Selected traits cannot be rerolled.", 7 rows with checkboxes.
- Select Unit sub panel replaces the content: grid of small unit cards (Elenia W450, Fighter W300, Harvester W550).
- Open: 1 frame pop, then settle; close: cut.

### Dreamite Shop (v1b_0608)
- Center, x 13% to 87%, y 20% to 90%. Banner tab "DREAMITE SHOP" in purple (#4b2fd0 to #7a4bff) with mushroom icon. Dark navy panel (#1c1b25) with purple border.
- Balance moon 0 at top right. "GOODS" heading. Two cards (about 16% x 22%): CHEST "AFK Crate" x1 owned count, BUY 500 moons; EMOTE "Sleep" x1, BUY 5,000. Cards are purple gradient (#2e2550), each with a small grey BUY bar.
- Korean "owned" label appears on cards (game has localized strings).

### Match HUD (v1b_0657, v1b_0940)
- Top center: base HP bar x 31% to 69%, y 1% to 4%, green (#1fd01f with darker stripe pattern, bright highlight), black track, text "300/300" centered. Under left "Wave: 0/20", right timer "01:00", white with black stroke.
- Below HP: Vote Start pill (x 41% to 59%, y 9% to 14%): dark rounded plate, yellow "Vote Start", "0/1", lime "Ready?" button. After the first wave, Skip Wave pill: yellow "Skip Wave?", "0/1", lime "Skip?" button (appears when timer hits about 00:40).
- Toast strips: translucent red band (x 31% to 69%) with tiny white text, directly under the HP bar.
- Top right: 4 round icon buttons. Top left: Roblox cluster.
- Bottom: cash plate center "W800" in orange-yellow (E: Won sign) at 83%, hotbar (see lobby). Slots dim when unaffordable, brighten when affordable.
- Hero "Level 1 Aero" name over character, dark ring under feet.
- Enemy HP bars: red (#bc1d25) pill with name above and "cur/max" text (Merman 10, Shark 30, Crab 70); grey (#2a2a2a) track; stacked names when overlapping. Damage numbers: small red digits with white stroke popping above enemies.

### Placement
- Hotbar number key spawns ghost: translucent green silhouette (valid) or red (invalid). White dashed circle shows range around ghost (red dashes when invalid). Floating menu to the right of ghost: dark plate with 3 rows, icon plus label: Place (green), Rotate (orange), Cancel (red).
- Placed unit has a cyan floor ring (red ring while hovered invalid). Hover shows tooltip card above: "Fighter [Aero]" Common Lv.0 with CLT 1, RNG 7.5, STR 2.

### Unit panel (v1b_0950)
- Bottom left, x 1% to 32%, y 34% to 66%. Dark translucent grey panel with teal-pink gradient border.
- Left: unit portrait, name (Fighter), rarity (Common), hourglass chip "NUM 4/12" bottom left.
- Right cards: LEVEL Lv.0 to Lv.1 (green); stat rows with color bars: Damage red (2 to 2), RNG yellow-green (7.5 to 7.5), CLT blue (1 to 0.75); UPGRADE card "Total 300$" with green button "UPGRADE $100" and key badge E; bottom row: "TARGET FIRST" blue-purple gradient button and "SELL" crimson (#dc2640).
- Red X circle at panel top right. Upgrade button goes grey when cash is short.
- Harvester: Damage 4 to 5, RNG 8 to 8.5, CLT 1.1 to 0.95, Upgrade $150, Total 550$.

### Results (defeat) (v1b_1058)
- Center, x 25% to 75%, y 25% to 75%. Black panel with red 3 px border (#e0203a), red X, dark swirl emblem outside top right and bottom left.
- Left top card: "Chapter 3 - Atlantis" green, "NORMAL" yellow, "Playtime: 03:37 (03:37)". Left lower card: REWARD with 36x Coins, 18x Exp icons. Buttons: REPLAY lime, EXIT crimson-magenta.
- Right panel: halftone dot pattern, unit rows with portrait, name, Lv., "+90 EXP (90%)" and yellow progress bars (Harvester +90, Fighter +80).
- No "Defeat" word shown. No stars/grades.

### Confirm popup (v1b_1059)
- Small center card on results: title "Return To Lobby", "Are you sure to go back to lobby?", red Return button and grey Decline button. Appears white then turns dark.

### Roblox teleport screen (not game UI)
- Grey screen with placeholder tile (6:46.5 to 6:50.5), then game icon; at the end blurred key art with name bar "Aether Tower Defense [ATLANTIS]".

## 3. Animation and juice spec

| Trigger | Duration | Easing | Values | Layering | Status |
|---|---|---|---|---|---|
| Portal to loading | 1 frame cut + 66 ms black | none | hard cut | full screen black | O |
| Loading logo in | 280 ms | ease-out | alpha 0.3 to 1; scale 0.85 to 1.0; ornaments slide inward ~19% width each | logo above spotlight | O (scale), E (easing) |
| "TOWER DEFENSE" subtitle in | ~100 ms after logo | fade | alpha 0 to 1 | | O |
| Logo glint | ~500 ms | linear | 4-point star moves from upper left to the "A" | top | O |
| Spinner | continuous | linear | one rotation about 1 s | | E |
| Loading out | 1 frame cut, glow decay 300 ms, world fade 250 ms | linear | alpha | | O |
| Panel open (Party) | 250 ms | fade | alpha 0 to 1, no scale | | O |
| Popup open/close (Invitation, Select Unit) | 1 frame | none | pop and scrim 55% | | O |
| Panel close (Party, Trait, Shop) | 1 frame | none | cut | | O |
| Trait panel open | 150 ms settle | ease-out | scale 0.94 to 1, y +2% to 0 | | O |
| Trait list rows | ~330 ms total | stagger ~50 ms | placeholder blocks then icons | | O |
| Dreamite panel open | 200 ms | ease-out | rotation about 4 deg to 0, scale ~0.95 to 1 | | O |
| Dreamite banner color | ~150 ms | fade | grey/white to purple | | O |
| Dreamite close orb | ~500 ms | spring-like | slides from banner to top right | | E |
| Button press | instant, release ~100 ms | | darker green fill, text dims | | O |
| Vote pill exit | 100 ms | ease-in | y +20 px, alpha to 0 | | O |
| Toast | in 66 ms, hold ~2.9 s, out ~300 ms | linear | red strip alpha ~0.5 | stacks, offset ~15 px | O (in/hold), E (out) |
| Cash spend | ~230 ms | exponential ease-out | 800 to 506 first frame, then 505, 502, 501, 500 | | O |
| Cash gain | ~170 ms | exponential ease-out | 37, 331, 418, 445, 453, 455, 456 | | O |
| Unit panel open | 170 to 200 ms | ease-out | alpha 0.4 to 1, scale 0.95 to 1, x slides about 24 px | | O |
| Unit panel stats | ~300 ms | ease-out | numbers tick from lower to final value (7.4 to 7.5, 0.74 to 0.75, 297 to 300) | | O |
| Target First button | ~250 ms | fade | white flash to blue gradient | | O |
| Hotbar affordability | instant | | dim greyscale to bright | | O |
| Base HP loss | bar fill snap, grey ghost chunk lingers ~1 s | | number snaps | | O |
| Defeat frame | frame pop 170 ms | ease-out | scale 0.94 to 1, rotate -3 deg to 0, white alpha 0.55 | | O |
| Defeat frame hold | ~400 ms white, then black | cut | | | O |
| Red wipe | 300 ms | linear | two diagonal red parallelograms sweep left to right | above content | O |
| Confirm popup | 300 ms | | white to dark, pop at click point | | O |
| Wave start | no banner, counter ticks, portal glow | | | | O |
| Placement ghost | follows cursor each frame, ring dashes rotate | | | | O |

## 4. SFX and music (all E, file is silent)

| Event | Suggested character |
|---|---|
| Loading logo | airy shimmer, rising, 0.5 s, high pitch |
| Panel open | short soft whoosh, 150 ms |
| Button click | short tick, mid-high, 50 ms |
| Roll | rattling shuffle then reveal chime |
| Place unit | low thud plus small sparkle, 200 ms |
| Error toast | dull low buzz, 120 ms |
| Cash gain | bright coin ping, 100 ms |
| Wave start | low horn or drum hit, 600 ms |
| Base hit | heavy thud with rumble, 300 ms |
| Defeat | descending minor sting, 1.5 s |
| Music | none measurable; lobby vs match music cannot be judged |

## 5. Numbers seen

- Currency: Coins 500, Aether 5, Dreamite 0, XP LV.1 (100/150xp). Match cash starts W800.
- Costs: Fighter W300, Harvester W550. Upgrade Fighter $100 (Total 300$), Harvester $150 (Total 550$). Trait roll costs 1 Aether (5/1). Dreamite shop: AFK Crate 500, Sleep emote 5,000.
- Placement cap: NUM 1/12 up to 4/12 seen.
- Unit stats: Fighter Damage 2, RNG 7.5, CLT 1 (0.75 at Lv1). Harvester Damage 4, RNG 8, CLT 1.1 (0.95 at Lv1).
- Enemies: Merman 10 HP, Shark 30 HP, Crab 70 HP.
- Match: Atlantis, Normal, 20 waves, 60 s per wave, base HP 300. Solo (0/1 votes).
- Wave starts (video time): W1 7:18.4 (vote), W2 ~7:46, W3 ~8:19.5, W4 ~9:03, W5 ~9:32, W6 ~10:26. Skip pill appears at about 00:40 left.
- Base HP: 300, 286 (7:50), 276 (8:20), 274/266 (8:51 to 8:53), 234 (9:24), 220 (9:35), 186/128 (10:00), 120, 86 (10:08), 84 (10:37), 26 to 0 (10:56).
- Results: 36x Coins, 18x Exp, Harvester +90 EXP (90%), Fighter +80 EXP (80%), Playtime 03:37.
- Previewed rewards: Story stage Coins 1500x and Exp 100x; Raid Coins 20000x, Aether 30x, Exp 1000x.
- Raid: 50 waves, Normal/Hard. Story: 3 chapters, Normal/Hard/Expert. Party size 1-4 (Raid says up to 5).
- Trait odds: Fantasy 0.1%, Dragon 0.4%, Hunter 2%, Crystal 7%, Speed 15.5%, Eye 30%, Fighter 45%.
- Toast text: "You don't have enough N cash!" where N is the shortfall (50, 200, 222, 104, 354, 68); "You can't place near towers!".

## 6. Key frames

- `v1b_0532_loading_logo.jpg`, `v1b_0535_party_raid.jpg`, `v1b_0537_party_invite_popup.jpg`
- `v1b_0547_lobby_hud.jpg`, `v1b_0553_trait_open_stagger.jpg`, `v1b_0602_trait_panel.jpg`, `v1b_0608_dreamite_shop.jpg`
- `v1b_0626_story_area_rings.jpg`, `v1b_0634_party_story_goblin.jpg`, `v1b_0637_party_snow_field.jpg`
- `v1b_0657_match_hud_prewave.jpg`, `v1b_0658_placement_ghost.jpg`, `v1b_0702_placement_invalid_red.jpg`
- `v1b_0742_skip_wave_pill.jpg`, `v1b_0940_wave5_enemies_hp.jpg`, `v1b_0950_unit_panel_upgrade.jpg`
- `v1b_1056_defeat_panel_white.jpg`, `v1b_1057_results_red_wipe.jpg`, `v1b_1058_results_final.jpg`, `v1b_1059_return_confirm.jpg`

## 7. Unclear

- Audio is silent, so no SFX or music data.
- Story select shows "40 waves" then "20 waves" and different rewards between 6:35.3 and 6:36.0, probably a difficulty change; not confirmed.
- Meaning of "STR" in the unit tooltip, and "NUM n/12".
- Why START shows "WAIT" at times.
- Whether Place needs a click or a key; the key glyphs on the menu are tiny.
- No hero skill, tower attack VFX or kill VFX clearly seen; damage numbers are tiny.
- No victory screen in this slice.
- Mouse and keyboard only; touch input not shown.
- Time precision is about plus or minus 1 frame (33 ms) for 30 fps bursts, plus or minus 1 s for the wave timeline.
- Lower-left HUD sheet at 0.25 fps was off by 1 to 2 s; the wave table uses a rescan with exact seeks.
