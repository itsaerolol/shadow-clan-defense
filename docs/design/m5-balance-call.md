# Shadow Clan Defense: M5 balance call (B3 and B4)

Status: design decision for the builder, 2026-12-12. Answers decision A134.
Scope: m5-spec 10 and 13.6. No code was changed to write this.

## 1. The decision

**Change no unit, wave, oni or coin value. Reorder the two scripted test builds so they open like the M2 reference (two Kaen, both to tier 2), buy the boss unit before the big buy, and sell the spare Kaen later. B3 and B4 keep their rules. B5 is read as a mean over 5 runs.**

The fault is in the build orders, not in the stats. The floated Hinowa cost reshape does not fix B3 on its own.

## 2. Changed values

### 2.1 Changed

All in `src/server/Dev/M5Balance.luau`. Test data only. Nothing a player can see.

**`BUILDS.hinowa.steps`** (squad string unchanged: `hinowa,tsubute,kaen,shizuku,-`)

Before, 13 steps:

```lua
{ "place", "kaen" }, { "place", "kaen" }, { "place", "shizuku" }, { "up", "kaen", 1 },
{ "place", "hinowa" }, { "up", "hinowa", 1 }, { "place", "tsubute" }, { "sell", "kaen", 2 },
{ "up", "hinowa", 1 }, { "up", "tsubute", 1 }, { "up", "hinowa", 1 }, { "up", "tsubute", 1 },
{ "up", "tsubute", 1 },
```

After, 14 steps:

```lua
{ "place", "kaen" }, { "place", "kaen" }, { "up", "kaen", 1 }, { "up", "kaen", 2 },
{ "place", "tsubute" }, { "place", "hinowa" }, { "place", "shizuku" }, { "up", "hinowa", 1 },
{ "sell", "kaen", 2 }, { "up", "tsubute", 1 }, { "up", "hinowa", 1 }, { "up", "hinowa", 1 },
{ "up", "tsubute", 1 }, { "up", "tsubute", 1 },
```

**`BUILDS.rare.steps`** (squad string unchanged: `tsubute,sazanami,okibi,shizuku,kaen`. Kaen is already in slot 5)

Before, 15 steps:

```lua
{ "place", "sazanami" }, { "place", "tsubute" }, { "up", "sazanami", 1 }, { "place", "shizuku" },
{ "place", "tsubute" }, { "up", "tsubute", 1 }, { "up", "sazanami", 1 }, { "place", "okibi" },
{ "up", "tsubute", 2 }, { "up", "tsubute", 1 }, { "up", "sazanami", 1 }, { "up", "okibi", 1 },
{ "up", "tsubute", 2 }, { "up", "tsubute", 1 }, { "up", "tsubute", 2 },
```

After, 21 steps:

```lua
{ "place", "kaen" }, { "place", "kaen" }, { "up", "kaen", 1 }, { "up", "kaen", 2 },
{ "place", "tsubute" }, { "place", "sazanami" }, { "place", "tsubute" }, { "up", "sazanami", 1 },
{ "up", "tsubute", 1 }, { "sell", "kaen", 2 }, { "place", "shizuku" }, { "sell", "kaen", 1 },
{ "up", "sazanami", 1 }, { "place", "okibi" }, { "up", "tsubute", 2 }, { "up", "tsubute", 1 },
{ "up", "sazanami", 1 }, { "up", "okibi", 1 }, { "up", "tsubute", 2 }, { "up", "tsubute", 1 },
{ "up", "tsubute", 2 },
```

**`spend()` helper, the sell line.** It assumes a tier 1 unit is sold.

| Key | Before | After |
|---|---|---|
| sell refund in `spend()` | `math.floor(u.cost * 0.5)` (125 for a Kaen) | half of what that unit cost so far, as the game does (225 for a Kaen at tier 2) |

| Printed value | Before | After |
|---|---|---|
| Hinowa-led net spend | 6,875 | 6,975 |
| Rare-led net spend | 6,750 | 7,200 |

A match pays 6,840. So the last step of each list is not reached: expect 13 of 14 (Hinowa-led ends with Tsubute at tier 3) and 20 of 21 (Rare-led ends with one Tsubute at tier 3). That is income, not a failure. The old lists did not finish either (11 to 14 steps in the log).

**How B5 is read** (13.6, wording only, see 4.3): over the 5 runs, as two means.

