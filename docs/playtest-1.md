# Owner playtest 1 (2026-12-12)

The owner's first play of the game, in Studio, map 1. Gripes in the owner's words, then what it means for the build. These feed the v1 grill and the build plan.

| # | Gripe | Means |
|---|---|---|
| G1 | The pads by the gates have no label, so the player doesn't know what they're stepping on. | Remove step-on gate pads as the way to act on a gate. Tapping or clicking the gate itself opens its options (fortify, rebuild, upgrade). Touch first: the gate is the tap target. |
| G2 | "I need to see health bars from all the enemies above their heads." | Every oni shows its bar from spawn, not after the first hit, and not only the nearest `Config.PERF.maxOniBars` (20). That cap exists because bars cost draw calls (m3-spec 7.4 fix 4; 60 bars were a third of the stress scene), so the bar needs a cheaper build to show them all. |
| G3 | "I'm placing every troop I can, and it's still not enough." | Map 1 is too hard for a new player as the owner plays it. The M5 balance runs pass with scripted builds, so they don't match a real first match. Rebalance against a real first-time player's build, not a scripted optimal one. |
| G4 | "You should start with 4 of the basic troops, and they should all cost the same amount of money because they each counter an element." | Every new player owns the 4 element Commons from the start, one each for fire, wind, earth and water (today Kaen 250, Soyo 300, Iwao 400, Shizuku 350, `START_COINS` 500). All 4 have the same place cost. Each one counters one element. |
| G5 | "It doesn't really explain what element each enemy is, so it's hard to understand what's going on." | In the match, each oni's element must read at a glance: on the oni itself and on its bar, not only the small disc. |
| G6 | "The pre-mission start game UI should say what element enemies are weak to. It should show all the enemies and then show what they're weak to." | The Mission screen, before start, lists every oni on that map (and the boss) with its element and the element it is weak to, so the player can pick a squad. |
| G0 | Before the owner's world feedback: roads must wind (loops and crossings allowed, never 90 degrees, like Aether's levels), everything in the world animates (gate break and upgrade, tree leaves and the rest), and the ball-canopy trees go. | `docs/design/world-pass-spec.md` (Fable, in progress). |
