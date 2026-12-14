# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Shadow Clan Defense: a Roblox co-op tower defense (1 to 4 players, ages 13+, elemental ninjas against oni). Luau, synced with Rojo 7.7.1 (`rokit.toml`). Original art, names and levels.

The `CLAUDE.md` one folder up (`Farmhouse Editor`) is a different project. None of its commands, stack or UI rules apply here.

## Commands

Build all three places (run all three before calling a change done):

```powershell
rojo build default.project.json -o build/dev.rbxlx
rojo build lobby.project.json -o build/lobby.rbxlx
rojo build match.project.json -o build/match.rbxlx
```

Live sync into Studio: `rojo serve default.project.json` (port 34872; lobby 34873, match 34874).

There is no linter, formatter or command line test runner. `rojo build` does **not** parse Luau, so a build can pass with syntax errors. To check syntax, open a built place in Studio and run this in Edit mode:

```lua
local bad = {}
for _, root in { game.ReplicatedStorage, game.ReplicatedFirst, game.ServerScriptService, game.StarterPlayer } do
	for _, s in root:GetDescendants() do
		if s:IsA("LuaSourceContainer") then
			local ok, err = loadstring(s.Source, s:GetFullName())
			if not ok then table.insert(bad, err) end
		end
	end
end
return table.concat(bad, "\n")
```

Tests run inside a Play session through the `DevChecks` bridge (Studio MCP `execute_luau`, `Server` data model). `docs/testing.md` has the full command table and its limits.

```lua
return game.ServerStorage.DevChecks:Invoke("help")
return game.ServerStorage.DevChecks:Invoke("run", "upgradeSell", 5) -- one check, at 5x speed
return game.ServerStorage.DevChecks:Invoke("run", "all")
```

Each `execute_luau` call has its own `require` cache, so a test cannot set state on a live module directly. Go through `DevChecks`.

**The owner playtests** (`docs/decisions.md` TEST-2). Build, compile-check and look at your own feature once in Studio. No balance runs or stress tests until the owner asks.

## Architecture

**One source tree, three places.** `default` (lobby and match together, for development), `lobby` and `match` differ only in which folders they map and in `src/place/*/PlaceRole.luau`. `server/Boot.server.luau` starts the Core services, then requires `Lobby/Start` and `Match/Start` according to the role. Code in `server/Core` never requires `Lobby` or `Match`. Shared code must work in all three builds.

**Server owns state.** The client only sends requests and draws. `Remotes` are created at runtime through `server/Core/Remotes`. Every request handler is wrapped in `server/Core/Guard` (rate limit, argument types, caller, match state); `Match/Guard` plugs the match roster into it. A new remote without `Guard` is a bug.

**Platform services sit behind one table.** Only `server/Core` touches DataStore, Teleport, Marketplace, Policy, Messaging, Analytics and Badges, through `Core/Services`, which picks `Core/Real` or `Core/Mock`. Studio gets mocks unless `Config.DEV.realStore` or `realTravel` is on. Saves go through `Core/Save` (session locked); a new profile field needs a default and validation under `Core/Profile`.

**Data is in `src/shared`, not in logic.** Tunables are in `Config`, player-facing text in `Strings`, and content in data modules (`Units`, `Gear`, `Islands`, `Maps` with `maps/`, `waves/`, `mapart/`). `Maps` holds arenas (road, art, waves). `Islands` holds what a party picks on the Clan Map and what progress is keyed by. Ids are never reused.

**Client layout.** `client/core` runs in every place; `client/lobby` and `client/match` run by role. `src/ui` holds the kit and panels, and `client/core/Ui` is the shared widget layer. Phone layout and thumb reserves come from `ui/Layout`. Reduce motion and Low detail come from `client/core/Prefs` (touch devices start in Low detail). `src/first` is the loading curtain.

**Art falls back to code.** Image, mesh, product and place ids live in `shared` (`UiAssets`, `CharacterArt`, `Products`, `Config.PLACES`). An id of 0 means "not set": the code-drawn or Part-built version is used, and the shop or travel path stays closed. Keep that fallback when adding art.

**The world is built by code** (`server/Match/MapArt`, `server/Lobby/World`, `server/Core/Rig`). `places/dev.rbxlx` supplies the saved baseplate, spawn and lighting. It can also hold stale copies of old scripts, which have broken gates before (`docs/playtest-1.md`).

## Studio windows

At most two Roblox Studio windows open at once, across every agent and session (owner). Close yours as soon as the check is done.

## Rules that are easy to break

- Elements are opposed pairs, never a loop (Fire and Water, Wind and Earth): 1.5x on the opposite, 0.75x on the same, else 1x. Use `shared/Elements`. A new element arrives with its pair.
- Ninja limits: 30 per player, 80 on the whole field.
- Touch first: targets of 44 px or more, fitting 667 x 375 as well as 1920 x 1080.
- Lists of content (maps, ninjas, gates, players, rewards) are built from data and scroll or wrap for any count. No fixed item counts, widths divided by a number, or per-item positions.
- A role or state on a name (leader, ready) is a symbol badge, never a word stacked with the name.
- Frame budget on the stress scene: 900 draw calls and 500k triangles.
- The owner declined: defense posts, step-on gate pads, picking coins off the ground, art styles A to G, Blender models. Do not bring them back.
- Never publish places, spend Robux, create products or set prices. Those go in `docs/waiting-on-you.md`. Uploading this game's own images and models needs no approval.
- Do not push. The orchestrating session backs up to the private `origin`.

## Which document wins

`docs/decisions.md` (newest row first), then `docs/v1-grill.md` and `docs/playtest-1.md`, then the specs in `docs/design/`. Some older specs still describe the element loop, preset gates and the old Mission screen.

Gates are a collectible, player-placed system (`docs/design/gate-system-spec.md`). `Config.GATES.mode` is `"placed"`; `"preset"` is the one-line way back to the old fixed gates.

## Writing

Short sentences, plain words, no em dashes.