### 2.2 Not changed

| File | Key | Value stays |
|---|---|---|
| `src/shared/Units.luau` | every row. Hinowa `cost` 950, `levels[2].cost` 700, `levels[3].cost` 1000, `levels[4].cost` 1400. Tsubute 400, 300, 450, 750 | as is |
| `src/shared/Waves.luau` | wave 6 (Gan `hp = 1600`, row `hp = 1.45`), wave 9 (row `hp = 2.00`, 4 Dozan) | as is |
| `src/shared/Oni.luau` | all | as is |
| `src/shared/Config.luau` | `START_COINS = 500` | as is |
| m5-spec 10.1 | end states of both builds | as is |
| m5-spec 13.6 | B3 and B4 pass rules | as is |

Note on A134's wording: "T2 1000 to 1100" is `levels[3].cost` in the data (the tier 3 upgrade). It is declined either way.

## 3. Reasoning

### 3.1 What goes wrong today

Coins earned before a wave starts (m2-spec 13.3): wave 4 1,210. Wave 5 1,616. Wave 6 2,096.

**Hinowa-led.** The old order puts 1,050 coins on the field by wave 4 (Kaen T2, Kaen T1, Shizuku), then saves 950. It fights waves 4 and 5 with 72 damage per second. The reference has 86 and 118. Load on wave 5 is 0.73 where the reference sits at 0.45. The Outer Gate is worn down, a fortify takes 250, and Hinowa lands late. Gan (1,600 HP, 26.7 gate damage per second) then meets about 110 damage per second on one target. The reference has 140. The boss unit, Tsubute, is step 7, after Hinowa tier 2. So it arrives in wave 7 or 8.

**Rare-led.** 500 coins buy one Rare. One Sazanami holds wave 1 badly, so the Outer Gate is at 116 of 300 by wave 3 and the build pays about 670 coins into gates over a match. The reference pays about 40. At wave 6 it has Sazanami T2, one Tsubute and Shizuku. Gan is Earth, and Water deals x0.75 to Earth. That is 23 + 36.5 + 9 = 69 damage per second on Gan. Half the reference. If the Outer Gate falls, Gan walks to the Inner Gate where Tsubute (range 13) cannot follow. He leaks for 10. That is the 10/20 run. It is a coin flip on one fight.

Both are the same mistake: a thin field while saving, and the boss answer bought too late.

### 3.2 References

Used for feel only. Nothing is copied.

| Id | Game and page | What it shows |
|---|---|---|
| BR1 | Bloons TD 6, round 28. https://bloons.fandom.com/wiki/Round_28 and https://www.bloonswiki.com/Lead_Bloon_(BTD6) (search summary, **unverified**) | Lead Bloons first appear on round 28. Common early towers cannot pop them. The answer is one cheap counter (a Bomb Shooter), bought before the round. The round is not softened |
| BR2 | Kingdom Rush, The Citadel. https://kingdomrushtd.fandom.com/wiki/The_Citadel and Ironhide's armor guide https://support.ironhidegames.com/support/solutions/articles/4000223666-armor-types-breakdown-kingdom-rush-battles-guide (search summary, **unverified**) | The first heavy armor wave (Dark Knight, 80% armor) asks for one mage tower per side. Archers and artillery stay the cheaper choice for everything else. One specialist beside generalists |
| BR3 | Tower Defense Simulator, Golden Minigunner. https://tds.fandom.com/wiki/Golden_Minigunner (search summary, **unverified**) | Buying the strong tower early needs spare base health and a farm. The page's own advice: let cheap towers hold the early game. The strong tower is a mid-game buy |
| BR4 | Anime Defenders, beginner and mode guides. https://bloxmeta.gg/games/anime-defenders/guides/beginners-guide (search summary, **unverified**) | Story bosses come alone with big HP, so one-target damage matters there. Guides open with cheap units and bring the rare ones in later |

All four games handle the early one-target spike the same way. The spike stays. The player learns to field a cheap answer first and to buy the big unit second. None of them lowers the price of the big unit so that it can be the opener. That is the order fix below, and it is why the wave and price options lose.

### 3.3 Options, tested on paper

