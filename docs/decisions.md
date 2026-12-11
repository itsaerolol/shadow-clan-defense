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
| 2026-12-11 | M3-1 | Touch move stick is the fixed classic stick (`DevTouchMovementMode = Thumbstick`) | Auto | `design/m3-spec.md` §10: world taps must work on the left half of the screen [R12][R29] |
| 2026-12-11 | M3-2 | No TURN button on touch. `R` still turns with a keyboard | Auto | `design/m3-spec.md` §10: facing is cosmetic. One less button on a phone [R2 7.6] |
| 2026-12-11 | M3-3 | Touch placing is tap to move, PLACE to confirm. No drag, no double tap, no long press | Auto | `design/m3-spec.md` §10: [R29] pattern, [R2 section 5] gesture rule. Differs from TDS [R30] and from `ui-system.md` 4.2 "drag also works" |
| 2026-12-11 | M3-4 | Lane bends get a visual fillet of radius 4. The gameplay lane is unchanged | Auto | `design/m3-spec.md` §10: art direction wants curves, M2 tests need the lane [R1][R3] |
| 2026-12-11 | M3-5 | Dressing blocks placement. New refusal code `BLOCKED` | Auto | `design/m3-spec.md` §10: units inside rocks look broken |
| 2026-12-11 | M3-6 | At most 60 oni alive. The spawner waits | Auto | `design/m3-spec.md` §10: phone budget. Solo never hits it |
| 2026-12-11 | M3-7 | Map part budget 1,800, cap 2,500 | Auto | `design/m3-spec.md` §10: phones. Stricter than `art-direction.md` 2.3 |
| 2026-12-11 | M3-8 | At most 4 Highlights. Oni flash is a colour tween | Auto | `design/m3-spec.md` §10: the real cap is 255 [R25], but Highlights are costly and 60 oni can die close together |
| 2026-12-11 | M3-9 | All catalog ids stay 0 in the repo. Shortlist ids live in a doc | Auto | `design/m3-spec.md` §10: A4 |
| 2026-12-11 | M3-10 | Death, sell and leak are signalled by `Dying`, `Sold`, `Leaked` attributes with a short delay before destroy. No new remotes | Auto | `design/m3-spec.md` §10: client needs time to play the effect |
| 2026-12-11 | M3-11 | Low detail defaults on for compact touch devices | Auto | `design/m3-spec.md` §10: small phones are the weakest devices [R23] |
| 2026-12-11 | M3-12 | On compact, the vote card docks left while the manage panel is open | Auto | `design/m3-spec.md` §10: both want the right edge |
| 2026-12-11 | M3-13 | Both gates use the gate recipe at 11 wide. The shrine uses the base yard recipe | Auto | `design/m3-spec.md` §10: art direction predates M2's two gates |
| 2026-12-11 | M3-14 | The M1 world menu (Place / Rotate / Cancel billboard) is removed. Mouse uses the hint strip | Auto | `design/m3-spec.md` §10: `ui-system.md` 4.2 |
| 2026-12-11 | M3-15 | `ContextActionService` touch buttons and the Input Action System are not used | Auto | `design/m3-spec.md` §10: the kit draws its own buttons [R15] |
| 2026-12-11 | M4-1 | Three Rojo projects: Dev (both), Lobby, Match. Role from a `PlaceRole` module, not place ids | Auto | `design/m4-spec.md` §14: Studio MCP has one server [R10]. Reserved match servers [R12] |
| 2026-12-11 | M4-2 | Our own save module with ProfileStore's interface and numbers, not a vendored library | Auto | `design/m4-spec.md` §14: tests need forced failures. No unapproved download [R24] |
| 2026-12-11 | M4-3 | Mock store, travel, bus, clock, social behind one `Services` table. Mocks are the default in Studio | Auto | `design/m4-spec.md` §14: Studio has no data stores until published [R15] |
| 2026-12-11 | M4-4 | Studio writes to `Profiles_studio`, never `Profiles_v1` | Auto | `design/m4-spec.md` §14: Studio shares live stores [R15] |
| 2026-12-11 | M4-5 | Lock: autosave 150 s staggered, dead at 600 s, take over at 40 s, kick at 60 s | Auto | `design/m4-spec.md` §14: [R17, R18, R24] |
| 2026-12-11 | M4-6 | A profile that cannot be read or is newer than the code is never written over | Auto | `design/m4-spec.md` §14: [R17, R19] |
| 2026-12-11 | M4-7 | Schema rules 1 to 11 in 6.6. Full shape through M7 in 6.8 | Auto | `design/m4-spec.md` §14: no breaking change later |
| 2026-12-11 | M4-8 | Saved currency is **koban**, start 200. Match coins are never saved | Auto | `design/m4-spec.md` §14: two currencies [R6]. Aether starts at 200 [R1] |
| 2026-12-11 | M4-9 | Rewards: Normal win 600 koban, 100 clan XP, 180 unit XP. Loss pays per wave cleared | Auto | `design/m4-spec.md` §14: Aether's win values [R5] |
| 2026-12-11 | M4-10 | Unit Level 1 to 25, +2% damage per level, damage only | Auto | `design/m4-spec.md` §14: readable, keeps M2 balance at Level 1 [R7] |
| 2026-12-11 | M4-11 | Clan level has no effect in M4 | Auto | `design/m4-spec.md` §14: perks are M7 [R9] |
| 2026-12-11 | M4-12 | In-match upgrade is called Tier. Saved progress is called Level | Auto | `design/m4-spec.md` §14: two "levels" on one screen otherwise |
| 2026-12-11 | M4-13 | Difficulties Normal, Hard, Nightfall at HP x1, x1.6, x2.4. Unlock by winning the one below, per map, leader's profile | Auto | `design/m4-spec.md` §14: Aether has three [R3]. First pass, retune in M6 |
| 2026-12-11 | M4-14 | Friend bonus +10% koban per friend, cap +30% | Auto | `design/m4-spec.md` §14: [R8, R6] |
| 2026-12-11 | M4-15 | Three Mission Gates. 0.6 s dwell. DEPLOY makes a party with no gate | Auto | `design/m4-spec.md` §14: walk-in rings [R1], direct play button [R6] |
| 2026-12-11 | M4-16 | Mission opens with the slash wipe only, not the full curtain | Auto | `design/m4-spec.md` §14: it is a panel, nothing loads |
| 2026-12-11 | M4-17 | Ticket holds choices only. Match server re-checks membership and unlocks | Auto | `design/m4-spec.md` §14: teleport data is client readable [R12] |
| 2026-12-11 | M4-18 | No joining a running match | Auto | `design/m4-spec.md` §14: reserved servers. Settles M2 open question 4 |
| 2026-12-11 | M4-19 | RETURN has no confirm. Auto return after 90 s | Auto | `design/m4-spec.md` §14: one tap, reversible |
| 2026-12-11 | M4-20 | Belt shows one tile in M4: NINJAS, as a read-only squad view | Auto | `design/m4-spec.md` §14: "a tile not built yet is not shown" [R6]. Players need to see their levels |
| 2026-12-11 | M4-21 | MessagingService only for lock release. No MemoryStore in M4 | Auto | `design/m4-spec.md` §14: parties are per server [R20, R21] |
