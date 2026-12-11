# Phase 1: Teardown of ref.MP4

## Source and method

- File: `ref.MP4`, 3:11.8, 1320x2868 portrait, 120 fps HEVC, AAC stereo. iPhone screen recording.
- Content: a playable ad for Kingshot (Century Games). Gameplay 0:00 to 3:08.7. End card 3:08.7. App Store sheet 3:10.
- Pass 1: one frame per second, all 192 frames (`ref-sheets/1fps/`).
- Pass 2: 30 to 120 fps crops of 9 key events (`ref-sheets/b_*.jpg`). Timing accuracy: about 8 ms at 120 fps, 33 ms at 30 fps.
- Pass 3: audio loudness, spectrogram and onset analysis (`ref-sheets/spec_*.png`).
- The recording starts mid-session. Ad chrome (logo, Play Now, close X, end card) is not part of the game and is ignored.

Labels used everywhere:

- Mechanics: **O** observed on screen, **I** inferred from evidence, **V** invented by me (placeholder to confirm).
- Values: **O** measured from frames or audio, **E** estimated.

Scope note: I will match systems, numbers and timing curves. I will not reuse the Kingshot name, logo, characters (crowned king on a horse, red-hooded spearmen, red ogre), map layout, UI skin or audio. Your theme replaces all of that.

---

## 1. Timestamped breakdown

