# Shadow Clan Defense: M2 design spec (match depth and multiplayer)

Written 2026-12-11 by the designer. Covers milestone M2 of `docs/06-autonomous-plan.md`.

Scope: 4 element ninjas, element wheel, oni variety, element bosses, 12 waves with start and skip votes, 2 gates in the path with pads, co-op for 1 to 4 players, server checks on every request, HUD additions, full numbers, acceptance tests, build slices.

Not in scope: art direction, touch pass, lobby, saving, recruit, more maps. Those are M3 to M6.

Reference ids like [R7] point to section 1. Every major choice cites what it is grounded in. Names, numbers and layouts are ours.

The look of every HUD part is owned by `docs/design/ui-system.md`. This spec owns rules, numbers, data and behaviour. Where both give a size, `ui-system.md` wins.

---

## 0. What changes from M1

| M1 today | M2 |
|---|---|
| 1 unit (Kaen) | 4 units, one per element, 4 levels each |
| 1 oni type, no element | 3 oni types plus bosses, every oni has an element |
| 1 wave of 12 oni | 12 waves, bosses on waves 6 and 12 |
| 15 s build countdown | start vote with a 30 s auto start, skip vote, wave timer |
| The "gate" is the base. One pad adds base HP | The base is the Clan Shrine with its own HP. Two gates stand in the path. Each has a fortify pad and a hidden rebuild pad |
| 25 coins per kill to every player | reward per oni type, split by team size, plus a wave bonus |
| Solo assumed | 1 to 4 players, scaling, caps, votes |
| 4 request remotes, light checks | every request checked, rate limited, refusals logged |
| START_COINS 400 | START_COINS 500 |

Owner rules kept: coins go straight to the bank, no ground pickup [R9 D7]. Units come from the hotbar with a ghost [R9 D2]. Pads are only for gates [R9 D2]. Results screen keeps its beat [R9 D8].

---

## 1. References

