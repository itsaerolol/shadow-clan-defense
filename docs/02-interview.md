# Phase 2: Interview decisions

Working title: **Shadow Clan Defense**. Original IP. Systems and timings come from the Phase 1 teardown. Name, art, characters, maps and audio are new.

## Platform and production

| Topic | Decision |
|---|---|
| Platform | Roblox only. iOS players reach it through the Roblox app. |
| Builders | Claude agent swarm builds everything. Owner decides and reviews, about 10 h per week. |
| Release plan | Staged. M1 core loop, M2 towers, defense spots and gates, M3 forge, base expansion, meta, maps 2 and 3. Each milestone playable and reviewed before the next. |
| Art style | Pending the A (chibi low-poly) vs B (cel-shaded anime) Blender renders. |
| Tone | 13+, cool and serious. Visuals are sharp (ink slashes, smoke, steel, paper). Reference juice kept exactly. |

## Theme

| Element | Choice |
|---|---|
| Hero | Ninja clan leader. Takes no damage. |
| Squad | Ninjas, one element each. |
| Enemies | Oni demons with element colour and icon. Boss element shown in a banner 10 s before it arrives. |
| Currency | Clan coins, carried as a physical stack. |
| Elements | Fire > Wind > Earth > Water > Fire. Strong 1.5x, weak 0.75x. Base hit 20, so numbers read 30, 20 or 15. |
| Element source | Each recruit pad has a fixed element, shown by its ghost ninjas. |

## Core rules

| Topic | Decision |
|---|---|
| Players | Co-op, 1 to 4 per base. Personal coin stacks, shared pads. |
| Scaling | Enemy count x(1 + 0.6 per extra player). Boss HP x(1 + 0.75 per extra player). Pad prices fixed. |
| Round | Survive the boss waves, final boss around minute 10. Win screen, rewards, back to lobby. |
| Loss | Base HP 0. |
| Ninjas | Never die. You carry them, or deploy them onto defense spots. Attacks on troops do nothing. |
| Deploy | Stand on a defense spot to drop ninjas. A separate pad picks them up, and another separate pad upgrades the spot. |
| Defense spots | One concept for spots and towers. Level 1: ninjas stand on the ground. Levels 2 to 4: in-theme cover (bamboo or stone barricade). Level 5+: a tower. A spot fires in its ninjas' elements. |
| Gates | The only thing in the enemy path that takes damage before the base. Each gate has an upgrade pad, and upgrading also heals it to 100%. A rebuild pad stays hidden until the gate breaks. |
| MVP systems | Everything: recruit, elements, defense spots, gates and walls, forge and equip, base expansion, bosses. Spread over M1 to M3. |
| Maps | 3 at launch. Map 1 in M1, maps 2 and 3 in M3. |

## Meta and social

| Topic | Decision |
|---|---|
| Carry-over | Clan level and unlocks, permanent stat upgrades (uncapped, with prestige reset), daily rewards and quests. |
| Social | Party join with friend coin bonus, leaderboards, lobby hub. |
| Monetization | Cosmetics, game passes, consumable boosts. Boosts help the whole team, shown in a team feed. |

## Open items for Phase 3

- Art style pick (A or B).
- How many ninjas a spot holds at each level.
- Whether the pick-up pad takes back all ninjas or one at a time.
- Gate upgrade and rebuild prices.
- Prestige rules: what resets, what it pays.
- Uncapped upgrades versus co-op fairness between new and veteran players. Proposal for Phase 4: matchmaking by clan level or a soft cap per difficulty.

## Supporting files

- Rules comparison: [ninja-loss-rules.html](ninja-loss-rules.html), published at https://claude.ai/artifact/CCGPzLwf1nvFjf368g18r9
- Art renders: `art/style-ab/` (in progress)