| Time | Player action | Enemies | Economy | UI | Effects |
|---|---|---|---|---|---|
| 0:00 | Drags floating joystick. King plus 2 soldiers move as one squad inside a white ring. | Red spearmen walk the dirt paths. One dies. | 3 coins pop out and float near the king. Counter 0 to 2. | Coin pill top right. | Blue-white hit spark. Coins arc to king. |
| 0:02 | Walks onto a pad: dashed tile, 3 translucent "ghost" soldiers, cost 8. | | Coins drain into pad: 8 to 5. Counter to 0. | Pad number counts down. Green fill grows. | Coins arc from back stack to pad. |
| 0:04-0:08 | Walks to path, squad fights. | Groups of 2 to 3 from NE and SE paths. HP bars show once hit. | 1 coin per kill. | | Pink-white hit flash on enemies. |
| 0:08-0:10 | Back on pad. Pad kept the 3 coins already paid. | | Pad 5 to 4. | Green bobbing arrow marker over pad (first seen 0:11). | |
| 0:11-0:16 | Roams to collect. | | Counter 1 to 8. | Counter tints green on gain. | Coin column grows on the king's back. |
| 0:16.7-0:17.6 | Stands on pad. | | Pays last 4. Counter tints red. | Pad 4 to 1 to done. | |
| 0:17.7 | Recruit 1 completes. | | Squad 2 to 5 soldiers. Pad re-prices to **10**. | Pad greys one frame. Ghosts glow, become real, run in. | Yellow-white glow on ghosts ~300 ms. Ring radius grows. |
| 0:18.0 | Keeps standing. | | Pays 10 to 3 in 0.25 s. | | |
| 0:21.5 | Recruit 2 completes. | | Squad about 8. | New pad: cost 10, up-chevron icon, by the hut. Cyan chevron guide line from king to it. | |
| 0:27 | | **Boss 1** (big ogre) enters from top. | Counter climbs to 12. | | |
| 0:31.9-0:32.4 | Stands on upgrade pad. | | Pays 10 (12 to 2). Coin tick about every 94 ms. | Hut tier 2. New recruit pad: cost 30, 6 ghosts. | Green outline flash on hut. |
| 0:33-0:40.8 | Fights boss next to hut. | Boss hits the hut. Hut shows a green HP bar. | Pays 30 pad down to 24. | Floating "-20" numbers on boss. | Boss flashes white on hits. |
| 0:40.8 | | Boss dies. | About 25 to 30 coins burst out. | | Coin fountain, scatter, land. |
| 0:41.9-0:43 | Walks closer. | | Coins stream into stack. Counter 0 to 17. | | High arcing coin stream. |
| 0:43-0:51 | Pays recruit 30 in chunks. | | Counter 17 to 0 (red). | Pad shows remaining. | |
| 0:51 | Recruit 30 completes. | | Squad about 17. | Guide line points right to a bow pad, cost 5. | Burst at hut. |
| 0:58.45 | Paid bow pad. | | | Watchtower appears. | Fast pop, yellow ground glow. |
| 0:59.0-0:59.7 | | | | Garrison pad (person icon, no cost) appears at tower base. Guide points to it. | One soldier leaps from squad to tower top. White silhouette in flight. |
| 1:00-1:02 | Ignores it, collects. | Steady stream from north. Tower archer shoots. | Counter 14 to 25. | | |
| 1:03-1:06 | Back at hut, pays recruit pads (30, then 3). | | | | |
| 1:09 | | | | First tower now has about 4 archers and a palisade wall. Purchase not on screen. | |
| 1:12-1:15 | Pays second bow pad (5). | | | Tower 2 plus its garrison pad. | Yellow burst. |
| 1:16-1:31 | Follows guide to far garrison pads, collects. | | Counter 28 to 51, no spending. | Coin column now taller than the screen half. | |
| 1:32-1:33 | Pays small recruit (3). | **Boss 2** top left. | | Gate section and first **gold pallet** appear by the fence. | Yellow burst. |
| 1:34-1:36 | Pays recruit 30. | | Counter 42 to 14. | Next pads: recruit 12, two bow pads at 30. | |
| 1:40-1:43 | Fights boss at palisade. | Boss attacks wall. Wall has green HP bar. | Boss kill: counter 8 to 30. | | Coin fountain. |
| 1:48-1:55 | Fights at wall. | **Two bosses** together. | Counter 36 to 80. | | |
| 1:56-1:58 | Collects boss coins. | | Counter 80 to 141. | | |
| 1:59-2:03 | Pays recruit pads at hut. | | Counter 140 to 82. | | Soldier spawn bursts. |
| 2:05-2:07 | Garrisons new towers near hut. | | | | White leaping soldiers, yellow flashes. |
| 2:08 | Walks through a gate. | | | Inside of walls is now dirt. Base area expanded. | |
| 2:13-2:31 | Defends walls. | **3 to 4 bosses** from south and east, dense spearmen. | Counter 66 to 205 from boss kills. | Many "-20" numbers. | |
| 2:33-2:39 | Pays bow pad 30, garrisons. | | | | |
| 2:41 | | | | Empty tower slots (white bow outlines) along the walls. | |
| 2:42-2:47 | Pays forge pad 50. | | Counter 273 to 209. | Forge (anvil, smith, lava furnace) starts working. | |
| 2:48-2:51 | Picks up crossbows. | | Blue crossbow stack on a pallet, then on the king's back next to coins. | Pads 30 and 80 nearby. | |
| 2:52-2:57 | Pays pad 30. | | | Squad soldiers turn blue (crossbowmen). | Yellow flash per soldier. |
| 2:58-3:03 | Pays pads 80, 60, 50. | Bosses still on walls. | Counter 239 to 163. | | |
| 3:05 | | | | Hut becomes a bigger building. | Fire-coloured burst around hut. |
| 3:08 | | | Counter 170. | New pads at 100 appear. | |
| 3:08.7 | | | | End card (ad, ignore). | |

---

## 2. Core loop at three scales

**Moment to moment (5 to 15 s cycles)**

1. Steer the squad with the joystick. **O**
2. Squad and towers auto-fire at enemies in range. **O**
3. Kills drop coins on the ground. **O**
4. Walk near coins. They fly onto a stack on your back. **O**
5. Walk onto a pad and stand. Coins drain in one by one. **O**
6. Pad completes with a pop: soldiers, tower, upgrade or forge. **O**
7. Guide line points to the next pad. **O**

**Per wave (1 to 2 minutes)**

- No wave counter, no "next wave" button, no breaks. **O**
- Pressure is a continuous trickle plus boss spikes: 0:27, 1:32, 1:40, 1:48 (two), 2:13 to 2:31 (three to four), 2:42 onward. **O**
- Each boss is a damage sponge that hits buildings and walls, then pays a coin jackpot. **O**
- The jackpot funds the next tier: recruit 30, tower, forge. **I**
- So a "wave" is really: build up, boss arrives, survive, cash in, buy next tier. **I**

