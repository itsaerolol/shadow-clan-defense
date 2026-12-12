# Shadow Clan Defense: autonomous build plan

Started 2026-12-11. Goal: finish everything planned in `02-interview.md`, `04-aether-teardown.md` and `05-roadmap.md`, without the owner at the keyboard. The owner reviews when back; anything only they can do goes to `waiting-on-you.md`.

## 1. Who does what

| Role | Runs as | Owns | Never |
|---|---|---|---|
| Orchestrator | the main Claude Code session | this plan, `decisions.md`, `ideas.md` triage, starting and checking every other worker | edits `src/` |
| Designer | Agent on the **Fable** model, always working from references (owner's rule: all raw design is Fable + refs) | `docs/design/*.md`: game design, numbers, UI layouts, art direction, VFX and SFX specs | edits `src/` |
| Builder | one Claude Code session at a time, with the Roblox Studio MCP | `src/`, `places/dev.rbxlx`, `docs/testing.md`, commits | runs at the same time as another builder (one Studio, one Rojo sync) |
| Helpers | subagents a builder spawns (`lead`, `coder`, `Explore`) | slices of `src/` with no file overlap, given by the builder | touch Studio |
| Reviewer | Agent (Sonnet) after each milestone | a short findings list in `docs/reviews/` | edits |

Pipeline: the designer works one milestone ahead of the builder. While M(n) is built, M(n+1) is designed.

## 2. Loop for every milestone

1. **Design** (Fable + refs): `docs/design/m<n>-spec.md`. Gather references first (Aether frames, other Roblox and classic TD games, Roblox docs, Mobbin, real-world theme refs), list them in a References section, and cite them next to each major choice. Every number, every screen, every flow, acceptance tests, and the build split into slices of half a day or less.
2. **Orchestrator check**: the spec agrees with earlier decisions and the owner's standing rules (below). Conflicts go to `decisions.md`.
3. **Build**, slice by slice. For each slice:
   - Write code. `rojo build` must succeed.
   - Studio MCP: start Play, read Output (no new errors), run the automated checks (`docs/testing.md`), screen-capture the UI the slice changed.
   - Commit locally with a clear message.
   - Ideas found while building go to `ideas.md`, not into the slice.
4. **Accept**: run the milestone's acceptance tests through Studio MCP. Record results in `docs/testing.md`.
5. **Review** (Sonnet agent): bugs, server-authority holes, things that break the owner's rules. Fix what is real.
6. **Triage ideas**: adopt small ones that serve the goal into the next spec; park the rest.

## 3. Milestones

Re-scoped 2026-12-11 to the owner's latest direction: Aether-style bank income, hotbar deployment with a ghost, tap to manage, pads only for gates.

| # | Milestone | Main content | Accept (through Studio MCP) |
|---|---|---|---|
| M1 | First loop | done (`4a61294`, `5631cc8`) | done |
| M2 | Match depth and multiplayer | 4 element ninjas with the element wheel (1.5x / 0.75x); oni variety (grunt, runner, brute, element boss with a 10 s banner); 10+ waves with vote start and skip; gates in the path that oni must break, each with an upgrade/heal pad and a hidden rebuild pad; co-op scaling; server checks on every request; toasts | a full match won and lost; forged requests refused and logged; 2-player state checks (see `testing.md` for what Studio MCP can and cannot simulate) |
| M3 | Mobile and art direction | touch pass (44 px, safe areas, tap-to-place); one art direction (Fable) applied to map, units, oni, hero, lighting; VFX and SFX pass with Creator Store assets | full match by simulated touch at phone size; screenshots per screen; frame time stable |
| M4 | Lobby, party, progression | lobby with walk-in zone rings, party screen (1 to 4, map, difficulty), loading screen on every transition, teleport, results with coins and XP, DataStore with session locking, unit levels | lobby to match to lobby loop in Studio; save and reload with mocked DataStore; real teleport needs the owner (published place) |
| M5 | Roster and collection | recruit system (no paid gacha until the owner decides), units panel and loadout (our own layout, not Aether's), rarities, more units per element | recruit, equip, deploy a new unit in a match |
| M6 | Content | maps 2 and 3, difficulties, forge and equipment, defense-spot levels (ground, cover, tower) | each map winnable on each difficulty |
| M7 | Meta and social | clan level, permanent upgrades with prestige, daily rewards and quests, leaderboards, friend bonus, monetization scaffolding (passes, boosts, cosmetics) with placeholder product ids | systems work end to end with test ids |
| Ship | Release prep | publishing checklist, age rating, icons and thumbnails, analytics events | owner publishes |

## 4. Standing rules for every worker

- Build only what the plan and specs say. New ideas go to `ideas.md`.
- Never remove or re-add something the owner declined. Declined so far: art styles A to G, Blender models, picking up coins from the ground.
- Aether is the reference for pacing, flow and feel. Every asset, icon, layout, name and line of text is our own.
- Server owns state; client owns input, previews, UI, effects. Every remote is validated.
- All numbers live in `src/shared/Config.luau` (or data modules beside it).
- Touch first: 44 px targets, no precision gestures.
- Reasonable reversible choices are made and logged in `decisions.md`. Irreversible or outward-facing ones (publishing, spending Robux, uploading assets, creating keys, pushing to GitHub, monetization prices) wait in `waiting-on-you.md`.
- Commits are local only. No push until the owner sets up the remote.

## 5. Files

| File | Purpose |
|---|---|
| `docs/06-autonomous-plan.md` | this plan and its status table |
| `docs/decisions.md` | every choice made without the owner, with the reason |
| `docs/waiting-on-you.md` | what only the owner can do |
| `docs/ideas.md` | ideas from design and build, triaged each milestone |
| `docs/design/` | Fable specs |
| `docs/testing.md` | how to test through Studio MCP, and each milestone's results |
| `docs/reviews/` | reviewer findings |

## 6. Status

| Milestone | Design | Build | Accept | Review |
|---|---|---|---|---|
| M1 | done | done | done | n/a |
| M2 | done (`design/m2-spec.md`, `design/ui-system.md`) | done (S1 to S12) | 54 of 55 pass, A24 partial (no screenshots); 2-client checks pass via StudioTestService (`testing.md` 4) | done (`reviews/m2-review.md`): H1 and M1 to M4 fixed, cheap lows fixed (L1 to L7, part of L8), rest in `ideas.md`; M5 moves to M3 S11 (F6 pass: 60 oni, server heartbeat mean 1.5 ms). R1 to R5 added; full suite 93 of 93 |
| M3 | done (`design/m3-spec.md`, `design/art-direction.md`) | done (S1 to S13) | every section 8 id recorded in `testing.md`. Pass: T1 on 5 devices, X1 to X6, A1 to A5, F1 to F7 (art map stress 760 draw calls, 495k triangles, both under cap), V checks, suite 95 of 95. T19 and T20 pass as a game flow, real taps owed (window minimized); P4, P5 need real touch; catalog shortlist waits on the owner (`design/catalog-shortlist.md`) | done (`reviews/m3-review.md`): M1 to M6 fixed, cheap lows fixed (L1, L2, L4, L5, L7, L8; L6 MaxPlayers 4 in the place file), L3 and L9 in `ideas.md`. H1: 4 player stress with deaths run (server pass), 7.4 fixes 2, 3, 6 taken (A81 to A83), draw calls and triangles owed while the window is minimized (A84). M7: X4 and A4 rerun and pass, X1 and T2 marked partial, F1 partial (one hero). R2 to R4 added; full suite 103 of 103 |
| M4 | done (`design/m4-spec.md`) | done (S0 to S14; decisions A85 to A103) | every section 12 id recorded in `testing.md` ("M4 acceptance"). Pass: P1 to P19, L1 to L15, L17, T1 to T15, R1 to R15, R17, S13 places-at-0 refusal; full suite 197 of 197, Output clean. L2/L3 flake fixed (A100). Captures owed while the window is minimized: L16, T14, R16, the hold (numbers and structure pass). Owner: P20, T16, T17 after the 7 publishing steps; `Config.PLACES` at 0 until the ids arrive | done (`reviews/m4-review.md`): H1, H2, M3 fixed first (save safety), then M1 to M10 (A104 to A116; M10's saving pill and invite link built). Cheap lows fixed (L1, L5, L6, L7, L8, L9, most of L3); L2, L4 and the rest in `ideas.md` (A117). M11: T10 curtain half run by hand, T13, P16 and R5 now tested, late member covered; M9's leader-leaves case partial. R1 to R11 added (R11 with 20 visitors), R12 is the owner's; full suite 212 of 212 |
| M5 | done (`design/m5-spec.md`) | done (S1 to S12; decisions A118 to A134) | every section 13 id recorded in `testing.md` ("M5 acceptance", "M5 balance log"). Pass: C1 to C6, Q1 to Q23, N1 to N17, U1 to U19, F1 to F12, B1, B2, B5, B6, B7; full suite 292 of 292, Output clean. Open: B3 (Hinowa-led wins 20/20 but a gate breaks in wave 6) and B4 (Rare-led won 20/20 and 10/20; the rule is 15). No 10.4 dial fits, so units are untuned (A134). Captures owed while the viewport reads 1 x 1: V1 to V14 (numbers and beat times pass through the panel bridges), with the M3 and M4 captures | done (`reviews/m5-review.md`, `design/m5-balance-call.md`): H1 fixed first (`LoadoutSet` answers slots, the panel holds the reply and queues taps; A135), then M1 (`LoadoutGet`; A136). M2 by the balance call 2.1 (builds and sell refund in `M5Balance.luau` only, no `src/shared` change): `m5balance5` B3 5 of 5, B4 5 of 5, B5 pass (Kaen-led mean 25.4 s, Hinowa-led 26.7 s), full `m5balance` 5 of 5, `m5solo` 12 of 12. M3 counted statically (A137): 434k to 491k projected with 4 players, under 500k. All lows fixed (L1 to L7, A138); L8 rows marked partial (F2 to F6, V14). R1 to R6 and R10 added; R7 and R8 owed for a real viewport (the `stress` kit option is ready); R9 in `ideas.md`. Full suite 298 of 298 |
| M6 | done (`design/m6-spec.md`) | | | |
| M7 | done (`design/m7-spec.md`) | | | |
