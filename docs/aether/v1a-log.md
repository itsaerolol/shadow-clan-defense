# Aether Tower Defense: slice v1a (0:00 to 5:35)

Source: `ref/AetherReference (1).mp4`, 1920x1080, 30 fps. Slice covers launch, loading, lobby HUD, hub tour, summon (gacha), towers, inventory, shop, quests, crafting, battle pass, AFK server round trip, raid portal and party screen. There is NO match gameplay in this slice (no placement, no waves, no damage numbers, no upgrade panel, no results screen). Those are in the other agent's slice.

Method notes
- Overview contact sheets at 0.5 fps were used to find flows. Those sheets are labelled about 1.0 s EARLIER than the real time of the content (label 100 shows the content that is really at 101 s). All times below were re-measured with direct seeks and 4 to 30 fps bursts unless marked "(+/-1 s)".
- "observed" = measured from frames. "estimated" = judged by eye or inferred.
- Frames: `docs/aether/frames/v1a_<mmss>_<name>.jpg` (1280x720 downscales). 1920x1080 coordinates below are given as % of width / % of height.

## 0. AUDIO FINDING (important)

The file's audio track (AAC, stereo, 663 s) is DIGITAL SILENCE for the whole file (ffmpeg astats: RMS and peak level -inf dB on both channels; mono 22.05 kHz extraction of 0 to 340 s has peak 0). So no SFX, no music, no voice can be extracted from this recording. Every sound entry in section 4 is therefore a recommendation, not an observation. The owner's recording setup likely did not capture game audio (the OBS window is visible at 0:00). If SFX reference is needed, a re-record with desktop audio is required.

## 1. Timestamped breakdown (real time)