**Meta (sessions, days)**

- Not shown. The ad ends at 3:08. **O**
- Base visibly expands inside the session (walls, dirt yard, more pads). **O**
- Everything persistent (unlocks, cosmetics, daily rewards) must be designed in Phase 2. **V**

---

## 3. What makes it "interactive"

| Classic tower defense | This game |
|---|---|
| You are a camera. | You are a unit on the map. **O** |
| Tap a tile, pick a tower from a menu. | Walk onto a pad and stand still. No menus. **O** |
| Money is a number. | Money is a physical stack you must collect by walking. **O** |
| Towers are the only damage. | Your squad is a mobile tower. You plug gaps. **O** |
| Spending is instant. | Spending takes dwell time and can be split across visits. **O** |

Direct inputs, all from one joystick:

1. **Where the squad fights.** Squad DPS lands where you stand. Wrong spot means walls take damage. **O/I**
2. **Collection route.** Coins sit on the ground until you come. Boss coins appear in the danger zone. Risk versus reward. **O/I**
3. **Build order.** Which pad you stand on. The guide suggests one but you can ignore it (the player did at 1:00). **O**
4. **Garrison.** Move soldiers from the mobile squad into static towers. Trades mobility for coverage. **I**
5. **Logistics.** Carry crossbows from the forge to the squad to upgrade it. **O/I**

No tap abilities, no manual aim, no tower placement on free tiles. All decisions are spatial. **O**

---

## 4. Juice spec

All values from frame crops unless marked E. Screen sizes are % of screen width on a 1320 px wide phone.

### 4.1 Input and camera

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Joystick | Touch down anywhere in lower area | Base appears at the touch point. Base diameter 26% of width, knob 11%. White, base about 25% alpha with brighter rim. Hides on release. Appear and hide within one 30 fps frame (no visible tween). | O |
| Joystick knob | Drag | Clamped to base radius. No visible lag. | O |
| Camera | King moves | Follows king with smoothing. Fixed isometric pitch about 50 to 55 degrees. Zoom constant for the whole session. | O (pitch E) |
| Screen shake | Hits, boss death, builds | **None seen**, even on boss death. | O |

### 4.2 Squad

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Squad ring | Always | White ring with soft outer glow, centred on king. Radius grows with squad size (2 soldiers to about 20). Growth looks smooth over about 0.3 s. | O (curve E) |
| Formation | Moving | Soldiers stay packed inside the ring and trail slightly. | O |
| Coin stack | Coin arrives | Coins stack vertically on the king's back, one coin thickness each. No cap: over 200 coins runs off screen. Top of column lags and leans when the king turns. | O (spring E) |
| Item stack | Crossbows | Second stack beside the coins, blue items, same behaviour. | O |

### 4.3 Coins

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Kill drop | Small enemy dies | Exactly 1 coin. Pops up from body, spins edge-on to face-on, lands after about 0.35 s, small bounce, lies flat with shadow. | O (timing E) |
| Magnet pickup | King within range | Coin flies in an arc to the top of the stack. Flight 150 to 250 ms. Accelerates into the stack (ease-in). | O / E |
| Stream | Many coins in range | One coin every 35 to 40 ms (25 coins in about 1.1 s). Arc rises high (about a quarter screen) before dropping into the stack. | O |
| Pay out | Standing on pad | Top coin leaves stack, arcs to pad centre, 150 to 250 ms flight. Interval starts near 90 ms and speeds up to about 30 ms (10 coins in 0.25 s seen at 0:18). | O (curve I) |
| Coin tick | Each coin paid | Short tonal tick near 6.85 kHz, every 86 to 94 ms in the spend bursts at 0:32, 1:04, 2:00. | O (audio) |

### 4.4 HUD counter

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Value | Coin lands or leaves | Changes per coin, no rolling animation. | O |
| Tint | Gain / spend | Green on gain, red on spend. Holds about 200 ms after the last change, then snaps back to white. | O |
| Punch | Any change | **No scale punch** seen at 30 fps. | O |

