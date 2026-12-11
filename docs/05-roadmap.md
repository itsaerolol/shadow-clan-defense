# Shadow Clan Defense: development roadmap

Status: approved 2026-12-11 (all five decisions as recommended). D2 was later reversed by the owner (hotbar deployment, pads only for gates); M2 onward is re-scoped in `06-autonomous-plan.md`, which now drives the work.
Labels: **[Decision]** needs the owner. **[Assumption]** stated, not verified.

## 1. What exists today (inspected 2026-12-11)

| Thing | Where | Runs in Roblox Studio? |
|---|---|---|
| Kingshot ad teardown (mechanics, juice timings, economy) | `docs/01-teardown.md`, `docs/ref-sheets/` | No. Design reference |
| Phase 2 design decisions | `docs/02-interview.md` | No. Design notes |
| Ninja loss rule simulation (4 rules, D chosen) | `docs/ninja-loss-rules.html` | No. Browser mockup |
| Art options A to G (Blender renders, .blend, scripts) | `art/style-ab/`, `docs/03-art-options.md` | No. Blender previews, placeholder primitives. Rejected by owner |
| Art comparison page with mock HUDs | `art/style-compare/` | No. Browser mockup |
| Aether teardown (UI, flow, VFX timings) | `docs/04-aether-teardown.md`, `docs/aether/` | No. Reference. Audio missing |
| Aether-match art loop | `art/aether-match/` (in progress) | No. Blender + HTML |
| Luau code, place files, Rojo project | none | Nothing exists |
| Git repo | none (Git 2.55 is installed) | n/a |
| Roblox Studio | not found in the default install folders | **[Assumption]** not installed yet |
| Rojo, Rokit, StyLua, Selene | none on PATH | n/a |

Summary: **nothing runs in Roblox yet.** Everything so far is design, reference and look development.

## 2. Workflow: Rojo (recommended)

| | Studio Script Sync (official, full release June 2026) | Rojo 7.7.1 |
|---|---|---|
| Direction | Two-way: Studio edits and disk edits mirror each other | Disk to Studio. `rojo syncback` can pull a place into files |
| Who defines structure | The place file | `default.project.json` in the repo |
| Needs Studio open to build | Yes | No. `rojo build` makes a place file from the repo |
| Repeatable builds, CI | Weak | Strong |
| Agents editing files without Studio | Works only while a Studio session syncs | Works always |
| Setup cost | Lowest (built in) | CLI + Studio plugin + project file |
| Risk | Conflicts when two editors touch one script | Studio edits to synced scripts get overwritten |

**Pick: Rojo.** Agent swarms write the code, so the repo must be the single source of truth and must build without a human clicking in Studio. Script Sync is the better fit if you were coding by hand in Studio.

**[Decision D1]** Confirm Rojo.

### Source of truth per folder

| Repo path | Roblox location | Owner |
|---|---|---|
| `src/shared/` | `ReplicatedStorage.Shared` | Repo (Rojo) |
| `src/server/` | `ServerScriptService.Server` | Repo (Rojo) |
| `src/client/` | `StarterPlayer.StarterPlayerScripts.Client` | Repo (Rojo) |
| `src/ui/` (native UI built in code) | required by client | Repo (Rojo) |
| Workspace: map graybox, pads, paths, lighting | `places/dev.rbxlx` | Studio. Saved as XML and committed |
| Meshes and textures | uploaded assets, ids in `src/shared/Assets.luau` | Blender sources in `art/`, ids in repo |

Rule: never edit a Rojo-owned script in Studio. Map parts are edited only in Studio.

Starting stack: plain Luau ModuleScripts, native Roblox UI built in code, RemoteEvents. React Luau later, only once HUD and menus share enough state and components to pay for it (likely M4).

## 3. Milestones and acceptance tests

### M0. Setup

- Install Studio, Rokit, Rojo 7.7.1 (pinned in `rokit.toml`), the Rojo Studio plugin. Git init with `.gitignore` (excludes `ref/*.mp4`, `*.blend1`, `__pycache__`).
- Smoke test: `src/server/Hello.server.luau` prints a version string and sets an attribute on Workspace.

**Accept:** Run in Studio, see the print. Change the string on disk, Rojo syncs, run again, see the new string. One commit.

### M1. First playable loop (solo, graybox)

- One lane on Studio parts. Enemies follow waypoint parts (server-moved, CFrame lerp, no physics).
- One currency (clan coins), one tower type (ninja post), one wave, base HP.
- Hero walks onto a build pad and pays (our core mechanic, from the teardown). See D2.
- Enemy that reaches the gate damages the base. All dead means win, base at 0 means loss. Simple end screen.

