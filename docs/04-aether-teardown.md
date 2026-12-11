# Aether Tower Defense teardown (Roblox reference)

Source: `ref/AetherReference (1..3).mp4`, 1920x1080, 30 fps, 19 min total. Detail logs: `docs/aether/v1a-log.md` (file 1, 0:00 to 5:35), `v1b-log.md` (file 1, 5:30 to 11:03), `v2-log.md` (files 2 and 3). 63 reference frames in `docs/aether/frames/`.

Labels: **O** observed (measured from frames), **E** estimated, **I** inferred. Spot checks I redid by hand: audio silence (all 3 files, -91 dB), Towers panel open, defeat red wipe.

## 0. Blocker

**Files 1 to 3 have silent audio (O).** Resolved: `ref/AetherReference-4.mp4` (6:18) has real audio; analysis in `docs/aether/v4-audio.md`.

## 1. Session flow (O)

1. Roblox launch card (1.6 s), then Aether loading screen.
2. Lobby hub (walkable). Zones marked by world billboards and glowing floor rings: Summon, Story, Raid, Endless, AFK.
3. Walk into a zone ring, the party screen opens (fade to black, thin horizontal light line opens it, letterbox bars).
4. Party: mode (Story, Infinite, Raid, Event "Coming soon"), map (Goblin Cave, Snow Field, Atlantis), difficulty (Normal, Hard, Expert), 1 to 4 players, Start.
5. Loading screen, Roblox teleport card, loading screen again, match.
6. Match: Vote Start, 20 waves (Raid 50), results, Replay or Exit, back to lobby via loading screen.

## 2. Loading screen (O)

| Step | Timing |
|---|---|
| Black starfield, purple light cone from the top | hard cut in |
| Logo fades in, scale 0.85 to 1.0 | 125 to 280 ms |
| Violet ornaments slide in from the edges | with the logo |
| 4-point star glint crosses the "A" | +1.0 s |
| "Loading..." with a rotating ring of glyphs | after the glint |
| Exit: logo cut, light fades, thin horizontal streak | 300 ms |
| World fades up, then HUD fades in | 250 to 300 ms |

Used for every transition (lobby to party, party to match, match to lobby, AFK).

## 3. Lobby HUD (O)

- **Left nav:** 2x4 grid of square icon tiles, each about 7% W by 13% H, with a glowing border in its category colour. Towers purple, Inventory orange, Shop magenta, Quests yellow, Trading green, Crafting amber, Index cyan, Battle Pass violet. A red "!" badge marks a claimable item.
- **Bottom centre:** currency row (Coins, Aether gem, Dreamite moon) at y 76%, then a 5-slot unit hotbar, then a segmented XP bar ("LV.1 (0/150xp)").
- **Top right:** quest tracker card.
- Start state: 200 coins. After the first quest: 500 coins, 5 Aether.

## 4. Panel system (O)

- Every panel: about 74% x 74%, centred, near-black, world blurred behind.
- Header: a skewed parallelogram banner hanging off the top-left, in the category colour, with halftone dots, a white slash and an icon. Chunky rounded title font with a dark stroke.
- Close: red round X at the same spot on every panel (top right).
- Opening a panel hides currency, hotbar and XP at once; the left nav stays.

| Motion | Value | Label |
|---|---|---|
| Standard open (Towers, Inventory) | slide up 54 px (5% H) plus fade, about 270 ms, ease-out, steps 13,10,10,8,5,3,3,2,0 px. Content fades over 133 ms. One sample showed 1 to 2 px overshoot | O |
| Panel to panel | instant swap, open slide replays, no close on the old one | O |
| Close | 1 frame cut. Blur relaxes 100 to 300 ms | O / E |
| Shop and Dreamite shop | springier: starts rotated about -4 deg, about 200 to 500 ms, some overshoot. Red X flies to its corner | O |
| Trait / unit panels | scale 0.94 to 1, small slide up, 150 to 170 ms | O |
| Settings | blur in 1 frame, tab buttons cascade in at 50 ms stagger growing from 40%, title ribbon last, about 0.5 s total | O |
| Emote wheel | 610 px disc scales 0.36 to 1 in about 230 ms, dim and blur in 1 frame | O |
| Toggles, popups | 1 to 3 frames | O |
| First summon open of a session | about 2 s of assets popping in. Async loading, not a designed animation | I |

Takeaway: **opens are quick and eased, closes are instant**. No bounce on most panels; only shop-type panels get a tilt and overshoot.

## 5. Units and menus (O)