### 4.5 Pads

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Idle pad | Unlocked | Olive tile, white dashed border, coin icon plus cost in bold white with dark outline, type icon (bow, chevron, person). Ghost preview of the reward stands on it. | O |
| Fill | Each coin paid | Bright green fill grows with paid fraction. Partial payment persists when you leave. | O |
| Complete | Last coin lands | Pad greys for one or two frames, then reward appears. Repeatable pads re-appear with a new price and empty fill. | O |
| Guide line | Next target exists | Cyan chevron dashes from king to target pad. Likely scrolls toward target. | O (motion I) |
| Marker | Some targets | Green arrow shape above the pad, bobbing. | O (bob E) |

### 4.6 Rewards

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Recruit | Recruit pad complete | Ghosts glow yellow-white about 300 ms, turn solid, run into the squad within about 250 ms. | O |
| Build pop | Tower pad complete | Pad vanishes. Tower appears at about 85 to 90% size and reaches 100% in about 60 ms (120 fps). No big overshoot (at most 5%). Yellow ground glow pulses about 100 to 300 ms later. | O (overshoot E) |
| Garrison leap | Tower needs archers | A soldier leaves the squad, jumps in an arc to the tower top in 0.5 to 0.7 s. Turns into a white silhouette mid-air. Yellow glow on landing. | O |
| Building upgrade | Upgrade pad complete | Outline flash (0:32) or fire-coloured burst (3:05), model swaps to the next tier. About 0.5 s. | O (duration E) |
| Squad upgrade | Equip pad complete | Yellow flash per soldier, recolour to new unit type. | O |

### 4.7 Combat

| Element | Trigger | Spec | Label |
|---|---|---|---|
| Projectile | Shot | Thin white streak, fast, flat. | O (speed E) |
| Hit spark | Any hit | Blue-white electric starburst, 100 to 150 ms, grows and fades, additive. | O |
| Hit flash, small enemy | Hit | Tints pink-white for about 100 ms. | O |
| Hit flash, boss | Hit | White tint holds 80 to 130 ms, eases back over about 100 ms. Repeats per hit, so constant fire reads as flicker. | O |
| HP bar, enemy | First damage | Small red bar on dark track above head. Hidden while at full HP. | O |
| HP bar, friendly building | First damage | Green bar. Hut, walls, gates. | O |
| Damage number | Hit on boss | "-20", white bold, dark outline. Pops from about 30% to 100% scale in about 130 ms. Drifts up slowly. Lives about 0.8 to 1 s, fades in the last 0.3 s. Several overlap with small offsets. Not shown on small enemies. | O (life E) |
| Small enemy death | HP 0 | Hit flash, brown dust puff about 250 ms, body removed, coin pops. | O |
| Boss death | HP 0 | Body removed within one frame. Last spark lingers about 130 ms. About 100 ms later a fountain of 25 to 30 coins bursts up, peaks after about 250 ms, spreads, falls and bounces for about 300 ms. | O |

### 4.8 Audio

- Music: loops through the whole session. Tempo about 114 BPM (estimated from low-band onsets, half-time 57 BPM measured). **E**
- Coin tick: see 4.3. **O**
- Other SFX (hits, builds, boss) are buried in the mix. Not separable with confidence. **Unknown**
- Overall level jumps +11 dB at 0:19 and drops at 2:02. Most likely the phone volume buttons, not the game. **I**

---

## 5. Economy model

### Currencies and resources

| Resource | Form | Label |
|---|---|---|
| Gold | Physical coins, carried as a stack. Only currency. | O |
| Crossbows | Physical items from the forge, carried as a second stack. | O |
| Soldiers | Squad size. Spent into towers by garrisoning. | I |

### Sources

| Source | Amount | Label |
|---|---|---|
| Small enemy kill | 1 coin | O |
| Boss kill | about 25 coins (+22 seen at 1:43) | O / E |
| Gold pallets | Coin piles that grow over time on wooden pallets. Never seen being collected. Possibly the bank for tower kills. | O (purpose unknown) |
| Forge | Crossbows over time after paying 50 | O (rate unknown) |

Observed income without bosses: about 1.5 to 2 coins per second mid-game (0:24 to 0:31, 1:20 to 1:31). **O**

### Sinks (in purchase order)

