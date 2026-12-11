# Shadow Clan Defense: M4 design spec (lobby, party, progression)

Written 2026-12-11 by the designer. Covers milestone M4 of `docs/06-autonomous-plan.md`.

Scope: lobby place, mission rings, party screen, loading curtain, travel between lobby and match with party data, results that grant koban and XP, persistent save, unit levels from XP, one Rojo repo that builds two places. Mock layers so all of it runs in Studio through the Studio MCP.

Not in scope: recruit, roster editing, forge, quests, clan perks, shop, leaderboards, more maps. Those are M5 to M7. Their save fields are designed here so the schema never breaks.

Reference ids like [R12] point to section 1. Every major choice cites what it is grounded in. Names, numbers and layouts are ours.

The look of every screen is owned by `docs/design/ui-system.md` (4.4 Results, 4.5 Lobby HUD and belt, 4.13 Mission, 4.14 Loading curtain). This spec owns rules, numbers, data, flows and server behaviour. Where both give a size, `ui-system.md` wins.

---

## 0. What changes from M3

| Today (after M2 and M3) | M4 |
|---|---|
| One place. Play drops you into a match | Two places: lobby and match. A dev place holds both for tests |
| Nothing is saved | One profile per player in a DataStore, session locked, versioned |
| Hotbar is the same 4 units for everyone, "Level 1" tag is fixed text [R11] | Hotbar comes from the saved squad. The tag shows the unit's saved level |
| Results show match coins earned | Results grant koban, clan XP and unit XP, and show level ups |
| Replay only | AGAIN (replay vote) or RETURN (back to the lobby) |
| Mid-match join allowed (M2 open question 4) | Match servers are reserved. Only ticket members get in |
| One difficulty | Normal, Hard, Nightfall, picked on the Mission screen |
| `Main.server.luau` starts a match | `Boot.server.luau` starts the lobby, the match, or both, by place role |

Owner rules kept: Aether is the reference for pacing and flow, every asset and layout is ours [R9]. Server owns state [R9]. All numbers live in `src/shared/` [R9]. Touch first, 44 px [R9]. No paid currency or prices [R9 A2]. Lobby uses the bottom belt, not a side grid [R9 A6].

---

## 1. References

