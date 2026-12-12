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
| 2026-12-11 | M5-1 | 16 ninjas: one per element per rarity (Common, Rare, Epic, Legendary) | Auto | `design/m5-spec.md`: readable 4 by 4 collection. Every element has a job at every rarity [R18, R19] |
| 2026-12-11 | M5-2 | Five new traits: burn, chain, stun, soak, rally. Effects apply to every oni a hit touches | Auto | `design/m5-spec.md`: jobs M2's four cannot do. One code path [R7] |
| 2026-12-11 | M5-3 | Rarer means narrower and denser, not flatly stronger. Field limits Legendary 1, Epic 2 (Rally 1), Rare 3 to 4 | Auto | `design/m5-spec.md`: co-op fairness, Commons stay useful [R18, R19, R8] |
| 2026-12-11 | M5-4 | Recruit costs koban only: 100 for one, 450 for five. No second currency, no paid path | Auto | `design/m5-spec.md`: [R9 A2], Aether's prices [R1] |
| 2026-12-11 | M5-5 | Odds 60 / 28 / 9 / 3. Always shown per ninja as percentages that total 100%, before spending | Auto | `design/m5-spec.md`: genre range [R15 to R17]. Policy shape [R13] |
| 2026-12-11 | M5-6 | Four Calling Scrolls rotate daily by element. The featured Epic and Legendary take half of their rarity | Auto | `design/m5-spec.md`: lets players aim [R15, R17] |
| 2026-12-11 | M5-7 | Oath Card: Epic or better within 10 calls. Legend Oath: Legendary within 50. Counters are shared across scrolls and never expire | Auto | `design/m5-spec.md`: [R15, R16]. Changes `ui-system.md` 4.7's draft "RARE or better" |
| 2026-12-11 | M5-8 | The first call ever is Rare or better | Auto | `design/m5-spec.md`: the first session ends with a new ninja on the hotbar [R9 accept line] |
| 2026-12-11 | M5-9 | One instance per ninja. Duplicates fold in as copies, then stars (0 to 5, +4% damage each). Copies past 5 stars pay koban | Auto | `design/m5-spec.md`: no inventory work on touch [R20, R21]. Uses `stars` from schema v1, adds `copies` and `recruit.log` with no version bump [R8] |
| 2026-12-11 | M5-10 | No selling, releasing, locking or trading of ninjas | Auto | `design/m5-spec.md`: nothing to clear with one instance each. Trading has policy weight [R13] |
| 2026-12-11 | M5-11 | Squad slot 5 is open to everyone | Auto | `design/m5-spec.md`: the accept line needs it. A lock can come with clan perks in M7 |
| 2026-12-11 | M5-12 | A squad needs one ninja that costs 500 coins or less | Auto | `design/m5-spec.md`: a squad that cannot act on wave 1 loses solo |
| 2026-12-11 | M5-13 | `LoadoutSet` sends the whole array. No changes during departure or in a match | Auto | `design/m5-spec.md`: simple to validate. Teammates see a stable squad [R8] |
| 2026-12-11 | M5-14 | The match server re-checks and repairs the squad from the profile | Auto | `design/m5-spec.md`: never trust saved data blindly [R8 9.3] |
| 2026-12-11 | M5-15 | The reveal is 3.2 s, in place, skippable by a tap, and plays after the server has saved the result | Auto | `design/m5-spec.md`: Aether's is 7.4 s [R1]. Nothing can be lost by skipping |
| 2026-12-11 | M5-16 | The Ninjas panel shows all 16, unowned as locked silhouettes with full stats | Auto | `design/m5-spec.md`: collection pattern [R6]. Players can plan |
| 2026-12-11 | M5-17 | Each ninja has its own weapon and headgear as Part pieces. Epic and Legendary may exceed the 14 Part rule | Auto | `design/m5-spec.md`: readable silhouettes [R12]. Field limits keep counts low. No catalog ids [R9 A4] |
| 2026-12-11 | M5-18 | `PolicyService` is read and cached but not acted on | Auto | `design/m5-spec.md`: nothing is paid. The hook is ready for the owner's call [R13, R14] |
| 2026-12-11 | M5-19 | Squad presets are not built | Auto | `design/m5-spec.md`: scope. The schema field stays empty [R8] |
| 2026-12-11 | M5-20 | `recruit.pity` is keyed by guarantee track (`oath`, `legend`), not by scroll | Auto | `design/m5-spec.md`: progress cannot be lost at rotation [R16] |
| 2026-12-11 | A7 | Epic and Legendary looks may use up to 20 Parts (art-direction says 14); the M3 performance budget decides if that holds | Auto | M5 spec flagged the conflict; rarity should read at a glance |
| 2026-12-11 | A8 | Mechanics specs win over ui-system drafts on rules (e.g. Oath Card guarantees Epic, not Rare); ui-system wins on look | Auto | one source per concern |
| 2026-12-11 | A9 | When a wave is skipped or timed out before it is cleared, its wave bonus is still paid as the next wave starts | Auto | m2-spec 7.6 pays the bonus on clear only; a skip should never cost the team the bonus |
| 2026-12-11 | A10 | M1's single gate pad is removed in S5; pads now exist only on the two gates (fortify and rebuild) | Auto | m2-spec 8; R9 D2 pads only for gates |
| 2026-12-11 | A11 | M2 adds only `src/ui/Tokens.luau` and `src/ui/Marks.luau`; the full ui-system kit and layer migration waits for M3 | Auto | smallest change that gives M2 the ink colours, element tones and marks |
| 2026-12-11 | A12 | Boss bar sits at y 88, under the shrine bar and wave line, and the docked boss banner at y 70 | Auto | keeps the top stack in one column with no overlap: shrine bar, wave line, boss bar |
| 2026-12-11 | A13 | The server wave director lives in `src/server/Match/Waves.luau`; wave data stays in `src/shared/Waves.luau` | Auto | one name per concern; Rojo keeps the two apart |
| 2026-12-11 | A14 | Results card keeps the M1 layout and adds two lines: map name, and "Wave x/12 . Shrine a/b . Gate coins paid N" | Auto | owner rule: results keep their beat (R9 D8) |
| 2026-12-11 | A15 | The vote card replaces M1's replay pill; REPLAY on results sends `Vote("Replay")` | Auto | one vote UI for start, skip and replay |
| 2026-12-11 | A16 | `Pay` coin arcs fire only for real players, not Studio bots | Auto | bots have no character; clients errored on a nil root |
| 2026-12-11 | A17 | `Debug.setSpeed(x)` sets the global dev timeScale (director, oni, cooldowns, pads), not oni speed alone | Auto | one knob keeps every timing in step; matches the A20 and A21 intent |
| 2026-12-11 | A18 | A3 (vote by input) and A24 (HUD screenshots) were checked by firing the real remote from the client and by reading the client UI tree, not by mouse and screenshots | Auto | Studio window was minimized: `screen_capture` and `user_mouse_input` timed out. Visual check is in `waiting-on-you.md` |
| 2026-12-11 | A19 | Hit numbers carry the attacker element and the oni id; a strong hit shows the attacker's mark beside the number | Auto | needed for the 0.1 s merge; the mark makes "strong" readable without colour alone |
| 2026-12-11 | A20 | Team of 4: the total cap of 7 stops the reference build at 7 units per player (the solo end state is 8) | Auto | m2-spec 9.4 caps win; M11 still wins at 9.6 min |
| 2026-12-11 | M6-1 | Defense-spot levels become visual posts by Tier: ground at 1, cover at 2 and 3, tower at 4. No stat effect | Auto | `design/m6-spec.md`: D2 removed spots. Ninjas never die, so cover has nothing to protect. Tier already carries the power [R2, R3] |
| 2026-12-11 | M6-2 | Bamboo Marsh: 14 waves, one folded lane of 284 studs over water, 2 gates beside one isle, ninjas on land only | Auto | `design/m6-spec.md`: one core idea per map [R15, R19] |
| 2026-12-11 | M6-3 | Ember Pass: 15 waves, two equal branches that join, 3 gates | Auto | `design/m6-spec.md`: two fronts [R15, R16, R19] |
| 2026-12-11 | M6-4 | Map data gains optional `lanes`, `ground`, `spawn`, `bounds`, `camera`. One file per map. Old modules re-export map 1 | Auto | `design/m6-spec.md`: no M2 check changes [R10] |
| 2026-12-11 | M6-5 | Branches of a map must be equal in length up to the join | Auto | `design/m6-spec.md`: one meaning for `d` |
| 2026-12-11 | M6-6 | Both pads of a gate may sit on the same side | Auto | `design/m6-spec.md`: protects Twin Gate Isle. Data already allows it |
| 2026-12-11 | M6-7 | Two new oni: Tobi leaps gates, Kanabo breaks them | Auto | `design/m6-spec.md`: adopted from `ideas.md` [R14, R15] |
| 2026-12-11 | M6-8 | Arashi has Tailwind (nearby oni x1.3, cap x1.5). Uzu has Tide Shell (regrows after 4 s without damage) | Auto | `design/m6-spec.md`: boss identity from known modifier types [R20, R21] |
| 2026-12-11 | M6-9 | Ember Pass uses all four lords. Its last wave has two bosses and either leak loses | Auto | `design/m6-spec.md`: a finale for the last map |
| 2026-12-11 | M6-10 | Difficulties retuned: Hard HP x1.4, Nightfall HP x1.8 and speed x1.1. Shrine HP 20, 15, 10. Replaces M4-13's HP factors. Reward factors stay | Auto | `design/m6-spec.md`: fits squads players really have [R7, R8, R18] |
| 2026-12-11 | M6-11 | Omens: fixed per map and difficulty, shown before departure. Four built: Swift, Siege, Mending, Ironhide | Auto | `design/m6-spec.md`: rule changes, not only HP [R17, R21]. Fixed keeps tests stable |
| 2026-12-11 | M6-12 | Nightfall does not change the lighting | Auto | `design/m6-spec.md`: art direction: every map is bright day [R6] |
| 2026-12-11 | M6-13 | Unlock order: map 2 after map 1 Normal, map 3 after map 2 Normal. Derived from `progress.maps` | Auto | `design/m6-spec.md`: [R7, R11, R22] |
| 2026-12-11 | M6-14 | Map reward factor x1.0, x1.15, x1.3 on koban, XP and iron | Auto | `design/m6-spec.md`: harder maps pay more [R19, R26] |
| 2026-12-11 | M6-15 | Materials drop in fixed amounts. No chance, no crates | Auto | `design/m6-spec.md`: no odds to disclose, exact tests [R2 A2, R12] |
| 2026-12-11 | M6-16 | Two gear slots: Weapon (damage) and Charm (range). Plain gear fits any ninja, element gear fits its element | Auto | `design/m6-spec.md`: small and readable [R24] |
| 2026-12-11 | M6-17 | Gear stats are fixed. Temper +1 to +5 never fails. No rerolls | Auto | `design/m6-spec.md`: no second gacha [R24, R25] |
| 2026-12-11 | M6-18 | Gear caps: +15% damage, +2.0 range. Gear never changes cooldown, traits or prices | Auto | `design/m6-spec.md`: stays inside M5's ladder [R8] |
| 2026-12-11 | M6-19 | 40 gear pieces at most. No salvage, no selling, no third Forge tab | Auto | `design/m6-spec.md`: nothing to clear out [R9] |
| 2026-12-11 | M6-20 | Gear changes in the lobby only. A placed unit keeps the gear it was placed with | Auto | `design/m6-spec.md`: same rule as the squad [R8] |
| 2026-12-11 | M6-21 | Equip from the Forge anvil. The Ninjas detail shows slots and jumps to the Forge | Auto | `design/m6-spec.md`: one place to build and test |
| 2026-12-11 | M6-22 | `WATER` and `LAVA` are normal-play refusals. `WRONG_ELEMENT`, `BAD_GEAR`, `BAD_SLOT` are forged | Auto | `design/m6-spec.md`: what a fair client can send [R4] |
| 2026-12-11 | M6-23 | A6b: a ticket for a map the leader has not unlocked falls back to the highest unlocked map | Auto | `design/m6-spec.md`: never trust the ticket [R7] |
| 2026-12-11 | M7-1 | Clan Level pays koban each level and unlocks screens and looks only. Never units, maps or squad slots | Auto | `design/m7-spec.md`: M5-11 and M6-13 stand. Levels need a payoff [R4, R2] |
| 2026-12-11 | M7-2 | Unlocks are stored in `clan.unlocks` | Auto | `design/m7-spec.md`: a renewal lowers the level and must not close a screen |
| 2026-12-11 | M7-3 | Six Training tracks, 1% per rank, uncapped, koban cost `base x 1.10 ^ rank` | Auto | `design/m7-spec.md`: linear effect, geometric cost. The koban sink M5 asked for [R3, R5 10.4] |
| 2026-12-11 | M7-4 | Fairness rule: a ceiling on Field Training per difficulty (10, 25, none) and a shared War Banner (the team's best rank, fixed at match start) | Auto | `design/m7-spec.md`: the interview's soft cap [R3], Clash Royale's cap [R37], Bloons co-op sharing [R36] |
| 2026-12-11 | M7-5 | No matchmaking by clan level | Auto | `design/m7-spec.md`: it splits friends [R3, R4] |
| 2026-12-11 | M7-6 | Level, stars and gear stay personal and uncapped by difficulty | Auto | `design/m7-spec.md`: already bounded at x1.83 [R6] |
| 2026-12-11 | M7-7 | Renew the Oath at Clan Level 20. Resets level and Training. Keeps koban and everything else. Pays Oath Marks and +2% koban per Oath, cap +20% | Auto | `design/m7-spec.md`: [R38]. Koban is also the recruit currency |
| 2026-12-11 | M7-8 | Oath Arts are discounts, comfort and looks. No match power | Auto | `design/m7-spec.md`: keeps F1 and F2 honest |
| 2026-12-11 | M7-9 | One reset for everything: 00:00 UTC daily, Monday 00:00 UTC weekly, server clock | Auto | `design/m7-spec.md`: matches the Calling Scrolls [R5] |
| 2026-12-11 | M7-10 | Gift: 7 stamps, a missed day never resets the strip | Auto | `design/m7-spec.md`: kinder than the genre norm [R32], fits 13+ [R3] |
| 2026-12-11 | M7-11 | 3 daily Orders, 3 weekly, picked by a seed of user id and day. One free reroll from level 7 | Auto | `design/m7-spec.md`: [R33, R10]. Same list on every server with nothing stored |
| 2026-12-11 | M7-12 | Order progress is counted only by server code inside the reward guard | Auto | `design/m7-spec.md`: no client-reported progress [R4 7.5] |
| 2026-12-11 | M7-13 | Done, unclaimed Orders roll into the inbox | Auto | `design/m7-spec.md`: nothing earned is lost |
| 2026-12-11 | M7-14 | Three boards: Honor (weekly), Renown, Night Watch. No time boards. No board rewards | Auto | `design/m7-spec.md`: [R26, R39]. Rewards invite abuse |
| 2026-12-11 | M7-15 | Boards are written with `SetAsync` from the profile, read only by lobby servers every 120 s | Auto | `design/m7-spec.md`: repeat-safe, inside the list budget [R27] |
| 2026-12-11 | M7-16 | Clan names come from two word lists. No typed text anywhere in the game | Auto | `design/m7-spec.md`: free-form creation is 16+ [R22] |
| 2026-12-11 | M7-17 | Referral rewards are small and capped at 5 | Auto | `design/m7-spec.md`: join data can be forged [R29] |
| 2026-12-11 | M7-18 | Fair-play rules FP1 to FP9, enforced by `Shop.validate()` and a grep | Auto | `design/m7-spec.md`: [R3, R2 A2] |
| 2026-12-11 | M7-19 | `PAID_KOBAN` is false. No Robux product gives or multiplies koban. The Fortune Bell is earned only | Auto | `design/m7-spec.md`: koban buys random recruits. Policy counts paid currency [R20] |
| 2026-12-11 | M7-20 | Boosts are banked as charges, lit by the player, 30 minutes, one per kind per team, counted if active at wave 1 or at match end | Auto | `design/m7-spec.md`: team-wide and time-limited [R3]. A timer never runs unasked |
| 2026-12-11 | M7-21 | Every sold boost can also be earned | Auto | `design/m7-spec.md`: FP3 |
| 2026-12-11 | M7-22 | `ProcessReceipt`, one handler, grant and purchase id in the same profile write, acknowledge only after that save | Auto | `design/m7-spec.md`: [R17, R18, R41] |
| 2026-12-11 | M7-23 | A receipt is never refused for scene, cap or policy. It is banked | Auto | `design/m7-spec.md`: FP8. An unacknowledged purchase is not refunded [R18] |
| 2026-12-11 | M7-24 | Passes grant live entitlements only. `shop.passes` is a fallback cache | Auto | `design/m7-spec.md`: ownership can end [R19] |
| 2026-12-11 | M7-25 | Products are named by key. Roblox ids live in one file and are all 0. A card with id 0 is hidden | Auto | `design/m7-spec.md`: [R2 M3-9, A2] |
| 2026-12-11 | M7-26 | Looks are bought with koban or come from unlocks, the Clan Path and two pass bundles | Auto | `design/m7-spec.md`: a second koban sink [R14] |
| 2026-12-11 | M7-27 | No season pass, no gifting, no paid crates, no luck pass | Auto | `design/m7-spec.md`: [R2 A2], FP5, scope |
| 2026-12-11 | M7-28 | All reward bonuses add. None multiply | Auto | `design/m7-spec.md`: no runaway stacking |
| 2026-12-11 | M7-29 | Schema stays at version 1. New fields: `quests.daily.rerolls`, `bonus`, `shop.spent`, `social.referrals`, `progress.weekly`, `progress.lb`, `ledger.mail`, `ledger.oath` | Auto | `design/m7-spec.md`: rule 2 [R4 6.6] |
| 2026-12-11 | M7-30 | The draft unlock lines and upgrade names in `ui-system.md` 4.10 and the cards in 4.11 are replaced by this spec's tables | Auto | `design/m7-spec.md`: A8 |
| 2026-12-11 | A21 | Match roster capped at `Config.MAX_TEAM` = 4 on the server; a 5th player is kicked with "This match is full". The place's MaxPlayers is an owner setting (Game Settings), listed in `waiting-on-you.md` | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A22 | Bank, unit ownership and caps are keyed by UserId for the life of a match. A rejoin gets its old bank and units back; Replay drops kept banks | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A23 | A failed rig build is retried twice and logged; a missing oni template falls back to the same type in another element. A failed oni spawn is logged and dropped so the wave can still end | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A24 | Shots go out in batches 20 times a second, at most 20 drawn per batch; pad payments 8 times a second with the chunk count (up to 3 coins drawn). Client arcs share one RenderStepped and pooled parts | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A25 | After level 5 the fortify pad takes coins only while the gate is below full HP | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A26 | A sell, upgrade or target on a unit id the server issued but no longer has returns GONE_TOWER (info), not UNKNOWN_TOWER (forged). Refusal log lines are deduplicated per player, remote and code to one a second | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A27 | The early call amount is one shared rule (`src/shared/EarlyCall.luau`) for the server and the vote card; the card shows the co-op share | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A28 | Shrine and portal footprints are no-build circles (`MapData.noBuild`, code BLOCKED) | Auto | `reviews/m2-review.md` |
| 2026-12-11 | A29 | The audio module is `src/client/Audio.luau` (a ModuleScript) plus `src/client/Sfx.client.luau` for match events, not one `Audio.client.luau` | Auto | a LocalScript cannot be required; UI scripts call `Audio.play` directly |
| 2026-12-11 | A30 | Sound files longer than the art-direction target are cut short with a `stop` time and a 60 ms fade instead of being rejected | Auto | the Roblox-licensed libraries (ProSoundEffects, APM) mostly ship 1 to 5 s files; m3-spec 6.2 step 4 |
| 2026-12-11 | A31 | Rows marked `key` (own actions and match beats) take the oldest non-key voice when all 12 are busy; others are skipped | Auto | in a busy wave coin and attack sounds filled the pool and an upgrade went silent |
| 2026-12-11 | A32 | Two rows layer a second id (`layer`) and two repeat (`again`); place, upgrade, gate hit and boss arrival get their bright layer this way | Auto | art-direction 5.2 asks for layered sounds; phone speakers need the bright half (m3-spec 6.2) |
| 2026-12-11 | A33 | A killed oni keeps its model 0.2 s with `Dying` = true before removal | Auto | clients missed the Hp 0 change when the model was destroyed in the same frame; S8 builds the death effect on the same attribute |
| 2026-12-11 | A34 | Thumbstick, zoom range and orientation are set three ways: `default.project.json` (StarterPlayer, StarterGui), the place file, and `Controls.client.luau` at runtime | Auto | `rojo serve` synced the StarterPlayer properties but not StarterGui.ScreenOrientation; the runtime set is the one that always holds |
| 2026-12-11 | A35 | Toasts move to the Overlay layer in S1 (not S2) and keep the M2 y offsets in du (74 and 134), which land on the spec's 111 and 201 px at s 1.5 | Auto | the old 420 x 200 toast holder ran past the safe area on Phone-S, failing the S1 `offSafe` check |
| 2026-12-11 | A36 | Compact vote button is 150 x 56 du (card 150 x 106), not 150 x 50 | Auto | 50 du is 43 px on the Entry phone (s 0.857); 56 du keeps 44 px down to s 0.8 |
| 2026-12-11 | A37 | Hotbar level tag reads `Lv.1` at 13 du and the rarity word is 13 du (were `Level 1` 12 and 11) | Auto | on a touch tablet (s 0.88) they fell to 10.6 and 9.7 px, under the 11 px floor; `Lv.1` is the manage panel's form and fits beside the key cap |
| 2026-12-11 | A38 | Phone-N is `iphone_XR` and Entry is `samsung_galaxy_a06` from the simulator list | Auto | spec 8.1 says first preset with a cutout and first entry phone |
| 2026-12-11 | A39 | `TouchTapInWorld` positions are treated as viewport pixels and the GUI inset is taken off before use | Auto | measured in Studio: a tap that activated a hotbar card reported a y inside the card only in viewport space |
| 2026-12-11 | A40 | PLACE labels live in `Placement.SHORT` in `src/shared/Placement.luau`, not a new `Strings.luau` | Auto | the refusal codes and their long texts are already there; one table per code |
| 2026-12-11 | A41 | PLACE stays tappable when the spot is bad and answers with the refusal toast | Auto | T7 expects a toast on a tap with 0 coins; a dead button would say nothing |
| 2026-12-11 | A42 | The stick mode is set only by `StarterPlayer.DevTouchMovementMode` | Auto | a LocalScript gets 'Insufficient permissions' setting it on the player |
| 2026-12-11 | A43 | Compact manage panel buttons are 96 x 56 du in one row (UP, TARGET, SELL), not 150 x 50 | Auto | three 150 du buttons do not fit a 320 du panel; 56 du keeps 44 px at s 0.8 |
| 2026-12-11 | A44 | Compact results: 700 x 316 du, buttons bottom centre, a dim behind the card | Auto | 330 du overflowed a 297 px phone during the pop; bottom right and left are the thumb reserves; without a dim, taps fell through to the hotbar |
| 2026-12-11 | A45 | Compact Settings is a full-height sheet in the column between the thumb reserves | Auto | the stock stick and jump button draw over our layers, so rows in a reserve could not be tapped |
| 2026-12-11 | A46 | Settings is `src/client/Settings.client.luau` plus `src/client/Prefs.luau` (not `src/ui/panels/`) | Auto | the M2 panels are still built inside their scripts; one move for all panels belongs with the M4 lobby |
| 2026-12-11 | A47 | System button: compact at the right end of the top bar strip (52 du), regular at the top right of the Hud layer (46 du = 69 px) | Auto | the strip is 58 px tall, too short for a 69 px button |
| 2026-12-12 | A48 | S5 and S6 built as one slice and one commit | Auto | the gates, pads and shrine hut had to move into MapArt with the ground; splitting would have left a half-art map for one commit |
| 2026-12-12 | A49 | Saturation 0 and ExposureCompensation -0.12 in `LightingData` (art-direction said 0.22 and 0.15) | Auto | gap.py: 0.15 gave lum 0.606 (cap 0.574); the grass alone reaches sat 0.46, so any added saturation fails sat_mean |
| 2026-12-12 | A50 | Cliff blocks alternate blue-grey 112, 122, 148 and grey 122, 126, 140, tops 100, 104, 118 (art-direction: rock 122, 144, 184) | Auto | all blue-grey made sky_frac 0.73 (band to 0.693), all grey 0.42 (band from 0.472); the mix scores 0.52. Boulders keep the art-direction rock colours |
| 2026-12-12 | A51 | `LightingStyle` Realistic and `PrioritizeLightingQuality` set in `default.project.json` under Lighting | Auto | game scripts cannot set them; Rojo writes them into the built place and the Edit DataModel accepts them from the MCP, so no owner clicks are needed |
| 2026-12-12 | A52 | Gate front (sloped bases, banners, lanterns) faces the oni; the HP bar part keeps the name `Standing.Wall` (now the lintel beam) | Auto | Gates.client and the M2 checks find the gate by that name |
| 2026-12-12 | A53 | Gate bases, towers and doors collide with the hero only while standing; a broken gate collides with nothing | Auto | the hero walks round a standing gate on the grass; rubble must not trap anyone |
| 2026-12-12 | A54 | Map parts 851, under the 1,180 plan | Auto | recipes came out smaller (9 fence runs, 37 cliff blocks); room left for S9 effects and the grass caps idea |
| 2026-12-12 | A55 | Ninja shoulder pads take the element colour (were the dark trim) | Auto | V9: at phone size the sash and band are 1 to 2 px; the pads are the only patch big enough to name the element from the match camera |
| 2026-12-12 | A56 | Oni clubs and the boss kanabo are held raised, head up, tilted out from the face | Auto | held low at oni scale the club heads sank into the ground; held straight they crossed the boss's face from the front |
| 2026-12-12 | A57 | `noFace` looks clear the dynamic head's `TextureID` and remove its `FaceControls` as well as any face Decal | Auto | the Async rig gives a MeshPart head with the face in its texture, so the stock face showed under the Neon oni eyes |
| 2026-12-12 | A58 | Sway runs on the client only, skips pieces over 120 studs from the camera, and offsets each piece's phase by its position | Auto | no server cost, nothing replicates; a row of oni does not wave in step |
| 2026-12-12 | A59 | V9 judged on a Desk-HD capture scaled to 667 x 375 | Auto | `screen_capture` on the Phone-S device returns a 224 x 126 thumbnail. The 3D view keeps the same vertical field of view on every screen, so the scaled frame shows characters at phone pixel size |
| 2026-12-12 | A60 | Ninja weapons are placed to break the outline: twin kunai up and out from the hands, open fan over the right shoulder, bo staff upright from ground to above the head, naginata over the back (kept) | Auto | V8 silhouette test at 64 px: Fire, Wind and Earth were the same shape when the kunai hung down, the fan sat at the feet and the staff lay across the back |
| 2026-12-12 | A61 | T1 is re-captured with the owed visual checks after S9, not right after S7 | Auto | S8 effects and S9 set pieces change the same frames; one capture round instead of two |
| 2026-12-12 | A62 | Effects run on one client pool (`FxPool.luau`): 8 anchors with 6 idle emitters each, pooled Parts, 6 pooled ink slash Beams and up to 6 ground rings (3 on Low). Hits are capped at 12 per 0.5 s (6 on Low) | Auto | no Instance churn in a busy wave; X4 shows nothing left running |
| 2026-12-12 | A63 | The server keeps a dying oni or a sold unit for a short linger (`Config.DEATH_LINGER`, `SELL_LINGER`) with a `Dying`, `Leaked` or `Sold` attribute, then destroys it. Game logic drops it at once | Auto | the client needs the model to play the death and sell beats; checks and targeting must not see it |
| 2026-12-12 | A64 | The unit ring is a SurfaceGui on the existing Ring part (now invisible but still the tap target), drawn on the client | Auto | a ring stroke that is crisp at every zoom, and the place flash can fade it in at 300 to 500 ms |
| 2026-12-12 | A65 | X2 is measured by sampling every frame at `timeScale` 0.2 instead of 7 captures per effect | Auto | a frozen capture cannot be timed to the ms through MCP; the samples give the exact layer values at each mark |
| 2026-12-12 | A66 | World set pieces live in a new `FxWorld.client.luau` (portal, spawn, boss preview and arrival, shrine, chevrons); gate effects stay in `Gates.client`, the boss death with the other deaths in `Fx.client` | Auto | keeps each script on one subject; the spec's file list named Fx, Gates and Banners, and Banners has no world effect left |
| 2026-12-12 | A67 | Gate break plays doors, banners, dust and splinters; no roof ridge tilt | Auto | the server swaps the whole standing gate to rubble in one frame, so a lone tilting ridge floats |
| 2026-12-12 | A68 | Boss arrival smoke is a pale purple (200, 175, 225 to 110, 80, 140) ring pushed outward, not the death-puff colour | Auto | the dark purple disappears against the portal's scorch disc (seen in Studio) |
| 2026-12-12 | A69 | Gate hit effects run at most once per gate every 0.25 s; the door shake is skipped with Reduce motion | Auto | oni hit a gate many times a second; one flash per beat is enough and keeps the pool free |
| 2026-12-12 | A70 | Oni (faceless looks) get a classic `Head` mesh on a Part of the same size instead of the dynamic head; units keep theirs | Auto | the dynamic head is 1,800 triangles plus a WrapTarget and FaceControls; with 60 oni the stress scene broke the 500k triangle cap. Oni already blank the face and wear Neon eyes. Not in the 7.4 list, which has no triangle fix short of the oni cap |
| 2026-12-12 | A71 | F2 on this PC uses the 7.3 baseline rule for `dtP95` (1.5 x the empty map) and keeps the 50 ms ceiling for `dtMax` | Auto | the empty art map already reads `dtP95` 17.9 in Studio at 60 FPS, so 16.7 can never pass here; single spikes are compared with the absolute 50 ms |
| 2026-12-12 | A72 | Oni bars: only the 20 nearest the camera are enabled, bosses always (`Config.PERF.maxOniBars`) | Auto | 7.4 fix 4; 60 bars were about a third of the stress scene's draw calls |
| 2026-12-12 | A73 | Catalog shortlist captures: one image per look and view (front, back, match angle) with all candidate sets side by side, not one image per candidate | Auto | 18 images in place of about 200; each still shows every candidate next to the Part-only look at the same angle |
| 2026-12-12 | A74 | Effect runners that hold pooled parts (shuriken and coin arcs, `FxPool` jobs) run on `Heartbeat`, not `RenderStepped` | Auto | `RenderStepped` stops while the window is minimized (seen in Studio), so arcs and jobs never end and pools grow without bound. `Heartbeat` keeps running, and an anchored part moved there still shows on the next frame |
| 2026-12-12 | A75 | Hits batches carry at most `Config.FX_BATCH.maxHits` (24) entries, strong hits first then the newest (`Match/HitBatch.luau`); the client gives a damage number only to the last `Ui.maxHitNumbers()` entries | Auto | m3 review M1: a 0.1 s batch at a 60 oni pile held 40+ hits and the client built and destroyed most of their numbers in the same frame |
| 2026-12-12 | A76 | Damage and gold numbers are fixed pools of slots (12 or 8, and 8) animated by `FxPool.run`: no Part, BillboardGui or Tween per hit or kill | Auto | m3 review M1, M2; the spec 7.2 row "instances created per second under 30" |
| 2026-12-12 | A77 | At most `Config.PERF.fullDeathsPerTenth` (6) oni deaths each 0.1 s get the flash, smoke and shrink; the rest, and all deaths in Low detail, only fade | Auto | m3 review M2: a splash clearing 20 oni ran 20 `Model:ScaleTo` calls a frame for 17 frames |
| 2026-12-12 | A78 | Banners and the results card follow `Ui.reducedMotion()` (session setting or Roblox setting); with it on, the results card fades in and out with no tilt, pop or stripe wipe | Auto | m3 review M3 |
| 2026-12-12 | A79 | Touch targets: 56 du where the compact scale can reach 0.8 (Settings, results close), 50 du for the regular manage panel buttons (touch floor 0.88) | Auto | m3 review M5: 52 x 0.8 = 41.6 px and 40 x 0.88 = 35 px |
| 2026-12-12 | A80 | Effect budgets and touch numbers live in `Config.PERF` and `Config.UI`; oni bar distance is 120 as spec 7.2 says (code had 140) | Auto | m3 review M6 |
| 2026-12-12 | A81 | Regular oni (gaki, kakeri, dozan) lose their cuffs and wraps; the boss keeps its full set | Auto | m3-spec 7.4 fix 2, m3 review H1: about 79 draw calls on a 60 oni scene, measured in S11 |
| 2026-12-12 | A82 | `Config.PERF.maxOniAlive` is by team size: 60, 60, 50, 45 (`Waves.oniCap()`); the spawner waits at the cap and every oni still spawns (F4) | Auto | m3-spec 7.4 fix 6, m3 review H1: three more player characters cost what 15 oni do. Gameplay change: a full team meets the wave 11 pile in a longer line instead of all at once |
| 2026-12-12 | A83 | Low detail starts on for every touch device (was compact touch only) | Auto | m3-spec 7.4 fix 3; no cost on PC |
| 2026-12-12 | A84 | The 4 player draw call budget (600) is accepted as unmeasured until the Studio window can render; projected 590 to 650. If the run reads over 600, the next saving is unit marks by distance (28 marks cost about 97 calls), then the 900 cap holds as the pass line for M3 | Auto | m3 review H1: render stats need a visible window; the triangle cap (500k) is projected met at 430k to 470k |
| 2026-12-12 | A85 | The scene entry modules are `Match/Start.luau` and `Lobby/Start.luau`, not `Init.luau` as m4-spec 3.2 says | Auto | Rojo reads `init.luau` as the folder's own script and matches the name without case on Windows: `Match/Init.luau` turned the Match folder into a ModuleScript |
| 2026-12-12 | A86 | `Guard` (now `Core/Guard`) asks `Guard.roster.userId` and `Guard.roster.has` who a caller is; `Match/Guard` points them at the match roster | Auto | m4-spec 3.2: Core never requires Match. Same checks as before |
| 2026-12-12 | A87 | Test R7 asserts Level 4 with 135 XP after +180 then +405, not the spec's 35 | Auto | m4-spec 7.2's own curve: 585 total XP less 450 (100 + 150 + 200) for Level 4 leaves 135. The spec line is an arithmetic slip; the curve and its table are kept |
| 2026-12-12 | A88 | In M4 the squad is the four starters in Config.HOTBAR order; the hotbar keeps its units and shows each saved Level | Auto | m4-spec 7.6 reads the loadout from the profile, and there is no roster editing until M5. The server still checks every placement against the saved squad (R15) |
| 2026-12-12 | A89 | wavesCleared counts waves whose bonus was paid, and a win counts all 12 | Auto | m4-spec 7.1 names wavesCleared but not its source. The bonus is paid exactly once per finished wave, so it is the server's own record; the last wave ends the match instead of paying a bonus |
| 2026-12-12 | A90 | A scene's UI is its own ScreenGui per layer (`Ui.layer(name, "Match")`), enabled only while the player's `Scene` is that scene | Auto | m4-spec 3.4 asks each client script to hide its HUD when its scene stops. One switch on the layer does that for every match panel at once, with the same DisplayOrder, and needs no stop function in each script. Match input handlers also check the scene |
| 2026-12-12 | A91 | The match roster holds only players whose `Scene` is Match; the match's Heartbeat does nothing while the roster is empty | Auto | With the lobby as the Dev start scene, a match must not run its vote timer and waves with nobody in it |
| 2026-12-12 | A92 | Guard takes a sized string type, `string64`; PartyAnswer's party id uses it | Auto | Guard caps strings at 32 characters (M2) and a GUID is 36. The cap stays 32 everywhere else |
| 2026-12-12 | A93 | A refused gate entry (full, friends only, leaving) is said once and does not retry until the player steps out of the ring | Auto | m4-spec 4.4 gives the refusal toast and pill shake but not the repeat. Retrying every 0.2 s would spam toasts while the player stands there |
| 2026-12-12 | A94 | The Mission screen's empty flag opens our invite sheet (players in this lobby, plus INVITE FRIENDS for Roblox's prompt), and the leader gets a privacy button under WHO | Auto | ui-system 4.13 says the empty flag opens Roblox's prompt; m4-spec 5.2 describes the sheet with both. The spec is newer and covers both cases. 5.5 has PartySetPrivacy but no control for it on the screen |
| 2026-12-12 | A95 | PartyState carries `departIn` (seconds left) instead of the server clock time, and players carry a `PartyId` attribute | Auto | The client has no copy of the server's mock clock, so it counts down from receipt. The invite sheet lists players with no `PartyId`, as 5.2 asks |
| 2026-12-12 | A96 | Mock travel keeps the one `Save.main` and releases then reloads the profile, instead of loading through a second `otherServer()` instance | Auto | Every match and lobby module reads `Save.of`, which is `Save.main`. A second instance would leave the players still in the lobby on the old one. The release write and the new lock id (T1) still run for real |
| 2026-12-12 | A97 | The return hint also carries `map` and `diff`. A re-formed party is flagged `reformed` in PartyState: the Mission screen stays shut, DEPLOY stays up and opens it | Auto | 9.5 asks for the same map and difficulty but its hint lists neither; it also says the screen is not opened and "Press DEPLOY to go again" |
| 2026-12-12 | A98 | Results grant to every roster entry with a loaded profile, so a lobby bot that travelled gets its own reward | Auto | T3 "both get their own reward". M2 test bots have no profile and are skipped as before |
| 2026-12-12 | A99 | The 9.1 step 7 gather holds the start vote (`Waves.hold`) until every ticket member has arrived and loaded, or 20 s; A6 settles the difficulty before the vote opens, then `TeamSize` is set | Auto | Enemy factors read the difficulty at spawn, so A6 has to land first |
| 2026-12-12 | A100 | Gate zone dwell runs on `Clock.clock()` (fractional), cooldowns stay on `Clock.now()` | Auto | `Clock.now()` is `os.time()`, whole seconds, so the 0.6 s dwell landed between 0 and 1.2 s. L2 and L3 were flaky from S8 and failed once the suite took longer |
| 2026-12-12 | A101 | Real travel uses `TeleportOptions.ReservedServerId` = a fresh GUID (checked: the installed Studio has it; `ReserveServerAsync` is deprecated). Bots never teleport; `Travel.toLobby` is a plain `TeleportAsync` with the hint as teleport data | Auto | m4-spec 1 Gaps asked S13 to check which API exists |
| 2026-12-12 | A102 | Two client calls to `TeleportService` live outside Core: `SetTeleportGui` in CurtainCtl and `GetArrivingTeleportGui` in the first-frame curtain | Auto | Both are client-only APIs that S13 names by file. The 6.5 grep rule covers server use; the server side stays inside Core |
| 2026-12-12 | A103 | Arriving by teleport, the first-frame curtain skips its beat and shows the seal at once | Auto | The same picture was on screen as the teleport gui a moment before; replaying the slam would flicker |
| 2026-12-12 | A104 | One release per profile (`profile.releaseJob`): a second release, or any write asked for after it, waits on that same write. `Save:_leave` runs the beforeRelease hooks once and is the only way a profile ends; `closeAll` goes through it and waits until every profile's release has landed. A load that lands after `closeAll` started releases at once (review L9) | Auto | M4 review H1: `closeAll` could return while PlayerRemoving's releases were still in flight, and hooks could run after a release had started |
| 2026-12-12 | A105 | Friends are looked up once when wave 1 starts (`cur.friends`, spec 7.1); `Progression.grant` never yields, and refuses a profile whose release has started. The mock friend check yields 0.05 s by default (0.3 s in the H2 check) | Auto | M4 review H2: the grant read the profile, then yielded on web calls, so a leave or AGAIN in between could drop a reward the player was shown |
| 2026-12-12 | A106 | M1 check `units/A5 wheel` expects Kaen's damage times the saved Level factor | Auto | From M4 a win can level the squad's Kaen before the suite runs (any earlier check in the same Play session), and 7.6 scales damage by Level |