| Pad | Icon | Cost | Result | Label |
|---|---|---|---|---|
| Recruit 1 | Ghost soldiers x3 | 8 | +3 soldiers | O |
| Recruit 1 repeat | Ghost soldiers x3 | 10 | +3 soldiers | O |
| Hut upgrade | Up chevron | 10 | Hut tier 2, unlocks recruit x6 | O |
| Recruit 2 | Ghost soldiers x6 | 30 | +6 soldiers | O |
| Tower | Bow | 5 | Watchtower + 1 archer | O |
| Garrison | Person | none shown | Soldiers move from squad to tower | I |
| Small recruit | Ghosts | 3 | Unclear | O |
| Recruit 3 | Ghosts | 12 | Soldiers | O |
| Tower tier 2 | Bow | 30 | Tower on wall | O |
| Forge | Coin | 50 | Crossbow production | O |
| Equip | Coin | 30 | Squad becomes crossbowmen | I |
| Later pads | Coin | 60, 80 | Unclear | O |
| Next tier | Coin | 100 | Not reached | O |

### Scaling formulas (to confirm in Phase 2)

| Quantity | Formula | Basis | Label |
|---|---|---|---|
| Repeat price | `P(k) = round(P0 * 1.25^k)` | One data point, 8 to 10 | I |
| Tier price | `T(n) = 10 * 3^(n-1)` gives 10, 30, 90 (seen 10, 30, 100) | Three data points | I |
| Damage per hit | 20, flat, all friendly sources | Every number seen is -20 | O |
| Small enemy HP | 40 to 60 (2 to 3 hits) | HP bar steps | E |
| Boss HP | 800 to 1500 | About 8 s under fire from 8 to 10 shooters | E |
| Bosses alive | 1 at 0:27, 2 at 1:48, 3 to 4 at 2:13 | Counts | O |
| Small enemy group size | 2 to 3 early, 8 to 12 by 2:30 | Counts | O |
| Enemy pressure | `N(t) = 6 + 4 * t_min` small enemies per minute | Fit to counts | E |
| Boss HP growth | `H(n) = 1000 * 1.3^(n-1)` | Placeholder | V |
| Squad DPS | `soldiers * 20 * fireRate` (fireRate about 1/s) | Placeholder | V |

---

## 6. Unknowns and assumptions, ranked by risk

| # | Unknown | Why it matters | Current assumption | Risk |
|---|---|---|---|---|
| 1 | Lose condition | Defines all tension. Hut and walls have HP bars, nothing ever died. | Hut HP 0 means loss. | High |
| 2 | Can soldiers or the king die? | Squad size is the core resource. | Soldiers can die, king cannot. | High |
| 3 | Session end | Ad cut at 3:08. Roblox needs a clear round or endless mode. | Round ends at a final boss. | High |
| 4 | Meta progression | Not in the ad at all. Drives retention. | To design in Phase 2. | High |
| 5 | Multiplayer | Ad is solo. Roblox players expect others around. | To decide in Phase 2. | High |
| 6 | Magnet radius and pickup rule | Sets how much walking the economy needs. | Ring radius plus about 2 m. | Medium |
| 7 | Gold pallet purpose | A second income loop or just decoration. | Bank for tower kills, collect by walking over. | Medium |
| 8 | Garrison trigger and capacity | Tower 1 went from 1 to 4 archers off screen. | Standing on garrison pad sends 1 soldier per 0.3 s, cap 4. | Medium |
| 9 | Forge rate and equip rule | Late-game loop. | 1 crossbow per 2 s, 1 crossbow upgrades 1 soldier. | Medium |
| 10 | Enemy HP, speed, damage, fire rates, ranges | Balance. | Values in section 5, all tunable. | Medium |
| 11 | Wall and gate purchase | Walls appeared off screen. | Auto-built with tower tier. | Medium |
| 12 | Per-event SFX | Feel. Mix hides them. Original audio needed anyway. | Design new SFX per event. | Medium |
| 13 | Pay-out speed curve | Feel of spending. | 90 ms first coin, ramps to 30 ms. | Low |
| 14 | Camera pitch and FOV | Readability. | 52 degrees, constant zoom. | Low |
| 15 | Coin drop variance | Small. | Always 1. | Low |
