# Testing through Roblox Studio MCP

How every milestone is tested without a person at the keyboard. Builders run these after each slice and record results here.

## 1. What the Studio MCP can and cannot do

Checked 2026-12-11 on Studio with `places/dev.rbxlx` open and Rojo syncing.

| Question | Answer |
|---|---|
| Start and stop Play | Yes. `start_stop_play` (`is_start` true/false). Solo Play only: 1 server + 1 client. |
| Multi-client test (1 server + 2 clients) | **No.** `start_stop_play` has no player count, and `get_studio_state` lists one `Client` and one `Server` DataModel. A real 2-player test needs the owner (`waiting-on-you.md`). |
| `execute_luau` on `Server` during Play | Yes. Runs with full access to the server DataModel. |
| Does it share the `require` cache with running scripts? | **No.** Each call gets a fresh module copy. A value written to `Match.Towers` in one call is gone in the next, and `Towers.onPlaced` is the module default, not the function Main set. So a test cannot call `Match.Towers` directly. Use the `DevChecks` bridge below. |
| Does `print` come back? | Not in the tool result. It does reach the Output log, so `get_console_output` shows it. Return a string to get it back in the result. |
| Long calls | A call that yields for 40 s returned fine. Over that, use `start` + `report` (below). |
| `execute_luau` on `Client` | Yes. It runs as the local player, so it can fire real remotes (`InvokeServer`) like an exploiter would. |
| `get_console_output` | Yes. The whole Output log of the session, server and client. |
| `screen_capture` during Play | Yes. Captures the client viewport with the HUD. |
| `user_mouse_input`, `user_keyboard_input`, `character_navigation` | Not used yet. Planned for M3 touch tests. |

Known Output noise: `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (3 lines at start). It is not from our code (not in `src/`). Treat it as clean.

## 2. The DevChecks bridge

`src/server/Dev/Checks.luau`. Main requires it and calls `Checks.attach`. In Studio this creates `ServerStorage.DevChecks`, a `BindableFunction`. Its handler runs inside the game's own VM, so it sees the live match.

Gate: `RunService:IsStudio()`. In a published game `attach` does nothing, no BindableFunction exists, `timeScale()` is always 1 and the dev flags are never set. ServerStorage never replicates to clients.

Call it from `execute_luau` with `datamodel_type = "Server"`:

```lua
return game.ServerStorage.DevChecks:Invoke("help")
```

Tables come back as JSON text. Errors come back as `error: ...`.

| Command | Does |
|---|---|
| `snapshot` | State, countdown, wave, timeScale, base HP and max, enemies alive and left, kills, gate pad paid/cost, each player's coins, each unit (id, unit, level, damage, spent, owner, target, x, z) |
| `timeScale n` | Sets `Config.DEV.timeScale` (0 to 20). Scales the build countdown, wave gaps, oni movement, unit cooldowns and pad ticks |
| `hold true/false` | Freezes the build countdown |
| `skipBuild` | Ends the build phase now |
| `newMatch` | Ends the current match and starts a fresh one, held in Build. Coins, units, pad and base reset |
| `coins n [player]` | Sets a player's bank |
| `place x z [facing unit player]` | Places a unit through the same handler the `PlaceUnit` remote uses (guard + `Towers.place`) |
| `upgrade id`, `sell id`, `target id` | Same handlers as the remotes |
| `standOnPad true/false` | Moves the character onto the gate pad, or back to spawn |
| `run [names] [timeScale]` | Runs checks and returns PASS/FAIL lines. Names: `all` or a comma list |
| `start [names] [timeScale]` | Same, in the background. Poll with `report` |
| `report` | `{ running, text }` |

`run` restores the previous timeScale and leaves a normal match running when it ends.

Hooks this needed outside `Dev/`: `Config.DEV = { timeScale = 1 }`; in `Main.server.luau` the remote handlers sit in a `handlers` table (same functions), Heartbeat `dt` is scaled, the countdown loop reads the dev flags, and a match generation stops an old spawner after a dev abort. At timeScale 1 with no flags set, the match plays exactly as before.

Not scaled: `Config.SHOT_TIME` (the 0.15 s delay before a hit lands) and animations. The win check gives the same result at 1x and 5x, so this does not matter yet.

## 3. Scripted checks (M1 acceptance)

| Check | Proves |
|---|---|
| `win` | (a) One Kaen at (8, -22), inside the lane bend, wins the wave |
| `lose` | (b) No units: the match is lost at base 0. A placement after the end is refused |
| `unaffordable` | (c) 249 coins for a 250 unit is refused and costs nothing. Exactly 250 works |
| `onPath` | (d) Lane centre and inside the clearance are refused; 0.5 studs outside is allowed. Only the allowed one is charged |
| `upgradeSell` | (e) Place, L2, L3, max refused, target cycles, sell refunds half of everything spent, selling twice is refused |
| `gatePad` | (f) 100 of 300 paid stays on the pad after stepping off. Paying the rest raises max HP by 5, heals to full, price 300 to 450 |
| `forged` | Bad unit, bad types, NaN, out of bounds, on the pad, unknown ids, someone else's unit, the 8-unit cap. All refused, no coins taken |

The `forged` check fakes another owner by swapping a unit's `owner` for a moment, because Studio Play has one player.

### Run them

Everything, at 5x, waiting up to 50 s:

```lua
local bf = game.ServerStorage.DevChecks
bf:Invoke("start", "all", 5)
local t0 = os.clock()
local r
repeat
	task.wait(1)
	r = game:GetService("HttpService"):JSONDecode(bf:Invoke("report"))