| Time | Player does | Screen / flow | UI change | Animation / VFX | Sound |
|---|---|---|---|---|---|
| 0:00 to 2.0 | Browses Roblox site, hovers the Play button | Roblox web game page "Aether Tower Defense [ATLANTIS]" with OBS window overlay in the first frames | Not game UI | n/a | silent (file) |
| 2.0 | Clicks Play | Roblox launch card | Full-screen blurred key art (two anime characters, blue/gold), centered dark translucent bar (x 21%-79%, y 40%-60%) with the game icon above and title "Aether Tower Defense [ATLANTIS]" | Art is blurred and already shown on first frame (hard cut from page) | silent |
| 3.75 | none | Hard cut to black star field with faint dark-violet horizontal band | Plain black, tiny star dots | none | silent |
| 4.00 to 4.25 | none | Game loading screen | "AETHER" wordmark fades from grey to white over ~125 ms (4.0 to 4.125). "TOWER DEFENSE" subtitle (spaced serif caps) fades in at 4.25. Purple cone of light from top centre fades in | Violet cloud-swirl ornaments on each side slide INWARD from the screen edges toward the wordmark (4.0 to ~4.6), ending ~3% of width from the "A" and "R" | silent |
| 4.75 to 5.0 | none | Loading screen | Small "Loading..." caption + ring spinner appear under logo at 4.875 (spinner is a ring of 8 white swirl glyphs, dim at first, white by 5.1) | 4-point white star glint pops on the "A" of AETHER at 5.0, shrinks and fades by ~5.25 (~250 ms) | silent |
| 5.0 to 6.7 | waits | Loading hold | Ring spins slowly (about one revolution per ~2 s, estimated) | Faint blue vertical tick under the subtitle from 5.25 on | silent |
| 6.75 | none | HARD CUT to lobby (no fade) | Lobby HUD is already drawn at 6.8 but ghosted: left nav buttons semi-transparent coloured blocks | Left nav icons, currency row and hotbar fade up from ~0 to full alpha over about 6.8 to 7.05 s (~250 ms, ease-out, observed). Hotbar slots 4 and 5 show a white square frame for a frame (selection flash) | silent |
| 7.0 to 28 | Orbits camera and runs around the hub (Trading Portal gate, central crystal fountain, floor with glowing cyan flower glyphs) | Lobby hub | HUD static: left nav (8 buttons), coins 200, aether 0, dreamite 0, 5 hotbar slots (slot 1 Fighter), XP bar "LV.1(0/150xp)", quest tracker top right | Hub is stylised: orange maple trees, purple/blue night sky, neon-cyan floor glyphs. Player has a blue spawn-aura bubble for the first ~1 s | silent |
| 28 to 90 | Runs through hub zones | Zone sign text appears over each area in 3D: "Trading Portal", "Summon Area", "AFK Area", "Endless Area", "Trait Area", "Raid Area", "Ranking Level", "Story" (+/-1 s) | Billboard area titles (green/orange/pink/white outlines). Ranking board (neon tower with ranking list) near summon. A giant screen shows a cat photo | Raid portal: purple-black ring with pink floor ring (~35 to 39 s, +/-1 s). Neon green lanterns in Endless Area (51 to 66 s, +/-1 s) | silent |
| 80 to 92 | Walks into "GACHA" building | Gacha hall (red carpet circle with white glowing ring, bookshelves, librarian NPC desk) | Name tag "Level 1 / Aero" over avatar | Stepping on the carpet ring triggers the panel (inferred, estimated) | silent |
| 92.75 | Stands on ring | SUMMON panel opens (first open of session) | HUD (coins, hotbar, XP) vanishes at once, background blurs. Panel first appears UNSTYLED: black rectangle, white text, 3 grey/beige default dummies | Pop-in over ~2.0 s: Kitsune Samurai model appears at 93.4, Saint 93.7, Knight 93.8. Purple header banner with book icon appears at ~94.2 (slides in from left, settles 94.9). Art backdrop + red X button appear at 94.8. 1x button turns lime green at 94.1 | silent |
| 95.05 | Closes | Panel disappears in one frame, HUD returns | n/a | No close animation | silent |
| 98.8 | Reopens | SUMMON panel, fully styled instantly | Same layout as reopen. "Next Absolute 0/10,000, Next Mythic 0/1,000, Next Legendary 0/100". 1x button lime (100 coins), 10x button grey with red price 900 (cannot afford, has 200) | Snap open, no animation | silent |
| 100.55 | Presses SUMMON 1X | Summon sequence 1 | 1x button greys out at 100.625 | HARD CUT at 100.75 to bookshelf close-up. Librarian NPC springs up from bottom at 101.25 (arm out, holds book), idle 101.5 to 102.0, book slams at 102.1, white flash 102.125 to ~102.3 (~170 ms), shrinking white frame at 102.375 | silent |
| 102.8 to 103.2 | watches | Reveal shaft: blue sky, rope hanging, camera in a cylinder with pillar strips | Unit hangs on rope: first an untextured tan dummy at 103.2, textured Harvester at 103.4 | Two white sparkle streaks at 103.4. Name "Harvester" + rarity "Common" fade in 103.2 to 103.6 (bottom of the unit, white text with dark outline, rarity under it). 4-point glints at 104.0, 104.2 and 104.6 (small, ~100 ms) | silent |
| 105.1 to 107.9 | waits | Label fades out 105.0 to 105.3; blue shaft spins with cream/white vertical strips sweeping past (105.5 to 107.2) | none | Strip sweep = transition filler, then hard cut back to panel at ~107.95 | silent |
| 107.95 | none | Panel after pull 1 | Counters now 1/10,000, 1/1,000, 1/100. Legendary counter row gets a small gold pip | none | silent |
| 110.8 | Presses SUMMON 1X again | Summon sequence 2 (same 4 beats) | Button greys at ~110.9 | Librarian at 111.85, flash 112.6, shaft 113.4, unit "Elenia / Rare" (blonde archer, blue "Rare" text) 114.15 to 115.0 | silent |
| 118.0 | none | Panel after pull 2 | Counters 2/10,000, 2/1,000, 2/100. Both buttons now grey (coins 0). | none | silent |
| 119.55 | Closes (X) | Panel vanishes in 1 frame at 119.6; HUD returns showing coins 0 | Quest button gets a red "!" badge (guide quest "Summon 2 Units" complete) at ~119.7 | none | silent |
| 120 to 125 | Walks back out | Hub | none | none | silent |
| 125.07 | Presses Towers | TOWERS panel opens | Opens in ~7 frames, see section 3. Lists Fighter (Lv 0, 300), Elenia (450), Harvester (550). 3/100 capacity. HUD coins and hotbar hidden. Right pane empty "equip" | Panel starts ~50 px right and ~52 px lower than rest, eases to rest in ~260 ms. Unit tiles scale up from tiny (125.13 to 125.27) | silent |
| 126.95 | Closes Towers | Panel gone in 1 frame; HUD back | none | none | silent |
| 127.85 | Presses Inventory | INVENTORY panel opens (frame sequence near-instant, 1 to 2 frames to full) | Tabs MATERIAL, CRATE, SKIN, EMOTE, EMOJI, ARTIFACT. Empty states "NO MATERIALS OWNED", "NO SKINS OWNED" | Opens with brief un-textured frame | silent |
| 128 to 148 | Clicks tabs | Inventory tabs | Tab = green when active. Emote "Look Out" (status NOT EQUIPPED, green EQUIP); emojis Kitsune, LOL, Love, Whoa! | Equip toggles to red UNEQUIP and status EQUIPPED. 3D avatar preview on right for emote, big emoji art for emoji | silent |
| ~148 to 149 | Equips emoji | Emoji wheel preview | Circular quartered wheel: 1 slot filled (Kitsune), 3 "Empty". Hint "Equip this emoji to a wheel slot, then press B to show it" | Wheel is a dim translucent disc overlaid on the inventory | silent |
| 150 to 172 | Opens Towers again, selects units, equips/unequips | Tower detail | Right pane: 3D model, name, rarity, "skin" badge, placement-limit chip (12 for Fighter, 8 for Harvester), 3 stat chips (red damage 2 / yellow range 7.5 / blue speed 1; Harvester 4 / 8 / 1.1). Big lime EQUIP / UNEQUIP button | Equipping a unit adds it to the hotbar slot in the HUD behind (Harvester joins slot 2) | silent |
| 173.35 | Presses Shop (from Towers panel, direct swap) | SHOP panel | Tilted entry (see section 3). SKIN CRATES, CONSUMABLES (NEW tag), PASSES, STARTER BUNDLE, Aether packs, Coin packs, all priced in Robux | Panel rotates in with spring overshoot | silent |
| 174.0 | none | Shop content | Crate art (chest with "10x", "1x") loads in at 174.0 (images pop in 0.6 s after frame) | none | silent |
| 176.3 to 177.2 | Hovers ODDS | Odds popover | Small dark purple card listing 4 reward rows with %. Appears in place over the item, no animation seen | none | silent |
| 177.7 | Clicks gift icon | "SEND A GIFT" modal | Whole screen dims instantly (black ~70%), small purple modal x 33%-67%, y 40%-78%: player list with avatar + name, "Offline player: @username" field, "BUY TICKET" and "SEND GIFT" buttons, close X | Dim is a one-frame cut; list rows fill in over ~0.3 s | silent |
| 181 to 188 | Scrolls list, closes | Gift modal closes, shop remains | none | none | silent |
| 188 to 199 | Scrolls shop | Potion Crate, 3X Speed Ticket, Starter Bundle, Passes (VIP, Luck+, 2x Coins, 2x Speed), Aether packs (2, 20, 50, 150, 400, 1000), Coin packs (500 to 50,000) | Cards in 2 or 3 columns, price pill green "BUY [R$ icon] N" | A Robux purchase dialog briefly appears at 201 (dim + small white card), BUY buttons show "WAIT" while it loads | silent |
| 203.0 | Closes Shop | Panel vanishes in 1 frame at 203.0, HUD returns; background blur relaxes over ~0.2 s | none | Blur fade ~200 ms (estimated) | silent |
| 204.33 | Presses Quests | QUEST panel opens | Opens in ~9 frames, tiny overshoot | Same offset-and-settle as Towers (~300 ms) | silent |
| 204.5 to 227 | Browses tabs | GUIDE / DAILY / WEEK / EVENT tabs | Guide: "Summon 2 Units" (2/2), "Clear Goblin Cave on Normal" (0/1), "Complete All Guide Quests" (n/5), "Obtain 2 Gold". Each row shows reward chips 500 coins, 5 aether, 100 exp. Pin icon top right of row (yellow when pinned) | none | silent |
| 227.7 | Presses CLAIM | Claim | Button darkens at 227.63 (pressed), label "CLAIMING..." at 228.13, then "CLAIMED" greyed at 228.3. Row for the claimed quest leaves the list and the rest shift up (instant). Right pane text "REWARD CLAIMED" | XP bar fills to 100/150 and coins show 500, aether 5 once the panel closes (no flying coins, no count-up seen) | silent |
| 230.1 | Closes Quest | Panel gone in 1 frame | Coins 500, aether 5, XP bar 100/150 | Counters just show new values (no tween observed) | silent |
| 235.35 | Presses Crafting | CRAFTING panel opens | Tabs Tower, Item, Artifact (NEW red tag). Left grid of recipe icons, right detail (art, name or lore text, INGREDIENT strip with counts like 0/177, quantity stepper, CRAFT button) | Panel starts ~55 px offset and slightly rotated (~1 deg), settles in ~250 ms | silent |
| 236 to 254 | Browses | Item tab shows Trump Card (Red/Gold/Blue), Glowing Lava Stone, Refined Aether ("Blood red." flavor name). Tower tab shows Dragon Slayer, Dullahan, Skull Knight etc. with lore text. Artifact tab shows Dragon's Cuirass, Dullahan Crown | Quantity stepper 1, 3, 5. Ingredient chips include a coin cost up to 77,777 | none | silent |
| 256.42 | Presses Battle Pass | BATTLE PASS opens | Header "BATTLE PASS" in magenta/pink. TIER 0/50, 0/300 XP, "SEASON 1" chip, buttons SKIP, +1 TIER, +10 TIERS, MAX TIERS. Left: premium skin preview "Rose & Iron (Student)" with GET PREMIUM and gift. Right: 2-row reward grid (FREE blue row, PREMIUM purple row), columns LV.1 to LV.50, locked (lock icon) | Opens in ~3 frames (256.43 to 256.5), preview model glitches (grey mesh blob, ViewportFrame render artifact) | silent |
| 273.5 | Closes | Panel shrinks a few px and drops ~30 px in the last frame (273.5) then gone at 273.6 | none | ~2 frame close, background blur relaxes over ~0.3 s | silent |
| 274 to 284 | Runs to AFK pad | Hub | AFK Area sign. Circular blue rune pad | Small glowing icon over pad at 284.4 | silent |
| 285.8 | Steps on pad | Teleport | none | HARD CUT to default Roblox teleport card (grey, game icon, "AFK") at ~286.1 | silent |
| 286.1 to 287.5 | waits | Roblox teleport screen | Dark grey gradient, rotating translucent squares behind icon | Icon shrinks slightly as squares rotate | silent |
| 287.6 to 293 | idles | AFK server (separate place, flat grey baseplate) | Left card "AFK SERVER", TIMER 00:00:00, YOUR REWARD (coins, dreamite, 0x), POSSIBLE REWARD, red button "LOADING..." then "GO TO LOBBY", footnote "Rewards save when you leave or refresh". Text "WIP..." in world | Default avatar models, snow sparkle particles | silent |
| 294 | Presses GO TO LOBBY | Button text "RETURNING..." | none | Hard cut to Roblox launch card at ~296.5 | silent |
| 297 to 299 | waits | Roblox card, then black star field at ~299 | none | none | silent |
| 300 to 302.7 | waits | Aether loading screen again (same as 4.0) | Same ornament slide, glint, spinner | none | silent |
| 302.75 | none | Hard cut to lobby, HUD shows 500 coins, aether 5, XP 100/150 | HUD fade-in as at 6.8 (+/-) | Spawn aura bubble | silent |
| 304 to 328 | Walks to raid portal | Hub | none | none | silent |
| 328.5 to 330.25 | Runs at portal | Raid portal | none | Pink floor ring pulses larger as player approaches: ring width ~36% of screen at 328.5, ~100% at 330.25 | silent |
| 330.4 | Enters | Hard cut to loading screen | Same as 4.0 loading but plays from title fade (wordmark grey to white at 330.5, glint at 331.3, spinner at 331.5) | none | silent |
| 333.0 | none | Loading hold ends | Screen fades to black at 333.0, thin horizontal light line at 333.1 to 333.4 (letterbox opening) | Line expands vertically into the party scene, fade-in ~0.4 s (333.2 to 333.6) | silent |
| 333.6 to 335 | none | PARTY screen | Cinematic scene (night tree, player with 3 empty "+" silhouette slots) with black letterbox bars top and bottom (about 9% each). Right panel: modes list, mode card, big preview, difficulty, rewards, START and CLOSE. Bottom bar: BACK (grey), hint text, INVITE PLAYERS (lime), JOIN PARTY (purple) | UI appears already complete on first frame | silent |