Web pages were read on 2026-12-11. Fandom wikis blocked automated reading, so some facts come from search summaries only. Those are marked **unverified** and no number in this spec depends on them alone.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/04-aether-teardown.md` sections 6, 7, 11 | Match HUD skeleton, 60 s wave countdown, vote card, cash 800 at start, 5 hotbar cards, toasts, upgrade panel. Section 11: Aether's wave advance rule and skip threshold are unknown, so ours are designed here |
| R2 | `docs/aether/frames/v2_0046_vote_start_hud.jpg` | Vote Start card under the wave line with a "0/1" count. Unit prices 300 to 550 against 800 start cash (first unit costs 40 to 70% of the start cash) |
| R3 | `docs/aether/frames/v1b_0742_skip_wave_pill.jpg` | Skip card in the same slot, seen at 00:37 of a 60 s timer. So the skip offer opens part way into a wave, not at its start |
| R4 | `docs/aether/frames/v2_0053_place_ghost_menu.jpg` | Ghost, dashed range ring, Place / Rotate / Cancel. Already built in M1 |
| R5 | `docs/aether/frames/v2_0075_upgrade_panel.jpg` | "before > after" stat rows, upgrade 300 on a 450 unit (upgrade is about two thirds of the buy price), total spent, target mode, sell, per-unit placement count "1/6" |
| R6 | `docs/aether/frames/v1b_0940_wave5_enemies_hp.jpg` | Mixed enemy types in one wave with HP 10, 30 and 70 at wave 5 (a 1 : 3 : 7 spread between light and heavy enemies). Base HP 220/300 mid match |
| R7 | `docs/01-teardown.md` sections 1 and 4 | Bosses stop and hit walls and gates, which show a green HP bar (0:33, 1:40). Pad pay rhythm 90 ms speeding up to 30 ms. Partial payment stays on the pad. HP bars hidden until first hit. Damage numbers. No screen shake |
| R8 | `docs/02-interview.md` | Element wheel and 1.5x / 0.75x. Base hit 20. Boss banner 10 s early. Gates: upgrade pad heals to 100%, hidden rebuild pad. Co-op 1 to 4, count x(1 + 0.6 per extra player), boss HP x(1 + 0.75 per extra player), pad prices fixed. Final boss near minute 10. Ninjas never die |
| R9 | `docs/decisions.md` D2, D7, D8, D10 | Hotbar deployment, pads for gates only, bank coins, results beat, testing through Studio MCP |
| R10 | `src/shared/Config.luau`, `src/server/Match/*.luau` (M1) | Kaen levels 1 to 3, oni HP 50 and speed 7, pay chunk 10, sell 50%, lane of 205 studs |
| R11 | `docs/ideas.md` | Wave banner and boss preview adopted for M2. Range ring before buying. Second player on a pad pays too |
| R12 | `docs/design/ui-system.md` sections 2.5 to 2.9 and 4.1 | Sizes and look of toasts, vote card, banners, health bars, hit numbers |

### Other games

| Id | Game and page | Facts used |
|---|---|---|
| R13 | Tower Defense Simulator, Towers. https://bloxodes.com/wiki/tower-defense-simulator/towers | Roles are split by stats. Scout: cheap (125), damage 1, range 12. Soldier: cooldown 0.175 (fast attacks). Demoman: cost 700, damage 8, cooldown 2.6 (slow splash). Freezer: cost 450, damage 2, slows enemies (support) |
| R14 | Tower Defense Simulator, Modes. https://bloxodes.com/wiki/tower-defense-simulator/modes | Easy mode has 20 waves and a final boss. Longer modes 25 to 50. Most modes take 1 to 4 players |
| R15 | Tower Defense Simulator, Hardcore posts. https://devforum.roblox.com/t/tower-defense-simulator-hardcore-beta/746779 and https://devforum.roblox.com/t/tower-defense-simulator-hardcore-release-log/844207 | Cash sharing is a tuning dial: Hardcore has 0% shared cash, cash on kill only. Player count is capped lower in hard modes |
| R16 | Tower Defense Simulator skip vote. https://roblox-tower-defense-simulator-auto-skip.pages.dev/posts/roblox-tower-defense-simulator-auto-skip/ and https://tds.fandom.com/wiki/Waves (**unverified**, sources disagree) | A skip needs most of the team, not everyone. Solo skips at once. The offer opens after part of the wave timer. Skipping pays a small cash bonus |
| R17 | Kingdom Rush, Archer and Mage towers. https://wikily.gg/kingdom-rush/towers/archer-tower and https://wikily.gg/kingdom-rush/towers/mage-tower | 3 levels. Archer costs 70, then 110, then 160. Mage 100, 160, 240. Each upgrade costs more than the last, about 1.5x. Sell refund 60%, full refund before wave 1 |
| R18 | Kingdom Rush, Towers overview. https://wikily.gg/kingdom-rush/towers | Four roles: Archer (fast single), Mage (heavy single), Artillery (splash), Barracks (blockers) |
| R19 | Kingdom Rush, Barracks. https://wikily.gg/kingdom-rush/towers/militia-barracks | Things that hold enemies on the path have their own HP (50, 100, 150 by level) and come back after 10 s |
| R20 | Kingdom Rush, Game Modes. https://wikily.gg/kingdom-rush/game-modes | Early wave call pays 1 gold per second left on the timer. 20 lives. 7 to 20 waves per stage |
| R21 | Kingdom Rush, Bosses. https://wikily.gg/kingdom-rush/bosses | A boss that leaks costs 20 lives, which is all of them. Boss HP 4,500 to 18,000 on Normal |
| R22 | Kingdom Rush 6, Damage and Armor. https://wikily.gg/kingdom-rush-6-genesis/damage-and-armor | Damage types against resistances are a plain multiplier on damage taken |
| R23 | Anime Defenders, Elemental Guide. https://tryhardguides.com/anime-defenders-elemental-guide-strengths-weaknesses/ | An element chart with strong +100% and weak -50%. Elements belong to stages, not to single enemies. 12 elements |
| R24 | Anime Vanguards, Elements. https://bloxodes.com/wiki/anime-vanguards/elements | A second Roblox TD uses elements as passive bonuses, not a wheel. So a wheel is not the only norm |
| R25 | All Star Tower Defense, beginner guide. https://bloxmeta.gg/games/all-star-td/guides/beginners-guide | Unit roles named Primary DPS, AoE Clear, Single Target, Support |
| R26 | Toilet Tower Defense. https://thenerdstash.com/how-to-play-toilet-tower-defense-beginners-guide and https://bloxodes.com/wiki/toilet-tower-defense | Easy is 20 waves with a boss on the last wave. Starting money 300. Co-op raises coin income. Auto skip exists |
| R27 | Bloons TD 6. https://en.wikipedia.org/wiki/Bloons_TD_6 and https://www.bloonswiki.com/Co-op_(BTD6) (co-op page **unverified**) | Co-op for up to 4 players. Pop cash and end-of-round cash are split evenly between players. End-of-round income exists as a flat payout |
| R28 | Bloons TD 6, Bloonarius guide. https://gamertweak.com/beat-bloonarius-btd-6 | A boss is very slow (about 5% of the basic enemy's speed) with its own screen health bar |

### Gaps

- No Roblox tower defense game with destructible gates that enemies stop to attack was found. Our gates come from the original ad [R7] and the interview [R8]. Kingdom Rush barracks [R19] are the closest known pattern.
- Co-op enemy scaling numbers for Tower Defense Simulator were not found. Ours come from the interview [R8].
- Aether's skip threshold is unknown [R1].

---

## 2. Names

All names are ours. Japanese words are plain vocabulary, not characters from another work.

| Thing | Name | Note |
|---|---|---|
| Map 1 | Crow Pine Pass | replaces "Graybox lane" |
| Base | Clan Shrine | the last waypoint |
| Gates | Outer Gate, Inner Gate | in path order |
| Currency | clan coins | unchanged |
| Fire ninja | Kaen | exists. "flame" |
| Wind ninja | Soyo | "breeze" |
| Earth ninja | Iwao | "rock" |
| Water ninja | Shizuku | "droplet" |
| Grunt oni | Gaki | |
| Runner oni | Kakeri | |
| Brute oni | Dozan | |
| Fire boss | Homura, the Cinder Lord | final boss of map 1 |
| Wind boss | Arashi, the Gale Lord | defined, not used on map 1 |
| Earth boss | Gan, the Stone Lord | mid boss of map 1 |
| Water boss | Uzu, the Tide Lord | defined, not used on map 1 |

---

## 3. Map 1 layout

The lane does not change. It is 205 studs long [R10]. All coordinates are X, Z in studs. The server snaps Y to the ground.

| Thing | Position | Path distance `d` | Note |
|---|---|---|---|
| Portal | (-40, -90) | 0 | oni spawn here |
| Outer Gate | (5, -50) | 85 | on the second leg, oni walk +X |
| Outer fortify pad | (5, -40) | | south side, 10 studs from the lane centre |
| Outer rebuild pad | (5, -60) | | north side, hidden until the gate breaks |
| Inner Gate | (10, -10) | 150 | on the fourth leg, oni walk -X |
| Inner fortify pad | (10, -20) | | north side |
| Inner rebuild pad | (10, 0) | | south side, hidden until the gate breaks |
| Clan Shrine | (-10, 25) | 205 | base, last waypoint |
| Player spawn | (0, 0) | | unchanged |

Why two gates: the ad shows walls and a gate as two lines of defence [R7], and a 205 stud lane gives two clear kill zones, one before each gate. A third gate would leave no free stretch for runners to matter.

Removed: the M1 gate pad at (2, 22). The base has no pad in M2.

`MapData.luau` gains `gates = { { id, name, d, fortifyPad, rebuildPad } }` and `base`. `Placement.check` refuses any spot within `PAD_SIZE` (8 studs) of any of the 4 pads, and within 5 studs of a gate.

---

## 4. Units

### 4.1 Roles

Four roles, the split used by every reference: cheap all-rounder, fast attacker, slow splash, slow support [R13, R18, R25].

| Unit | Element | Role | What it is for |
|---|---|---|---|
| Kaen | Fire | Striker: single target, medium speed, longest reach of the damage units | bosses, brutes, general use |
| Soyo | Wind | Rapid: single target, very fast, short reach | runners, finishing wounded oni without wasting big hits |
| Iwao | Earth | Splash: hits every oni within a radius of the target, slow | packs piled at a gate |
| Shizuku | Water | Slow: light damage, slows the target | buys time for every other unit, protects gates |

### 4.2 Stats

Damage is per hit before the element wheel. Range in studs. Cooldown in seconds. DPS = damage / cooldown, single target, before the wheel.

Kaen levels 1 to 3 are the M1 numbers [R10]. Level 4 is new for every unit. Four levels give a spending path for a 12 wave match. Kingdom Rush uses 3 plus a specialist [R17], Tower Defense Simulator uses 4 to 5 [R13].

**Kaen** (Fire, Striker). Buy 250. Cap 6.

| Level | Upgrade cost | Damage | Range | Cooldown | DPS | Total spent |
|---|---|---|---|---|---|---|
| 1 | (buy 250) | 20 | 16 | 0.90 | 22.2 | 250 |
| 2 | 200 | 30 | 18 | 0.80 | 37.5 | 450 |
| 3 | 350 | 45 | 20 | 0.70 | 64.3 | 800 |
| 4 | 650 | 68 | 22 | 0.60 | 113.3 | 1,450 |

**Soyo** (Wind, Rapid). Buy 300. Cap 6.

| Level | Upgrade cost | Damage | Range | Cooldown | DPS | Total spent |
|---|---|---|---|---|---|---|
| 1 | (buy 300) | 8 | 14 | 0.30 | 26.7 | 300 |
| 2 | 250 | 11 | 15 | 0.27 | 40.7 | 550 |
| 3 | 400 | 15 | 16 | 0.24 | 62.5 | 950 |
| 4 | 700 | 21 | 17 | 0.20 | 105.0 | 1,650 |

**Iwao** (Earth, Splash). Buy 400. Cap 4.

| Level | Upgrade cost | Damage | Range | Cooldown | Splash radius | DPS per oni hit | Total spent |
|---|---|---|---|---|---|---|---|
| 1 | (buy 400) | 26 | 15 | 1.60 | 7.0 | 16.3 | 400 |
| 2 | 300 | 38 | 16 | 1.50 | 7.5 | 25.3 | 700 |
| 3 | 450 | 54 | 17 | 1.40 | 8.0 | 38.6 | 1,150 |
| 4 | 750 | 78 | 18 | 1.30 | 9.0 | 60.0 | 1,900 |

**Shizuku** (Water, Slow). Buy 350. Cap 3.

| Level | Upgrade cost | Damage | Range | Cooldown | Slow | Slow time | DPS | Total spent |
|---|---|---|---|---|---|---|---|---|
| 1 | (buy 350) | 12 | 18 | 1.00 | 35% | 3.0 s | 12.0 | 350 |
| 2 | 250 | 17 | 19 | 0.95 | 40% | 3.0 s | 17.9 | 600 |
| 3 | 400 | 24 | 20 | 0.90 | 45% | 3.5 s | 26.7 | 1,000 |
| 4 | 650 | 34 | 22 | 0.80 | 50% | 4.0 s | 42.5 | 1,650 |

Cost shape: each upgrade costs more than the one before, between 1.3x and 1.9x [R17]. The first upgrade is about two thirds to four fifths of the buy price [R5]. Coins per point of DPS stay close across levels (Kaen: 11.3, 12.0, 12.4, 12.8), so upgrading is never a trap and never a must. Upgrades also add range and save cap slots.

### 4.3 Rules

- **Targets.** Modes stay First, Last, Strongest. Default First. First means furthest along the path.
- **Splash.** Iwao picks one target by its mode. Every oni within the splash radius of that target (flat distance) takes the full hit. The wheel applies per oni hit.
- **Slow.** A slowed oni moves at `speed x (1 - slow)`. Slows do not stack. A new slow replaces the old one only if it is as strong or stronger, and then it resets the time. Bosses take half the slow strength.
- **Shizuku's pick.** Among oni in range she prefers ones that are not slowed, then applies her target mode. This spreads the slow without any player input.
- **Cooldown timing.** Add the cooldown to the unit's timer (`cd += cooldown`), do not set it. A 0.2 s cooldown must not round up to frame steps.
- **Caps.** Per player and per unit: Kaen 6, Soyo 6, Iwao 4, Shizuku 3 [R5 shows a per-unit count]. A total cap per player also applies, see 9.4.
- **Sell.** Refund is 50% of everything spent on the unit [R10]. During the start vote (before wave 1) the refund is 100%, so a misplaced first unit costs nothing [R17, R11].
- **Ninjas never die.** Oni never attack units [R8].
- **Hotbar.** Slots 1 to 4 are Kaen, Soyo, Iwao, Shizuku. Slot 5 stays empty until M5.

---

## 5. Elements

Wheel: **Fire > Wind > Earth > Water > Fire** [R8]. Every unit and every oni has exactly one element.

| Attacker \ Target | Fire | Wind | Earth | Water |
|---|---|---|---|---|
| Fire | 1.0 | **1.5** | 1.0 | 0.75 |
| Wind | 0.75 | 1.0 | **1.5** | 1.0 |
| Earth | 1.0 | 0.75 | 1.0 | **1.5** |
| Water | **1.5** | 1.0 | 0.75 | 1.0 |

- Strong 1.5x, weak 0.75x, all else 1.0x [R8]. This is gentler than Anime Defenders' +100% and -50% [R23]. With only 4 units a harsher wheel would make one wrong pick lose the match.
- Elements sit on each oni, not on the whole stage [R23 does it per stage]. So one wave can mix elements, and where a unit stands matters.
- Final damage = `floor(damage x multiplier + 0.5)`. Kaen level 1 reads 30, 20 or 15 [R8].
- The wheel does not touch gates, the base, slows or rewards.
- `src/shared/Elements.luau` holds the wheel and one function: `Elements.multiplier(attacker, target)`.
- The server sends the matchup with each hit (strong, normal, weak) so the client can size and colour the number [R12 section 2.9].

---

## 6. Oni

### 6.1 Types

Base stats before wave scaling. Speed in studs per second. Kakeri is the light and fast one, Dozan the heavy one, the spread seen in Aether's mixed waves [R6].

| Type | Name | HP | Speed | Reward | Gate hit | Gate hit every | Shrine damage on leak |
|---|---|---|---|---|---|---|---|
| Grunt | Gaki | 50 | 7.0 | 14 | 4 | 1.0 s | 1 |
| Runner | Kakeri | 30 | 12.0 | 10 | 2 | 1.0 s | 1 |
| Brute | Dozan | 320 | 4.5 | 60 | 15 | 1.5 s | 3 |
| Boss | by element | per wave | 3.5 | per wave | 40 | 1.5 s | see 6.3 |

- A Gaki crosses the empty lane in 29 s, a Kakeri in 17 s, a Dozan in 46 s, a boss in 59 s.
- HP on wave `w` = `floor(base HP x hpScale[w] + 0.5)`. Rewards do not scale with the wave.
- Every oni shows its element mark at all times. The health bar shows after the first hit [R7, R12 section 2.8].
- Dozan uses the `brute` look in `Looks.oni`. Kakeri is the grunt rig at 0.85 scale with a faster walk. Bosses are the brute rig at 1.6 scale. Skin colour comes from the element. Final looks are M3.

### 6.2 Movement and gates

- Each oni gets a side offset of -2 to +2 studs across the lane at spawn. It is visual only. Path distance `d` decides all rules.
- An oni stops when it reaches a standing gate: `d >= gate.d - 2.5`. It then hits the gate with its gate hit on its own timer.
- To avoid one stacked pile, oni stop in rows: the first 3 at `gate.d - 2.5`, the next 3 at `gate.d - 5`, and so on up to 4 rows. Later arrivals share the last row. Every stopped oni attacks. Rows are visual.
- When the gate breaks, every stopped oni walks on at once.
- Slows do not change gate hit timing.
- An oni that reaches `d = 205` deals its shrine damage and is removed. It pays no reward.

### 6.3 Bosses

A boss is one oni type with four element versions. Map 1 uses two.

| Wave | Boss | Element | HP (solo) | Reward | Leak |
|---|---|---|---|---|---|
| 6 | Gan, the Stone Lord | Earth | 1,600 | 250 | half of the shrine's max HP |
| 12 | Homura, the Cinder Lord | Fire | 3,600 | 0 (match ends) | all shrine HP. The match is lost |

- A leaking final boss ends the match, the same rule as Kingdom Rush [R21].
- Bosses are slow and tanky [R28]. Solo boss HP is 22x a Gaki of the same wave for Gan and 26x for Homura.
- Boss HP scales with players by its own factor (9.2) [R8].
- **Banner.** The server fires `BossWarn` 10 s before the boss spawns [R8, R11]. It carries the boss id, the element and the spawn time. The boss walks out of the portal exactly when the banner's timer ends.
- The banner also names the element that beats the boss ("weak to"). Gan is weak to Wind. Homura is weak to Water.
- While a boss is alive the skip vote is off.
- Map 1 boss elements are fixed, so tests and balance are stable. See open question 2.

---

## 7. Waves

### 7.1 Match flow

States: `Vote` > `Wave` > `Break` > `Wave` ... > `Won` or `Lost`. The state lives in `workspace.MatchState`.

| State | What happens | Ends when |
|---|---|---|
| `Vote` | Players place units and vote to start [R2]. A 30 s timer runs | the vote passes or the timer hits 0 |
| `Wave` | The wave's groups spawn. The wave timer counts down | see 7.3 |
| `Break` | 8 s rest. The timer shows the rest | 8 s pass or a skip vote passes |
| `Won` | All 12 waves spawned and no oni left, shrine HP above 0 | Replay vote |
| `Lost` | Shrine HP is 0 | Replay vote |

Why a 30 s start timer: one idle player must never block a public server. Aether has no timer on its start vote in our footage [R2]. This is our own safety rule.

### 7.2 Wave count and length

**12 waves.** Bosses on waves 6 and 12. Twelve short waves fit a 10 minute match [R8]. The reference easy modes use 20 waves for longer sessions [R14, R26]. Kingdom Rush stages run 7 to 20 [R20].

Expected length: 8 to 10 minutes. The rough simulation in section 13 gives about 8 to 9.5 minutes of waves at steady play with the 8 s break, plus up to 30 s of start vote and human delay.

### 7.3 When the next wave starts

The earliest of these:

1. **Clear.** Every oni of the wave has spawned and none is alive. The state goes to `Break` for 8 s.
2. **Timer.** The wave timer hits 0. The next wave starts even if oni are alive. No break.
3. **Skip vote.** See 7.5.

Wave 12 has no timer and no skip. It ends in `Won` or `Lost`.

Aether shows a 60 s countdown every wave [R1]. Ours is 45 to 60 s on normal waves and 75 s on the mid boss wave, set per wave in the table.

### 7.4 Wave table (solo counts)

Each group is `type element x count, gap, delay`. Gap is seconds between spawns. Delay is seconds after the wave starts. `x HP` is the wave's HP scale.

| Wave | x HP | Timer | Groups | Oni | Bonus |
|---|---|---|---|---|---|
| 1 | 1.00 | 45 | Gaki Wind x10, gap 1.6, delay 0 | 10 | 60 |
| 2 | 1.05 | 45 | Gaki Earth x12, gap 1.4, delay 0 | 12 | 70 |
| 3 | 1.10 | 45 | Gaki Wind x8, gap 1.4, delay 0. Kakeri Water x8, gap 0.9, delay 8 | 16 | 80 |
| 4 | 1.20 | 50 | Gaki Fire x14, gap 1.2, delay 0. Dozan Earth x2, gap 6, delay 6 | 16 | 90 |
| 5 | 1.30 | 50 | Kakeri Wind x12, gap 0.8, delay 0. Gaki Water x10, gap 1.2, delay 6. Dozan Fire x2, gap 6, delay 10 | 24 | 100 |
| 6 | 1.45 | 75 | Gaki Earth x10, gap 1.2, delay 0. **Boss Gan (Earth)**, delay 12. Kakeri Earth x8, gap 0.9, delay 16 | 19 | 150 |
| 7 | 1.60 | 50 | Gaki Water x16, gap 1.0, delay 0. Kakeri Fire x8, gap 0.8, delay 6. Dozan Wind x3, gap 5, delay 10 | 27 | 120 |
| 8 | 1.80 | 50 | Kakeri Earth x20, gap 0.6, delay 0. Dozan Water x4, gap 4, delay 8 | 24 | 130 |
| 9 | 2.00 | 55 | Gaki Fire x18, gap 0.9, delay 0. Kakeri Wind x12, gap 0.7, delay 6. Dozan Earth x4, gap 4, delay 10 | 34 | 140 |
| 10 | 2.20 | 55 | Dozan Fire x3, gap 4, delay 0. Gaki Wind x16, gap 0.9, delay 4. Dozan Water x3, gap 4, delay 12 | 22 | 150 |
| 11 | 2.50 | 60 | Gaki Earth x10, gap 0.9, delay 0. Kakeri Fire x16, gap 0.6, delay 4. Gaki Water x10, gap 0.9, delay 10. Dozan Wind x5, gap 3.5, delay 14 | 41 | 160 |
| 12 | 2.80 | none | Gaki Fire x16, gap 0.9, delay 0. Dozan Fire x4, gap 4, delay 6. **Boss Homura (Fire)**, delay 12. Kakeri Fire x10, gap 0.7, delay 18 | 31 | 0 |

Design notes:

- Wave 1 is all Wind. Kaen sits in slot 1 and is strong against Wind, so the first hits read "30". The wheel teaches itself.
- Wave 2 is all Earth. Soyo is strong there. This nudges a second unit type.
- Wave 3 brings the first runners. Wave 4 brings the first brutes.
- Boss waves are one element. The banner tells the team what to bring.
- Waves 8 and 11 are runner rushes. They test Soyo and Shizuku.
- Wave 10 is a brute wall. It tests the gates and Iwao.

HP per oni by wave, after scaling:

| Wave | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Gaki | 50 | 53 | 55 | 60 | 65 | 73 | 80 | 90 | 100 | 110 | 125 | 140 |
| Kakeri | 30 | 32 | 33 | 36 | 39 | 44 | 48 | 54 | 60 | 66 | 75 | 84 |
| Dozan | 320 | 336 | 352 | 384 | 416 | 464 | 512 | 576 | 640 | 704 | 800 | 896 |

### 7.5 Votes

One vote can be open at a time. Kinds: `Start`, `Skip`, `Replay`.

Votes needed, by players in the match:

| Players | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Votes needed | 1 | 2 | 2 | 3 |

Rule: everyone with 1 or 2 players, all but one with 3 or 4. One idle player cannot block a larger team, and one eager player cannot rush it [R16]. Solo passes at once.

| Rule | Detail |
|---|---|
| Voting | One tap. A vote cannot be taken back. Each player counts once |
| Player leaves | Their vote is removed. The needed count is worked out again. If it is now met, the vote passes |
| Start vote | Open during `Vote`. Passing starts wave 1 at once. Timer at 0 also starts it |
| Skip vote opens | In `Wave`: when the last oni of the wave has spawned, at least 10 s have passed, the wave is not 12, and no boss is alive. In `Break`: at once. Aether's skip card also opens part way into a wave [R3] |
| Skip vote passes | The next wave starts at once. Oni already on the lane stay |
| Early call bonus | Only when the skip passes during `Wave` with oni alive: every player gets 1 coin per full second left on the wave timer, at most 40 [R20]. A skip during `Break` pays nothing |
| Skip vote closes | When the next wave starts for any reason. Votes reset |
| Replay vote | Open in `Won` and `Lost`. Same counts. Passing restarts the match |

### 7.6 Income

All income goes straight to banks [R9 D7].

| Source | Solo amount | When |
|---|---|---|
| Start coins | 500 | match start and Replay |
| Kill reward | Gaki 14, Kakeri 10, Dozan 60 | the oni dies to any unit |
| Boss reward | Gan 250 | the boss dies |
| Wave bonus | 60 to 160, see the wave table | the wave is cleared or its timer ends. Paid once per wave [R27] |
| Early call | up to 40 | see 7.5 |
| Sell | 50% of spent, 100% before wave 1 | on sell |

Start coins 500: two Kaen on wave 1, or one Kaen and a start on a second unit. The cheapest unit is half the start bank, inside Aether's 40 to 70% band [R2].

Solo income over a full match: 500 start + 4,840 kill rewards + 250 boss + 1,250 wave bonuses = **6,840 coins**.

Co-op shares are in 9.3.

---

## 8. Gates and the Clan Shrine

### 8.1 Gates

Oni stop at a standing gate and hit it until it breaks, then walk on [R7, R8]. A gate holds a pack inside the range of the units around it. That is its whole value: time under fire. Things that hold enemies have their own HP and can come back [R19].

| | Outer Gate | Inner Gate |
|---|---|---|
| Start HP (solo) | 300 | 400 |
| Fortify adds max HP | +100 | +150 |
| Fortify price, first | 250 | 350 |
| Fortify price growth | x1.4, rounded to 10 | x1.4, rounded to 10 |
| Fortify prices | 250, 350, 490, 690, 970 | 350, 490, 690, 970, 1,360 |
| Fortify levels | 5 | 5 |
| Max HP after 5 (solo) | 800 | 1,150 |
| Repair price after level 5 | 970, fixed | 1,360, fixed |
| Rebuild price, first | 300 | 450 |
| Rebuild price growth | x1.25, rounded to 10 | x1.25, rounded to 10 |
| Rebuild prices | 300, 380, 480, 600, ... | 450, 560, 700, 880, ... |

Growth x1.4 is a little under M1's x1.5 [R10] because there are now two gates to pay for.

How long a gate holds (solo, start HP): 10 Gaki deal 40 per second, so the Outer Gate holds 7.5 s against a full pile. One Dozan deals 10 per second. The mid boss deals 26.7 per second and breaks an untouched Outer Gate in 11 s.

### 8.2 Fortify pad

- Visible while the gate stands. Stand on it to pay from your own bank [R7].
- Pay rhythm is the M1 rhythm: 10 coin chunks, first tick 0.09 s, speeding up to 0.03 s, 0.15 s step-on delay [R7, R10].
- Partial payment stays on the pad. It is shared: any player can add to it.
- Several players on the pad pay at the same time, each from their own bank [R11]. This is intended in co-op.
- On completion: max HP rises, the gate heals to full, the price grows, the pad's paid amount goes to 0 [R8].
- Fortify works at full HP too. It still adds max HP.
- After level 5 the pad becomes a repair pad. It heals to full for a fixed price and adds no max HP.
- The pad takes coins in `Vote`, `Wave` and `Break`. Not in `Won` or `Lost`.

### 8.3 Broken gate and rebuild pad

- At 0 HP the gate breaks. Its model swaps to rubble that blocks nothing.
- The fortify pad hides. Its paid amount is kept for later.
- The rebuild pad appears on the other side of the lane [R8].
- Rebuild pays the same way. Partial payment stays.
- On completion the gate stands again at full max HP. Fortify levels are kept. The rebuild price grows. The rebuild pad hides and the fortify pad returns.
- Rebuild is allowed mid wave. Oni that are already past `gate.d - 2.5` keep walking. Oni before it stop at the new gate.
- Rebuild costs more than the next fortify at the start (300 against 250). Letting a gate fall is never the cheap way to heal it.

### 8.4 Clan Shrine (base)

- Base HP is separate from gates. Solo: **20** [R20 uses 20 lives].
- Nothing heals the shrine in M2. Gates are the renewable defence. The shrine is the score.
- Leak damage: Gaki 1, Kakeri 1, Dozan 3, mid boss half of max, final boss all [R21].
- At 0 the match is `Lost`.

### 8.5 Scaling with players

Pad prices never scale [R8]. HP does, by the count factor in 9.2, set once when wave 1 starts.

| Players | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Outer Gate start HP | 300 | 480 | 660 | 840 |
| Outer fortify adds | 100 | 160 | 220 | 280 |
| Inner Gate start HP | 400 | 640 | 880 | 1,120 |
| Inner fortify adds | 150 | 240 | 330 | 420 |
| Shrine HP | 20 | 32 | 44 | 56 |

More oni hit the gate in co-op, so the gate must be tougher to hold for the same time. Fixed prices then make gates cheaper per player, which is the co-op reward for pooling.

---

## 9. Co-op

### 9.1 Who owns what

| Thing | Rule |
|---|---|
| Bank | Personal. No trading or gifting in M2 |
| Units | Paid by the placer. Only the owner can upgrade, sell or retarget. Everyone's units shoot every oni |
| Kill rewards | Paid to every player, whoever got the kill, at the share in 9.3. No last-hit racing [R27] |
| Gate pads | Shared. Anyone can pay. Each coin comes from the bank of the player standing there |
| Wave bonus, early call | Paid to every player |
| Votes | One per player |
| Results | Each player sees their own earned coins and their own units. Wave reached and gate coins paid are added |

### 9.2 Team size and scaling

`TeamSize` is the number of players when wave 1 starts. It is fixed for the match.

| Players | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Oni count factor (1 + 0.6 per extra) [R8] | 1.0 | 1.6 | 2.2 | 2.8 |
| Boss HP factor (1 + 0.75 per extra) [R8] | 1.0 | 1.75 | 2.5 | 3.25 |
| Gan HP | 1,600 | 2,800 | 4,000 | 5,200 |
| Homura HP | 3,600 | 6,300 | 9,000 | 11,700 |

- Group count = `floor(count x factor + 0.5)`. Bosses are always 1.
- The gap shrinks so the group takes the same time: `gap x count / scaled count`. Waves do not get longer with more players, they get denser.
- Oni HP per head does not scale. Only the count does.
- A player who leaves: their units stay and keep fighting. Nobody can upgrade or sell them. Scaling does not change. A toast tells the team.
- A player who joins mid match gets 500 coins and can play. Scaling does not change. See open question 4.

### 9.3 Income shares

Without a share, 4 players would each get paid for 2.8x the oni, and the team would have 11x the coins for 2.8x the work. Bloons TD 6 splits cash evenly [R27]. Tower Defense Simulator treats shared cash as a difficulty dial [R15]. We split, a little in the team's favour.

| Players | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Kill reward share (each player gets reward x share) | 1.00 | 0.50 | 0.34 | 0.26 |
| Bonus share (wave bonus, boss reward, early call) | 1.00 | 0.80 | 0.75 | 0.70 |
| Income per player over a full match | 6,840 | 5,552 | 5,266 | 5,057 |
| Team income | 6,840 | 11,104 | 15,798 | 20,228 |
| Team income / total oni HP, against solo | 1.00 | 1.01 | 1.02 | 1.04 |

- Shares give fractions. The server keeps a hidden remainder per player and pays whole coins. No coin is lost.
- Each player in a 4 player team has about three quarters of a solo budget. The team has 3 times a solo budget against 2.8 times the oni and 3.25 times the boss.
- All four numbers live in `Config.COOP`.

### 9.4 Placement caps

| Players | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Total units per player | 14 | 10 | 8 | 7 |
| Team maximum | 14 | 20 | 24 | 28 |

Per-unit caps (Kaen 6, Soyo 6, Iwao 4, Shizuku 3) apply on top. The total cap keeps the server at 28 units at most and keeps the good spots from being walled off by one player. The reference build in section 13 ends at 8 units solo and 7 each with four players, so the cap is felt only at the edge.

---

## 10. Config and data layout

All numbers live in `src/shared/` [R9 standing rules]. Suggested split so slices do not collide:

| File | Holds |
|---|---|
| `Config.luau` | scalars: `START_COINS`, `BASE_HP`, `SELL_REFUND`, `SELL_REFUND_PREWAVE`, `VOTE`, `BREAK_SECONDS`, `START_VOTE_SECONDS`, `EARLY_CALL`, `COOP`, `CAPS`, `PAY`, `PAD_SIZE`, `PLACE`, `GATE_STOP`, `RATE_LIMIT`, `BOSS_WARN_SECONDS` |
| `Elements.luau` | the wheel and `multiplier()` |
| `Units.luau` | the 4 units and their levels (moved out of `Config.UNITS`) |
| `Oni.luau` | the 3 types, the boss type, the 4 boss names |
| `Waves.luau` | the 12 wave rows for map 1 |
| `MapData.luau` | lane, gates, pads, base |

Key values not listed elsewhere:

| Key | Value |
|---|---|
| `START_VOTE_SECONDS` | 30 |
| `BREAK_SECONDS` | 8 |
| `BOSS_WARN_SECONDS` | 10 |
| `EARLY_CALL` | `{ perSecond = 1, max = 40, minWaveSeconds = 10 }` |
| `VOTE.need` | `{ 1, 2, 2, 3 }` |
| `COOP.countPer` | 0.6 |
| `COOP.bossPer` | 0.75 |
| `COOP.killShare` | `{ 1, 0.5, 0.34, 0.26 }` |
| `COOP.bonusShare` | `{ 1, 0.8, 0.75, 0.7 }` |
| `CAPS.total` | `{ 14, 10, 8, 7 }` |
| `GATE_STOP` | `{ distance = 2.5, rowDepth = 2.5, perRow = 3, rows = 4 }` |
| `RATE_LIMIT` | `{ perSecond = 8, burst = 12 }` per player, all remotes together |
| `BOSS.slowFactor` | 0.5 |

---

## 11. Server authority

The server owns oni, units, coins, gates, votes, waves and the result. The client owns input, previews, HUD and effects [R9 standing rules].

### 11.1 Requests from the client

Five remotes take requests. There is no remote for coins, damage, gate payment or wave control. Gate pads are paid by the server reading where characters stand.

Checks every request gets first, in this order:

| # | Check | Refusal code |
|---|---|---|
| C1 | Rate limit: at most 8 requests per second per player across all remotes, burst 12 | `RATE` |
| C2 | Argument count and types. Numbers are finite (no NaN, no infinity). Strings under 32 characters | `BAD_ARGS` |
| C3 | The player is in the roster | `NOT_IN_MATCH` |
| C4 | The match state allows this request | `BAD_STATE` |

Then per remote:

| Remote | Arguments | Allowed states | Checks | Codes |
|---|---|---|---|---|
| `PlaceUnit` (function) | `unitId: string, pos: Vector3, facing: number` | Vote, Wave, Break | unit id exists and is in the hotbar. `pos` is inside the map bounds. Y is ignored and snapped to the ground. `Placement.check` passes on the server: not on the lane, not on a pad, not near a gate, not within 3 studs of any unit. Per-unit cap. Total cap. Player has the coins. Coins are taken only after every other check passes | `UNKNOWN_UNIT`, `OUT_OF_BOUNDS`, `ON_PATH`, `ON_PAD`, `TOO_CLOSE`, `UNIT_CAP`, `TOTAL_CAP`, `NO_COINS` |
| `UpgradeUnit` (function) | `towerId: number` | Vote, Wave, Break | the tower exists. The caller owns it. It is below max level. Player has the coins | `UNKNOWN_TOWER`, `NOT_OWNER`, `MAX_LEVEL`, `NO_COINS` |
| `SellUnit` (function) | `towerId: number` | Vote, Wave, Break | the tower exists. The caller owns it. Refund is worked out on the server from the server's own spent total | `UNKNOWN_TOWER`, `NOT_OWNER` |
| `TargetUnit` (function) | `towerId: number` | Vote, Wave, Break | the tower exists. The caller owns it. The server cycles to the next mode. The client never names a mode | `UNKNOWN_TOWER`, `NOT_OWNER` |
| `Vote` (event) | `kind: string` | Start: Vote. Skip: Wave or Break. Replay: Won or Lost | `kind` is one of the three. A vote of that kind is open right now. The player has not voted in it | `BAD_KIND`, `VOTE_CLOSED`, `ALREADY_VOTED` |

`Vote` with kind `Replay` replaces the M1 `Replay` event.

Other server rules:

- **Facing** is wrapped into 0 to 2 pi. It never fails a request.
- **Tower ids** are server counters. A client cannot guess its way into another player's unit, and ownership is checked anyway.
- **Pad payment** needs a living character whose root part is inside the pad square. A player can only ever spend their own coins there, so a teleport cheat gains nothing.
- **Coins** change only inside `Economy`. Nothing a client sends contains an amount.
- **Functions return** `ok, code, text`. `text` is the short line for the toast.

### 11.2 Refusals and the log

One module, `src/server/Match/Guard.luau`, wraps every handler.

| Kind | Codes | Logged as |
|---|---|---|
| Normal play (a fair client can cause it) | `NO_COINS`, `ON_PATH`, `ON_PAD`, `TOO_CLOSE`, `OUT_OF_BOUNDS`, `UNIT_CAP`, `TOTAL_CAP`, `MAX_LEVEL`, `VOTE_CLOSED`, `ALREADY_VOTED`, `BAD_STATE` | `print`, level `info` |
| Forged (a fair client never sends it) | `RATE`, `BAD_ARGS`, `NOT_IN_MATCH`, `UNKNOWN_UNIT`, `UNKNOWN_TOWER`, `NOT_OWNER`, `BAD_KIND` | `warn`, level `forged` |

Log line format, one line per refusal:

```
[refuse] forged t=312.4 user=123456 remote=SellUnit code=NOT_OWNER detail=tower 17 owner 654321
[refuse] info t=45.1 user=123456 remote=PlaceUnit code=NO_COINS detail=need 250 have 120
```

- `Guard.log` keeps the last 200 entries as tables `{ level, t, userId, remote, code, detail }`. Tests read it.
- `Guard.counts[code]` counts per code for the match.
- Each player gets a `Forged` attribute counting their forged refusals.
- The same `RATE` refusal is logged at most once per second per player, so a flood cannot fill the Output.
- No kick in M2. See "Ideas for later".

### 11.3 Server to client

| Remote (event) | Payload | Use |
|---|---|---|
| `Hits` | array of `{ pos, amount, matchup }`, sent at most 10 times per second | damage numbers. Replaces `Hit`. Batching keeps 28 units from sending 60 events per second |
| `Shot` | `from, targetModel, element` | projectile |
| `Placed` | `pos` | place flash |
| `Pay` | `player, padPos` | coin arc to the pad |
| `GateHit` | `gateId` | hit flash, at most 5 per second per gate |
| `GateBroken`, `GateRebuilt`, `Fortified` | `gateId, player?` | gate effects |
| `BaseHit` | `pos, amount` | shrine hit |
| `BossWarn` | `bossId, element, spawnsAt` | banner. `spawnsAt` is server time |
| `Toast` | `kind, text` | team toasts |

State the HUD reads from attributes:

| Where | Attributes |
|---|---|
| `workspace` | `MatchState`, `Wave`, `WaveMax`, `TimerEnds` (server time, 0 when no timer), `EnemiesLeft`, `BaseHP`, `BaseMax`, `TeamSize`, `VoteKind` ("" when none), `VoteYes`, `VoteNeed`, `BossName`, `BossElement`, `BossHP`, `BossMax`, `MapName`, `Playtime`, `Kills` |
| each player | `Coins`, `Earned`, `Voted`, `UnitCount`, `GatePaid`, `Forged` |
| each gate model | `GateId`, `Hp`, `Max`, `Level`, `Broken`, `Price`, `Paid`, `RebuildPrice`, `RebuildPaid` |
| each unit model | as M1, plus `Element` |
| each oni model | `Type`, `Element`, `Slowed` |

Timers are sent as an end time, not ticked every second. The client counts down with `workspace:GetServerTimeNow()`.

---

## 12. HUD additions

Look, colours, fonts and exact positions: `ui-system.md` sections 2.5 to 2.9 and 4.1 [R12]. Sizes below are design units at 1280 x 720 and repeat that spec so a builder can work from one page. Every touch target is at least 44 high [R9 standing rules].

| Part | Layout | Behaviour |
|---|---|---|
| **Wave counter** | Left under the base bar, at (16, 30) from the bar's corner, one line | Reads "WAVE 3/12 . 9 oni". In `Vote` it reads "WAVE 0/12". The oni number is `EnemiesLeft` |
| **Timer** | Right under the base bar, right aligned | `Vote`: counts down from 0:30. `Wave`: counts down the wave timer. `Break`: counts down from 0:08. Wave 12, `Won`, `Lost`: hidden. Turns to the warning colour under 10 s |
| **Vote card** | 330 x 58, top centre at y 70. Button on the right, at least 96 x 44 | Shows when `VoteKind` is set. One pip per player, lit when that player voted [R2 shows a count]. Title by kind: start, next wave early, replay. After the local player votes the button greys and reads "waiting". For the skip vote the card also shows the early call bonus if one applies ("+24"). Hides the frame the vote closes |
| **Wave banner** | 520 x 64, centre at 24% of screen height | On each wave start: wave number plus the element marks of that wave's oni. In 0.22 s, hold 1.2 s, out 0.18 s. Wave 12 reads as the last wave. Never blocks input |
| **Boss banner** | 440 x 84, lands at 30% of screen height, then shrinks to 0.7 and docks at top centre y 70 | Fires on `BossWarn`. Shows the boss name, its element mark, "weak to" with the counter element's mark, and a bar that drains over the 10 s. Holds 1.6 s in the centre, then docks for the rest. At 0 it turns into the boss bar. Never blocks input |
| **Boss bar** | 360 x 16, top centre at y 70, the vote card's slot | Shows while a boss is alive. Name, element mark, HP number. The skip vote is off while it shows, so the two never fight for the slot |
| **Toasts** | 420 x 32 strips, top centre at y 74, moved to y 134 while the vote card or boss bar shows. Newest on top, at most 4, 2.9 s each [R1] | Four kinds: error, info, reward, team. Text list below |
| **Element mark on hotbar cards** | 20 mark, top left of each card. The card border also takes the element colour | Static |
| **Element mark on placed units** | 16 mark on a billboard above the unit's head, shown within 60 studs | Lets a player read their own line-up without opening panels |
| **Element mark in the manage panel** | 24 mark beside the unit name. One extra line: "strong vs" and "weak vs" with marks | Static per unit |
| **Oni health bars** | Gaki and Kakeri 64 x 8. Dozan 88 x 10. Element disc 14 at the left end | The disc always shows. The bar shows after the first hit [R7]. A small slow mark shows while `Slowed` |
| **Gate health bars** | World billboard 120 x 14 above each gate | Fill, "HP / max" number, fortify level pips. Always shown while below full HP or while any player is within 30 studs. A broken gate shows no bar |
| **Pad labels** | World billboard above each pad, as M1 | Fortify pad: title, level "2/5", coins left to pay. Rebuild pad: title, coins left. After level 5 the title changes to repair |
| **Hit numbers** | As M1, from `Hits` | Strong hits larger, weak hits smaller, per `ui-system.md` 2.9. At most 12 numbers on screen. Extra hits on the same oni within 0.1 s merge into one number |
| **Bank list (co-op)** | Top right, 150 wide, 22 per player | Name and coins of each teammate. Hidden when solo |
| **Results** | As M1 | Adds "Wave 9/12" and "Gate coins paid". Replay shows the vote pips when more than one player is in the match |

Element is never shown by colour alone. Every mark is a shape plus a colour.

Toast texts (ours):

| Kind | When | Text |
|---|---|---|
| error | refusal from a request | the `text` the server returned: "Short on coins", "Can't place on the path", "Can't place on a pad", "Too close to another unit", "Unit limit reached (6)", "Team limit reached (7)", "Not your unit", "Max level" |
| reward | wave bonus | "Wave 4 cleared  +90" |
| reward | early call | "Early call  +24" |
| reward | boss killed | "Gan defeated  +250" |
| team | gate fortified | "Aki fortified the Outer Gate" |
| team | gate broken | "The Outer Gate has fallen" |
| team | gate rebuilt | "Aki rebuilt the Outer Gate" |
| team | player left | "Aki left. Their ninjas stay" |
| info | skip opens | "Next wave can be called early" |

Amounts in reward toasts are the player's own share.

---

## 13. Balance check

### 13.1 Method

Two checks. Both use the numbers in this spec.

1. **Simple maths** (tables below): the wave's total HP against the build's DPS.
2. **Rough simulation**: a 0.1 s step script with the real lane geometry, ranges, gates, splash, slow, the wheel, shares and scaling. Units are placed at the best legal spots near the gates. It is a design aid, not the game. It is not in the repo. Its times were measured with a 5 s break. The 8 s break in this spec adds about half a minute to each time below. It also used 10 shrine damage for a mid boss leak, which never came up in a win. The acceptance tests in section 15 are the real check.

Both assume the **reference build**: a plain mixed build that buys as soon as it can afford the next step. The simulation was also run with a second mixed order. Where two results differ, the tables give the range.

Reference build order (each player): Kaen, Kaen, Soyo, Kaen 1 to L2, Iwao, Kaen 2 to L2, Shizuku, Kaen 1 to L3, Kaen (third), Kaen 2 to L3, Iwao to L2, Soyo to L2, Soyo (second), Kaen 3 to L2, Kaen 1 to L4, Kaen 2 to L4, Iwao (second), Kaen 3 to L3, Shizuku to L2. Gates: fortify between waves when a gate is under half HP, rebuild when broken.

End state solo: 8 units. Kaen L4, L4, L3. Soyo L2, L1. Iwao L3, L1. Shizuku L2. All 6,840 coins are spent.

### 13.2 How to read the tables

- **Wave HP**: sum of all oni HP in the wave.
- **Build DPS**: sum of damage / cooldown of the units owned when the wave starts. Single target, no wheel, no splash bonus.
- **Fire time needed** = Wave HP / Build DPS. The seconds the whole build must spend firing.
- **Window** = spawn span + 20 s. The spawn span is the time from the first to the last spawn. 20 s is the walk from the first unit's range to the Inner Gate.
- **Load** = Fire time needed / Window.

Units fire only when an oni is in range. In the simulation the reference build is firing for 45 to 60% of the time a wave takes to clear. So:

| Load | Meaning |
|---|---|
| under 0.35 | easy. Oni die before the Outer Gate |
| 0.35 to 0.50 | fair. Oni reach the Outer Gate and it takes hits |
| 0.50 to 0.60 | tight. A gate may break. Fortify or lose shrine HP |
| over 0.60 | oni leak unless the team has done better than the reference build |

### 13.3 Solo

| Wave | Oni | Wave HP | Kill coins | Bonus | Bank earned so far | Build DPS | Fire time needed | Window | Load |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 10 | 500 | 140 | 60 | 700 | 44 | 11.3 s | 34 s | 0.33 |
| 2 | 12 | 636 | 168 | 70 | 938 | 44 | 14.3 s | 35 s | 0.40 |
| 3 | 16 | 704 | 192 | 80 | 1,210 | 71 | 9.9 s | 34 s | 0.29 |
| 4 | 16 | 1,608 | 316 | 90 | 1,616 | 86 | 18.6 s | 36 s | 0.52 |
| 5 | 24 | 1,950 | 380 | 100 | 2,096 | 118 | 16.5 s | 37 s | 0.45 |
| 6 (boss) | 19 | 2,682 | 220 + 250 | 150 | 2,716 | 130 | 20.6 s | 42 s | 0.49 |
| 7 | 27 | 3,200 | 484 | 120 | 3,320 | 179 | 17.9 s | 40 s | 0.45 |
| 8 | 24 | 3,384 | 440 | 130 | 3,890 | 215 | 15.8 s | 40 s | 0.40 |
| 9 | 34 | 5,080 | 612 | 140 | 4,642 | 256 | 19.9 s | 42 s | 0.47 |
| 10 | 22 | 5,984 | 584 | 150 | 5,376 | 320 | 18.7 s | 40 s | 0.47 |
| 11 | 41 | 7,700 | 740 | 160 | 6,276 | 369 | 20.9 s | 48 s | 0.44 |
| 12 (boss) | 31 | 10,264 | 564 | 0 | 6,840 | 418 | 24.6 s | 44 s | 0.56 |

Reading it:

- Waves 1 to 3 are easy to fair. A new player has time to learn.
- Wave 4 is the first spike (0.52): the first two Dozan. This is where the Outer Gate first matters.
- Load sits at 0.40 to 0.49 through the middle. Income and oni HP grow at the same pace.
- Wave 12 is the hardest (0.56). Homura alone needs 3,600 / 418 = 8.6 s of the whole build's fire, or about 12 s from the three Kaen (290 DPS) set to Strongest.

Boss check, wave 6: Gan has 1,600 HP and walks 85 studs to the Outer Gate in 24 s. The build at that point is two Kaen L2, one Soyo, one Iwao and one Shizuku. Against Earth: Kaen 2 x 37.5 x 1.0, Soyo 26.7 x 1.5, Iwao 16.3 x 1.0, Shizuku 12 x 0.75. That is 140 DPS on Gan, so about 11 s of fire. The escorts take part of that fire, so Gan reaches the Outer Gate and hits it. He should die there. Setting Kaen to Strongest is the right play.

Simulation, solo, reference build:

| Play quality | Result |
|---|---|
| Buys at once, best spots | Won, shrine 20/20, 7.7 to 7.9 min of waves. Outer Gate damaged in waves 4 to 6 and broken once by Homura |
| Units fire 10% slower (models late buys and worse spots) | Won, shrine 20/20, 8.0 min |
| 20% slower | Won, 8.1 to 8.2 min |
| 30% slower | Lost on wave 10 to 12 |
| 40% slower | Lost on wave 6 |
| Lazy build (5 units, no upgrades, coins unspent) | Lost on wave 10 |
| Never pays a gate | Won when buying at once or 10% slower. Lost on wave 12 at 20% slower |

So a sensible solo build wins with about 20% to spare, and a careless one loses in the last third. That is "winnable but not trivial".

### 13.4 Four players

Team of 4, each on the reference build. Count factor 2.8, boss factor 3.25.

| Wave | Oni | Wave HP | Income per player | Bank per player so far | Team DPS | Fire time needed | Window | Load |
|---|---|---|---|---|---|---|---|---|
| 1 | 28 | 1,400 | 144 | 644 | 178 | 7.9 s | 34 s | 0.23 |
| 2 | 34 | 1,802 | 173 | 817 | 178 | 10.1 s | 35 s | 0.29 |
| 3 | 44 | 1,936 | 193 | 1,010 | 284 | 6.8 s | 34 s | 0.20 |
| 4 | 45 | 4,644 | 299 | 1,309 | 346 | 13.4 s | 36 s | 0.38 |
| 5 | 68 | 5,642 | 354 | 1,662 | 346 | 16.3 s | 37 s | 0.44 |
| 6 (boss) | 51 | 8,212 | 439 | 2,102 | 472 | 17.4 s | 42 s | 0.41 |
| 7 | 75 | 8,752 | 430 | 2,531 | 520 | 16.8 s | 40 s | 0.42 |
| 8 | 67 | 9,360 | 408 | 2,940 | 627 | 14.9 s | 40 s | 0.37 |
| 9 | 95 | 14,080 | 540 | 3,480 | 796 | 17.7 s | 42 s | 0.42 |
| 10 | 61 | 16,214 | 518 | 3,998 | 901 | 18.0 s | 40 s | 0.45 |
| 11 | 115 | 21,575 | 651 | 4,649 | 1,041 | 20.7 s | 48 s | 0.43 |
| 12 (boss) | 85 | 30,208 | 408 | 5,057 | 1,230 | 24.6 s | 44 s | 0.56 |

Reading it:

- The early waves are easier than solo (0.20 to 0.29). Four players start with 8 Kaen against 2.8 times the oni. A new team gets a soft start.
- From wave 5 the load matches solo. Wave 12 is the same 0.56.
- Homura has 11,700 HP. He takes 31 s to break a 4 player Outer Gate at start HP, against 11 s solo. Gates buy a big team more time on the boss, which offsets the 3.25 factor.
- Denser packs make Iwao and Shizuku worth more than in solo.

Simulation, reference build on every player:

| Players | Buys at once | 20% slower | 30% slower | 40% slower |
|---|---|---|---|---|
| 1 | Won, 7.7 to 7.9 min | Won, 8.1 to 8.2 min | Lost, wave 10 to 12 | Lost, wave 6 |
| 2 | Won, 7.8 to 8.2 min | Won, 8.2 to 8.9 min | Won, 8.7 to 9.3 min | Lost, wave 11 to 12 |
| 3 | Won, 8.2 to 8.3 min | Won, 8.5 to 8.6 min | Won, 9.2 to 9.4 min | Mixed: one win at 10.7 min, one loss on wave 12 |
| 4 | Won, 8.8 to 8.9 min | Won, 9.5 to 9.8 min | Won, 10.2 to 10.4 min | Lost, wave 12 |

Co-op is a little more forgiving than solo. That is on purpose: teams lose time to coordination that the script does not model, and playing together should feel good [R26 gives co-op a coin bonus].

### 13.5 Known soft spots to watch in playtests

| Risk | Sign | First dial to turn |
|---|---|---|
| Kaen does most of the work. In the simulation Kaen dealt about 8 damage per coin, Soyo and Iwao about 5 | players stack only Kaen | lower Soyo and Iwao buy prices by 50, or raise Iwao's splash radius |
| Results are all or nothing. The script's wins keep 20/20 shrine HP and its losses come fast | no close matches | lower gate HP by 15% and raise shrine HP to 25, so more oni leak without ending the run |
| Wave 4 spike for new players | many losses at wave 4 | Dozan count 2 to 1 on wave 4 |
| Final boss is a cliff | most losses are Homura walking into the shrine | Homura HP 3,600 to 3,200 |
| Match too short | wins under 8 minutes | break 8 s to 10 s, wave gaps +10% |

Tune only in `src/shared/`. Never in logic.

---

## 14. Decisions made in this spec

For the orchestrator to copy into `decisions.md` as **Auto**.

| Decision | Reason |
|---|---|
| 12 waves, bosses on 6 and 12 | fits 10 minutes [R8] |
| 2 gates on map 1, base HP separate, shrine cannot be healed | two kill zones on a 205 stud lane [R7] |
| Next wave on clear, on timer, or on skip vote | Aether's rule is unknown [R1] |
| Votes need all players at 1 to 2, all but one at 3 to 4. Start vote auto passes after 30 s | no idle player can block [R16] |
| Kill rewards split by team size (1, 0.5, 0.34, 0.26). Bonuses at (1, 0.8, 0.75, 0.7) | without it co-op has 4x the coins per oni [R27, R15] |
| Gate and shrine HP scale with the oni count factor. Pad prices stay fixed | interview fixes prices only [R8] |
| Start coins 400 to 500 | two units on wave 1 [R2] |
| Units get a 4th level | spending path for 12 waves [R13, R17] |
| Full sell refund before wave 1 | fixes misplaced first units [R17, R11] |
| Final boss leak loses the match | [R21] |
| Map 1 boss elements fixed (Earth, then Fire) | stable tests |
| M1 `Replay` event becomes `Vote("Replay")` | one vote system |

---

## 15. Acceptance tests

Run through the Roblox Studio MCP server [R9 D10]: start and stop Play, run Luau on the server or the client, read Output, take screenshots, send mouse and keyboard input to one client.

### 15.1 Test hooks (Studio only)

`src/server/Match/Debug.luau`. Every function returns at once outside Studio (`RunService:IsStudio()`).

| Hook | Does |
|---|---|
| `Debug.setCoins(player, n)` | sets a bank |
| `Debug.addBot(name)` | adds a stand-in player to the roster (see 15.4). Returns it |
| `Debug.removeBot(bot)` | the bot "leaves" |
| `Debug.moveBot(bot, pos)` | sets where the bot stands, for pads |
| `Debug.startMatch()` | passes the start vote |
| `Debug.gotoWave(n)` | clears the lane and starts wave `n` |
| `Debug.spawn(type, element, hpScale)` | spawns one oni |
| `Debug.killAll()` | kills every oni with rewards |
| `Debug.setSpeed(x)` | multiplies oni speed and spawn rate, for fast full runs |
| `Debug.godUnits(on)` | every unit hit deals 100x, for fast full runs |
| `Debug.damageGate(id, n)` | hurts a gate |
| `Debug.call(playerOrBot, remoteName, ...)` | runs the same guarded handler a remote would, as that player |
| `Debug.state()` | returns a table: state, wave, team size, banks, gates, shrine, oni count, unit count, vote |

`Debug.call` goes through `Guard`, so forged calls made this way are refused and logged exactly like real ones.

### 15.2 Solo tests

| Id | Test | Steps | Pass when |
|---|---|---|---|
| A1 | Build and boot | `rojo build`, start Play, read Output | no errors. `Debug.state()` shows state `Vote`, wave 0, shrine 20/20, both gates at 300 and 400, bank 500 |
| A2 | Start vote by timer | wait 31 s | state `Wave`, wave 1 |
| A3 | Start vote by input | click the vote button with simulated mouse | state `Wave` within 1 s. Screenshot shows the card gone |
| A4 | Place all four units | press keys 1 to 4, click a legal spot, confirm, with coins set to 5,000 | 4 unit models. Bank fell by 250 + 300 + 400 + 350. Each model has the right `Element` |
| A5 | Element wheel | spawn one Gaki of each element next to a lone Kaen L1 with 10,000 HP scale. Read the `Hits` amounts on the client | 30 on Wind, 20 on Fire and Earth, 15 on Water |
| A6 | Splash | spawn 5 Gaki standing at a gate inside one Iwao's range | one Iwao hit lowers the HP of all 5 |
| A7 | Slow | spawn one Gaki next to a lone Shizuku L1. Measure `d` over 2 s before and after the first hit | speed drops from 7.0 to 4.55, within 5%. Back to 7.0 about 3 s after the last hit |
| A8 | Boss slow | same with a boss | speed drops by 17.5%, not 35% |
| A9 | Oni types | spawn one of each | HP, speed and `Type` match section 6. Kakeri reaches the Outer Gate first |
| A10 | Gate blocks | no units. Spawn 3 Gaki | they stop at `d` 82.5. Outer Gate HP falls by 12 per second. Shrine HP unchanged |
| A11 | Gate breaks | `Debug.damageGate("outer", 300)` | `Broken` true. Stopped oni walk on and stop at the Inner Gate. Fortify pad hidden, rebuild pad visible. Screenshot |
| A12 | Rebuild pad | walk the character onto the rebuild pad with 1,000 coins | bank falls by 300. Gate stands at full HP. Rebuild price now 380. Pads swap back |
| A13 | Partial payment stays | set coins to 100, stand on the Outer fortify pad, step off, set coins to 500, step on | pad `Paid` is 100 after the first visit. The gate fortifies after the second. Max HP 400. Price now 350 |
| A14 | Leak | no units, both gates broken, spawn 1 Gaki and 1 Dozan | shrine 20 to 16 |
| A15 | Wave advance on clear | start wave 1, `Debug.killAll()` after the last spawn | state `Break`, then wave 2 after 8 s. Bank rose by the wave bonus 60 |
| A16 | Wave advance on timer | no units, gates at 100,000 HP, wave 1 | wave 2 starts at 45 s with wave 1 oni still alive |
| A17 | Skip vote | wave 2, wait for the last spawn and 10 s, click skip | wave 3 starts at once. Bank rose by the seconds left, at most 40 |
| A18 | No skip on boss | `Debug.gotoWave(6)`, wait 15 s | `VoteKind` stays empty while the boss lives |
| A19 | Boss banner timing | `Debug.gotoWave(6)`. Record server time of `BossWarn` and of the boss spawn | 10 s apart, within 0.2 s. Screenshot of the banner at +1 s and of the docked banner at +5 s |
| A20 | Full match won | `Debug.godUnits(true)`, `Debug.setSpeed(4)`, place 2 Kaen, auto vote | state `Won` after wave 12. Results screenshot. No errors in Output |
| A21 | Full match lost | no units, `Debug.setSpeed(4)` | state `Lost`. Results screenshot shows the wave reached |
| A22 | Replay | click Replay after A21 | state `Vote`, wave 0, bank 500, gates and shrine reset, no units, no oni |
| A23 | Real pace check | a scripted run of the reference build through `Debug.call` at speed 1 | Won. 8 to 10 minutes. Record shrine HP, gate breaks and time in `docs/testing.md` |
| A24 | HUD screenshots | capture: vote card, wave banner, boss banner, boss bar, each toast kind, oni bars with marks, gate bar, hotbar with 4 cards, manage panel | each part visible, nothing overlaps the hotbar or the base bar |
| A25 | Pre-wave refund | in `Vote`, place a Kaen and sell it | bank back to 500 |

### 15.3 Forged request tests (solo, server side)

Each call uses `Debug.call(player, ...)` or fires the real remote from the client with bad data. Pass when the call returns `false`, nothing changes (bank, unit count, vote count), and `Guard.log` gains one entry with the given code.

| Id | Forged request | Code |
|---|---|---|
| F1 | `PlaceUnit("dragon", pos, 0)` | `UNKNOWN_UNIT` |
| F2 | `PlaceUnit("kaen", "here", 0)` | `BAD_ARGS` |
| F3 | `PlaceUnit("kaen", Vector3.new(0/0, 0, 0), 0)` | `BAD_ARGS` |
| F4 | `PlaceUnit("kaen", Vector3.new(9999, 0, 0), 0)` | `OUT_OF_BOUNDS` |
| F5 | `PlaceUnit` on the lane centre | `ON_PATH` |
| F6 | `PlaceUnit` on a fortify pad | `ON_PAD` |
| F7 | `PlaceUnit` with 0 coins | `NO_COINS` |
| F8 | a 7th Kaen | `UNIT_CAP` |
| F9 | a 15th unit solo | `TOTAL_CAP` |
| F10 | `UpgradeUnit(99999)` | `UNKNOWN_TOWER` |
| F11 | `UpgradeUnit` on a bot's unit | `NOT_OWNER` |
| F12 | `SellUnit` on a bot's unit | `NOT_OWNER`. The bot's unit still exists |
| F13 | `UpgradeUnit` at level 4 | `MAX_LEVEL` |
| F14 | `Vote("Skip")` during `Vote` state | `VOTE_CLOSED` |
| F15 | `Vote("Start")` twice | `ALREADY_VOTED`. `VoteYes` rose once |
| F16 | `Vote("Nuke")` | `BAD_KIND` |
| F17 | 40 `TargetUnit` calls in one frame from the client | at least 28 refused with `RATE`. At most 2 `RATE` lines in Output |
| F18 | any request in `Won` | `BAD_STATE` |
| F19 | `PlaceUnit` with an extra huge string argument | `BAD_ARGS` |

Also check: forged lines use `warn`, normal ones use `print`, and the player's `Forged` attribute counts only the forged ones.

### 15.4 Two or more players

Studio MCP drives one client. So co-op is split in two.

**Checked on the server with stand-in players.** `Roster.luau` lists real players plus bots. A bot is an Instance with the same attributes a player has (`Coins`, `Earned`, `Voted`) and a `Position` attribute in place of a character. All match code reads the roster, never `Players:GetPlayers()` directly. Bots exist only in Studio.

| Id | Test | Pass when |
|---|---|---|
| M1 | Team size | add 1, 2, 3 bots before wave 1 | `TeamSize` 2, 3, 4. Wave 1 spawns 16, 22, 28 oni. Gates and shrine match the table in 8.5 |
| M2 | Boss scaling | team of 4, `Debug.gotoWave(6)` | Gan spawns with 5,200 HP |
| M3 | Kill share | team of 4, kill one Gaki 50 times | each bank rose by 182 (50 x 14 x 0.26) |
| M4 | Bonus share | team of 2, clear wave 1 | each bank rose by 48 from the bonus |
| M5 | Vote counts | teams of 2, 3, 4 | the vote passes at 2, 2, 3 votes and not before |
| M6 | Voter leaves | team of 3, one bot votes, then a non-voter is removed | need becomes 2 of 2. The vote passes when the last one votes |
| M7 | Shared pad | player and a bot both stand on the Outer fortify pad with 200 each | both banks fall. The gate fortifies when the sum reaches 250. `GatePaid` on both adds up to 250 |
| M8 | Ownership | bot places a Kaen. The player tries to sell it | refused `NOT_OWNER` |
| M9 | Total cap | team of 4, the player places an 8th unit | refused `TOTAL_CAP` |
| M10 | Leaver | team of 2, the bot places 2 units, then is removed mid wave | the 2 units keep shooting. `TeamSize` stays 2. A team toast fires. No errors |
| M11 | Full co-op match | team of 4 bots on the scripted reference build at speed 1 | Won. Time and shrine HP recorded |

**Must wait for the owner** (already in `waiting-on-you.md`: Test tab, Clients and Servers, 2 players):

- Both clients see the same vote pips, wave counter, timer, boss banner and gate bars.
- A teammate's coin arc to a pad shows on the other screen.
- The bank list shows the teammate's coins.
- Each results screen shows that player's own units and coins.
- A real disconnect behaves like M10.
- Feel with real latency: placing, paying, voting.

---

## 16. Build slices

Each slice is half a day or less. One builder runs them in order. Every slice ends with: `rojo build` passes, Play starts with no new Output errors, the listed check passes, one local commit.

Slices that share files are in sequence. The "helper" column says what a helper could do at the same time with no file overlap.

| # | Slice | Files | Verify | Helper at the same time |
|---|---|---|---|---|
| S1 | **Data.** Add `Elements`, `Units`, `Oni`, `Waves`. Move unit data out of `Config`. Add gates and base to `MapData`. New config keys. No behaviour change yet | `src/shared/Config.luau`, `Elements.luau`, `Units.luau`, `Oni.luau`, `Waves.luau`, `MapData.luau`, `Placement.luau` (reads `Units`) | server Luau: `Elements.multiplier` returns the 16 values of section 5. 12 wave rows load. M1 match still plays | Looks for the 3 new ninjas and oni variants in `src/shared/Looks.luau` |
| S2 | **Roster, Guard, Debug.** Roster with bots. Guard wraps the 4 M1 handlers with C1 to C4, codes, log. Debug hooks that exist so far | `src/server/Match/Roster.luau`, `Guard.luau`, `Debug.luau`, `Main.server.luau`, `Economy.luau`, `Towers.luau` (use Roster, return codes) | tests F1 to F13, F17 to F19 | none |
| S3 | **Four units.** Element on units, wheel in damage, splash, slow, Shizuku's pick, level 4, caps, pre-wave refund, `Hits` batching | `src/server/Match/Towers.luau`, `Enemies.luau` (element field, slow state, damage with matchup), `Main.server.luau` (Hits), `src/client/Fx.client.luau` (Hits, matchup size), `Deploy.client.luau` (4 cards, level 4 rows) | A4 to A8, A25 | none |
| S4 | **Oni variety.** Types from `Oni.luau`, per-type stats, side offset, looks, bars with element disc and sizes | `src/server/Match/Enemies.luau`, `src/server/Rig.luau` if scale needs it | A9. Screenshot of the three types | none |
| S5 | **Wave director.** New state machine: Vote, Wave, Break, Won, Lost. Group spawner, HP scale, clear and timer rules, wave bonus, rewards per type, `TimerEnds` and wave attributes. HUD wave counter and timer | `src/server/Match/Waves.luau` (new), `Main.server.luau`, `Economy.luau` (rewards, bonus), `Debug.luau`, `src/client/Hud.client.luau` (counter, timer) | A1, A2, A15, A16, A20 with god units | wave banner in a new client file `src/client/Banners.client.luau` |
| S6 | **Votes.** Server vote module, `Vote` remote, start, skip with early call, replay. Vote card | `src/server/Match/Votes.luau` (new), `Main.server.luau`, `Guard.luau` (register), `src/client/Hud.client.luau` (card, results replay) | A3, A17, A22, F14 to F16 | none |
| S7 | **Gates, server.** Two gates with HP, stop rows, gate hits, break, shrine as the base, leak by type, fortify and rebuild pads with shared payment, gate attributes | `src/server/Match/Gates.luau` (new), `Map.luau` (gates, 4 pads, shrine, remove the M1 pad), `Enemies.luau` (stop and attack), `Economy.luau` (pad payment for many pads), `Main.server.luau`, `src/shared/Placement.luau` (pads and gates) | A10 to A14 | none |
| S8 | **Gates, client.** Gate bars, pad labels, effects for hit, break, rebuild, fortify. Team toasts through `Toast` | `src/client/Fx.client.luau`, `src/client/Gates.client.luau` (new), `src/client/Ui.luau` (toast kinds) | A11 and A12 screenshots, toast screenshots | none |
| S9 | **Bosses.** Boss spawn from the wave table, element versions, half slow, leak rule, `BossWarn` 10 s early, boss attributes, no skip while alive. Boss banner and boss bar | `src/server/Match/Waves.luau`, `Enemies.luau`, `Votes.luau`, `src/client/Banners.client.luau`, `Hud.client.luau` | A8, A18, A19, A21 | none |
| S10 | **Co-op.** Team size lock, count and boss scaling, gap rule, gate and shrine scaling, kill and bonus shares with remainders, total caps by team size, leaver rule, late joiner rule, bank list, results additions | `src/server/Match/Waves.luau`, `Economy.luau`, `Towers.luau`, `Gates.luau`, `Roster.luau`, `Main.server.luau`, `src/client/Hud.client.luau` | M1 to M10 | none |
| S11 | **HUD marks pass.** Element marks on hotbar cards, placed units, manage panel, strong and weak lines, slow mark, hit number merge and cap, reward and info toasts | `src/client/Deploy.client.luau`, `Ui.luau`, `Fx.client.luau`, `Hud.client.luau` | A24 | none |
| S12 | **Balance run and acceptance.** Scripted reference build for 1 and 4 players. Tune numbers in `src/shared/` only. Run every test. Write results | `src/shared/*.luau`, `src/server/Match/Debug.luau`, `docs/testing.md` | A23, M11, then the full list | none |

Notes for the builder:

- If `src/ui/` exists by then (the Rojo project already maps it), HUD parts go where `ui-system.md` section 7 says. The client file names above are the fallback.
- `Hud.client.luau` is touched in S5, S6, S9, S10, S11. Keep those in order.
- `Main.server.luau` should shrink as modules take over. By S7 it only wires modules and remotes.

---

## 17. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default in this spec |
|---|---|---|
| 1 | 12 waves or more? The roadmap says "10 or more" | 12, for a 9 to 10 minute match |
| 2 | Should boss elements be random each match so the banner is a real surprise? | fixed on map 1: Earth on wave 6, Fire on wave 12 |
| 3 | May the shrine be healed for coins? | no. Gates are the only thing coins can repair |
| 4 | Can players join a running match? | yes, with 500 coins and no change to scaling. M4's party screen will settle this |
| 5 | Should co-op be the same difficulty as solo or easier? | a little easier (section 13.4) |
| 6 | Unit names Soyo, Iwao, Shizuku and oni names Gaki, Kakeri, Dozan, plus the four bosses | used as written |
| 7 | Is a final boss leak an instant loss, or should it deal heavy damage only? | instant loss |
| 8 | Should a skip vote be allowed while a boss is alive? | no |
| 9 | Should upgrades stay owner only, or may teammates pay to upgrade each other's units? | owner only |

---

## 18. Ideas for later

Out of M2 scope. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| Random boss element per match, with the wave 12 boss never the same as wave 6 | makes the banner a real decision and adds replay value |
| A fifth target mode, "Weak", that prefers oni the unit is strong against | makes the wheel a skill, not a lucky match |
| Auto skip toggle per player that counts as a standing yes | standard in Roblox tower defense [R16, R26] |
| Oni that ignore gates (flyers or tunnellers) | stops "all units at the Outer Gate" from being the only plan |
| Oni with a gate specialty (a ram that deals triple gate damage) | gives Shizuku and target modes a clear job |
| Gate traits bought at fortify level 3 and 5 (spikes that hurt attackers, a brazier that slows) | a late coin sink with a visible payoff |
| Shrine repair as a rare, expensive pad | softens the all or nothing end, if playtests show it is needed |
| Kick after many forged requests in a short time | cheap protection once the log proves it never hits fair players |
| Coin gifting between teammates, with a cap | lets a veteran carry a new friend |
| Ping wheel for co-op ("fortify here", "need Water") | co-op talk on touch screens with no typing |
| Per-player damage and gate coin breakdown on the results screen | bragging rights, and it shows who paid for the gates |
| Combo marks: a slowed oni takes 10% more from Earth, a burning oni spreads to Wind | rewards mixed teams beyond the wheel |
| Balance script in `scripts/` that reads the shared data files and prints section 13's tables | retune in seconds after any number change |
| Endless mode after wave 12 with HP x1.15 per wave | cheap extra content from the same wave director |
| Range ring preview when a hotbar card is held, before buying | already in `ideas.md` from the M1 playtest |
| Wave preview strip: the next wave's element marks beside the wave counter during the break | lets players prepare without a wiki |
| Early call bonus that grows with a streak | rewards confident teams, speeds up skilled runs |
