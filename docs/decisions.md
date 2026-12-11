# Decisions log

Choices made during the build. Owner decisions are marked **Owner**. Choices made without the owner are marked **Auto**, with the reason, and can be overturned.

| Date | Id | Decision | By | Reason |
|---|---|---|---|---|
| 2026-12-11 | D1 | Rojo, repo is the source of truth for scripts | Owner | `05-roadmap.md` |
| 2026-12-11 | D2 | ~~Fixed build pads~~ replaced: units deploy Aether-style from a hotbar (ghost until placed, tap to manage); pads only for gates | Owner | "make pads for gates only, and troop deployment like aether" |
| 2026-12-11 | D3 | Landscape | Owner | `05-roadmap.md` |
| 2026-12-11 | D5 | Art direction deferred to M3; A to G and Blender models rejected; keep Roblox-native characters | Owner | |
| 2026-12-11 | D6 | Private GitHub, reference videos out of Git | Owner | remote not created yet, see `waiting-on-you.md` |
| 2026-12-11 | D7 | Coins go straight to each player's bank on kills; no ground pickup or back stack | Owner | "remove the coins idea… goes to a person's bank" |
| 2026-12-11 | D8 | Results screen follows Aether's beat (pop, black hold, stripe wipe) | Owner | |
| 2026-12-11 | D9 | Work runs autonomously per `06-autonomous-plan.md`; all raw design on the Fable model | Owner | |
| 2026-12-11 | D10 | Testing goes through Roblox Studio's MCP server, not screen control | Owner | owner is away and can't approve screen control |
| 2026-12-11 | D11 | Every design job uses references, listed and cited in the spec | Owner | "fable + refs" |
| 2026-12-11 | A1 | Commits stay local until a remote exists | Auto | pushing is outward-facing |
| 2026-12-11 | A2 | No paid gacha or real-money prices until the owner decides; monetization built with placeholder ids | Auto | money and policy are the owner's call |
| 2026-12-11 | A3 | Four elements only (Fire, Wind, Earth, Water); "Shade" stays out until the owner says otherwise | Auto | matches `02-interview.md` element wheel |
| 2026-12-11 | A4 | Until the owner approves catalog items on NPCs, art work keeps Part-built pieces and prepares a catalog shortlist with screenshots | Auto | licensing for NPC catalog items is unverified |
| 2026-12-11 | A5 | Keep the M1 manage-panel words UPGRADE, TARGET, SELL (no rename to RANK UP / AIM / RECALL) | Auto | owner approved the M1 panel as Aether-like |
| 2026-12-11 | A6 | UI identity "Ink and Seal" from `design/ui-system.md` is the target for all new screens; lobby uses its own bottom belt of six tiles, not Aether's left grid | Auto | keeps the Aether feel, removes the copied layout |
| 2026-12-11 | M2-1 | 12 waves, bosses on 6 and 12 | Auto | `design/m2-spec.md` §14: fits 10 minutes [R8] |
| 2026-12-11 | M2-2 | 2 gates on map 1, base HP separate, shrine cannot be healed | Auto | `design/m2-spec.md` §14: two kill zones on a 205 stud lane [R7] |
| 2026-12-11 | M2-3 | Next wave on clear, on timer, or on skip vote | Auto | `design/m2-spec.md` §14: Aether's rule is unknown [R1] |
| 2026-12-11 | M2-4 | Votes need all players at 1 to 2, all but one at 3 to 4. Start vote auto passes after 30 s | Auto | `design/m2-spec.md` §14: no idle player can block [R16] |
| 2026-12-11 | M2-5 | Kill rewards split by team size (1, 0.5, 0.34, 0.26). Bonuses at (1, 0.8, 0.75, 0.7) | Auto | `design/m2-spec.md` §14: without it co-op has 4x the coins per oni [R27, R15] |
| 2026-12-11 | M2-6 | Gate and shrine HP scale with the oni count factor. Pad prices stay fixed | Auto | `design/m2-spec.md` §14: interview fixes prices only [R8] |
| 2026-12-11 | M2-7 | Start coins 400 to 500 | Auto | `design/m2-spec.md` §14: two units on wave 1 [R2] |
| 2026-12-11 | M2-8 | Units get a 4th level | Auto | `design/m2-spec.md` §14: spending path for 12 waves [R13, R17] |
| 2026-12-11 | M2-9 | Full sell refund before wave 1 | Auto | `design/m2-spec.md` §14: fixes misplaced first units [R17, R11] |
| 2026-12-11 | M2-10 | Final boss leak loses the match | Auto | `design/m2-spec.md` §14: [R21] |
| 2026-12-11 | M2-11 | Map 1 boss elements fixed (Earth, then Fire) | Auto | `design/m2-spec.md` §14: stable tests |
| 2026-12-11 | M2-12 | M1 `Replay` event becomes `Vote("Replay")` | Auto | `design/m2-spec.md` §14: one vote system |
