# V1 grill: the owner's answers (2026-12-12)

Answers from the owner after playtest 1 (`playtest-1.md`). These win over any spec that says otherwise.

## Round 1: balance and gates

| # | Question | Owner's answer |
|---|---|---|
| Q1 | How forgiving is map 1 for a new player with the 4 starters, placed sensibly, upgraded a little? | Wins on the first try, with only a few shrine HP lost. Pressure comes from map 2 and the harder modes. |
| Q2 | Which placement limit, and what replaces it? | One total team limit per player (about 30), no per-ninja caps. A small, low-weight counter on screen at all times shows "placed / max" (for example 12 / 30). It glows red at the max. No surprise refusal toast as the first sign of a cap. |
| Q3 | What does tapping a gate open? | A small panel above the gate: name, HP, level, a big Fortify or Repair button with its price, and what the next level gives. Tap off to close. Same pattern as tapping a placed ninja. The step-on pads go. |
| Q4 | Shared price of the 4 starters (fire, wind, earth, water)? | 200 coins each. |

## Round 2: world look and motion

| # | Question | Owner's answer |
|---|---|---|
| Q5 | A real loop or crossing on one map? | Yes, on map 1: a spiral or loop that one ninja can cover twice. Map 1 waves are retuned to the Q1 target. |
| Q6 | Ambient life (birds, dragonflies, falling leaves)? | Yes, kept subtle: small counts, at map edges away from the road, off in Low detail. |
| Q7 | Tree look? | A mix: faceted low-poly broadleaf clumps for filler, plus a few big stylised Japanese pines (flat stacked layers, twisted trunks) as landmarks. Per map: meadow, bamboo, ember pine or dead tree. |
| Q8 | Reduce motion and bodies? | Keep walk and idle animation. Reduce motion stops only decorative motion (leaves, banners, birds, shake). |

## Round 3: unbuilt features

| # | Question | Owner's answer |
|---|---|---|
| Q9 | How does an oni show its element? | A glow outline in the element colour, plus an element icon next to its health bar. The outline needs a cheap build so many oni on screen stay inside the render budget. |
| Q10 | Forge v1? | As designed in `m6-spec.md` section 9: materials drop, craft gear in the lobby, equip on ninjas. |
| Q11 | Defense posts? | Cut. Ninjas stand on the ground at every level. Upgrades show through the ninja's own look and effects. M6 slice S9 and spec section 8 are dropped. |
| Q12 | Sounds? | Agents pick free Roblox library sounds (hits, place, upgrade, gates, boss, music). The owner listens once and vetoes. No uploads. |

## Round 4: how the build runs

| # | Question | Owner's answer |
|---|---|---|
| Q13 | How do agents share one Studio? | Parallel code, one tester. Builders write on their own branches at once. One tester agent owns Studio, runs each branch's checks in turn, captures, and merges what passes into main (the owner approved these merges). |
| Q14 | The current builder session? | It becomes the Studio tester and merger. |
| Q15 | M7 Market in this push? | Not yet. M6 plus the playtest fixes first. |
| Q16 | Check-ins? | Only at the end: one show-and-tell when everything is built. |

## Defaults taken (owner can override)

- Team limit 30 per player, in `Config`.
- Income +30% (the middle of the owner's 25 to 35%), set in `src/shared`, then tuned by the balance runs to the Q1 target.
- Max 7 Opus agents at once: the tester plus up to 6 builders.
