# Raid spec: The Walking Mountain

Design only. Nothing is to be built yet. Written 2026-12-13 from the owner's raid side chat.

Concept page (animated map, private): https://claude.ai/artifact/MMsh3gZALMkmBrQt1dDwze
Source: `docs/raid-concept.html`. All numbers below are placeholders.

## 1. What the owner asked for

- Raids are the endgame people run "all the time".
- Up to eight players. A very long path. Two or three paths that weave into one. Up to five gates.
- The world changes during the level (ice into fire), and "yes, it should change the fight".
- 10 to 15 minutes. A walking boss with a huge health pool takes about 10 minutes to reach the base. Waves run normally meanwhile.
- Of six ideas: "I like 1, 3, 5, and 6... I like 3 the most."
- On the page: "I really love everything in that artifact."

## 2. Chosen parts

| # | Part | What happens |
|---|---|---|
| 1 | Three holds | Lose one, fall back to the next. The world turns frost, thaw, ember |
| 3 | Walking boss (favourite) | A giant oni walks the whole raid. Gates stall it. Waves come from side roads |
| 5 | World fights back | Events change the fight (section 4) |
| 6 | Weekly raid | Same for everyone that week, with a leaderboard |

Not picked: three roads with separate crews, and fusing two players' gates.

## 3. Shape of a run

About 11 minutes on the page.

| Hold | From | World | Boss core | Bring |
|---|---|---|---|---|
| 1 Frozen Pass | 0:00 | Frost | Water | Fire |
| 2 River Crossing | about 4:10 | Thaw | Earth | Wind |
| 3 Shrine Road | about 7:10 | Ember | Fire | Water |
| Last stand | about 9:50 | Ember | Core exposed, triple damage | Water |

**The page is out of date on hold 1.** It says to bring Earth against the Water core. That was the old element loop. Under EL-1 (opposed pairs) the counter to Water is Fire.

The boss core element, the last stand and the scoring below were added by the side chat. The owner liked the page as a whole.

## 4. World events

| Event | Sign | Player does | Result |
|---|---|---|---|
| Thin ice (a chance) | The lake glows, cracks spread | Put a gate on the far shore and hold the boss on the ice | It falls through: big health loss and a long stall. Miss it and it walks across |
| The bridge falls (a shake-up) | The river swells, the side bridge breaks | Move ninjas and gates to the new ford | Waves reroute. One setup never wins |
| The mountain splits (a threat) | A lava crack opens a new road near the shrine | Split the team | The hardest choice right before the end |

Rules: warned 10 seconds ahead. The same all week, so crews can learn it. Never deletes ninjas or coins.

## 5. Moving ninjas (new mechanic)

Today a ninja can only be sold, one at a time, for 50% after wave 1. Nothing moves them. The owner saw this as the hard part and said "Yes, add them" to the rally flag and Fall back on the map. **The relocation design is not yet final.**

- **Rally flag.** Pick All, Half or one element. Tap the flag, tap a road. Ninjas run there along roads and spread out. Levels kept, no coin cost, no attacks while running, short cooldown.
- **Fall back.** One button when a hold is lost. It goes on its own after a few seconds.
- **Maybe later: Pack up.** All ninjas back to hand, levels kept, long cooldown.
- No lasso selection on touch.
- Raids only at first. It would make normal matches easier.

## 6. Score

Distance from the shrine where the boss dies, plus time. A failed raid still gives a number to beat. The weekly board shows it.

Each week: a new theme pair, events and boss. Mostly a data change.

## 7. Open questions

1. Gates. The owner said up to five, and the page shows five for the whole team. GT-5 gives 2 per player, up to 4. How do five gates share out over eight players?
2. Ninjas. The field cap is 80 (PF-1), so 10 each with eight players.
3. Phones. Eight players is unproven. `maxOniAlive` only covers teams of 1 to 4 (60, 60, 50, 45), and each extra character costs about 3 to 5 oni.
4. Is the relocation design final?
5. Rewards for a raid. Not discussed.

## 8. Technical notes

- Several lanes that join already work (m6 S3).
- The server now moves every oni. For raids, send spawn and speed and let clients move them.
- The world change is a client-side recolour and weather over the same geometry.
- A long raid needs a save at each hold and a way to rejoin the same private server.
- Matches and parties are built for 4. Eight players changes both.

## 9. Before building

Raids lean on the placed gate system, which is now in `main` but not yet playtested. Suggested first step, when the owner asks: prove eight players with 80 ninjas on a phone, then the walking boss on one road, then holds, events and the weekly board.