How to read: Aether frames in rows R2 to R5 were opened for this spec. Roblox docs were read on 2026-12-11 from the public source of the Creator Docs (`github.com/Roblox/creator-docs`), which is the same text as the pages linked.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/04-aether-teardown.md` | Session flow (lobby, ring, party, loading, teleport card, match, results, back), loading used for every transition, start state 200 coins, rewards seen |
| R2 | `docs/aether/frames/v1a_0010_lobby_hud.jpg`, `v1b_0626_story_area_rings.jpg` | Walkable hub, floor rings with a world label above them ("Story / Story Area"), other players visible, HUD stays up while walking |
| R3 | `docs/aether/frames/v2_0031_party_select.jpg`, `v1b_0634_party_story_goblin.jpg` | Party screen content: mode list, map list with wave counts, preview, 3 difficulty tiles, reward tiles, START and CLOSE, 4 avatar slots with plus tiles, BACK, INVITE PLAYERS, JOIN PARTY |
| R4 | `docs/aether/frames/v2_0001_loading.jpg`, `docs/aether/v2-log.md` (loading rows) | Logo, "Loading..." with a ring, tip line. Shown about 1.3 s on first load, 1.8 s into the party scene, 4.5 s at match start including the grey Roblox teleport card |
| R5 | `docs/aether/frames/v2_0410_results_final.jpg`, `docs/aether/v2-log.md` (numbers section) | Win on Normal paid 600 coins and 100 EXP. Player bar went from LV.1 118/150 to LV.2 68/200. Unit rows "Lv. 0 > 3, +660 EXP (35%)" with a bar. EXIT asks "Return To Lobby?" first |
| R6 | `docs/design/ui-system.md` 4.4, 4.5, 4.13, 4.14, 7 | Our layouts for results, lobby HUD, belt, Mission screen, curtain. Kit API (`Ui.panel`, `Ui.curtain`, `Ui.pill`, `Ui.bar`). "A tile that is not built yet is not shown" |
| R7 | `docs/design/m2-spec.md` | Match states, votes, team size rule, Guard and refusal log, Debug bots, wave bonus, unit stats and in-match levels 1 to 4, remotes and attributes |
| R8 | `docs/02-interview.md` | Meta: clan level and unlocks, permanent upgrades with prestige, daily rewards and quests, party join with friend coin bonus, lobby hub, 1 to 4 players |
| R9 | `docs/06-autonomous-plan.md`, `docs/decisions.md`, `docs/05-roadmap.md` | M4 row and accept line, standing rules, A2 (no paid gacha), A6 (belt), D1 (Rojo), "lobby and match become separate places at M4" |
| R10 | `docs/testing.md`, `docs/waiting-on-you.md` | Studio MCP: solo Play only, one client, `execute_luau` on server and client, DevChecks bridge, fresh `require` cache per call. Owner items: publish, API access |
| R11 | `src/shared/Config.luau`, `src/server/Main.server.luau`, `src/client/Deploy.client.luau` (line 126, the "Level 1" tag) | What exists: one flat config, match boot in Main, hotbar card anatomy |

### Roblox platform docs

| Id | Source | What it informed |
|---|---|---|
| R12 | https://create.roblox.com/docs/projects/teleport | `TeleportAsync` is server only. Reserved server by a GUID in `TeleportOptions.ReservedServerId`. Teleport data is "visible to the client and unencrypted", do not pass secure data. Read it with `Player:GetJoinData()`. "Access Control for Places" with "Secure within universe only". `SetTeleportGui` (scripts inside do not run). Retry sample: 5 attempts, 1 s apart, 15 s on `Flooded`. `TeleportInitFailed`. **Teleports can be tested in Studio Test mode and through the Studio MCP**, with limits: same experience only, `PrivateServerId` and `JobId` empty in Test mode |
| R13 | https://create.roblox.com/docs/reference/engine/classes/TeleportService and `/TeleportOptions` | `ReserveServerAsync` and the party and place teleport methods are deprecated. `GetArrivingTeleportGui`, `GetLocalPlayerTeleportData` exist for the client |
| R14 | https://create.roblox.com/docs/reference/engine/classes/Player (`GetJoinData`, `IsFriendsWithAsync`) | Join data fields: `SourceGameId`, `SourcePlaceId`, `Members`, `TeleportData`, `LaunchData`. `TeleportData` is "only present if a server calls the teleport function". `IsFriendsWithAsync` yields and caches |
| R15 | https://create.roblox.com/docs/cloud-services/data-stores | Studio cannot reach data stores until "Enable Studio Access to API Services" is on in a published game. Studio then uses the same stores as the live game, so the docs say to use a separate test version |
| R16 | https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits | 4,194,304 characters per key. Key name 50 characters. Per key throughput: read 25 MB per minute, write 4 MB per minute. Server limits per minute: read 60 + players x 40, write 60 + players x 40. Experience limits: read 300 + users x 40, write 300 + users x 20. `UpdateAsync` uses both budgets. Queues hold 30 requests, then requests fail. `GetRequestBudgetForRequestType`. Storage 500 MB + 1 MB per lifetime user. Studio Run mode has its own lower static limits |
| R17 | https://create.roblox.com/docs/cloud-services/data-stores/best-practices | One data store, one key per player, static key pattern `User_{UserId}`. Keep a server copy, save on a period, on leave, on shutdown and at checkpoints. Save period shorter than the lock expiry. Stagger loops with a random offset. Retry with exponential backoff and jitter, in order per key. Prefer `UpdateAsync`. Fallback data must never overwrite real data |
| R18 | https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing | Roblox's own session locking design: the lock is written inside the same `UpdateAsync` that reads the key, the lock has an expiry, a server that loses the lock stops writing, the lock is released in the last write on leave or `BindToClose`. Autosave 180 s in the sample. Requests for one key are processed in order |
| R19 | https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching | Every write makes a version. Old versions last 30 days. `ListVersionsAsync`, `GetVersionAsync` can restore |
| R20 | https://create.roblox.com/docs/cloud-services/memory-stores | Sorted map, queue, hash map. Quota 64 KB + 1.2 KB per user. 1,000 + 120 per user request units per minute. Value limit 32 KB. Default expiry 45 days, use the shortest possible. Studio and production data are isolated |
| R21 | https://create.roblox.com/docs/cloud-services/cross-server-messaging and `/reference/engine/classes/MessagingService` | Topics. Message 1 kB. Sent per server 600 + 240 x players per minute. Best effort delivery |
| R22 | https://create.roblox.com/docs/reference/engine/classes/DataModel (`BindToClose`, `PrivateServerId`) | The server waits 30 seconds for bound functions at shutdown. `PrivateServerId` is set on reserved servers |
| R23 | https://create.roblox.com/docs/reference/engine/classes/SocialService | `CanSendGameInviteAsync` must be checked before `PromptGameInvite`. `ExperienceInviteOptions.LaunchData` carries a string to the invited player's join data |

### Libraries and community

| Id | Source | What it informed |
|---|---|---|
| R24 | ProfileStore docs and source, https://madstudioroblox.github.io/ProfileStore/ and `ProfileStore.luau` (Apache 2.0) | The pattern most Roblox games use. Constants in its source: autosave 300 s, conflict re-read 5 s then every 10 s, session steal after 40 s, assume a dead session after 630 s, start timeout 120 s. Uses MessagingService to ask the other server to let go. `Reconcile` fills new template fields. `.Mock` store for tests. A session that is taken over fires `OnSessionEnd` and must stop writing. Never start play without a profile |
| R25 | DevForum, "To what extent can exploiters modify TeleportData?" https://devforum.roblox.com/t/to-what-extent-can-exploiters-modify-teleportdata/2794032 and "Serverside method of getting player teleport data" https://devforum.roblox.com/t/serverside-method-of-getting-player-teleport-data/189687 (read through search summaries) | Server teleport data read with `GetJoinData` cannot be changed by the client. Check the source place. Still keep valuables in data stores |
| R26 | DevForum, "TeleportData not being received when teleporting to a reserved server" https://devforum.roblox.com/t/teleportdata-not-being-received-when-teleporting-to-a-reserved-server-of-the-same-place/2819813 (search summary) | Teleport data can arrive empty. The match server needs a safe path for a missing ticket |
| R27 | Rojo project format, https://rojo.space/docs/v7/project-format/ | `name`, `tree`, `servePort` (default 34872), `servePlaceIds` (guards against syncing into the wrong place), `$path`, `$className`, `$properties`. Any project file can be passed to `rojo build` and `rojo serve` |

### Gaps

- DevForum threads were read as search summaries only. Nothing in this spec depends on a detail that is not also in the Roblox docs.
- No footage of Aether's party with 2 or more players, a failed teleport, or a rejoin. Those flows are ours.
- Tower Defense Simulator's elevator lobbies are the genre norm for walk-in parties. No screenshot or page was fetched, so nothing here cites it.
- `TeleportOptions.ReservedServerId` is the method the current docs give [R12]. Older code uses `ReserveServerAsync` (now deprecated [R13]). The builder checks which one the installed Studio has in slice S13.
- Studio test teleports [R12] were not tried here. `docs/testing.md` says no real teleport in Studio. The mock path in section 9 is the one the acceptance tests use. The real path is checked once the owner publishes.

---

## 2. Names

| Thing | Name | Note |
|---|---|---|
| Lobby place | Crow Pine Hold | the clan's home above Crow Pine Pass |
| Walk-in ring | Mission Gate | 3 in the lobby |
| Party screen | Mission | `ui-system.md` 4.13 |
| Saved currency | koban | gold oval mark. `ui-system.md` 7.6 question 1 assumes two currencies [R6] |
| Match currency | coins | unchanged. Never saved |
| Account level | Clan Level | shown on the clan plate |
| Unit saved level | Level | the "Level N" on hotbar cards |
| Unit in-match level (M2, 1 to 4) | Tier | see 7.4. Button words UPGRADE, TARGET, SELL stay [R9 A5] |
| Difficulties | Normal, Hard, Nightfall | `ui-system.md` uses NIGHT as a placeholder [R6] |
| Party data sent with a teleport | ticket | |
| Saved player data | profile | |

---

## 3. Places and the repo

### 3.1 Three builds from one repo

| Build | Project file | Role | Holds | Used for |
|---|---|---|---|---|
| Dev | `default.project.json` | `Dev` | lobby code and match code together | all Studio MCP tests. This is today's `places/dev.rbxlx` workflow, unchanged for the builder |
| Lobby | `lobby.project.json` | `Lobby` | shared, core, lobby | the published start place |
| Match | `match.project.json` | `Match` | shared, core, match | the published second place, reserved servers only |

Why a dev place with both: Studio MCP runs one server and one client [R10], and a mock teleport needs both scenes in one server. Why separate published places: a match server must not carry lobby code or lobby players, and a reserved server per party is the platform's own pattern [R12].

Each project maps a one-line module to `ReplicatedStorage.PlaceRole` (`return "Dev"`, `"Lobby"` or `"Match"`). Code asks `Place.role()`. Place ids are not used to find the role, so a local build with `PlaceId` 0 still works.

### 3.2 Folder layout

| Repo path | Roblox location | In builds |
|---|---|---|
| `src/shared/` | `ReplicatedStorage.Shared` | all |
| `src/ui/` | `StarterPlayerScripts.UI` | all |
| `src/first/` | `ReplicatedFirst.First` | all. The first-frame curtain |
| `src/place/dev/`, `src/place/lobby/`, `src/place/match/` | `ReplicatedStorage.PlaceRole` (one file each) | one each |
| `src/client/core/` | `StarterPlayerScripts.Client.Core` | all. `Ui.luau` facade, `Scene.luau`, `ProfileView.luau`, `CurtainCtl.client.luau` |
| `src/client/match/` | `...Client.Match` | Dev, Match. Today's `Hud`, `Deploy`, `Fx` and M2's client files move here |
| `src/client/lobby/` | `...Client.Lobby` | Dev, Lobby |
| `src/server/Boot.server.luau` | `ServerScriptService.Server.Boot` | all. Replaces `Main.server.luau` |
| `src/server/Core/` | `...Server.Core` | all. `Place`, `Services`, `Scene`, `Guard`, `Save/`, `Profile/`, `Travel/`, mocks |
| `src/server/Match/` | `...Server.Match` | Dev, Match. Main's body becomes `Match/Init.luau` |
| `src/server/Lobby/` | `...Server.Lobby` | Dev, Lobby |
| `src/server/Dev/` | `...Server.Dev` | all. Studio gated as today [R10]. `Hello` and `Lookbook` move here |

Rules:

- `Core` never requires `Lobby` or `Match`. `Boot` requires `Lobby/Init` and `Match/Init` only if the folder exists.
- `Guard` moves from `Match/` to `Core/` because lobby remotes use it too. `Match/Guard.luau` stays as a one-line re-export so M2 code keeps working.
- The world is built by code (as `Match/Map.luau` does today [R11]). So `rojo build` output is a complete place. If M3 put any Studio-made parts in `places/dev.rbxlx`, export them to `assets/models/*.rbxm` and map them in all three projects. Nothing may live only in the dev place file.

### 3.3 Project file fields

| Field | `default` | `lobby` | `match` |
|---|---|---|---|
| `name` | ShadowClanDefense | ShadowClanLobby | ShadowClanMatch |
| `servePort` [R27] | 34872 | 34873 | 34874 |
| `servePlaceIds` [R27] | none | `[lobbyPlaceId]` once known | `[matchPlaceId]` once known |
| `Players.$properties` | none | `MaxPlayers` is set in Game Settings, not here | same |

Build commands (added to `docs/testing.md` by the builder):

```
rojo build default.project.json -o build/dev.rbxl
rojo build lobby.project.json   -o build/lobby.rbxl
rojo build match.project.json   -o build/match.rbxl
```

All three must succeed on every M4 slice.

### 3.4 Scenes

A scene is where a player is: `Lobby` or `Match`. The server sets the player attribute `Scene`.

| Build | Scene |
|---|---|
| Lobby | always `Lobby` |
| Match | always `Match` |
| Dev | starts at `Config.DEV.startScene` (default `Lobby`). Mock travel switches it |

Client scripts wrap their start in `Scene.when("Match", start, stop)` or `Scene.when("Lobby", start, stop)`. In the published places this runs once. In Dev it lets one client move between scenes with no rejoin. `stop` must hide that scene's HUD and disconnect its input.

In Dev the lobby world is built at x + 600 studs, outside the match map bounds (x -70 to 50, z -100 to 40 [R11]). The same offset is used in the Lobby build, so positions are the same everywhere.

---

## 4. Lobby: Crow Pine Hold

### 4.1 What Aether does and what we do

Aether: a large plaza, several glowing floor rings each with a floating label (Summon, Story, Raid, Endless, AFK), a 2x4 tile grid on the left, hotbar and currencies at the bottom [R1, R2]. Walking into a ring fades to a party scene.

Ours: a small courtyard with one kind of ring, the Mission Gate, three of them. The HUD is the belt from `ui-system.md` 4.5 [R6]. Walking into a ring opens the Mission screen over the dimmed lobby. No separate party scene, so no load.

### 4.2 Layout

All parts are code built from `src/shared/LobbyData.luau`. Materials, palette and lighting follow `docs/design/art-direction.md`. This spec fixes positions and sizes only. Positions are relative to the lobby origin, studs, Y up, north is -Z.

| Piece | Position | Size | Notes |
|---|---|---|---|
| Courtyard floor | (0, 0, 0) | disc, radius 60 | flat. No stairs or jumps needed anywhere, touch first [R9] |
| Spawn | (0, 0, 40) | 4 spawn points in a row, 6 apart | faces north, so the gates are the first thing seen |
| Mission Gate A | (-28, 0, -30) | ring radius 9 | torii frame behind it, banner above |
| Mission Gate B | (0, 0, -38) | ring radius 9 | centre, slightly further back |
| Mission Gate C | (28, 0, -30) | ring radius 9 | |
| Clan banner wall | (0, 0, -56) | 40 wide, 14 tall | carries the clan stroke mark. Backdrop only |
| Edge | radius 60 | low wall, 3 tall | invisible wall 40 tall above it. Nobody can fall off |

Distance from spawn to the nearest gate: about 70 studs, about 4.4 s at walk speed 16. Aether's hub is much larger [R2]. Ours is short because the lobby has one job in M4.

Lobby server size: 20 players (Game Settings). Three gates form up to 12 players at once, and DEPLOY parties need no gate (5.2).

### 4.3 Mission Gate

| Part | Detail |
|---|---|
| Ring | broken ink circle on the ground, built from 24 thin arc parts, radius 9, 0.2 tall. One gap of 30 degrees faces the spawn, as the way in |
| Standing marks | 4 flat stones inside the ring at radius 4.5, one per party slot. Members are placed on them |
| Banner | BillboardGui above the torii, 12 studs up, readable from the spawn. Line 1 "MISSION GATE". Line 2 is the party state |
| Trigger | the server checks every 0.2 s which characters have their root part inside the ring radius. No `Touched` events. Same idea as M2 pads [R7] |

Ring states, read by every client from attributes on the gate model (`State`, `Count`, `Max`, `MapName`, `Difficulty`, `Privacy`, `LeaderName`):

| State | Ring | Banner line 2 |
|---|---|---|
| `Empty` | paper white, calm | "Step in to lead a mission" |
| `Forming` | jade, slow pulse 1.2 s | "Aki's party  2/4  Hard" |
| `Forming`, friends only | steel, lock mark | "Aki's party  2/4  friends only" |
| `Full` | steel | "Full  4/4" |
| `Departing` | gold, fast pulse 0.4 s | "Departing" |

State is never colour alone: the banner text always says it.

### 4.4 Walking in

1. A character enters an `Empty` or joinable ring.
2. The client shows the zone prompt pill from `ui-system.md` 4.5 ("MISSION GATE" with a filling enso). The fill takes 0.6 s. Walking out cancels it. This stops a player who is running through from opening a screen by accident.
3. After 0.6 s inside, the server adds the player to the gate's party (creating it if empty, the player becomes leader), moves them to a free standing mark, sets `WalkSpeed` and `JumpHeight` to 0, and sends `PartyState`.
4. The client opens the Mission screen with the ink slash wipe (0.3 s) [R6].
5. LEAVE on the screen: the server removes the player, restores movement and places them 3 studs outside the ring gap, facing away. They cannot re-trigger for 1.5 s.

Refusals at step 3 show as a toast and the pill shakes: "Party is full", "Friends only", "This party is leaving".

### 4.5 Lobby HUD in M4

From `ui-system.md` 4.5 [R6]. M4 builds only what works.

| Element | M4 | Data |
|---|---|---|
| Clan plate | yes | player attributes `ClanLevel`, `ClanXp`, `ClanXpNeed`. Tap shows a tooltip "Clan Level 3. 120 / 250 XP". The Clan panel is M7 |
| Currency pill | yes, koban | player attribute `Koban`. No plus button until the Market exists |
| System button | yes | opens Settings from M3 |
| Orders tracker | no | M7 |
| DEPLOY | yes | fires `PartyCreate`. Opens the Mission screen with no walking (5.2) |
| Zone prompt | yes | 4.4 |
| Belt | one tile: NINJAS | see below |

Belt: built from a data list `Belt.TILES` with an `enabled` flag per tile, so later milestones flip a flag. The belt centres on however many tiles are on [R6]. In M4 only NINJAS is on.

**NINJAS in M4 (lite).** The full roster panel is M5. M4 needs one place in the lobby where a player sees what their XP did. The lite panel is `Narrow` size with the squad strip only: 5 slots, each filled slot shows the unit card with "Level N", and under it an XP bar with "80 / 150". Tapping a card shows the detail box from `ui-system.md` 4.6 with the damage chip at the unit's level. No grid, no filters, no ADD or BENCH button, because there is nothing to swap yet. M5 replaces the body and keeps the panel id.

---

## 5. Party

### 5.1 Model

A party lives on one lobby server. The server owns it.

```
Party = {
  id: string,            -- GUID
  gate: string?,         -- "A" | "B" | "C", or nil for a DEPLOY party
  leader: userId,
  members: { userId },   -- 1 to 4, join order, leader included
  ready: { [userId]: boolean },
  map: string,           -- Maps id
  difficulty: string,    -- Difficulties id
  privacy: "Open" | "Friends",
  state: "Forming" | "Departing" | "Traveling",
  invites: { [userId]: expiresAt },
}
```

| Rule | Value | Why |
|---|---|---|
| Size | 1 to 4 | [R8] |
| A player is in at most one party | | |
| Leader | first in. If the leader leaves, the longest waiting member leads | |
| Only the leader changes map, difficulty, privacy, kicks, starts | | Aether has one START for the party [R3] |
| Changing map or difficulty clears every member's ready | | nobody departs to something they did not agree to |
| Solo | START is live at once | |
| 2 to 4 | members press READY. START is live when every member is ready. The leader counts as ready | `ui-system.md` 4.13 button states [R6] |
| Idle leader | if all members are ready and the leader does nothing for 60 s, leadership passes to the first ready member, with a team toast | no idle player blocks others, same reason as M2's vote timer [R7] |
| Privacy default | `Open` for gate parties, `Friends` for DEPLOY parties | a gate is a public place. A menu party is private |
| Party ends | last member leaves, or travel succeeds | |

### 5.2 Ways in

| Way | Flow | Testable in Studio |
|---|---|---|
| Walk into an empty gate | become leader of a new gate party | yes |
| Walk into a forming gate | join if `Open`, or if `Friends` and the leader is your Roblox friend (`IsFriendsWithAsync` [R14]) | yes with bots, friend flag mocked |
| DEPLOY button | new party with no gate. You stay where you stand, movement locked. Others join only by invite | yes |
| Invite, same server | on the Mission screen tap an empty flag. A sheet lists players in this lobby who are not in a party, each with INVITE. The target gets an invite card (Overlay layer, 15 s): "Aki invites you. Crow Pine Pass, Hard" with JOIN and a close seal. JOIN moves them into the party (and onto the gate, if it has one) | yes with bots |
| Invite, Roblox friends | the same sheet has INVITE FRIENDS. It opens Roblox's own invite prompt with `LaunchData = "party:<partyId>"` after `CanSendGameInviteAsync` [R23]. A friend who joins through it lands in this server. On arrival the lobby reads `LaunchData` and puts them in the party if it still exists and has room | no. Needs a published place and a second account |

Aether has INVITE PLAYERS and JOIN PARTY buttons [R3]. We have no JOIN PARTY list in M4. Walking into a gate is our join.

Invites are limited to 1 per target per 10 s and 6 open invites per party. A player can turn invites off in Settings ("Party invites": Everyone, Friends, Nobody. Default Friends). Aether has a friends-only invite toggle [R1 section 5 settings list].

### 5.3 Maps and difficulties

New data files so M6 only adds rows.

`src/shared/Maps.luau`:

| Id | Name | Waves | Oni elements shown | Unlock |
|---|---|---|---|---|
| `crow_pine_pass` | Crow Pine Pass | 12 | Earth, Fire (the two boss elements [R7]) plus any element in its wave table | open from the start |

Only maps that exist are listed. No locked placeholder cards for maps that are not built. `ui-system.md` 4.13 shows two extra cards as an example of the layout [R6].

`src/shared/Difficulties.luau`:

| Id | Name | Oni HP (bosses too) | Oni speed | Reward factor | Unlock (per map) | Seal colour [R6] |
|---|---|---|---|---|---|---|
| `normal` | Normal | x1.0 | x1.0 | x1.0 | open | steel |
| `hard` | Hard | x1.6 | x1.0 | x1.5 | win Normal on this map | ember |
| `nightfall` | Nightfall | x2.4 | x1.1 | x2.25 | win Hard on this map | crimson |

Aether shows three difficulty tiles and a reward that changes with them [R3]. Our factors are a first pass. They sit on top of unit levels (7.2): a Level 10 squad deals 18% more, a Level 25 squad 48% more. M6 retunes them with the balance run. Gate HP, shrine HP, income and prices do not change with difficulty.

Unlock check: the **leader's** profile. A leader can bring friends who have not unlocked it. First-clear rewards go to each player who had not cleared it.

The Mission screen's "Spoils" tiles show the koban and clan XP of a full win at the selected difficulty for the viewing player, before the friend bonus. "Best" reads the viewing player's `progress.maps[map][difficulty].bestWave`.

### 5.4 Start

1. Leader presses START. Server checks: caller is leader, state `Forming`, everyone ready, every member has a loaded profile, map exists, leader has the difficulty unlocked, `Travel.available()`.
2. State `Departing` for 3 s. The Mission screen shows "Departing 3, 2, 1". The gate turns gold. Any member can cancel by pressing READY off or LEAVE. Then the state returns to `Forming`.
3. State `Traveling`. The server builds the ticket (9.2) and calls `Travel.toMatch`. Members see the curtain (8).
4. Success: the party is removed. The gate is `Empty` again as soon as its members are gone.
5. Failure: curtain off, state `Forming`, ready flags cleared, toast "Couldn't reach the mission. Try again."

### 5.5 Lobby remotes

All go through `Core/Guard` with M2's first checks C1 and C2 (rate limit, argument types) [R7]. C3 becomes "the player has a loaded profile" (`NO_PROFILE`).

| Remote (function) | Arguments | Checks | Codes |
|---|---|---|---|
| `PartyCreate` | none | not in a party | `IN_PARTY` |
| `PartyLeave` | none | in a party. Not `Traveling` | `NOT_IN_PARTY`, `BAD_STATE` |
| `PartySetMap` | `mapId: string` | leader. `Forming`. Map exists and is unlocked for the leader | `NOT_LEADER`, `BAD_STATE`, `BAD_MAP`, `LOCKED` |
| `PartySetDifficulty` | `id: string` | leader. `Forming`. Exists. Unlocked for the leader on this map | `NOT_LEADER`, `BAD_STATE`, `BAD_DIFF`, `LOCKED` |
| `PartySetPrivacy` | `mode: string` | leader. One of two values | `NOT_LEADER`, `BAD_ARGS` |
| `PartyReady` | `ready: boolean` | in a party. `Forming` or `Departing` | `NOT_IN_PARTY`, `BAD_STATE` |
| `PartyStart` | none | 5.4 step 1 | `NOT_LEADER`, `NOT_READY`, `LOCKED`, `NO_TRAVEL`, `BAD_STATE` |
| `PartyInvite` | `userId: number` | leader or member. Target is in this server, not in a party, accepts invites, not rate limited. Party not full | `NOT_IN_PARTY`, `BAD_TARGET`, `PARTY_FULL`, `RATE` |
| `PartyAnswer` | `partyId: string, accept: boolean` | a live invite for the caller exists. Party not full, `Forming` | `NO_INVITE`, `PARTY_FULL`, `BAD_STATE` |
| `PartyKick` | `userId: number` | leader. Target is a member and not the leader | `NOT_LEADER`, `BAD_TARGET` |

Forged (a fair client never sends them): `BAD_ARGS`, `BAD_MAP`, `BAD_DIFF`, `NOT_LEADER`, `BAD_TARGET`, `NO_INVITE`. Logged with `warn` as in M2 [R7]. `LOCKED` is forged too, because the client never offers a locked choice.

Server to client:

| Remote (event) | Payload | Use |
|---|---|---|
| `PartyState` | the party as a plain table plus each member's name, squad (unit ids and levels) and ready flag, or `nil` when the player has no party | the Mission screen renders from this alone |
| `PartyInvited` | `partyId, fromName, mapName, difficultyName, expiresAt` | invite card |
| `Curtain` | `on: boolean, tip: string?` | 8 |

Joining a gate party has no remote. The server sees the character in the ring.

---

## 6. Save

### 6.1 Choice: our own small module, shaped like ProfileStore

| Option | For | Against |
|---|---|---|
| Vendor ProfileStore [R24] | proven in many games. Has session locks, autosave, a mock store | its mock has no fault injection (foreign lock, throttling, failed writes), which the acceptance tests need. One 2,000 line file the swarm must not edit. A download the owner has not approved |
| Our module on a tiny `Store` interface | every failure can be forced in Studio. About 400 lines. Same algorithm as Roblox's own sample [R18] and ProfileStore [R24] | hand-written data code is where games lose data. The test list in 12.2 is the answer to that |

**Pick: ours.** The public surface (`Save.load`, `profile.data`, `Save.release`, `onLost`) matches ProfileStore's, so swapping it in later is one file. Open question 1.

### 6.2 Storage

| Item | Value | Why |
|---|---|---|
| Data store name | `Profiles_v1` in a published game. `Profiles_studio` when running in Studio with real data stores | Studio and live share stores [R15]. A different name means a Studio test can never touch a live player |
| Key | `User_<UserId>` | static pattern [R17] |
| One key per player | yes | [R17]. Size estimate in 6.9 |
| User ids on the key | `{ UserId }` passed to `UpdateAsync` | lets Roblox's erasure tooling find it [R17] |
| Write call | `UpdateAsync` only | [R17, R18] |

Stored value (the envelope):

```
{
  v = 1,                       -- schema version of data
  data = { ... },              -- the profile, section 6.8
  lock = { id, job, place, t } -- or nil when no server holds it
  n = 42,                      -- save counter
  t = 1765432100,              -- time of last save (os.time)
}
```

The lock sits in the value, not in key metadata, so the mock store and the real store behave the same. Roblox's sample keeps it in metadata [R18]. ProfileStore keeps it in the value [R24].

### 6.3 Session lock

One server at a time may hold a profile. Without it, a slow last save from server A can land after server B loaded, and B's progress is lost or items are duplicated [R18].

| Number | Value | Source |
|---|---|---|
| Autosave period | 150 s, plus a random offset of 0 to 30 s per player | under the lock expiry [R17]. Roblox sample 180 s [R18], ProfileStore 300 s [R24]. Staggered [R17] |
| Lock is dead after | 600 s with no save | ProfileStore 630 s [R24]. Four missed autosaves |
| Load, second try | 2 s after the first | ProfileStore 5 s [R24]. Ours is shorter because a teleport hands over in a few seconds |
| Load, later tries | every 3 s | |
| Take over a live lock | after 40 s of trying | ProfileStore `SESSION_STEAL` 40 s [R24] |
| Give up loading | 60 s. The player is kicked with a message | |

**Load** (`Save.load(player)`), one `UpdateAsync` per try. Inside the transform:

| Stored value | Action |
|---|---|
| `nil` | make a new profile from the template, set our lock, write |
| `v` greater than the code's version | cancel the write. Kick: "Shadow Clan Defense was updated. Please rejoin." Never write an older shape over a newer one |
| no lock, or our lock, or lock older than 600 s | migrate (6.6), set our lock, write |
| someone else's live lock | cancel the write. Publish a release request on the `Bus` (`{ userId, lockId }`). Try again later. After 40 s, take it |
| fails validation after migration | cancel the write. Kick: "Your clan data could not be read. Support code P-<n>." Log the key. The owner restores a version [R19]. Never overwrite data we cannot read |

A server that receives a release request for a profile it holds, whose player is no longer in the server, saves and releases at once. If the player is still there, it ignores the request: Roblox does not let one account sit in two servers, so this only happens mid-teleport, and `PlayerRemoving` follows.

**Save.** Inside the transform: if `lock.id` is not ours, cancel. The session is lost. `Save` drops the profile from memory, fires `onLost`, and kicks the player if present: "Your clan data was opened on another server." A lost session never writes again [R18, R24].

**Release.** The last save sets `lock = nil`. Called on `PlayerRemoving` and in `BindToClose`.

**Until the profile is loaded** the player has attribute `ProfileReady = false`, the curtain stays up, and every request is refused with `NO_PROFILE`. A player never plays on default data that could later be saved over real data [R17, R24].

### 6.4 Autosave, retry, budget

| Rule | Value |
|---|---|
| Order | one request in flight per key. Others queue in order [R17, R18]. A queued autosave is dropped if a newer save is queued behind it. A release is never dropped |
| Retry, autosave | up to 5 tries, waits 1, 2, 4, 8, 16 s, each with random jitter of plus or minus 25% [R17]. Then wait for the next period |
| Retry, load | the loop in 6.3 |
| Retry, release | keeps trying until it works or the server closes |
| Budget check | before an autosave, read `GetRequestBudgetForRequestType(UpdateAsync)` [R16]. If it is under `players + 5`, wait 10 s and look again. Loads and releases skip the check |
| Expected use | about 0.4 writes per player per minute plus one on join and one on leave. A 4 player match server gets 60 + 4 x 40 = 220 per minute [R16]. A 20 player lobby gets 860. We use under 2% |
| Checkpoint save | right after match rewards are committed (7.5), the server saves that profile at once. A crash after the results screen then costs nothing |
| Shutdown | `BindToClose`: release every profile in parallel, wait at most 25 s of the 30 s the platform gives [R22] |
| What gets written | the whole envelope each time. A deep copy is taken at the moment of the write |
| Write errors | counted per code. Player attribute `SaveState` is `ok`, `retrying` or `failing` (3 autosave periods in a row with no success). `failing` shows a small steel pill top centre: "Saving is delayed. Your progress is safe on this server." |

### 6.5 Services and mocks

`src/server/Core/Services.luau` returns one table. Everything else uses these, never the Roblox services directly. A grep for `DataStoreService`, `TeleportService`, `MessagingService` and `IsFriendsWithAsync` outside `Core/` must come back empty.

| Service | Real | Mock | Mock extras for tests |
|---|---|---|---|
| `Store` | `DataStoreService` data store | in-memory table | below |
| `Travel` | `TeleportAsync` | scene switch in the Dev place (9.4) | `failNext(n, kind)`, `delay(seconds)`, `dropTicket()` |
| `Bus` | `MessagingService` [R21] | direct call between fake servers | `drop(true)` to lose messages |
| `Clock` | `os.time`, `os.clock` | same plus an offset | `advance(seconds)` for lock expiry |
| `Social` | `IsFriendsWithAsync`, invite prompt | a table of friend pairs | `setFriends(a, b, bool)` |
| `JoinData` | `player:GetJoinData()` | what mock travel stored for that player | `set(player, table)` to forge |

Which one runs:

| Where | Store | Travel, Bus, Social, JoinData |
|---|---|---|
| Published game | real | real |
| Studio, default | mock | mock |
| Studio, `Config.DEV.realStore = true` and API access on | real, under `Profiles_studio` | mock |
| Studio, Lobby or Match build, `Config.DEV.realTravel = true`, place ids set | either | real `Travel` and `JoinData` (Studio test teleport [R12]) |

`Config.DEV` flags are ignored outside Studio, as today [R10].

**Mock store behaviour.** It must fail the same way the real one does, or the tests prove nothing.

| Behaviour | Detail |
|---|---|
| Values | every write goes through `HttpService:JSONEncode` and back. Mixed tables, NaN, Instances, functions and sparse arrays fail exactly as they would live |
| Size | encoded length over 4,194,304 fails [R16] |
| `UpdateAsync` | calls the transform with the stored value. A `nil` return cancels. Yields `latency` seconds |
| Budget | counts requests per minute against 60 + players x 40 [R16]. `GetRequestBudget` returns what is left |
| `seed(key, envelope)` | put any value in: an old version, a foreign lock, a broken profile |
| `dump(key)` | read the raw envelope |
| `failNext(n, code)` | the next `n` requests throw |
| `otherServer()` | returns a second `Save` instance with its own server id and memory, on the same mock store and bus. This is how a "second server" exists in one Studio session |
| Lifetime | one Play session. Stop clears it. See 11 |

### 6.6 Versions and migration

`src/server/Core/Profile/Migrations.luau` is a list. Entry `n` turns version `n` into `n + 1`.

On load: run entries from the stored `v` up to the current version, then `reconcile`, then `validate`, then set `v`.

| Step | Does |
|---|---|
| Migration | a pure function on a plain table. No services, no time. It may move or convert fields. It never deletes player value |
| Reconcile | for every key in the template that is missing in the data, copy the template's value, deeply. Never overwrites, never removes unknown keys [R24] |
| Validate | types and ranges of known fields (6.8). Counts are integers at or above 0. Every loadout uid exists in `units.owned`. Unknown keys pass |

Rules that keep the schema from ever needing a breaking change:

1. Only add. A field is never renamed, never reused for a new meaning, never changes type.
2. Adding a field with a default needs **no** version bump. Reconcile fills it. A bump is only for moving or converting existing data.
3. Every collection that will grow is a map keyed by a string id from a data module (`wallet`, `upgrades`, `stats`, `flags`, `progress.maps`). A new currency, upgrade, stat or map is a new key, not a new field.
4. Ids are never reused. A removed unit or item keeps its id retired in the data module.
5. All dictionary keys are strings. Arrays are dense with no holes. Empty slots are `""`. This is what JSON needs.
6. Things a player owns several of (units, gear) are instances with their own uid, so duplicates, levels and equipment never collide.
7. Nothing derived is stored. Damage, power and unlock lists are computed from levels and data modules. A balance change then needs no migration.
8. Levels are stored as `level` plus `xp` into that level, not as total XP alone. A later change to the XP curve does not shuffle anyone's level.
9. Unknown keys survive load and save. A server one build behind does not strip what a newer server wrote.
10. Time is `os.time()` seconds, UTC. Day numbers are `floor(t / 86400)`.
11. Lists that could grow forever have a cap written next to them.

### 6.7 What the client sees

The client never gets the envelope.

| Channel | Content |
|---|---|
| Player attributes | `ProfileReady`, `SaveState`, `Koban`, `ClanLevel`, `ClanXp`, `ClanXpNeed`, `Scene` |
| `ProfileSync` (event) | on load and after any change: a view of `wallet`, `clan`, `units`, `loadout`, `progress`, `settings`, `flags`. Sent whole (it is small) at most once per second |
| Never sent | `ledger`, `shop.receipts`, `meta`, the lock |

`src/client/core/ProfileView.luau` keeps the last view and fires `changed`. Panels read from it [R6 rule 7.4.6].

### 6.8 Profile schema, version 1

This is the full shape through M7. Fields marked with a later milestone exist from day one with their default, and nothing writes them until that milestone.

```
data = {
  meta = {
    created = 0, lastSeen = 0, playSeconds = 0, sessions = 0,
    lastPlace = "", lastBuild = "",
  },

  wallet   = { koban = 200 },          -- [currencyId] = whole number
  lifetime = { koban = 200 },          -- [currencyId] = total ever earned

  clan = {
    level = 1, xp = 0, totalXp = 0,
    prestige = 0,                       -- M7: times reset
    marks = 0,                          -- M7: prestige currency balance
    unlocks = {},                       -- M7: [unlockId] = true
    name = "", crest = "",              -- M7: cosmetic
  },

  units = {
    nextUid = 5,
    cap = 60,                           -- roster size, M5
    owned = {                           -- [uid] = unit instance
      u1 = { id = "kaen",    level = 1, xp = 0, got = 0, src = "starter" },
      u2 = { id = "soyo",    level = 1, xp = 0, got = 0, src = "starter" },
      u3 = { id = "iwao",    level = 1, xp = 0, got = 0, src = "starter" },
      u4 = { id = "shizuku", level = 1, xp = 0, got = 0, src = "starter" },
    },
    seen = { kaen = true, soyo = true, iwao = true, shizuku = true },  -- M5: collection log
  },
  -- optional per unit, added by later milestones, absent means default:
  --   stars = 0        M5  merges of duplicates
  --   locked = false   M5  cannot be released
  --   gear = { [slotId] = gearUid }   M6
  --   skin = ""        M7

  loadout = {
    slots = { "u1", "u2", "u3", "u4", "" },   -- 5 hotbar slots, "" is empty
    presets = {},                              -- M5: array of { name, slots }, cap 5
  },

  progress = {
    maps = {},      -- [mapId][difficultyId] = { wins, losses, bestWave, bestTime, firstWin }
    stats = {},     -- [statId] = number: matches, wins, kills, bossKills, gateCoins, damage ...
  },

  items = {                               -- M6 forge
    stacks = {},    -- [itemId] = count           materials, crates
    gear = {},      -- [gearUid] = { id, level, got }
    nextUid = 1,
  },

  upgrades = {},    -- M7: [upgradeId] = level. Uncapped permanent upgrades [R8]
                    -- cleared on prestige, except ids the data module marks as kept

  quests = {                              -- M7
    daily  = { day = 0,  list = {} },     -- list: array of { id, n, done, claimed }, cap 10
    weekly = { week = 0, list = {} },
    story  = {},                          -- [questId] = { n, claimed }
    gift   = { day = 0, streak = 0, claimedDay = 0 },   -- daily gift strip
  },

  recruit = {                             -- M5
    pulls = 0,
    pity = {},      -- [bannerId] = count since last top rarity
  },

  shop = {                                -- M7, placeholder ids only [R9 A2]
    passes = {},    -- [passId] = true
    boosts = {},    -- [boostId] = { until = time, charges = n }
    receipts = {},  -- array of purchase ids already granted, cap 100
    cosmetics = { owned = {}, equipped = {} },   -- [cosmeticId] = true, [slotId] = cosmeticId
  },

  social = {
    referredBy = 0,                       -- from join data, M7 [R14]
    partyInvites = "Friends",             -- Everyone | Friends | Nobody
  },

  settings = {},    -- [key] = value. M3's settings move here in M4
  flags = {},       -- [flagId] = true or number. Tutorial steps, one-time popups

  ledger = {
    matches = {},   -- array of match ids already rewarded, newest last, cap 20
    last = nil,     -- the last reward summary, for the lobby's welcome toast
  },

  inbox = {},       -- array of { id, kind, payload, t }, cap 50. Gifts and make-goods, M7
}
```

Starting koban 200: Aether starts a new player at 200 coins [R1 section 3].

What each later milestone needs, checked against the shape:

| Milestone | Feature [R8, R9] | Where it lives | New field needed |
|---|---|---|---|
| M5 | recruit with guarantee counters | `recruit.pulls`, `recruit.pity` | none |
| M5 | owned units, duplicates, rarities | `units.owned` instances. Rarity comes from the unit's data row | none |
| M5 | squad and presets | `loadout.slots`, `loadout.presets` | none |
| M5 | a second saved currency for recruiting, if wanted | `wallet[newId]` | none |
| M6 | maps 2 and 3, difficulties | `progress.maps[mapId][difficultyId]` | none |
| M6 | forge and equipment | `items.stacks`, `items.gear`, `units.owned[uid].gear` | none |
| M6 | defense-spot levels | in-match only, not saved | none |
| M7 | clan level and unlocks | `clan.level`, `clan.unlocks` | none |
| M7 | permanent upgrades, uncapped | `upgrades[id]` | none |
| M7 | prestige | `clan.prestige`, `clan.marks`. What resets is a rule in code | none |
| M7 | daily rewards and quests | `quests.*` | none |
| M7 | leaderboards | ordered data stores, written from `progress.stats`. Not in the profile | none |
| M7 | friend bonus | computed per match. `social.referredBy` for invite rewards | none |
| M7 | passes, boosts, cosmetics | `shop.*`. `receipts` makes purchase grants safe to repeat [R18] | none |

### 6.9 Size

| Part | Estimate |
|---|---|
| One unit instance | about 70 characters |
| 300 units (far past the cap of 60) | 21,000 |
| 500 gear pieces | 25,000 |
| Everything else | under 10,000 |
| Total, heavy player | under 60,000 characters, 1.5% of the 4,194,304 limit [R16] |

Per key write throughput is 4 MB per minute [R16]. One 60 KB save every 150 s is far below it.

---

## 7. Progression

All numbers live in `src/shared/Progress.luau` (data) and are read by server and client. The math functions are pure so both sides show the same values.

### 7.1 Rewards for one match

Inputs the server knows: `wavesCleared` (waves whose bonus was paid [R7], 0 to 12), `won`, the difficulty's reward factor `f`, friends in the team `k`.

| Reward | Formula | Normal win | Normal loss after clearing 5 | Nightfall win |
|---|---|---|---|---|
| Koban | `round((10 x wavesCleared + 480 if won) x f x (1 + friendBonus))` | 600 | 50 | 1,350 |
| Clan XP | `round((5 x wavesCleared + 40 if won) x f)` | 100 | 25 | 225 |
| Unit XP, per eligible unit | `round((10 x wavesCleared + 60 if won) x f)` | 180 | 50 | 405 |
| First clear | `300 x f` koban, once per map and difficulty, win only | +300 | 0 | +675 |

- Normal win pays 600 koban and 100 clan XP, the same as Aether's Goblin Cave Normal [R5]. Aether's wave 6 loss paid 36 coins and 18 EXP [R1 section 9]. Ours pays a little more on a loss so a new player's first failed run still moves a bar.
- **Friend bonus**: +10% koban per Roblox friend in the team when wave 1 starts, up to +30% [R8, R6 "friend bonus +10%"]. Checked on the match server with `Social.isFriend` for each pair, inside `pcall`. A failed check counts as not friends. Koban only.
- **Eligible unit**: a unit in the player's squad that the player placed at least once this match. Aether's list shows the towers used [R5].
- **Nothing is paid** if `wavesCleared` is 0.
- **Leaving early**: a player who leaves or disconnects mid-match gets the loss-rate reward for the waves cleared so far, committed in `PlayerRemoving` before the release save.
- **AGAIN**: each match has its own match id and its own reward.

### 7.2 Unit levels

| Item | Value |
|---|---|
| Level range | 1 to 25 in M4 (`UNIT_LEVEL_CAP`). The data has no cap |
| XP to go from level L to L + 1 | `100 + 50 x (L - 1)`: 100, 150, 200, 250 ... |
| Effect | damage x `(1 + 0.02 x (L - 1))`. Range, cooldown, splash, slow and prices do not change |
| Shown damage | `round(tier damage x level factor)`. Kaen tier 1: Level 1 shows 20, Level 6 shows 22, Level 25 shows 30 |
| At the cap | XP stops. The bar reads "MAX" |

| Level | Total XP | Normal wins | Damage |
|---|---|---|---|
| 2 | 100 | 1 | +2% |
| 5 | 700 | 4 | +8% |
| 10 | 2,700 | 15 | +18% |
| 15 | 5,950 | 33 | +28% |
| 20 | 10,450 | 58 | +38% |
| 25 | 16,200 | 90 (40 on Nightfall) | +48% |

The first win takes a unit from Level 1 to Level 2 with 80 / 150, so every first match ends with a level up. Aether's first win took units from 0 to 3 [R5]. Ours is slower on purpose: levels add power here, and M2's balance was tuned at Level 1 [R7].

Why damage only: range and cooldown changes would move where a unit must stand and break the reads a player learned. One number is also easy to show on the card.

Co-op fairness: a Level 25 player beside a Level 1 friend deals 48% more per unit. The interview flagged veteran versus new player balance as open [R8]. Higher difficulties are where that power goes. Open question 6.

### 7.3 Clan level

| Item | Value |
|---|---|
| XP to go from level L to L + 1 | `150 + 50 x (L - 1)`: 150, 200, 250 ... Aether's first two steps are 150 and 200 [R5] |
| Cap | none |
| Effect in M4 | none. It is shown on the clan plate and above the player's head in the lobby. Perks and unlocks are M7 [R9] |
| Level up | the plate's seal slams (same motion as the curtain seal), reward toast "Clan Level 3" |

Clan Level 2 comes on the second Normal win. Level 10 needs 3,150 XP, about 32 Normal wins.

### 7.4 The word "Level"

M2's manage panel has a row "LEVEL  Lv.1 > Lv.2" for the in-match upgrade [R11]. With saved levels there would be two different "levels" on screen. From M4:

| Thing | Word | Where |
|---|---|---|
| Saved level, 1 to 25 | **Level** | hotbar card tag "Level 7", Mission squad row, NINJAS, results |
| In-match upgrade, 1 to 4 | **Tier** | manage panel row "TIER  1 > 2". Pips on the placed unit |

The buttons keep UPGRADE, TARGET, SELL [R9 A5]. Only the row label changes. Open question 3.

### 7.5 Granting, safely

At match end (state `Won` or `Lost`), for each player present:

1. Compute the reward from server values only.
2. If `matchId` is already in `ledger.matches`, skip. This makes a repeat harmless.
3. Add koban to `wallet` and `lifetime`. Add clan XP and roll levels. Add unit XP to each eligible uid and roll levels. Update `progress.maps`, `progress.stats`. Push `matchId` to `ledger.matches` (drop the oldest past 20). Write `ledger.last`.
4. All of step 3 changes one table in one frame, with no yield in the middle.
5. Queue a checkpoint save (6.4).
6. Send `MatchResult` to that player.

`MatchResult` payload:

```
{ matchId, won, mapId, difficultyId, wavesCleared, waveMax, playtime,
  koban, kobanBase, friendBonus, firstClear,
  clan  = { xp, levelBefore, xpBefore, levelAfter, xpAfter, need },
  units = { { uid, id, damage, xp, levelBefore, xpBefore, levelAfter, xpAfter, need } } }
```

No remote lets a client ask for a reward. The only inputs are the server's own match state.

### 7.6 Hotbar and unit level in a match

- On arrival the match server reads `loadout.slots` and `units.owned` from the player's own profile. Never from the ticket.
- It sets the hotbar for that player: `Loadout` (event) with `{ { uid, unitId, level } }` for 5 slots. `PlaceUnit` then accepts only unit ids in that player's loadout. M2 already checks "is in the hotbar" [R7].
- Each placed unit stores `OwnerLevel`. Damage = tier damage x level factor x element factor.
- The card tag reads "Level N" from the payload. The manage panel's damage row shows the value after the level factor.
- Oni HP and speed take the difficulty factors at spawn.

---

## 8. Loading curtain

Layout and motion: `ui-system.md` 4.14 [R6]. One curtain, used for every change of place, as Aether does [R1 section 2, R4].

| # | Transition | What shows | Hides when |
|---|---|---|---|
| T1 | Join the game (lobby) | curtain from the first frame, from `ReplicatedFirst`, replacing Roblox's default loading screen | `ProfileReady` is true, the character exists, the lobby HUD is built. At least 1.2 s [R6] |
| T2 | Lobby to Mission screen | the ink slash wipe only, 0.3 s. No hold, because nothing loads [R6 4.13] | at once |
| T3 | Mission to match | curtain on `Curtain(true)`. The same picture is set as the teleport gui so Roblox shows it instead of its grey card [R12]. The match place's first-frame curtain takes over on arrival | `ProfileReady`, the map is built, `MatchReady` is true on the workspace. At least 1.2 s |
| T4 | Match to lobby | same as T3 in reverse | as T1 |
| T5 | AGAIN | ink slash wipe, 0.3 s. Same server, no load | at once |
| T6 | Travel failed | curtain off after its minimum, then an error toast | |

Aether shows its loading screen, then Roblox's grey teleport card, then its loading screen again [R1, R4]. `SetTeleportGui` removes that grey card for us.

Rules:

- `ui-system.md` 4.14 lists "lobby to mission" under the curtain. This spec narrows that to the slash wipe (T2), because our Mission screen is a panel, not a place. For the UI spec owner to confirm.
- `src/first/Curtain.client.luau` is self-contained (about 80 lines, its own copies of 6 token values). It is the one allowed exception to `ui-system.md` rule 7.4.1, because the kit may not have replicated yet. It builds a ScreenGui named `Curtain` on the Curtain layer values (DisplayOrder 100, ScreenInsets None [R6]). `Ui.curtain` later adopts that same ScreenGui instead of making a second one.
- The teleport gui is a static clone: title, seal, tip. Scripts in it do not run [R12], so the enso does not spin during the hand-off. The arriving client reads it back with `GetArrivingTeleportGui` [R13] and parents it at once, so there is no flash between places.
- If the curtain has been up for 20 s, the tip line changes to "Still travelling..." and after 45 s the client shows a RETURN TO HOLD button that asks the server to cancel (lobby) or go back (match).
- Tips come from `src/shared/Strings.luau` (keys `tip.1` to `tip.n`), one per load, ours. Starting set: "Fire beats Wind. Wind beats Earth. Earth beats Water. Water beats Fire.", "Fortifying a gate also heals it.", "Units never fall. Gates do.", "Friends in your party raise your koban.", "A unit only earns XP if you deploy it."

---

## 9. Travel

### 9.1 Flow, lobby to match

1. `Travel.toMatch(party)` on the lobby server. Fires `Curtain(true)` to members and waits 0.35 s for the slash to cover.
2. Builds the ticket (9.2) and a new GUID for the reserved server.
3. `TeleportOptions.ReservedServerId = guid`, `SetTeleportData(ticket)`, then `TeleportAsync(matchPlaceId, members, options)` inside `pcall` [R12]. Up to 5 tries, 1 s apart [R12 sample].
4. `TeleportInitFailed` per player [R12]: on `Flooded` wait 15 s and retry once. On anything else retry once after 1 s. If it still fails that player stays in the lobby, gets the curtain off and a toast.
5. Each member leaves the lobby server. `PlayerRemoving` saves and releases their profile (6.3). Nothing special is saved before the teleport.
6. Match server, `PlayerAdded`: read the ticket (9.3), start loading the profile. The load loop waits out the lobby's release, usually one retry.
7. When every ticket member has arrived and loaded, or 20 s after the first arrival, the match goes to M2's `Vote` state with `TeamSize` = players present [R7].

### 9.2 The ticket

```
{ v = 1, id = "<GUID>", party = "<partyId>",
  map = "crow_pine_pass", diff = "hard",
  leader = 123, members = { 123, 456 },
  from = "<lobby JobId>", t = 1765432100 }
```

Well under any size limit. It holds **choices only**. No koban, no levels, no squads, no unlocks. Teleport data is readable by the client [R12], and nothing in it would help a cheat.

### 9.3 Arrival checks on the match server

`Match/Arrival.luau`. Server side `GetJoinData` teleport data from a server teleport cannot be edited by the client [R14, R25], but it can be missing [R26], and a place can be entered in ways we did not plan. So:

| # | Check | If it fails |
|---|---|---|
| A1 | In a published game: `SourceGameId == game.GameId` [R14] and this is a reserved server (`PrivateServerId` not empty [R22]) | send the player to the lobby |
| A2 | `TeleportData` is a table with `v == 1`, strings and numbers of the right types, `members` an array of 1 to 4 whole numbers, all strings under 64 characters | send to the lobby, log forged |
| A3 | The first valid ticket becomes this server's ticket. Any later player must carry the same `id` | send to the lobby, log forged |
| A4 | The player's `UserId` is in `members` | send to the lobby, log forged |
| A5 | `map` and `diff` exist in the data modules | fall back to the first map and `normal`, log forged |
| A6 | When the leader's profile is loaded: the leader has `diff` unlocked on `map`. Checked on the match server from the profile, not trusted from the ticket | drop to the highest difficulty the leader has, team toast, log forged |
| A7 | In Studio with no ticket | use a default solo ticket: first map, `normal`. Lets Play work in the Match build alone |

"Send to the lobby" is `Travel.toLobby({ player })`. All of these use Guard's log format [R7].

Place setting that backs this up: **Access Control for Places = Secure within universe only** [R12]. Friends who press Join on someone in a match then land in the lobby, and no client teleport can enter the match place. Owner step, section 11.

Reserved servers and M2's late joiner rule: nobody outside the ticket can enter, so M2 open question 4 is settled as "no joining a running match" in M4.

### 9.4 Mock travel (Dev build)

`Core/Travel/Mock.luau` does the same steps with no network, on the same code paths:

| Real step | Mock |
|---|---|
| curtain | same remote, same client code |
| `TeleportAsync` | stores the ticket with `JoinData.set` for each member. Honours `failNext` and `delay` |
| leave the lobby server | calls the lobby's own `PlayerRemoving` handlers for that player (party cleanup, `Save.release`) |
| arrive on the match server | builds a new `Save` instance through `Store.otherServer()` so the profile is loaded by a "different server" with a different lock id, sets `Scene = "Match"`, moves the character to the match spawn, calls the match's own `PlayerAdded` handler |
| reserved server | a fresh match is started through M2's `newMatch` path with the ticket's map and difficulty |

So the lock hand-off, the arrival checks, the loadout read and the reward grant all run for real. What the mock cannot show: real teleport latency, `TeleportInitFailed` kinds, `SetTeleportGui` on the Roblox card, two separate server processes.

One match at a time in the Dev build. If a match is running, a second party's START is refused with `NO_TRAVEL` ("The pass is in use" in Dev only).

### 9.5 Return to the lobby

| Trigger | What happens |
|---|---|
| RETURN on results (or the close seal [R6]) | `ReturnToLobby` remote. That player travels alone, at once. No confirm popup. Aether asks first [R5], ours is one tap and reversible |
| AGAIN | M2's replay vote [R7]. On pass, a new match with a new match id |
| Nobody acts | 90 s after results, everyone still present travels to the lobby in one call, so they land in the same lobby server |
| Player leaves the game | early-leave reward (7.1), then release |
| Match server empty | it closes on its own. `BindToClose` releases anything left |

`Travel.toLobby(players, { v = 1, kind = "return", party = partyId, members })` is a plain `TeleportAsync(lobbyPlaceId, players)` with no reserved server. The lobby uses the hint only to re-form a party: if two or more members of the same old party arrive in one lobby server within 30 s, they are put in a new DEPLOY party with the same map and difficulty and the Mission screen is **not** opened. A small info toast says "Your party is together. Press DEPLOY to go again."

The lobby's welcome toast after a match ("Crow Pine Pass cleared  +600") reads `ledger.last` from the profile, never the teleport data.

### 9.6 MemoryStore and MessagingService

| Service | M4 use | Why |
|---|---|---|
| MessagingService | one topic, `ProfileRelease`, to speed up a lock hand-off (6.3). Message about 60 bytes, limit 1 kB [R21] | best effort is fine. If a message is lost the 40 s take-over still works |
| MemoryStore | **none in M4** | parties form inside one lobby server, and the ticket rides the teleport. A cross-server party list would be the first real use (section 16) |

Design kept ready for later, so nothing in M4 blocks it: open parties as items in a sorted map `OpenParties` with a 30 s expiry refreshed by the host lobby, value under 200 bytes, limit 32 KB [R20]. Quota 64 KB + 1.2 KB per user holds hundreds of them.

---

## 10. Results screen in M4

Layout: `ui-system.md` 4.4 [R6]. The beat stays as D8 fixed it: pop, dark hold, stripe wipe [R9].

| Box | M2 | M4 |
|---|---|---|
| Mission | map, time, gate, waves | adds the difficulty name under the map |
| Spoils | match coins earned | two reward tiles: koban and clan XP, counting up (`Ui.countUp`, kind Reward). Under them, when they apply: "Friend bonus +20%" in gold, "First clear +300". Under that a thin clan XP bar that fills from before to after and flashes on a level up |
| Best ninjas | portrait, name, damage, share bar | the share bar becomes that unit's **XP bar**. Text line: "Level 2 > 3   +180 XP". The bar fills from before to after. On a level up it fills, empties, and fills to the new value. Damage stays as text. Units that earned nothing are not listed |
| Buttons | AGAIN | RETURN (steel) and AGAIN (go), bottom right [R6] |

Order of reveal: wipe, stamp, koban and XP counts, clan bar, unit bars top to bottom 120 ms apart. Total under 2.5 s after the wipe. Buttons are live from the start, nothing is skipped by leaving early because the grant already happened (7.5).

Aether shows "+660 EXP (35%)" and "Lv. 0 > 3" per tower with a yellow bar [R5]. We show the same facts. Our bar uses the kit's `Xp` kind and sits in our three-box layout.

The "share bar becomes the XP bar" change touches an approved M1 row. For the UI spec owner. Open question 4.

---

## 11. Studio versus a published place

### 11.1 What works where

| Feature | Studio MCP, Dev build, mocks (default) | Studio, real services | Published |
|---|---|---|---|
| Lobby, gates, party with bots, Mission screen | yes | yes | yes |
| Party with 2 real players | no. One client [R10] | owner: Test tab, 2 players | yes |
| Curtain T1 to T6 | yes. T3 and T4 without the Roblox card | yes with test teleports [R12] | yes |
| Lobby to match to lobby | yes, mock travel | yes if place ids are set: Test mode opens the destination as a new test server, and the docs say the Studio MCP can drive it [R12]. Not yet tried | yes |
| Reserved server checks (A1) | skipped. `PrivateServerId` is empty in Test mode [R12] | skipped | yes |
| Save, load, lock, migration, retry, budget | yes, mock store, with forced failures | yes with API access [R15], store `Profiles_studio`. Studio has its own lower limits [R16] | yes |
| Data survives Stop and Play | **no**. The mock store lives for one Play session. "Rejoin" is simulated inside the session (12.1) | yes | yes |
| Lock hand-off between two servers | yes, two `Save` instances on one mock store | only with test teleports | yes |
| MessagingService release | mock bus | real | yes |
| Friend bonus | mock friend table | real with a second account | yes |
| Roblox invite prompt | no | no | yes |
| Rewards, levels, results | yes | yes | yes |

### 11.2 What the owner must do

For the orchestrator to copy into `waiting-on-you.md`. Nothing here blocks M4's Studio acceptance.

| # | Step | How | Unlocks |
|---|---|---|---|
| 1 | Publish the lobby as the experience's start place. It can stay private | `rojo build lobby.project.json -o build/lobby.rbxl`, open it in Studio, File > Publish to Roblox | real saves, real teleports |
| 2 | Add a second place to the same experience and publish the match build to it | Creator Hub > the experience > Places > Add. Then open `build/match.rbxl`, File > Publish to Roblox As, pick that place | real teleports |
| 3 | Send the two place ids | the numbers in each place's URL | the builder puts them in `Config.PLACES = { lobby = 0, match = 0 }` and in `servePlaceIds` |
| 4 | Turn on Studio access to data stores | Studio > File > Experience Settings > Security > Enable Studio Access to API Services [R15] | real DataStore tests from Studio. Safe before launch, since no live players exist. Before launch, move testing to a copy of the experience [R15] |
| 5 | Set place access | Creator Hub > Audience > Access Settings > Access Control for Places > Secure within universe only [R12] | nobody enters the match place except through our server teleport |
| 6 | Set server sizes | lobby Max Players 20, match Max Players 4 | |
| 7 | Run the real two-account test | two accounts or one friend: party up, play, return, rejoin | roadmap M4 accept line [R9] |

Place ids are not secrets. Nothing here needs a key, Robux or an upload.

Until step 3 is done, a published build with `Config.PLACES` at 0 refuses START with "Missions are not open yet" and logs one clear line. It never errors.

---

## 12. Acceptance tests

Run through the Studio MCP on the Dev build with mocks [R10]. Tests marked **owner** need section 11.2.

### 12.1 Test hooks

Added to `ServerStorage.DevChecks` [R10]. Studio only, same gate as today.

| Command | Does |
|---|---|
| `scene Lobby` or `scene Match [map] [difficulty]` | mock travel for the local player. Match checks from M1 and M2 call `scene Match` first, so they keep working with the lobby as the start scene |
| `profile [player]` | the live profile as JSON |
| `envelope [player]` | the raw stored envelope from the mock store |
| `save` | force a save now, returns the result |
| `rejoin` | runs `PlayerRemoving` handlers, then `PlayerAdded` handlers on a new fake server, for the local player. Returns the profile after reload |
| `store seed <json>`, `store fail <n> [code]`, `store latency <s>`, `store budget <n>`, `store foreignLock <ageSeconds>` | mock store controls (6.5) |
| `clock <seconds>` | advance the mock clock |
| `bus drop true/false` | lose release messages |
| `travel fail <n>`, `travel delay <s>`, `travel dropTicket` | mock travel controls |
| `joinData <json>` | forge the next arrival's join data |
| `bot add <name> [friend]`, `bot gate <name> A`, `bot ready <name>`, `bot leave <name>` | M2 bots [R7] acting in the lobby. A bot has a mock profile |
| `party` | the local player's party as JSON |
| `grant <wavesCleared> <won> [difficulty]` | runs the real reward grant with these inputs, for curve checks |
| `endMatch won/lost` | finish the running match now through the real end path |

The `run` and `start` commands get the new check names below.

### 12.2 Save (mock store)

| Id | Test | Pass when |
|---|---|---|
| P1 | First join | profile equals the template: 200 koban, 4 starter units at Level 1, squad u1 to u4. `ProfileReady` true. Envelope has `v = 1` and our lock |
| P2 | Save and reload | set koban by a real grant, `rejoin`. Koban, levels and `ledger` are the same. Lock id is new. `n` went up |
| P3 | Release on leave | after `PlayerRemoving`, the envelope's `lock` is nil |
| P4 | Lock respected | `store foreignLock 10`, then load. No write for the first 40 s (mock clock), player not ready, a release request was published each try |
| P5 | Fast hand-off | a second fake server holds the lock and its player is gone. Load from the first: the bus message makes it release, load completes within 2 tries |
| P6 | Take-over | as P5 with `bus drop true`. Load completes after 40 s. The old server's next save is cancelled, its `onLost` fires, it never writes again |
| P7 | Dead lock | `store foreignLock 601`. Load takes it on the first try |
| P8 | Migration | seed a version 0 envelope (test fixture: `coins` instead of `wallet.koban`, no `clan`). After load: koban carried over, all template fields present, `v = 1` |
| P9 | Reconcile keeps unknown keys | seed a v1 envelope with an extra `data.future = { x = 1 }` and no `flags`. After load and save, `future.x` is still 1 and `flags` exists |
| P10 | Newer version | seed `v = 99`. No write happens. The player is kicked with the update message. Envelope unchanged |
| P11 | Broken data | seed `wallet = "lots"`. No write. Kick with a support code. Envelope unchanged |
| P12 | Load failure | `store fail 100`. Player is never ready, is kicked at 60 s, and the store was never written |
| P13 | Autosave retry | `store fail 3`, force an autosave. It succeeds on the 4th try. Waits are near 1, 2, 4 s |
| P14 | Budget | `store budget 2` with 1 player. Autosave waits and does not call the store. A release still goes through |
| P15 | Order | queue 3 saves with `store latency 2`. The store sees at most one request at a time, and the last stored value is the newest |
| P16 | Shutdown | call the `BindToClose` handler with 3 bot profiles loaded and `store latency 1`. All three envelopes are unlocked within 25 s |
| P17 | JSON safety | try to put `0/0` and a mixed table in a profile in a test build. The mock store rejects the write and `SaveState` goes to `retrying`. Real data is not lost |
| P18 | Client view | the client's `ProfileView` has `wallet` and `units`, and has no `ledger`, `shop.receipts` or lock |
| P19 | Requests before ready | with `store latency 5`, fire `PartyCreate` from the client at once. Refused `NO_PROFILE` |
| P20 | **owner** | with API access on and `realStore`: P1, P2, P3 pass against `Profiles_studio`. Stop, Play, and the data is still there |

### 12.3 Lobby and party

| Id | Test | Pass when |
|---|---|---|
| L1 | Spawn | Play starts in the lobby scene. Curtain shows at least 1.2 s, then the HUD. Output clean |
| L2 | Walk in | move the character into Gate A (`character_navigation` or CFrame). After 0.6 s: party exists, player is leader, on a standing mark, movement locked, Mission screen open. Gate attributes: `Forming`, 1/4 |
| L3 | Run through | cross the ring in under 0.6 s. No party is made |
| L4 | Leave | LEAVE: party gone, player outside the ring, movement restored, gate `Empty` |
| L5 | DEPLOY | `PartyCreate`: party with no gate, privacy `Friends`, Mission screen open |
| L6 | Bot joins | `bot gate Aki A`: party 2/4. START disabled with a reason. `bot ready Aki`: START live |
| L7 | Map and difficulty | leader sets `hard` while it is locked: refused `LOCKED`, logged forged. After a Normal win it is accepted. Changing it clears Aki's ready |
| L8 | Not leader | as a member, `PartySetDifficulty`: refused `NOT_LEADER` |
| L9 | Full | 4 members, a 5th bot walks in: refused, banner "Full 4/4" |
| L10 | Friends only | privacy `Friends`, a non-friend bot walks in: refused. A friend bot: joins |
| L11 | Invite | `PartyInvite` a bot not in a party: it gets `PartyInvited`. Accept: joins. A second invite inside 10 s: `RATE`. Invite a player with invites off: `BAD_TARGET` |
| L12 | Leader leaves | leader leaves a party of 3: next member leads, party stays |
| L13 | Idle leader | all ready, leader idle 60 s (time scale): leadership passes, team toast |
| L14 | Cancel | during `Departing`, a member unreadies: back to `Forming`, no travel |
| L15 | Forged | wrong types, unknown map id, a 300 character string, answering an invite that does not exist, kicking a non-member: all refused with the right code, all in the Guard log |
| L16 | Screens | captures at 1920x1080 and 667x375: lobby HUD, zone prompt, Mission screen solo and with 4 flags, invite card, NINJAS lite. Nothing in the thumb reserves, nothing under 44 px, no clipped text [R6 rule 7.4.8] |
| L17 | Belt | exactly one tile shows and it is centred |

### 12.4 Travel and the loop

| Id | Test | Pass when |
|---|---|---|
| T1 | Solo loop | Gate A, START. Curtain, then the match HUD. `Scene` is `Match`. The profile's lock id changed. The hotbar matches the squad. `endMatch won`. Results show. RETURN. Curtain, lobby. Koban is 200 + 600 + 300 first clear. Welcome toast shows |
| T2 | Ticket | in the match, workspace has the ticket's map and difficulty. `TeamSize` 1 |
| T3 | Party of 2 with a bot | both arrive. `TeamSize` 2. Both get their own reward |
| T4 | Travel fails | `travel fail 10`, START: curtain comes off, toast, party is `Forming` again with ready cleared. Profile still loaded and locked by the lobby |
| T5 | One retry | `travel fail 1`: travel succeeds on the second try, no toast |
| T6 | No ticket | `travel dropTicket` in a non-Studio code path (flag): the player is sent back to the lobby. In Studio default: the solo default ticket is used |
| T7 | Not a member | `joinData` with a `members` list that lacks the player: sent to the lobby, logged forged |
| T8 | Bad ticket | `joinData` with `map = 42`, with 9 members, with `v = 7`: each refused, logged forged |
| T9 | Locked difficulty in the ticket | forge `diff = "nightfall"` for a fresh profile: match runs on `normal`, team toast, logged forged |
| T10 | Slow profile | `store latency 6` during arrival: curtain stays until `ProfileReady`, then drops. Placement before that is refused |
| T11 | AGAIN | win, AGAIN: new match id, second reward granted, first clear not paid twice |
| T12 | Auto return | nobody presses anything: after 90 s all present players are back in the lobby in one call |
| T13 | Leave mid-match | clear 3 waves, run the `PlayerRemoving` path: 30 koban, 15 clan XP, 30 unit XP committed, then released |
| T14 | Curtain timing | every curtain shows at least 1.2 s. The seal beat lands. Captures of the curtain at both sizes |
| T15 | Regression | every M1 and M2 scripted check passes after `scene Match` |
| T16 | **owner** | real places: two accounts party at a gate, teleport together, see our curtain instead of the grey card, finish, return, rejoin later, and both have their koban and XP. This is the roadmap's M4 accept line [R9] |
| T17 | **owner** | join a friend who is in a match from the Roblox app: you land in the lobby, not in their match |

### 12.5 Rewards and levels

| Id | Test | Pass when |
|---|---|---|
| R1 | Normal win | `grant 12 true`: +600 koban, +100 clan XP, +180 XP on each placed unit |
| R2 | Loss | `grant 5 false`: +50, +25, +50 |
| R3 | Zero | `grant 0 false`: nothing changes, no ledger entry |
| R4 | Difficulty | `grant 12 true nightfall`: +1,350, +225, +405 |
| R5 | Friend bonus | 1 friend: 660. 3 friends: 780. 3 friends is the cap. A failed friend check counts as none |
| R6 | First clear | paid once per map and difficulty. Not on a loss |
| R7 | Unit level up | from Level 1 with 0 XP, +180: Level 2 with 80. +405 from there: Level 4 with 35 |
| R8 | Cap | a Level 25 unit gains no XP and no error |
| R9 | Clan level up | +100 twice from new: Level 2 with 50. Plate updates, toast shows |
| R10 | Unplaced unit | a squad unit never placed gets 0 XP and is not on the results list |
| R11 | Twice | call the grant twice with the same match id: the second changes nothing |
| R12 | Damage | a Level 6 Kaen at tier 1 deals 22 to a neutral oni, 33 to a Wind oni. The manage panel shows 22 |
| R13 | Hotbar tag | cards read the saved level. After a level up and a return trip, the tag is the new level |
| R14 | Difficulty in match | on `hard` a Gaki has 1.6 times its Normal HP. On `nightfall` it also moves 1.1 times as fast |
| R15 | Foreign unit | client sends `PlaceUnit` for a unit id that is not in its squad: refused `UNKNOWN_UNIT`, logged forged |
| R16 | Results screen | captures at both sizes, win and loss: koban and XP count up, bonus lines, unit bars fill and roll over on a level up |
| R17 | Checkpoint | after the grant, the envelope in the store already holds the new koban before RETURN is pressed |

---

## 13. Build slices

Each slice is half a day or less. One builder, in order. Every slice ends with: all three `rojo build` commands pass, Play starts with no new Output errors, the listed checks pass, one local commit [R9].

| # | Slice | Files | Verify | Helper at the same time |
|---|---|---|---|---|
| S0 | **Repo split, no behaviour change.** Three project files, `PlaceRole`, folder moves from 3.2, `Boot.server.luau`, `Match/Init.luau` from Main, `Core/Place.luau`, `Core/Scene.luau`, client `Scene.luau`, `Config.DEV.startScene = "Match"` for now. Fix `require` paths. Guard moves to Core with a re-export | `*.project.json`, `src/place/*`, `src/server/Boot.server.luau`, `src/server/Core/Place.luau`, `Scene.luau`, `Guard.luau`, `src/server/Match/Init.luau`, moves under `src/client/` and `src/server/Dev/` | T15 (all old checks pass). Lobby and Match builds open in Studio with clean Output | none. Touches everything |
| S1 | **Services and mocks.** `Services.luau`, mock `Store` with every behaviour in 6.5, `Clock`, `Bus`, `Social`, `JoinData`. Real adapters as thin files, not yet selected | `src/server/Core/Services.luau`, `Core/Mock/Store.luau`, `Clock.luau`, `Bus.luau`, `Social.luau`, `JoinData.luau`, `Core/Real/*.luau`, `Dev/Checks.luau` (`store`, `clock`, `bus`) | a check script proves: JSON round trip rejects NaN and mixed tables, `UpdateAsync` nil cancels, `failNext`, latency, budget count, size limit | `src/shared/Maps.luau`, `Difficulties.luau`, `Progress.luau` data tables (S4's data half) |
| S2 | **Profile schema.** Template from 6.8, `reconcile`, `validate`, `Migrations` with the version 0 fixture, `view` | `src/server/Core/Profile/Template.luau`, `Migrations.luau`, `Schema.luau` (reconcile, validate, view) | P8, P9, P11 as pure function checks | `src/shared/Strings.luau` keys for M4 (toasts, tips, kick messages) |
| S3 | **Save sessions.** Load loop with lock rules, autosave with stagger, queue per key, retry, budget, release, `BindToClose`, `onLost`, kick messages. Wire `PlayerAdded` and `PlayerRemoving` in Boot. Player attributes. `ProfileSync` and client `ProfileView` | `src/server/Core/Save/Init.luau`, `Session.luau`, `Queue.luau`, `src/server/Boot.server.luau`, `src/client/core/ProfileView.luau`, `Dev/Checks.luau` (`profile`, `envelope`, `save`, `rejoin`) | P1 to P7, P10, P12 to P19 | none |
| S4 | **Progression math.** Pure functions: reward for a match, XP roll, level factor, curve tables, unlock test. `Rewards.grant` on the server with the ledger | `src/shared/Progress.luau`, `src/server/Core/Rewards.luau`, `Dev/Checks.luau` (`grant`) | R1 to R11 | none |
| S5 | **Match reads the profile.** Loadout to hotbar (`Loadout` event), level tag on cards, `OwnerLevel` damage factor, "TIER" row label, difficulty factors at spawn, placement limited to the squad, grant at match end and on early leave, `MatchResult` payload, checkpoint save | `src/server/Match/Init.luau`, `Towers.luau`, `Enemies.luau`, `Waves.luau`, `Roster.luau`, `src/client/match/Deploy.client.luau`, `Dev/Checks.luau` (`endMatch`) | R12 to R15, R17, T13, T15 | none |
| S6 | **Results in M4 form.** Spoils tiles with count up, bonus lines, clan bar, unit XP bars with roll over, RETURN and AGAIN | `src/ui/panels/Results.luau` (or `src/client/match/Hud.client.luau` if the panel is not split yet), `src/ui/kit/` bar if `Xp` kind is missing | R16 | none |
| S7 | **Lobby world.** `LobbyData`, world builder at the offset, spawn, three gates with rings, marks, banners, state colours from attributes. Lobby scene start. Edge wall | `src/shared/LobbyData.luau`, `src/server/Lobby/Init.luau`, `World.luau`, `src/client/lobby/Gates.client.luau` | L1 with `startScene = "Lobby"`. Screenshot of the hold from spawn. Old checks still pass through `scene Match` (needs S12's stub: until then `scene` just flips the attribute and starts a match) | none |
| S8 | **Party server.** Party model, gate zone check with the 0.6 s dwell, all remotes in 5.5 through Guard, invites, privacy, idle leader, movement lock, bots in the lobby | `src/server/Lobby/Party.luau`, `Zones.luau`, `Remotes.luau`, `Dev/Checks.luau` (`bot`, `party`) | L2 to L15 by server state | none |
| S9 | **Lobby HUD.** Clan plate, koban pill, system button, DEPLOY, zone prompt, belt from `Belt.TILES`, NINJAS lite panel | `src/client/lobby/LobbyHud.client.luau`, `src/ui/panels/NinjasLite.luau`, `src/ui/Belt.luau` | L16 (HUD parts), L17 | none |
| S10 | **Mission screen.** `ui-system.md` 4.13 from `PartyState`: WHERE, HOW HARD, WHO, squad row, START and READY states with reasons, LEAVE, invite sheet, invite card, departing count | `src/ui/panels/Mission.luau`, `src/client/lobby/MissionCtl.client.luau` | L16 (Mission, invite card). L6, L7, L14 by clicking the real buttons | none |
| S11 | **Curtain.** First-frame curtain in `ReplicatedFirst`, `Ui.curtain` adopting it, `Curtain` remote, ready conditions for T1 to T6, long-wait tip and escape button | `src/first/Curtain.client.luau`, `src/ui/kit/Curtain.luau`, `src/client/core/CurtainCtl.client.luau` | T14, L1 | tips list in `Strings.luau` |
| S12 | **Mock travel and arrival.** `Travel` interface, mock from 9.4, `Arrival` checks A1 to A7, ticket build, return path, 90 s auto return, party re-form, welcome toast, `RETURN` remote | `src/server/Core/Travel/Init.luau`, `Mock.luau`, `src/server/Match/Arrival.luau`, `src/server/Lobby/Welcome.luau`, `Dev/Checks.luau` (`scene`, `travel`, `joinData`) | T1 to T12 | none |
| S13 | **Real adapters.** Real `Travel` (`TeleportAsync`, reserved id, retries, `TeleportInitFailed`, `SetTeleportGui`, arriving gui), real `Store`, `Bus`, `Social`, invite prompt. Selection table from 6.5. `Config.PLACES`. Check which reserved server API the installed Studio has | `src/server/Core/Real/Travel.luau`, `Store.luau`, `Bus.luau`, `Social.luau`, `src/shared/Config.luau`, `src/client/core/CurtainCtl.client.luau` | code review against R12 and R16. Published build with place ids at 0 refuses START cleanly. If the owner has done 11.2: P20, and one Studio test teleport | none |
| S14 | **Acceptance.** Run every test in section 12 that is not owner-only. Record in `docs/testing.md`, with the new hooks and build commands. List owner steps for the orchestrator | `docs/testing.md` | full list | none |

Notes for the builder:

- S0 is the risky one. Do it as moves and path fixes only. No logic edits in the same commit.
- `Boot.server.luau` is touched in S0, S3, S7. `Dev/Checks.luau` in most slices: add commands in one table per slice to keep merges simple.
- If React Luau was adopted for M4 panels (roadmap note [R9]), the panel files in S6, S9, S10 follow that. The data contracts in this spec do not change.
- M3's settings currently live wherever M3 put them. S3 moves them into `profile.settings` through a `SettingsSet(key, value)` remote with a whitelist of keys and value types.

---

## 14. Decisions made in this spec

For the orchestrator to copy into `decisions.md` as **Auto**.

| Decision | Reason |
|---|---|
| Three Rojo projects: Dev (both), Lobby, Match. Role from a `PlaceRole` module, not place ids | Studio MCP has one server [R10]. Reserved match servers [R12] |
| Our own save module with ProfileStore's interface and numbers, not a vendored library | tests need forced failures. No unapproved download [R24] |
| Mock store, travel, bus, clock, social behind one `Services` table. Mocks are the default in Studio | Studio has no data stores until published [R15] |
| Studio writes to `Profiles_studio`, never `Profiles_v1` | Studio shares live stores [R15] |
| Lock: autosave 150 s staggered, dead at 600 s, take over at 40 s, kick at 60 s | [R17, R18, R24] |
| A profile that cannot be read or is newer than the code is never written over | [R17, R19] |
| Schema rules 1 to 11 in 6.6. Full shape through M7 in 6.8 | no breaking change later |
| Saved currency is **koban**, start 200. Match coins are never saved | two currencies [R6]. Aether starts at 200 [R1] |
| Rewards: Normal win 600 koban, 100 clan XP, 180 unit XP. Loss pays per wave cleared | Aether's win values [R5] |
| Unit Level 1 to 25, +2% damage per level, damage only | readable, keeps M2 balance at Level 1 [R7] |
| Clan level has no effect in M4 | perks are M7 [R9] |
| In-match upgrade is called Tier. Saved progress is called Level | two "levels" on one screen otherwise |
| Difficulties Normal, Hard, Nightfall at HP x1, x1.6, x2.4. Unlock by winning the one below, per map, leader's profile | Aether has three [R3]. First pass, retune in M6 |
| Friend bonus +10% koban per friend, cap +30% | [R8, R6] |
| Three Mission Gates. 0.6 s dwell. DEPLOY makes a party with no gate | walk-in rings [R1], direct play button [R6] |
| Mission opens with the slash wipe only, not the full curtain | it is a panel, nothing loads |
| Ticket holds choices only. Match server re-checks membership and unlocks | teleport data is client readable [R12] |
| No joining a running match | reserved servers. Settles M2 open question 4 |
| RETURN has no confirm. Auto return after 90 s | one tap, reversible |
| Belt shows one tile in M4: NINJAS, as a read-only squad view | "a tile not built yet is not shown" [R6]. Players need to see their levels |
| MessagingService only for lock release. No MemoryStore in M4 | parties are per server [R20, R21] |

---

## 15. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default in this spec |
|---|---|---|
| 1 | Own save module, or vendor ProfileStore (Apache 2.0, one file)? | own, same interface, swappable |
| 2 | Is the saved currency called koban, with match coins separate? | yes |
| 3 | May the manage panel row say TIER instead of LEVEL? | yes. If no: the manage panel keeps LEVEL and the hotbar card tag shows the saved level as "Lv 7" with a small scroll mark, so the two never share a word form |
| 4 | May the results "share bar" become the unit XP bar? | yes |
| 5 | Should unit levels add damage at all, or be cosmetic until M5 rarities exist? | +2% per level |
| 6 | Co-op fairness: should a high level player's bonus be reduced when playing with low level friends on Normal? | no scaling in M4. Harder difficulties absorb it |
| 7 | Difficulty unlock: leader only, or every member? | leader only, so friends can be carried |
| 8 | Should a loss pay anything? | yes, per wave cleared, no win bonus |
| 9 | Should gate parties default to Open (strangers can walk in)? | yes. DEPLOY parties default to Friends |
| 10 | Should RETURN ask "are you sure"? | no |
| 11 | Should Clan Level give something in M4 (a koban gift per level)? | no, M7 |
| 12 | Lobby name "Crow Pine Hold", difficulty name "Nightfall" | used as written |
| 13 | Lobby server size 20 with 3 gates | yes |
| 14 | After a match, should a party that returns together land back in a ready party automatically? | re-formed, screen not opened, one toast |

---

## 16. Ideas for later

Out of M4 scope. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| Rejoin a match after a disconnect: store the reserved server id and ticket in the profile, offer "Return to mission" in the lobby for 5 minutes | the most common complaint in co-op games on phones |
| Cross-server party finder: open parties in a MemoryStore sorted map, a "Join a party" list in the lobby, teleport to that lobby server | fills parties when the lobby you landed in is quiet [R20] |
| Quick match: a MemoryStore queue per map and difficulty that groups solo players into fours | no waiting at a gate |
| Private server support: keep parties inside the owner's VIP server | friend groups already pay for these [R12] |
| Matchmaking by clan level, or a soft power cap per difficulty | the interview's open fairness item [R8] |
| Soft shutdown: on a new release, teleport lobby players to a fresh server with the curtain up | updates without kicking anyone |
| Lobby practice dummy that shows a unit's damage at its level and the element wheel | teaches the wheel before the first match |
| Squad showcase: your four ninjas stand behind you on the gate marks while the party forms | party members see each other's units, like Aether's avatar row [R3], but with our units |
| Gate banners show the party's element cover (which of the four the squads bring) | nudges mixed teams before departure |
| Daily first-win bonus (double koban on the first win each day) | return reason before M7 quests. `quests.gift` already has the fields |
| Per-unit mastery tracks past Level 25 with cosmetic rewards | long tail without more power |
| Spectate a friend's match from the lobby | social pull, needs cross-server state |
| Data dashboard checks: alert on `SaveState` failing counts and load kicks | finds data trouble before players report it [R17] |
| Export and delete tooling for player data requests | the key pattern already supports it [R17] |
| Welcome back gift after 7 days away, through `inbox` | cheap re-engagement, field exists |
| Ready-check sound and haptic when the leader presses START | members on phones look away during forming |