## 2. Screen inventory

Common to all panels
- Frame size: panel body is 74% of width by 74% of height, centred (x 12.9% to 87.1%, y 12.8% to 87.2% of the screen at 1280x720). Observed rest bbox at 1920x1080: left ~24 px (partly overlaps left nav), top y 136, right x 1674, bottom ~940. Panel is 1650 px wide x ~800 px tall including the top banner. The left HUD nav stays visible and overlaps the panel's left edge by ~15% of the nav width.
- Body colour near black (#050505) with 2 px dark border (#1c1530). Inner cards #141414 to #202020, radius ~6 px.
- Banner: skewed parallelogram (left edge slants, right edge slants) hanging off the top-left, x 125 to 625 of 1280 (10% to 49%), y 58 to 200 of 720 (8% to 28%). Fill is a diagonal gradient with halftone dot texture at the right end and a white slash line crossing the left end. Icon left, title in white bold italic caps with dark outline.
- Banner colours (estimated): Towers #6A25D8 to #B070FF; Summon #7B2CF0 to #C080FF; Inventory #C8741E to #F0A040 (brown/orange stripe); Shop #E02F8E to #FF86B8 (pink); Quest and Crafting #D8B418 to #FFE45A (gold); Battle Pass #C93AAE to #FF7CD0 plus dark violet panel body (#14102a); Party #2DC25A to #7CFF8A.
- Close button: red circle #E5202A, white "X", 3 small white speed lines behind it, at x 86%, y 14% (1105,100 of 1280x720), diameter ~40 px at 1280 (60 px at 1920, 3.1% of width). Always same place across panels.
- Primary button: lime green #5BE02A gradient (#8CFF3A top to #3CB818 bottom), 2 px darker outline, white bold caps text with dark stroke. Destructive: crimson #D3104F (UNEQUIP on emoji, CLOSE on party). Disabled/secondary: grey gradient #8A8A8A to #555 with white text (EQUIP when nothing selected, SUMMON 10X, CRAFT when missing ingredients).
- Opening: HUD bottom row (currency, hotbar, XP bar) hides instantly, left nav stays, world behind blurs. Closing: instant cut, blur relaxes over ~200 to 300 ms. Opening from another panel swaps directly (no HUD flicker).

### 2.1 Loading screens
- Roblox launch card: full-bleed blurred art, centred dark translucent plate 58% wide (x 21% to 79%) x 20% high, game icon 10% wide on top, title text centred.
- Aether loading: pure black, purple spotlight cone from top centre (#7A2CC0 at 40% alpha) spanning x 30% to 70%, wordmark "AETHER" (white, flared serif, large A) centred at y 38% of height, ~30% of width, "TOWER DEFENSE" small spaced caps at y 46%, purple cloud ornaments at the wordmark's sides, "Loading..." 8 px caption at y 75%, spinner ring 6% wide at y 80%, tiny tip text under the ring at y 86%. Star-field dots (white 1 to 2 px) static.

### 2.2 Lobby HUD
- Left nav: 2 columns x 4 rows, each button ~7.2% W x 12.8% H squares (138 px at 1920), gaps ~5 px, block x 0.6% to 15.9%, y 24% to 76% of height. Rows: Towers / Inventory, Shop / Quests, Trading / Crafting, Index / Battle Pass. Button = dark tinted tile, 3 px glowing border in the category colour (Towers purple #B240FF, Inventory orange #E07020, Shop magenta #E0208A, Quests yellow #E8D020, Trading green #20E060, Crafting orange #F08020, Index cyan #20A0E0, Battle Pass violet #9030E0), large flat icon in the same colour, label below in white bold with black stroke. Quests button gets a red "!" circle badge top right when a claim is ready.
- Currency row: y 76% of height, centred around x 26% to 74%: gold coin icon + "200" (white bold, 24 px at 1280), aether crystal icon + number, dreamite (blue crescent coin) + number, then a small purple "pill" icon at far right (x 73%). Row sits on a soft dark gradient strip fading to the sides.
- Hotbar: 5 slots, each 110x100 at 1280 (8.6% W), x 29% to 71%, y 80.5% to 94%. Slot filled shows "Level 0" tab, COMMON tag, name (Fighter), cost "W300" in gold; empty slots show grey ornament glyph (4-point star on cloud swirl).
- XP bar: x 24% to 76%, y 96% to 99%, black track, gradient cyan to blue fill, label "LV.1(0/150xp)" centred above it in white bold. In the BP/crafting frames the fill reads 100/150.
- Quest tracker: top right x 86% to 99%, y 5% to 16%: dark card with green "GUIDE" tag, title "Clear Goblin Cave on Normal", sub line, progress "(0/1)", small X to dismiss and a header "QUEST TRACKING" with its own close X.
- Top left Roblox menu cluster (logo, hamburger, chat, mic). Top right Roblox icons plus a "PARTY" small button.
- Name tag over avatar: "Level 1" in orange, "Aero" white, bold with black stroke.

### 2.3 Summon (gacha) panel
- Fills x 10% to 90% (wider than other panels), y 6% to 90%. Black body, banner purple "SUMMON" with open-book icon, red X at top right. Timer bar top centre x 52% to 84%: cyan to violet fill, labels "NEXT 03:00 KST" and "22:57".
- Centre stage: 3 real rigged unit previews standing on a dark teal gradient arena: Knight (Legendary, orange rarity text), Kitsune Samurai (Absolute, pink), Saint (Mythic, magenta). Names white bold under feet on a black band with rarity underneath.
- Bottom left: pity card with three rows "Next Absolute 0/10,000", "Next Mythic 0/1,000", "Next Legendary 0/100" (progress bars). Left of the stage: "SKIP: OFF" grey toggle, list icon button, "DROP RATE" info button.
- Bottom right: SUMMON 1X (lime, 100 + coin) and SUMMON 10X (grey, red "900", can't afford). Pressing greys 1x until the sequence ends.
- Opens by proximity ring (inferred). First open pops in assets over ~2 s; later opens are instant.

### 2.4 Towers
- Search field (purple bar) top left, magnifier button, capacity chip "3/100" + "+" button. Left grid (x 25% to 57%): unit tiles 64x80 px at 1280 with Lv. tag, portrait, name, cost. Selected tile has a green border. Right rail of 4 small icon buttons (sort, lock, coin/sell pink, broom red). Detail card x 58% to 86%: name + rarity, 3D model, skin badge, placement chip, stats row of 3 coloured chips, green EQUIP / UNEQUIP.

### 2.5 Inventory
- Left column of 6 tab buttons (MATERIAL, CRATE, SKIN, EMOTE, EMOJI, ARTIFACT), active one lime green. Centre grid of item tiles with rarity colour borders. Right: item name, type in blue, preview, "Status NOT EQUIPPED / EQUIPPED", description box, EQUIP (lime) or UNEQUIP (magenta-red #D3104F). Empty states in white caps in the grid ("NO MATERIALS OWNED").
- Emoji wheel: 4-quadrant circle (dark glass), selected emoji at top-left, others "Empty".

### 2.6 Shop
- Section titles centred white caps with thin purple rules (SKIN CRATES, CONSUMABLES + red "NEW" tag, PASS, AETHER, COINS). Cards: purple gradient (#4A1560 to #7A2E8E) with cyan/magenta item title, chest art with "10x" or "1x" number, "Open to receive one random reward", lime BUY pill with Robux icon + price, small "ODDS" button, gold gift button. Consumables cards use blue gradient for the speed ticket. Pass cards 2x2: VIP (crown), Luck+ (clover), 2X Coins, 2X speed. Aether and Coin packs are 3-column grids of dark purple cards with large icon and "xN" amount.
- Panel scrolls vertically (scrollbar not visible).

### 2.7 Quests
- Tabs GUIDE (red "!" when claimable), DAILY, WEEK, EVENT (active lime). Left list of quest rows on olive-brown (#2A2410) with green category tag, title, 3 reward chips (500x coins, 5x aether, 100x exp), progress pill "(2/2)", pin button. Right: QUEST DESCRIPTION header pill, title, tag, reward chips, big status button: CLAIM (lime), IN PROGRESS (grey), CLAIMING..., CLAIMED (grey).

### 2.8 Crafting
- Tabs Tower, Item (active gold), Artifact (red NEW tag). Left: search bar and 3-column recipe grid with rarity-coloured tiles (magenta, yellow, blue) and an "i" badge each. Right: selected item art + flavour name, INGREDIENT strip (scrolls horizontally, "0/177" count style), quantity stepper (number, +, -), CRAFT (grey when impossible).

### 2.9 Battle Pass
- Dark violet body (#16102C) with neon cyan-magenta edge glow. Top strip: tier counter, XP bar, season chip, SKIP / +1 TIER (green) / +10 TIERS (blue) / MAX TIERS (grey). Left card: premium skin art, name, GET PREMIUM (teal green) + gift. Right: horizontal scroll of tier columns, FREE row (blue cards) over PREMIUM row (purple cards), each card shows reward icon, "xN" amount, lock, "LOCKED".

### 2.10 Gift modal
- Full-screen black 70% dim, small modal 34% x 38%: title SEND A GIFT, close X, item line, "Offline player: @username" input with FIND button, scroll list of players (avatar, display name, @handle), helper text, bottom buttons BUY TICKET (violet) and SEND GIFT (dark).

### 2.11 AFK server
- Separate place. Left card x 9% to 41%: title AFK SERVER, timer bar (black, white text "TIMER : 00:00:00"), "YOUR REWARD" box (coin and dreamite chips with "0x"), "POSSIBLE REWARD" box, status line, crimson button (LOADING... then GO TO LOBBY then RETURNING...), footnote. Plain grey baseplate, default-style avatars.

### 2.12 Party screen (raid)
- Cinematic: letterbox bars 9% top and bottom, scene darkened blue. Player avatar with 3 black silhouettes carrying lime "+" squares (empty party slots) at x 14% to 42%, y 55% to 85%.
- Panel x 41% to 98% (1280: 520 to 1262), y 13% to 75%, green banner "PARTY" (#2DC25A). Three columns: mode list (STORY MODE, INFINITE MODE, EVENT MODE "Coming soon", RAID MODE "Up to 5 players", each with player-count chip 1-4), stage list (Raid, 50 waves), detail (art, name, "50 waves", players 1~4, DIFFICULTY chips NORMAL green skull / HARD gold skull, REWARD chips coins, aether, exp). Bottom of panel: START (lime) and CLOSE (crimson). Screen bottom bar: BACK (grey), hint "Choose a stage and difficulty to play", INVITE PLAYERS (yellow-lime), JOIN PARTY (purple).

## 3. Animation and juice spec

| Trigger | Duration (ms) | Easing | Values | Notes | Status |
|---|---|---|---|---|---|
| Lobby HUD appear after load | ~250 (6.80 to 7.05) | ease-out fade | alpha 0 to 1, all 8 nav tiles + currency + hotbar, left tiles slightly staggered | first frame is ghosted coloured blocks without icons | observed |
| Loading to lobby | 0 | hard cut | none | no fade | observed |
| Loading wordmark appear | ~125 | linear fade grey to white | alpha ~0.5 to 1 | subtitle follows 125 ms later | observed |
| Loading ornaments | ~600 | ease-out | slide inward ~35% of width each side | | observed (approx) |
| Loading star glint | ~250 | pop then fade | scale ~0 to 1.2 to 0 | on the "A" at +1.0 s after logo | observed |
| Spinner | continuous | linear | ~1 rev per ~2 s | ring of 8 glyphs | estimated |
| Loading end to party fade | ~400 | fade to black then a 1 px horizontal line that opens | line at 333.1 to 333.4, scene alpha 0 to 1 by 333.6 | letterbox-style reveal | observed |
| Standard panel open (Towers, Quests, Crafting, Inventory) | 230 to 300 | ease-out, near-critically-damped spring (overshoot 1 to 2 px, <1%) | Start offset about +50 px x and +52 px y (+2.6% W, +4.8% H) lower-right of rest and ~1.05 scale, settles to rest. Top edge sequence (px): 188, 179, 168, 158, 150, 142, 138, 136, 135, 134 over 10 frames | HUD bottom hides instantly, blur on from frame 1 | observed |
| Tower unit tiles on open | ~170 | ease-out | scale ~0.2 to 1, appear 70 ms after panel (125.13) | | observed |
| Shop open from another panel | ~500 | spring with overshoot | Starts ~37 px left and ~25 px above rest, rotated about -3 to -4 degrees. Right edge goes 1637, 1638, 1648, 1658, 1666, 1670, 1677, 1679, 1682 (overshoots rest 1674 by 8 px, ~20% of travel), then settles to 1674 by 173.9 | stronger entry than other panels | observed |
| Quest open | ~300 | ease-out | top 187 to 134 (rest 136), right 1716 to 1674 | same family as Towers | observed |
| Crafting open | ~250 | ease-out | starts ~55 px left/lower and rotated ~1 degree, header tabs lag by a frame | | observed |
| Battle pass open | ~100 to 150 | near snap | 3 frames to full, 3D model pops last | | observed |
| Summon / Inventory open (after first) | 0 to 66 | snap | one or two frames | | observed |
| First summon panel asset pop-in | ~2000 | none (async load) | dummies to models, banner slides in at 94.2 to 94.9 | not a deliberate animation | observed |
| Panel close | 0 to 66 | cut | gone in 1 frame; BP close shows last frame ~30 px lower and slightly smaller | | observed |
| Background blur release on close | ~200 to 300 | ease-out | blur radius to 0 | | estimated |
| Button pressed state | 1 frame darken then label change | | Lime to dark green on press, then CLAIMING... at +0.45 s, CLAIMED at +0.65 s | | observed |
| Summon button grey after press | 1 to 2 frames | cut | lime to grey | disabled for the full 7.4 s sequence | observed |
| Summon cinematic total | ~7400 (100.55 to 107.95) | hard cuts | beats: cut to shelf (+0.2 s), NPC spring-in (+0.7), idle (+0.25 to 1.5), book slam and white flash (+1.55, 170 ms), reveal shaft (+2.3), name label fade-in (200 to 400 ms), hold ~1.5 s, label fade-out 300 ms, strip sweep ~2 s, cut back to panel | second pull is identical, 7.2 s | observed |
| Summon flash | ~170 | cut in, fast fade | full-screen white | | observed |
| Reveal sparkles | ~100 each at 104.0, 104.2, 104.6 | pop | 4-point cyan-white glints | rarer rarity likely has more VFX (not seen) | observed |
| Quest claim | 0 (no flying coins) | | none | currency just changes after panel close | observed |
| XP bar update | not seen animated | | jumped to 100/150 | | observed |
| Raid portal proximity ring | ~1750 as player approaches | scales with distance | ring width 36% to 100% of screen | | observed |
| Teleport to AFK | hard cuts | | Aether scene to Roblox card (1.4 s) to place | | observed |
| Avatar spawn aura | ~1000 | fade | cyan bubble of light around avatar, fades after the first second | | observed |
| Gift modal open | 0 to 66 | cut | screen dim ~70% black instant, rows fill ~300 ms | | observed |

## 4. SFX and music table

The audio is silent in this file. All rows below are recommendations tied to the observed visual moments (design suggestions, NOT observed).

| Moment | Time | Suggested sound (estimated) |
|---|---|---|
| Loading logo fade | 4.0 | Low airy swell + soft chime on the glint (5.0), 600 to 900 ms, tonal, mid-high |
| Lobby music | 7.0 on | Not observed. Suggest warm fantasy loop ~90 to 110 BPM, plucked + pad. Match music differs, not observed here |
| Panel open | e.g. 125.07 | Short soft whoosh + tick, ~200 ms, noisy-tonal, low-mid |
| Panel close | e.g. 126.95 | Tiny reverse whoosh, ~100 ms |
| Button press | any | Soft click, ~60 ms, high |
| Summon press | 100.55 | Rising magical riser starting at the hard cut, ~1.5 s |
| Book slam + flash | 102.1 | Heavy thud + bright shimmer, ~600 ms, wide band |
| Reveal | 103.2 | Chime ladder, ~1 s, tonal high; rarity-based stinger |
| Claim | 227.7 | Coin cascade, ~500 ms, bright |
| Portal approach | 328.5 to 330.4 | Rising hum then whoosh at teleport |

## 5. Numbers seen

- Start currency: 200 coins, 0 aether, 0 dreamite. Level 1, 0/150 xp. After quest claim: 500 coins, 5 aether, XP 100/150.
- Summon: 1x = 100 coins, 10x = 900 coins. Pity: Absolute 10,000, Mythic 1,000, Legendary 100 (counters each +1 per pull). Banner "Next 03:00 KST" countdown "22:57". Drop rate button, Skip toggle.
- Units: Fighter (Common, 300 cost, stats 2 / 7.5 / 1, limit 12), Elenia (Rare, 450), Harvester (Common, 550, stats 4 / 8 / 1.1, limit 8). Tower capacity 3/100. Hotbar 5 slots.
- Quests: Summon 2 Units (reward 500 coins, 5 aether, 100 exp), Clear Goblin Cave on Normal (0/1), Complete All Guide Quests (n/5), Obtain 2 Gold. Daily: Complete all daily (0/4), Clear Goblin Cave any difficulty (0/1), Obtain 3 Gold (0/3), Play for 10 minutes, Summon 10 Towers.
- Shop (Robux): Skin Crate 1x 79, 10x 699; Potion Crate 49 (x1) and 199 (x5, +/- approximate); 3x Speed Ticket 19 (x1) and 179 (x10); VIP pass 199; Luck+ pass 149; Aether 2/20/50/150/400/1000 for 9/89/215/629/1,649/3,399; Coins 500/2,000/5,000/10,000/30,000/50,000 for 24/95/229/419/1,199/1,899 (all readable at low res, treat +/- 1 digit). Gift ticket price near 499 (low confidence).
- Battle pass: 50 tiers, 300 XP per tier, free rewards 750 coins x3 then 5 aether then 800 coins, premium 900 coins x3, 15 aether, 1,100 coins; finale skin "Rose & Iron (Student)" at tier 50. Skip costs: +1 tier, +10 tiers, max tiers.
- Crafting: ingredients e.g. Goblin Blood 0/177, Gold 0/15, Iron 0/30, Copper 0/50, Refined Aether 0/10, coins up to 77,777. Skull Knight recipe lists bones, Undead Head. Quantities up to 5.
- Raid: 50 waves, 1 to 4 players (label also says "Up to 5 players"), difficulties NORMAL and HARD, rewards coins, aether, exp.
- Player count: lobby has roughly 6 to 8 other visible players. Roblox chat badge shows 29 unread in later frames.
- Load times: first launch title to lobby 2.75 s (4.0 to 6.75), return from AFK ~6.5 s total, portal to party ~3.1 s loading + 0.6 s reveal.

## 6. Reference frames saved

All under `docs/aether/frames/`:
- v1a_0001_roblox_loading_card.jpg
- v1a_0003_roblox_launch_page.jpg
- v1a_0005_title_loading.jpg
- v1a_0010_lobby_hud.jpg
- v1a_0037_raid_portal_hub.jpg
- v1a_0139_summon_panel.jpg
- v1a_0141_summon_librarian.jpg
- v1a_0144_summon_reveal.jpg
- v1a_0206_towers_list.jpg
- v1a_0210_inventory.jpg
- v1a_0229_emoji_wheel.jpg
- v1a_0233_towers_detail.jpg
- v1a_0257_shop.jpg
- v1a_0259_gift_popup.jpg
- v1a_0325_quest.jpg
- v1a_0359_crafting.jpg
- v1a_0418_battlepass.jpg
- v1a_0449_afk_server.jpg
- v1a_0535_party_raid.jpg

## 7. Unclear or not in this slice

- No SFX or music (audio silent). Cannot state tempo or sound design.
- No match flow in this slice: placement, wave banner, damage numbers, upgrade panel, results, in-match HUD are absent.
- Whether the Summon panel opens by proximity ring or by a prompt key is inferred.
- Exact easing curves are estimated from 30 fps edge tracking (about 8 to 10 samples); values are +/- 2 px, +/- 1 frame.
- The panel opening direction differs between panels (Shop starts up-left and rotated, others start down-right); could be per-panel tween or one spring with different pivots.
- The battle pass left preview shows a mesh glitch (grey blob over the skin model), so the real appearance is unknown.
- Shop prices were read at low resolution; treat exact digits as approximate.
- Area names of the hub were read from small 3D text; some (Story, Ranking Level) are partial.
- The "?" purple icon at the right end of the currency row (x 73%) is unidentified.
- Hotbar tower placement from the hotbar (drag or tap) was not shown.
- Per-slot unit tiles show rarity colour (blue for Rare Elenia) but the full rarity colour table is not visible.