**Accept:** In Play Solo: build a tower, watch it hit an enemy (damage number shows), let one enemy through and see base HP drop, reach a clear WIN and, on a second run with no towers, a clear LOSS.

### M2. Match depth and multiplayer

- 3+ waves with a vote-to-start and a skip vote, one meaningful upgrade (tier 2 tower), basic HUD (base HP, wave, timer, coins, toasts).
- Server owns waves, pads, placement, damage, coins, results. Client owns input, previews, UI, effects.
- Remotes: `RequestBuild(padId)`, `RequestUpgrade(padId)`, `VoteStart()`, `VoteSkip()`. The server checks pad state, cost, distance and cooldown. State replicates through attributes on pads, the match folder and players.

**Accept:** Studio Test, 1 server + 2 clients. Both see the same wave, base HP, towers and enemies. An unaffordable build is refused with a toast. A forged remote (wrong pad, too far away, no coins) is refused and logged. Winning or losing ends the match for both.

### M3. Mobile and one art direction

- Touch: thumbstick hero movement (default Roblox), pad interaction by walking in (no precision taps), HUD buttons 44 px or larger, safe areas respected.
- One art direction applied to the lane, one tower, one enemy, the hero. No full asset pass yet.

**Accept:** Studio Device Emulator on a small phone (for example iPhone SE size) plus one real phone through the Roblox app: play a full match by touch only, all HUD text readable, no control under a notch or a thumb. Frame rate stable on the phone.

### M4. Lobby, party, progression

- Lobby place with walk-in zone rings, party screen (1 to 4, map, difficulty), teleport to the match place, results with coins and XP, DataStore save with session locking.
- Loading screen used for every transition.

**Accept:** Two accounts party up in the lobby, teleport together, finish a match, return, and both see saved coins and XP after rejoining.

### Later (not in the first playable)

Summoning, monetization, large roster, forge, maps 2 and 3, prestige, leaderboards. These follow the staged release already agreed (M2/M3 in `docs/02-interview.md` map onto the later part of this list).

## 4. Art track: closing the gap to Aether's look

The owner rejected A to G because they do not look like Aether. The bridge is a measured loop:

1. Pick reference frames (Aether gameplay and menus).
2. Render a candidate. Score it with `art/aether-match/gap.py` (luminance, saturation, hue histogram, sky and grass share, edge density, clipping) against the reference band.
3. Review side by side, list the top visual gaps (camera, proportions, palette, lighting, materials, UI, type, VFX), fix the top 3, re-render.
4. Stop when every axis is inside the band and no gap is worse than minor.

Stage 1 runs in Blender now (`art/aether-match/`). Stage 2 moves the same loop into Roblox Studio at M3: Future lighting, real R15 avatars and native UI render exactly as players will see them, which Blender only approximates. Same `gap.py`, screenshots from Studio.

Boundary: match the look family (Roblox avatars, bright daytime, saturated stylized world, dark panels with slanted coloured headers, chunky stroked type). Keep every asset, icon, logo, map layout and line of text our own.

## 5. Decisions (all approved 2026-12-11)

| Id | Decision | My recommendation |
|---|---|---|
| D1 | Rojo or Script Sync | Rojo |
| D2 | How towers get built: walk onto fixed pads (our core loop) or Aether-style hotbar placement anywhere | Pads. It is our identity, simpler to validate on the server, and easier by touch |
| D3 | Screen orientation | Landscape, the Roblox default and how Aether plays. Our previews were portrait because the Kingshot ad was |
| D4 | Does this roadmap replace the old phases 3 to 6? | Yes for phase 5 (the Studio graybox replaces the HTML prototype). Fold phase 3 (diagrams) and phase 4 (gap analysis) into M2 docs. Phase 6 is this document |
| D5 | Art direction | Wait for the Aether-match loop result |
| D6 | Git hosting | Private GitHub repo. Reference videos (1.5 GB) stay out of Git |

## 6. Assumptions

- Studio is not installed (not found in the usual folders).
- Single dev place to start; lobby and match become separate places at M4.
- Server-moved enemies (no Humanoids) to keep many enemies cheap.
- 44 px touch minimum follows Apple and Roblox mobile guidance; confirm in the emulator.

## 7. First three tasks, in order

1. **You:** install Roblox Studio, sign in, open a Baseplate, and save it once. Tell me when it opens.
2. **Me, after your go:** `git init`, `.gitignore`, install Rokit and Rojo 7.7.1, write `default.project.json` and the folder layout from section 2, install the Rojo plugin.
3. **Together:** the M0 smoke test. You click Connect in the Rojo plugin and Run. I edit the string on disk. You confirm the new print.