until not r.running or os.clock() - t0 > 50
return (r.running and "still running\n" or "") .. r.text
```

Quick ones only (no waves, about 3 s):

```lua
return game.ServerStorage.DevChecks:Invoke("run", "unaffordable,onPath,upgradeSell,gatePad,forged", 5)
```

One check:

```lua
return game.ServerStorage.DevChecks:Invoke("run", "win", 5)
```

Forged requests from the real client (`datamodel_type = "Client"`):

```lua
local R = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
local out = {}
local function try(name, ...)
	local ok, a, b = pcall(function(...) return R.PlaceUnit:InvokeServer(...) end, ...)
	table.insert(out, name .. " -> " .. tostring(ok) .. " " .. tostring(a) .. " " .. tostring(b))
end
try("on path", "kaen", Vector3.new(20, 0, -30), 0)
try("unknown unit", "oni_king", Vector3.new(8, 0, -38), 0)
try("pos string", "kaen", "8,0,-38", 0)
local ok, a, b = pcall(function() return R.UpgradeUnit:InvokeServer(424242) end)
table.insert(out, "upgrade forged id -> " .. tostring(a) .. " " .. tostring(b))
return table.concat(out, "\n")
```

### Routine for every slice

1. `start_stop_play` true.
2. `get_console_output`: no new errors.
3. Run the full suite above. All PASS.
4. `screen_capture` of the UI the slice changed.
5. `start_stop_play` false.

## 4. Results

### 2026-12-11, M1, harness first run

Full suite at timeScale 5, 21.7 s real:

```
PASS win: Won, base 4/10, kills 6, unit damage 540, coins 300, 10.3 s real
PASS lose: Lost, base 0/10, 9.4 s real
PASS lose/after-end: place -> The match is over
PASS unaffordable: 249 coins, cost 250 -> Not enough coins
PASS unaffordable/exact: 250 coins -> placed, 0 left
PASS onPath/centre: x 20 -> Can't place on the path
PASS onPath/inside clearance: x 24.5 -> Can't place on the path
PASS onPath/just outside: x 25.5 -> placed
PASS onPath/coins: charged only for the allowed one: 400 -> 150
PASS upgradeSell/place: -250 -> 1750
PASS upgradeSell/L2: -200 -> 1550, level 2
PASS upgradeSell/L3: -350 -> 1200, level 3
PASS upgradeSell/max: -> Max level
PASS upgradeSell/target: First -> Last
PASS upgradeSell/sell: +400 (half of 800) -> 1600
PASS upgradeSell/sell-twice: -> Not your unit
PASS gatePad/partial: paid 100/300, label "200"
PASS gatePad/persists: off pad: paid 100, coins 50
PASS gatePad/complete: max HP 10 -> 15, HP 15
PASS gatePad/price: price 300 -> 450, paid 0, coins 0
PASS forged/unknown unit: -> Unknown unit
PASS forged/unit as table: -> Unknown unit
PASS forged/pos as string: -> Bad request
PASS forged/pos NaN: -> Bad request
PASS forged/facing as string: -> Bad request
PASS forged/out of bounds: -> Out of bounds
PASS forged/on gate pad: -> Can't place on the gate pad
PASS forged/upgrade unknown id: -> Not your unit
PASS forged/sell id as string: -> Not your unit
PASS forged/target nil id: -> Not your unit
PASS forged/no cost: coins 5000 -> 5000, units 0
PASS forged/upgrade other's unit: -> Not your unit
PASS forged/sell other's unit: -> Not your unit
PASS forged/other's unit kept: coins 4750 -> 4750
PASS forged/cap: 8 placed, next -> Placement limit reached (8)
SUMMARY 35 passed, 0 failed, timeScale 5, 21.7 s real
```

`win` at timeScale 1: same result (Won, base 4/10, kills 6), 50.4 s real. So 5x is faithful.

Client forged remotes: on path, unknown unit, string position and an unknown upgrade id all came back `false` with the right reason. Coins unchanged.

Normal play at timeScale 1, fresh Play: the wave started on time when the countdown ended, oni spawned one per 1.8 s (5 alive after 8 s), Output clean apart from the known avatar warning. Screenshot: `testing/m1-normal-play.jpg`.

Note: one L1 Kaen in the best bend wins with only 6 of 12 kills. That is a balance fact for the M2 designers, not a bug.
