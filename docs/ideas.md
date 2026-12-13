# Ideas backlog

Ideas from design and build. Builders and designers add here instead of building them. The orchestrator triages at each milestone boundary.

Status: **new**, **adopted (Mn)**, **parked**, **dropped**.

| Added | Idea | From | Status |
|---|---|---|---|
| 2026-12-11 | Wave banner and boss preview (Aether has none) | Aether teardown §10 | adopted (M2) |
| 2026-12-11 | Coin count-up and fly on rewards and quest claims | Aether teardown §10 | new |
| 2026-12-11 | Show a unit's range ring on hover or long-press before buying | M1 playtest: a badly placed unit lost a match | adopted (M2) |
| 2026-12-11 | Gate pad standing check uses the whole player list; a second player on the pad pays too | M1 code | new |
| 2026-12-11 | Balance: one L1 Kaen in the best bend spot kills 6 of 12 oni and wins with 4/10 base HP. Tune M2 wave and unit numbers with the `win` check | testing harness | adopted (M2 S12) |
| 2026-12-11 | Output shows `rbxassetid://203785492 ... Asset type does not match` 3 times at Play start. Not from `src/`; find the source (avatar or place) and silence it | testing harness | adopted (M2) |
| 2026-12-11 | Forged and refused requests are not logged yet (M2 acceptance asks for logging). Add one log line per refusal in the remote guard | testing harness | adopted (M2, spec §11.2) |
| 2026-12-11 | Scale `Config.SHOT_TIME` by `Config.DEV.timeScale` in `Towers` if fast checks ever drift from 1x results | testing harness | new |
| 2026-12-11 | Random boss element per match, with the wave 12 boss never the same as wave 6 (makes the banner a real decision and adds replay value) | M2 spec §18 | new |
| 2026-12-11 | A fifth target mode, "Weak", that prefers oni the unit is strong against (makes the wheel a skill, not a lucky match) | M2 spec §18 | new |
| 2026-12-11 | Auto skip toggle per player that counts as a standing yes (standard in Roblox tower defense [R16, R26]) | M2 spec §18 | new |
| 2026-12-11 | Oni that ignore gates (flyers or tunnellers) (stops "all units at the Outer Gate" from being the only plan) | M2 spec §18 | adopted (M6, Tobi) |
| 2026-12-11 | Oni with a gate specialty (a ram that deals triple gate damage) (gives Shizuku and target modes a clear job) | M2 spec §18 | adopted (M6, Kanabo) |
| 2026-12-11 | Gate traits bought at fortify level 3 and 5 (spikes that hurt attackers, a brazier that slows) (a late coin sink with a visible payoff) | M2 spec §18 | new |
| 2026-12-11 | Shrine repair as a rare, expensive pad (softens the all or nothing end, if playtests show it is needed) | M2 spec §18 | new |
| 2026-12-11 | Kick after many forged requests in a short time (cheap protection once the log proves it never hits fair players) | M2 spec §18 | new |
| 2026-12-11 | Coin gifting between teammates, with a cap (lets a veteran carry a new friend) | M2 spec §18 | new |
| 2026-12-11 | Ping wheel for co-op ("fortify here", "need Water") (co-op talk on touch screens with no typing) | M2 spec §18 | new |
| 2026-12-11 | Per-player damage and gate coin breakdown on the results screen (bragging rights, and it shows who paid for the gates) | M2 spec §18 | new |
| 2026-12-11 | Combo marks: a slowed oni takes 10% more from Earth, a burning oni spreads to Wind (rewards mixed teams beyond the wheel) | M2 spec §18 | new |
| 2026-12-11 | Balance script in `scripts/` that reads the shared data files and prints section 13's tables (retune in seconds after any number change) | M2 spec §18 | new |
| 2026-12-11 | Endless mode after wave 12 with HP x1.15 per wave (cheap extra content from the same wave director) | M2 spec §18 | new |
| 2026-12-11 | Wave preview strip: the next wave's element marks beside the wave counter during the break (lets players prepare without a wiki) | M2 spec §18 | new |
| 2026-12-11 | Early call bonus that grows with a streak (rewards confident teams, speeds up skilled runs) | M2 spec §18 | new |
| 2026-12-11 | Rejoin a match after a disconnect: store the reserved server id and ticket in the profile, offer "Return to mission" in the lobby for 5 minutes (the most common complaint in co-op games on phones) | M4 spec §16 | new |
| 2026-12-11 | Cross-server party finder: open parties in a MemoryStore sorted map, a "Join a party" list in the lobby, teleport to that lobby server (fills parties when the lobby you landed in is quiet [R20]) | M4 spec §16 | new |
| 2026-12-11 | Quick match: a MemoryStore queue per map and difficulty that groups solo players into fours (no waiting at a gate) | M4 spec §16 | new |
| 2026-12-11 | Private server support: keep parties inside the owner's VIP server (friend groups already pay for these [R12]) | M4 spec §16 | new |
| 2026-12-11 | Matchmaking by clan level, or a soft power cap per difficulty (the interview's open fairness item [R8]) | M4 spec §16 | new |
| 2026-12-11 | Soft shutdown: on a new release, teleport lobby players to a fresh server with the curtain up (updates without kicking anyone) | M4 spec §16 | new |
| 2026-12-11 | Lobby practice dummy that shows a unit's damage at its level and the element wheel (teaches the wheel before the first match) | M4 spec §16 | new |
| 2026-12-11 | Squad showcase: your four ninjas stand behind you on the gate marks while the party forms (party members see each other's units, like Aether's avatar row [R3], but with our units) | M4 spec §16 | new |
| 2026-12-11 | Gate banners show the party's element cover (which of the four the squads bring) (nudges mixed teams before departure) | M4 spec §16 | new |
| 2026-12-11 | Daily first-win bonus (double koban on the first win each day) (return reason before M7 quests. `quests.gift` already has the fields) | M4 spec §16 | new |
| 2026-12-11 | Per-unit mastery tracks past Level 25 with cosmetic rewards (long tail without more power) | M4 spec §16 | new |
| 2026-12-11 | Spectate a friend's match from the lobby (social pull, needs cross-server state) | M4 spec §16 | new |
| 2026-12-11 | Data dashboard checks: alert on `SaveState` failing counts and load kicks (finds data trouble before players report it [R17]) | M4 spec §16 | new |
| 2026-12-11 | Export and delete tooling for player data requests (the key pattern already supports it [R17]) | M4 spec §16 | new |
| 2026-12-11 | Welcome back gift after 7 days away, through `inbox` (cheap re-engagement, field exists) | M4 spec §16 | new |
| 2026-12-11 | Ready-check sound and haptic when the leader presses START (members on phones look away during forming) | M4 spec §16 | new |
| 2026-12-11 | Squad presets (the schema field exists, cap 5) with a name each (one tap between a solo squad and a co-op support squad) | M5 spec | new |
| 2026-12-11 | A wish: pick one Legendary, and the Legend Oath always gives that one (ends bad luck on a single ninja without touching the odds) | M5 spec | new |
| 2026-12-11 | Koban shop for copies of ninjas you already own, at a high fixed price (a sure path to stars for players who dislike chance. Also the policy's "direct path" if a paid route ever exists [R13]) | M5 spec | new |
| 2026-12-11 | Recruit milestones: a fixed gift at 10, 50, 100 calls (`recruit.pulls` is saved) (every call moves a second bar) | M5 spec | new |
| 2026-12-11 | First clear of Hard and Nightfall on each map grants a fixed Epic copy (ties collection to skill, not only to calls) | M5 spec | new |
| 2026-12-11 | Element duo bonus: two ninjas of one element in a squad give +5% to both (a reason to break "one of each") | M5 spec | new |
| 2026-12-11 | Squad power number on the Mission screen, with a soft suggestion per difficulty (answers "am I ready for Hard" before a lost match) | M5 spec | new |
| 2026-12-11 | Party cover line: "Your team has no Water" on the Mission screen (co-op squads plan together. Pairs with M4's gate banner idea) | M5 spec | new |
| 2026-12-11 | Tier 5 for Legendaries only, a late coin sink (gives the last waves of long modes something to buy) | M5 spec | new |
| 2026-12-11 | A sixth trait: pierce (a shot that passes through a line of oni) (rewards placing along straights. Needs line tests on the server) | M5 spec | new |
| 2026-12-11 | Gate support ninja: slows the damage a nearby gate takes (gates are our own feature. No reference game has one) | M5 spec | new |
| 2026-12-11 | Training dummy in the lobby that shows a ninja's traits live (teaches burn, chain and soak before a match. Pairs with M4's dummy idea) | M5 spec | new |
| 2026-12-11 | Ninja mastery: cosmetic trim earned at Level 25 with 5 stars (a long goal with no more power) | M5 spec | new |
| 2026-12-11 | Collection log rewards: koban for owning all of an element or all of a rarity (small goals inside the big one) | M5 spec | new |
| 2026-12-11 | Reveal history sheet from `recruit.log` (transparency. The data is already saved) | M5 spec | new |
| 2026-12-11 | Limited event scrolls with their own ninja (only with the shared counters kept, so nothing expires [R16]) | M5 spec | new |
| 2026-12-11 | Balance script in `scripts/` that prints 3.4 and 10.1 from the data files (retune in seconds. Same idea as M2's [R7]) | M5 spec | new |
| 2026-12-11 | Pad etiquette for co-op: when several players stand on one pad, the one with the most coins pays first (in M11 all four bots emptied their banks into one rebuild, 4,324 gate coins in total) | M2 S12 reference run | new |
| 2026-12-11 | "Strongest" as the default target for Kaen during a boss wave, or a one-tap "focus boss" (the spec says Strongest is the right play; new players will not find it) | M2 S12 | new |
| 2026-12-11 | Daily omen: one extra rotating omen on any map for bonus koban (a return reason from data that already exists) | M6 spec | new |
| 2026-12-11 | Leader picks one of three omens on Nightfall (player choice, the Anime Vanguards pattern [R21]) | M6 spec | new |
| 2026-12-11 | More omens: Horde (+20% oni), Lean Purse (wave bonuses halved), Thrice (an oni splits in two on death) (cheap variety from the same system) | M6 spec | new |
| 2026-12-11 | Challenge runs per map: one shrine point, or one element only (Kingdom Rush's Heroic and Iron modes [R17]. A badge per map) | M6 spec | new |
| 2026-12-11 | Salvage tab: break a gear piece for half its iron (needed only if the 40 cap ever bites) | M6 spec | new |
| 2026-12-11 | Third gear slot for trait pieces (burn time, slow strength) (depth for Epic and Legendary ninjas. Needs careful stun and slow limits) | M6 spec | new |
| 2026-12-11 | Set bonus for a matching Weapon and Charm (a small goal inside the forge) | M6 spec | new |
| 2026-12-11 | Posts with a map-specific tower look per element (more identity at Tier 4) | M6 spec | new |
| 2026-12-11 | Dusk lighting for Nightfall as a setting (mood, if the owner relaxes the day rule) | M6 spec | new |
| 2026-12-11 | Wave preview strip showing lanes on Ember Pass (tells a team which branch is next. Pairs with the parked M2 idea) | M6 spec | new |
| 2026-12-11 | A fourth map with a lane that changes mid-match (a bridge falls on wave 8) (Kingdom Rush swaps paths late [R15]) | M6 spec | new |
| 2026-12-11 | Oni that swim: they leave the walkway and cross water in a straight line (a Bamboo Marsh twist that makes the banks matter) | M6 spec | new |
| 2026-12-11 | Gate traits by map: reed spikes, basalt braziers (pairs with the parked gate traits idea) | M6 spec | new |
| 2026-12-11 | Material exchange: 5 Pine Cord for 1 Marsh Reed (unsticks a player who dislikes one map) | M6 spec | new |
| 2026-12-11 | Mastery marks on the Mission card for a no-leak win (a reason to replay a cleared cell) | M6 spec | new |
| 2026-12-11 | The balance script in `scripts/`, reading the shared data (already parked twice. Three maps make it worth more) | M6 spec | new |
| 2026-12-11 | Season track with a free row and a looks-only premium row (Aether's battle pass shape [R12], kept inside the fair-play rules. Needs a content calendar) | M7 spec | new |
| 2026-12-11 | Endless mode as the true home for uncapped Training, with its own board (gives deep ranks a place where no ceiling is the point [R3]) | M7 spec | new |
| 2026-12-11 | Mentor bonus: a veteran who wins with a player under Clan Level 5 earns a title track (rewards carrying, the best case of the War Banner) | M7 spec | new |
| 2026-12-11 | Best-time boards per map with team size classes and a server-side sanity floor (speed play, once anti-abuse has data) | M7 spec | new |
| 2026-12-11 | Squad presets (and the `presets` pass) (the field exists [R2 M5-19]) | M7 spec | new |
| 2026-12-11 | Team speed vote at x1.5 (and the `swift` pass) (comfort for farming. Needs a phone test) | M7 spec | new |
| 2026-12-11 | Per-ninja skins in `units.owned[uid].skin` (the field exists [R4]) | M7 spec | new |
| 2026-12-11 | Gift a boost charge to a teammate from the feed (a gift with no ticket [R15]) | M7 spec | new |
| 2026-12-11 | Clan Path chapter 2 with Nightfall and Oath goals (more free looks) | M7 spec | new |
| 2026-12-11 | Weekly omen Order: win with an extra omen for bonus Honor (pairs with M6's daily omen idea) | M7 spec | new |
| 2026-12-11 | Open Cloud tool to prune old weekly boards and to send mail (owner tooling) | M7 spec | new |
| 2026-12-11 | Limited-time looks rotation in the LOOKS tab, with no countdown pressure (fresh sinks for koban) | M7 spec | new |
| 2026-12-11 | "Clan stores" lobby prop that shows the server's lit boosts (a social nudge without a pop-up) | M7 spec | new |
| 2026-12-11 | Board of friends' Honor on the lobby wall as a world object (Ranks without opening a panel) | M7 spec | new |
| 2026-12-11 | Catch-up XP: +25% clan XP under level 10 when a teammate is over level 20 (closes the level gap between friends faster) | M7 spec | new |
| 2026-12-11 | Main.server.luau still holds rules (boss bar attributes, early call payout, Studio hooks); move them to Waves, Votes and Debug so Main only wires (review L8) | M2 review | new |
| 2026-12-11 | Publish BossWarnAt / BossWarnId as workspace attributes so late joiners see the boss banner and a Replay cancels it (review L8) | M2 review | new |
| 2026-12-11 | Cache each oni's world position once per frame and give idle towers a 0.1 s re-scan timer (review L9; measure with `stress` first) | M2 review | new |
| 2026-12-11 | Move the Studio spawn hook's boss base HP (1600) and name ("Gan") into Oni data (review L7) | M2 review | new |
| 2026-12-12 | Grass caps and moss strips on the cliff tops (Aether cliffs read green on top; would fix the last gap.py grass-band hue fail and the bare-block look) | M3 S5/S6 loop | new |
| 2026-12-12 | Darker, more varied boulder tones (two greys plus moss on more of them) so rocks do not read pale next to the cobble path | M3 S5/S6 loop | new |
| 2026-12-12 | Ninja (unit) heads: a classic head with a built-in face decal would save another 50k triangles in the stress scene, at the cost of the dynamic face look; only if a new rig detail tips the 500k cap | M3 S11 | new |
| 2026-12-12 | `stress` spawns at 4 a second, so its instance rate (154 a second) says nothing about a normal wave; add a `perf` window that starts after the spawner is done | M3 S11 | new |
| 2026-12-12 | Hit stars face the camera from Heartbeat, one frame behind an orbiting camera; a `BindToRenderStep` for the facing only, if anyone notices (review L3, accepted for now) | M3 review | new |
| 2026-12-12 | Give each pooled emitter anchor a fixed offset instead of moving it, if R5 ever shows a burst at the wrong oni when more than 8 fire in one frame (review L9; not seen in Studio) | M3 review | new |
| 2026-12-12 | R1 placement parity grid (client `Placement.check` against the server over `Config.PLACE.bounds`): both call the same function today, so it only guards a future split | M3 review | new |
| 2026-12-12 | Client-built oni models (the server sends type, element and position only): a normal wave replicates about 167 instances a second from oni rigs against a 30 a second budget; effects and UI make 0.6 | M3 review M7 | new |
| 2026-12-12 | Unit marks shown only for the nearest units, like oni bars, if the 4 player draw calls read over 600 (A84) | M3 review H1 | new |
| 2026-12-12 | Lobby build has no `UnitTemplates` (built by `Match/Towers.setup`), so NINJAS lite shows element discs there. Move the template builder (Looks table plus `Rig.trySpawn`) to Core so the Lobby place shows unit portraits | M4 S9 | new |
| 2026-12-12 | Save queue: a superseding job inherits the strongest kind, and the budget wait gives up when a checkpoint is queued, so the match-end checkpoint never waits for budget behind an autosave | M4 review L2 | new |
| 2026-12-12 | Settings: send a slider's final value 0.3 s after the last change, retry once on `RATE` or `NO_PROFILE`, keep `RATE` out of `Forged` for `SettingsSet` | M4 review L4 | new |
| 2026-12-12 | Return: a return-specific failure string instead of "Couldn't reach the mission", and the 90 s auto return tries once more if the teleport fails | M4 review L5 (one return per player is done, A117) | new |
| 2026-12-12 | Move Arrival's 0.1 s and 0.25 s polls to `Config.TRAVEL` | M4 review L3 | new |
| 2026-12-12 | `run save` twice in one Play session takes 45 s the second time instead of 12 (it passes); find what waits | M4 review fixes | new |
| 2026-12-12 | A tip line on the first boss warning: "Gan is Earth. Field a boss breaker before the big buy". Why: the old Hinowa order is what a new owner of a Legendary will do. They win, but lose a gate in wave 6. One line teaches it [BR1, BR3] | M5 balance call | new |
| 2026-12-12 | A second Rare-led test squad with Oroshi in place of Shizuku (all four Rares). Why: on paper it passes B4 48 of 48 even with the old Rare opening, because Wind is x1.5 on Gan and Oroshi's reach follows him. It would also put Oroshi in a real match for the first time (10.4's range risk is untested) | M5 balance call | new |
| 2026-12-12 | Watch Tsubute on Strongest. Why: Rare-led kills Homura about 3 s sooner than the reference on paper. Rail 2 only counts coins per point. If Rares start to outclass Kaen on bosses, the first dial is Tsubute's default target back to First, not its damage | M5 balance call | new |
| 2026-12-12 | Keep the rough simulation in `scripts/` as a pre-check. Why: it matched all 12 B2 leak waves and both B4 outcomes, and a what-if costs seconds where a real run costs 9 minutes | M5 balance call | new |
| 2026-12-12 | Report the lowest Outer Gate HP in wave 6 in the runner's summary. Why: a pass with 20 HP left and a pass with 250 look the same today. A margin number would show "on the line" before it fails | M5 balance call | new |
| 2026-12-12 | The runner places every unit by Outer Gate coverage. Why: nothing covers the Inner Gate, so any boss that breaks the Outer Gate walks free. A real player would not. One late step placed for the Inner Gate would make all builds less all-or-nothing (m2-spec 13.5, risk 2) | M5 balance call | new |
| 2026-12-12 | Let the runner set a target mode as a step. Why: the reference's Kaen stay on First and shoot Homura's escorts. m2-spec 13.3 says Strongest is the right play. B5 would then compare like with like | M5 balance call | new |
| 2026-12-12 | If a later map opens with a hard one-target wave before wave 6, revisit the 950 buy. Why: on this map Hinowa lands in wave 6 with the plain order. An earlier boss would make every Legendary a late buy, and then a price reshape might earn its place | M5 balance call | new |
| 2026-12-12 | Seed the balance runs (review R9): one RNG seed for oni element rolls and recruit-free match randomness, so B3 to B6 can be asserted on fixed seeds in one command. Why: `m5balance5` reads 5 live runs (about 35 minutes), which shows the spread but cannot be repeated exactly | M5 review | new |
| 2026-12-12 | A UiAudit mode that lays the HUD out at a given size without a real window (review R8). Why: at a 1 x 1 viewport `AbsoluteSize` is meaningless, so the 44 px floor for the hotbar, belt and Mission squad row waits for the Studio window every milestone | M5 review | new |
| 2026-12-12 | Unit marks by distance (A84 next saving): only the nearest N unit marks draw, like the oni bar budget. The 4 player stress field reads 764 to 875 draw calls against a 600 budget (A148) | builder, R7 | new |
| 2026-12-12 | Spread overlapping oni bars in a pile (or merge same-element bars into one with a count) | With every bar shown, 60 oni at one gate stack their bars | new |
| 2026-12-12 | Move `client/core/Audio.luau` from `Sound` and `SoundGroup` to AudioPlayer, Wire and AudioEmitter. Why: Roblox now recommends the modular Audio API. `Sound` is not deprecated, so it is its own task, not part of v1 | v1 sound pass | new |
- Co-op gate pooling: a "chip in" button on the gate panel, so teammates can share a price again (see A167).