- **Towers:** search, "3/100" cap, card grid (level, name, cost), detail card with 3D model, rarity, placement cap chip (Fighter 12, Harvester 8), 3 stat chips: red damage, yellow range, blue cooldown. Lime EQUIP, crimson UNEQUIP.
- **Summon:** 1x 100 coins, 10x 900. Pity counters (Legendary 100, Mythic 1,000, Absolute 10,000), each pull +1. Sequence about 7.4 s: cut to a library, NPC springs up, book slam with 170 ms white flash, blue light shaft lowers the unit, name and rarity fade in, star glints, sweep, cut back.
- **Inventory:** 6 tabs (Material, Crate, Skin, Emote, Emoji, Artifact), 4-slot emote wheel.
- **Quests:** claim button goes pressed, "CLAIMING..." at +0.45 s, then "CLAIMED". No flying coins, no count-up.
- **Crafting:** tabs, ingredient strip with counts, quantity stepper. **Trait:** 7 traits, 0.1% to 45%, 1 Aether per roll. **Battle Pass:** 50 tiers at 300 XP.
- **Shop:** all Robux (crates 79 / 699, currency packs, VIP 199, Luck 149, 2x Coins).

## 6. Match HUD (O)

| Element | Detail |
|---|---|
| Base HP | green hatched bar top centre, 300/300 |
| Wave line | "Wave: n/20" left, 60 s countdown right |
| Vote card | "Vote Start 0/1 [Ready?]", later "Skip Wave? 0/1 [Skip?]" (appears about 20 s into a wave) |
| Cash | gold number above the hotbar, starts at 800 |
| Hotbar | 5 cards: level, key hint, rarity, name, cost. Cost turns red when short |
| Toasts | translucent red strip under the HP bar, about 2.9 s, stack when spammed ("not enough cash", "can't place near towers") |
| Enemies | stacked red HP bars with name plates (Merman 10, Shark 30, Crab 70) |
| Wave start | **no banner**. Counter ticks, portal glows |

## 7. Placement and upgrade (O)

- Press a hotbar key: green ghost unit, white dashed range ring, mini menu Place / Rotate / Cancel. Invalid: ring red, nearby units show red discs.
- Place flash about 400 ms: white beam and slash, then a thin sparkle ring. Cyan ring stays under every placed unit.
- Cash counter: fast exponential ease-out. Spend lands in about 230 ms, gain in about 170 ms.
- Upgrade panel anchored left (1 to 32% W, 34 to 66% H), fades in about 250 ms: 3 stat rows "before > after", green UPGRADE $ (grey when short, MAX LEVEL at cap), TARGET FIRST, SELL, placement count "4/12". Hover card above the unit.

## 8. Combat VFX (O)

- Hit: white number turns red with white outline, plus a 100 ms yellow-white starburst.
- Pack kill: explosion about 500 ms.
- AoE unit: green translucent dome pulsing about every 0.7 s.
- No screen shake seen (same as the Kingshot ad).

## 9. Results (O)

| Phase | Timing |
|---|---|
| Panel pops in translucent white, tilted about -3 deg, scale 0.94 to 1 | 170 ms (5 frames) |
| Panel turns black, sits empty | about 0.6 s (beat or data fetch: unclear) |
| Two diagonal stripes wipe across, revealing content. **Red on defeat, lime on win** | 270 to 300 ms |
| Content: map, difficulty, playtime, Coins, EXP, per-unit EXP bars, Replay, Exit | |
| Close: same wipe plus tilt, shrink, slide away | 400 ms |

Rewards seen: win 600 coins and 100 EXP (Goblin Cave Normal), loss 36 coins and 18 EXP (Atlantis Normal, wave 6). Unit EXP big enough to take new units from level 0 to 3 to 5 in one run.

## 10. What to take for Shadow Clan Defense (I)

| Take | Why |
|---|---|
| One loading screen for every transition, logo plus glint plus glyph ring | cheap, branded, hides teleports |
| Zone rings in a walkable lobby that open the party screen | social, no menu diving |
| Panel chrome: one template, colour per category, slanted banner, fixed X spot | swarm agents can build every panel from one component |
| Open about 270 ms ease-out slide, close instant | feels snappy, matches measured values |
| Stat chip colours red / yellow / blue | instantly readable, standard in the genre |
| Toast strip for errors, stacking | clear feedback without popups |
| Results stripe wipe, red loss and lime win | strong end beat for little work |

| Do better | Why |
|---|---|
| Add a wave banner and boss preview | Aether has none; our design already plans a 10 s boss preview |
| Coin fly and count-up on quest claim | Aether gives no reward juice; our core loop is coin juice |
| Preload the summon screen | Aether's first open pops in for 2 s |
| Full sound pass | unknown until the re-record |

## 11. Unclear

- Wave advance rule (timer vs all dead vs skip vote) and the skip vote threshold with more players.
- Upgrade cost curve and max unit level.
- "STR" stat and "WAIT" state meaning.
- Whether the 0.6 s empty results panel is designed.
- Touch layout (recordings are mouse and keyboard).