Method: a rough 0.07 s step port of the match rules (lane, ranges, spot picking, gates, pads, splash, burn, slow, the wheel, timers, and the runner's buy and pad rules), as m2-spec 13.1 did. Not in the repo. Each cell is 36 to 60 simulated matches: 6 to 10 placements of tied best spots, 6 timings each.

How close it is: all 12 B2 leak waves match the log. The reference wins with no break before wave 12. Today's Hinowa order breaks a gate in wave 6 in every run. Today's Rare order gives both logged results (20/20 and 10/20, break in wave 6). B6 wins 20/20. It is harsher than the game: Homura dies to the reference in 27 to 31 s against 25 to 26 logged, and today's Hinowa order loses 1 in 5 where the game won three times. Treat the numbers as direction, not proof. Section 5 is the proof.

| Option | B3 pass | B4 pass | Reference | Verdict |
|---|---|---|---|---|
| Today | 0 of 36 (7 lost) | 44 of 48 (4 at shrine 10) | 59 of 60 | fails |
| Hinowa `cost` 950 to 850, `levels[3].cost` 1000 to 1100, old order | 4 of 48 | no effect | same | **declined.** It does not fix B3. It also leaves the 900 to 1,000 band of 3.2 and makes the best tier 1 pack unit cheaper (8.7 to 7.8 coins per Ref) |
| Tsubute `levels[2].cost` 300 to 250, `levels[4].cost` 750 to 800 | 0 of 36 | 44 of 48 | same | no effect |
| Gan 1,600 to 1,400 HP | 30 of 36 (6 lost on wave 12) | 36 of 36 | 36 of 36 | fixes Rare only. Moves an M2 number (guard rail 1), softens Normal and Hard for every squad |
| Start coins 500 to 600 | 16 of 36 | 36 of 36 | 36 of 36 | not enough for B3. 750 is needed. Also moves squad rule Q4 (`cost <= START_COINS` would let Epics count as starters) and the 40 to 70% start bank rule of m2-spec 7.6 |
| Old order, Tsubute moved before Hinowa | 57 of 60 | | | better, thin. 47 of 60 at 10% slower fire |
| Rare-led, Shizuku swapped for Oroshi | | 48 of 48 | | works (Wind is x1.5 on Gan, range 26). Changes a 10.1 end state. Kept as an idea |
| **New orders (2.1), no data change** | **60 of 60** | **60 of 60, no gate break** | same | **taken** |

Stress, units firing slower, as m2-spec 13.3 did:

| Fire | B3 new order | B4 new order | Reference |
|---|---|---|---|
| normal | 60 of 60 | 60 of 60 | 59 of 60 |
| 5% slower | 60 of 60 | 60 of 60 | 59 of 60 |
| 10% slower | 60 of 60 | 60 of 60 | 58 of 60 |
| 15% slower | 58 of 60 | 60 of 60 | 37 of 60 |

The old Rare order drops to 36 of 48 at 5% slower. The new orders hold as long as the reference does.

### 3.4 Why the new orders are fair tests

- They are plain. Steps 1 to 4 are the M2 reference's own Kaen opening (two Kaen, both to tier 2), which every player can afford and owns.
- The boss unit comes before the big buy. Tsubute lands in wave 4, in time for the first Dozan and for Gan.
- The big buy is a mid-game buy. Hinowa lands in wave 6. The script still holds 300 to 800 coins while saving, and still holds the gates.
- The end states of 10.1 are the same. The spare Kaen are sold at 50%, the rule A134 already used. That costs the build 225 to 450 coins, so the test is not made easier by it.
- B3 still asks for some gate damage, and gets it: waves 6 and 12 in every simulated run.
- A player who does save too early still wins Normal 20/20 with a broken gate, as the log shows. That is a fair lesson, not a trap.

### 3.5 Why the guard rails stay

- **B3 (no break before wave 12)** is right. It says a Legendary-led squad is as safe as the reference. A plain order meets it with room.
- **B4 (shrine 15 or more)** is right. In practice it means Gan does not leak. A plain order meets it.
- **B5** keeps its meaning but needs a reading rule (4.3). The 15 s gap in the log (40.4 against 25.1) came from the starved build: gate rebuilds and missing tiers. A healthy Hinowa-led build is close to the reference on Homura, because Homura walks about 16 s before anyone can hit him, and Hinowa's splash hits him while the Kaen shoot his escorts.

## 4. Predicted effect

### 4.1 Summary

| Check | Today | Predicted | Why |
|---|---|---|---|
| B1 suite | 292 of 292 | same | nothing in `src/shared/` or the match changes. Only `Dev/M5Balance.luau`, which is outside the suite |
| B2 solo leak | 12 of 12 | same | units and waves unchanged |
| B3 Hinowa-led | Won 20/20, break in wave 6 | Won 20/20. Gate damage in waves 3 to 6, 9, 12. No break before 12. A break on 12 in about 1 run in 10. 13 of 14 steps | 3.3 |
| B4 Rare-led | Won 20/20 or 10/20, break in wave 6 | Won 20/20. No break. 20 of 21 steps | 3.3 |
| B5 final boss | 25.1 to 26.1 s against 40.4 to 41.4 s | Homura reaches the Outer Gate every run. Kaen-led still sooner on the mean, by 1 to 3 s, not 15 | 3.5 |
| B6 Hard, Commons L25 5 stars | Won 20/20 | same | uses `Checks.REF` and Commons only |
| B7 print | pass | same | data unchanged |

### 4.2 Power ladder and fair play

- 10.2 does not move. No stat, price, limit or factor changes.
- 3.2 holds: Rares stay at 350 to 450 and Legendaries at 900 to 1,000.
- 10.3 rail 2 holds on paper: Tsubute 11.9 against Kaen 12.8 (7%).
- m7-spec FP1 to FP9 are not touched. No match value changes, so nothing paid can reach one.
- One thing to watch, not to act on: in the simulation the Rare-led build kills Homura in about 25 s against 28 s for the reference. Tsubute's Strongest default adds focus that the paper table does not count. It is inside "sidegrade" today. See section 7.

### 4.3 B5 from now on

B5 is two lines over the 5 runs:

1. Homura reaches the Outer Gate in every Hinowa-led run.
2. The mean Kaen-led kill time is shorter than the mean Hinowa-led kill time.

Per run the simulation has the reference sooner in 4 runs of 5, mean gap 0.8 s. The game showed a wider gap than the simulation on the old order, so the true gap is likely 1 to 3 s. A single run can flip. The mean of 5 should not.

If line 2 still fails: do not touch a unit. Line 2 becomes "the Hinowa-led mean is not more than 2.0 s under the Kaen-led mean", and a data line is added from `balancePrint`: Hinowa tier 4 costs at least twice Kaen tier 4 per point of one-target damage (30.3 against 12.8 today). Reason: 10.1's claim is that a Legendary does not solve the final wave. Equal on Homura keeps that claim. Only clearly faster would break it.

## 5. What to re-run

| Step | Command | Pass when |
|---|---|---|
| 1 | apply 2.1. `buildSpend hinowa`, `buildSpend rare` | 6,975 and 7,200 |
| 2 | `balanceMode led`, then `start m5balance 4`. **5 runs** (ref, B3, B5, B4 each time). About 35 minutes | B3 passes 5 of 5. B4 passes 5 of 5 with shrine 20/20. B5 by 4.3 |
| 3 | one more `led` run at time scale 2 (`start m5balance 2`) | same results. Shows the pass does not hang on the runner's 0.8 s poll |
| 4 | `balanceMode` off, `start m5balance 4` once | B6 passes |
| 5 | `start m5solo 4` once | 12 of 12 |
| 6 | `start nil 4` once | 292 of 292 |

What counts as reliable: **5 runs, all passing**, for B3 and for B4. A check with a true pass rate of 70% gets 5 of 5 only 1 time in 6, so 5 of 5 screens out a coin flip.

- 4 of 5 on B3 or B4: run 5 more. Accept 9 of 10. Log it as "on the line" again if lower.
- 3 of 5 or worse: stop. Do not tune units. The paper model is wrong somewhere. Send the step lines and the wave of each break.

Log for each run: state, shrine, waves with gate damage, first break, boss time, steps. They are already in the summary line.

## 6. Decisions

For the orchestrator to copy into `decisions.md`.

| id | decision | why |
|---|---|---|
| M5B-1 | No value in `src/shared/` changes for B3 and B4: no unit, wave, oni or coin value | the stats are sound. Both failures come from the scripted orders (3.1). Keeps B1, B2, B6 and the 10.2 ladder fixed by construction |
| M5B-2 | Hinowa-led script: Kaen, Kaen, both to tier 2, Tsubute, Hinowa, Shizuku, Hinowa tier 2, sell Kaen 2, then upgrades. Exact list in 2.1 | the old order fought waves 4 and 5 on 1,050 coins and bought the boss unit after Hinowa. New order: 60 of 60 on paper, and it holds at 10% slower fire |
| M5B-3 | Rare-led script: the same Kaen opening, then Tsubute, Sazanami, Tsubute, both Kaen sold after Tsubute tier 2. Exact list in 2.1 | one Rare cannot open on 500 coins without bleeding the gate (about 670 coins paid to gates), and two Water units meet an Earth boss. New order: 60 of 60, no gate break |
| M5B-4 | Rule for any scripted balance build: open with the M2 reference's Kaen opening, buy the build's one-target unit before its biggest buy, sell spare Kaen at 50%, end on 10.1's end state | this is how the reference games teach the early spike: cheap answer first, big unit second [BR1 to BR4]. It is also what a sensible player does |
| M5B-5 | The Hinowa cost reshape (950 to 850, tier 3 upgrade 1000 to 1100) is declined | 4 of 48 on paper with the old order. It leaves the 900 to 1,000 band and makes the best tier 1 pack unit cheaper, which pushes a Legendary toward must-have |
| M5B-6 | Waves 6 and 9 and `START_COINS` stay | a softer Gan fixes Rare-led only and moves an M2 number for every squad. More start coins needs 750 to fix B3 and changes squad rule Q4 |
| M5B-7 | B3 and B4 keep their pass rules | they say a rarity-led squad is as safe as the reference. A plain order meets both |
| M5B-8 | B5 is read over 5 runs: Homura reaches the Outer Gate every run, and the Kaen-led mean is shorter than the Hinowa-led mean. If the means fail: the tolerance and data line of 4.3, no unit change | one run of a 1 to 3 s gap can flip. The old 15 s gap came from a starved build, not from Hinowa |
| M5B-9 | Reliable means 5 of 5 for B3 and for B4. 4 of 5 earns 5 more runs and needs 9 of 10. 3 of 5 or worse stops the work with no unit tuning | two runs could not tell 20/20 from 10/20. 5 of 5 screens out a coin flip |
| M5B-10 | `spend()` in `M5Balance.luau` refunds half of what the sold unit cost so far | the game does. The helper assumed a tier 1 sale and would print 100 too much for each Kaen sold at tier 2 |
| M5B-11 | Both scripts end one step short (13 of 14, 20 of 21). That is accepted | net spend is 6,975 and 7,200 against 6,840 income. The old lists did not finish either |

## 7. Ideas for later

Out of scope here. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| A tip line on the first boss warning: "Gan is Earth. Field a boss breaker before the big buy" | the old Hinowa order is what a new owner of a Legendary will do. They win, but lose a gate in wave 6. One line teaches it [BR1, BR3] |
| A second Rare-led test squad with Oroshi in place of Shizuku (all four Rares) | on paper it passes B4 48 of 48 even with the old Rare opening, because Wind is x1.5 on Gan and Oroshi's reach follows him. It would also put Oroshi in a real match for the first time (10.4's range risk is untested) |
| Watch Tsubute on Strongest | Rare-led kills Homura about 3 s sooner than the reference on paper. Rail 2 only counts coins per point. If Rares start to outclass Kaen on bosses, the first dial is Tsubute's default target back to First, not its damage |
| Keep the rough simulation in `scripts/` as a pre-check | it matched all 12 B2 leak waves and both B4 outcomes, and a what-if costs seconds where a real run costs 9 minutes |
| Report the lowest Outer Gate HP in wave 6 in the runner's summary | a pass with 20 HP left and a pass with 250 look the same today. A margin number would show "on the line" before it fails |
| The runner places every unit by Outer Gate coverage | nothing covers the Inner Gate, so any boss that breaks the Outer Gate walks free. A real player would not. One late step placed for the Inner Gate would make all builds less all-or-nothing (m2-spec 13.5, risk 2) |
| Let the runner set a target mode as a step | the reference's Kaen stay on First and shoot Homura's escorts. m2-spec 13.3 says Strongest is the right play. B5 would then compare like with like |
| If a later map opens with a hard one-target wave before wave 6, revisit the 950 buy | on this map Hinowa lands in wave 6 with the plain order. An earlier boss would make every Legendary a late buy, and then a price reshape might earn its place |
