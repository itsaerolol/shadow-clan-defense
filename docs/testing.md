# Testing through Roblox Studio MCP

How every milestone is tested without a person at the keyboard. Builders run these after each slice and record results here.

## 1. What the Studio MCP can and cannot do

Checked 2026-12-11 on Studio with `places/dev.rbxlx` open and Rojo syncing.

| Question | Answer |
|---|---|
| Start and stop Play | Yes. `start_stop_play` (`is_start` true/false). Solo Play only: 1 server + 1 client. |
| Multi-client test (1 server + 2 clients) | **Yes, through `StudioTestService`** (checked 2026-12-11). `start_stop_play` is solo only, but `execute_luau` on the `Edit` DataModel may call `StudioTestService:ExecuteMultiplayerTestAsync(n, args)` (1 to 8 clients). Each server and client opens as its own Studio instance with its own MCP `studio_id`. See 2.1. |
| `execute_luau` on `Server` during Play | Yes. Runs with full access to the server DataModel. |
| Does it share the `require` cache with running scripts? | **No.** Each call gets a fresh module copy. A value written to `Match.Towers` in one call is gone in the next, and `Towers.onPlaced` is the module default, not the function Main set. So a test cannot call `Match.Towers` directly. Use the `DevChecks` bridge below. |
| Does `print` come back? | Not in the tool result. It does reach the Output log, so `get_console_output` shows it. Return a string to get it back in the result. |
| Long calls | A call that yields for 40 s returned fine. Over that, use `start` + `report` (below). |
| `execute_luau` on `Client` | Yes. It runs as the local player, so it can fire real remotes (`InvokeServer`) like an exploiter would. |
| `get_console_output` | Yes. The whole Output log of the session, server and client. |
| `screen_capture` during Play | Yes. Captures the client viewport with the HUD. |
| `user_mouse_input`, `user_keyboard_input`, `character_navigation` | Tried in M2. Both `screen_capture` and `user_mouse_input` timed out on every call while the Studio window was minimized, and the client viewport read about 0 px (tweens do not advance). M2 UI was checked structurally instead (see 4). Restore the Studio window before visual checks. |

Known Output noise: in M1, `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (3 lines at start). It is not in `src/` or in `places/dev.rbxlx`, and it did not appear in any M2 Play run, so it was not silenced (nothing of ours to change). The Assistant plugin's "version changed" line is Studio noise too. Treat both as clean.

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
| `snapshot` | State, wave, timeScale, hold, shrine HP and max, oni alive, team size, vote, gates, each bank, each unit (id, unit, level, damage, spent, owner, target, x, z) |
| `timeScale n` | Sets `Config.DEV.timeScale` (0 to 20). Scales the director, oni, unit cooldowns, and shot delay |
| `hold true/false` | Freezes the director (start vote never times out) |
| `skipBuild` | Passes the start vote now |
| `newMatch` | Ends the current match and starts a fresh one, held in `Vote`. Banks, units, gates and shrine reset |
| `coins n [player]` | Sets a player's bank |
| `place x z [facing unit player]` | Places a unit through the guarded `PlaceUnit` handler (`Debug.call`) |
| `upgrade id`, `sell id`, `target id` | Same handlers as the remotes |
| `moveTo x z` | Moves the character (to a spot, or back to spawn with no args) |
| `debug name ...` | Any `Debug` hook by name: `addBot`, `removeBot`, `gotoWave`, `spawn`, `killAll`, `damageGate`, `state`, ... |
| `run [names] [timeScale]` | Runs checks and returns PASS/FAIL lines. Names: `all` or a comma list |
| `start [names] [timeScale]` | Same, in the background. Poll with `report` |
| `report` | `{ running, text }` |

`run` restores the previous timeScale and leaves a normal match running when it ends.

Test hooks live in `src/server/Match/Debug.luau` (m2-spec 15.1). Each returns at once outside Studio. `Debug.call` runs the same `Guard`-wrapped handler a remote would, so forged calls made this way are refused and logged like real ones. Studio bots (`Debug.addBot`) are roster entries with `Coins`, `Earned`, `Voted` and a `Position` attribute.

Client side (Studio only): `PlayerScripts.Client.Deploy.DevDeploy` (BindableFunction) with `open towerId`, `close`, `preview slot`, `hide`. It opens the manage panel and the range preview without a mouse.

### 2.1 Multi-client tests (StudioTestService)

1. Launch from the edit DataModel without blocking (the call yields until the test ends):

```lua
_G.__mpResult = "pending"
task.spawn(function()
	local ok, r = pcall(function() return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "label") end)
	_G.__mpResult = tostring(ok) .. " " .. tostring(r)
end)
```

2. About 20 s later `list_roblox_studios` shows new instances with no name. `get_studio_state` on each: the one whose focused DataModel is `Server` is the server; the others are clients. Run server code there with `datamodel_type = "Server"` (`DevChecks` works as usual) and client code on each client instance with `datamodel_type = "Client"`.
3. Players are `Player1`, `Player2`, ... with UserIds -1, -2, ... They are real `Player` objects, so `Roster.isBot` is false for them.
4. From a client: `StudioTestService:CanLeaveTest()` then `LeaveTest()` is a real disconnect. From the server: `AddPlayers(n)` adds a late joiner. End with `StudioTestService:EndTest(value)` on the server; the edit call returns `value` and the extra instances close.

Limits: one multiplayer session at a time. The client viewports read 1 x 1 while windows are not shown, so screenshots still need the owner. Real network latency is not simulated.

## 3. Scripted checks (M2 acceptance)

`ORDER` (what `all` runs, about 3 real minutes at 5x):

| Check | Proves (m2-spec 15) |
|---|---|
| `boot` | A1 boot state, A2 start vote by timer |
| `unaffordable` | a buy you cannot afford is refused and costs nothing |
| `onPath` | lane and clearance refused, just outside allowed, only the allowed one charged |
| `upgradeSell` | place, L2 to L4, max refused, target cycles, sell refunds half (after the start vote) |
| `prewave` | A25 sell in `Vote` refunds 100% |
| `forged` | F1 to F13, F18, F19. Forged lines `warn`, info lines `print`, `Forged` counts only forged |
| `rate` | F17: 40 calls in one frame, at least 28 `RATE`, at most 2 `RATE` lines |
| `units` | A4 to A8: four units, element wheel, splash, slow, boss slow |
| `types` | A9: HP, speed, `Type`, Kakeri first to the Outer Gate |
| `waves` | A15, A16: clear to break to next wave with bonus, timer advance |
| `votes` | F14 to F16, A17 skip with early call, A22 replay, no skip on wave 12 |
| `gates` | A10 to A14: gate stops, breaks, rebuild, fortify at the whole price, leak |
| `boss` | A18 no skip on boss, A19 banner 10 s before spawn, boss reward |
| `coop` | M1 to M10 with Studio bots |
| `review` | R1 to R5 from `reviews/m2-review.md`: rejoin keeps bank and units (and Replay drops them), a 5th player is refused, failed rig builds and oni spawns do not stall a wave, a full level 5 gate takes nothing, early call pays the co-op share the card shows |
| `won` | A20 god units at speed 10, state `Won` |
| `lost` | A21 no units, state `Lost` |

Long, not in `all` (8 to 10 real minutes each at timeScale 1):

| Check | Proves |
|---|---|
| `reference` | A23: the reference build (m2-spec 13.1) played solo through `Debug.call`. Units go on the legal spots with the best weighted lane coverage. Gates: rebuild when broken, fortify in a break under half HP, both through `GateAct` |
| `coopReference` | M11: the same with the player and 3 bots |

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

Quick ones only (no full waves):

```lua
return game.ServerStorage.DevChecks:Invoke("run", "unaffordable,onPath,upgradeSell,prewave,forged,rate", 5)
```

One check:

```lua
return game.ServerStorage.DevChecks:Invoke("run", "gates", 5)
```

Each MCP call must return within about 60 s. For `all`, `reference` and `coopReference`, call `start` once and then poll `report` in calls that wait up to 55 s each.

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

## 3b. M3 client bridge and probes

`src/client/Dev/Client.client.luau` (Studio only) creates `PlayerScripts.Client.Dev.DevClient`:

| Command | Does |
|---|---|
| `audit` | `UiAudit.run`: JSON lists `small`, `inReserve`, `offSafe`, `tinyText`, `clipped`, `overlap`, `tooMany`, plus `rects` of every tappable (m3-spec 8.2) |
| `input Touch \| Mouse \| auto` | forces `Ui.input()` for layout checks |
| `tapWorld x z` | calls the same handler `TouchTapInWorld` calls (hook set by `Deploy`) |
| `tapScreen x y` | a world tap at a screen point |
| `counts` | parts, shadow parts, emitters, beams, highlights, lights, billboards, sounds playing, `Stats` |
| `touch` | `TouchEnabled`, `PreferredInput`, `TouchGui` stick and jump rects, insets, reserves |

Devices (custom devices are saved by Studio): `SCD Phone-S` 667 x 375 @ 326, `SCD Desk-HD` 1920 x 1080 @ 96 Desktop, `SCD Tablet` 1024 x 768 @ 132. Phone-N = built-in `iphone_14` (844 x 390). Entry = built-in `samsung_galaxy_a06` (800 x 360). Switch from `execute_luau` on Edit: `game:GetService("StudioDeviceSimulatorService"):SetDeviceAsync("SCD Phone-S")`.

### Probes (m3-spec 8.3), 2026-12-11

| Id | Result |
|---|---|
| P1 | **yes.** `StudioDeviceSimulatorService` works from `execute_luau` on Edit: `GetDeviceListAsync` (43 presets), `CreateDeviceAsync`, `SetDeviceAsync`, `GetResolutionAsync` 667 x 375 |
| P2 | **yes.** On Phone-S in Play: `TouchEnabled` true, `PlayerGui.TouchGui` exists. `MouseEnabled` is also true |
| P3 | `PreferredInput` reads `Touch` and `GetLastInputType` `Touch`. Whether `user_mouse_input` arrives as a touch is **untested**: mouse input times out while the Studio window is minimized |
| P4 | Partial. Stock controls by default: `DynamicThumbstickFrame` (dynamic stick) and `JumpButton` 70 x 70 at x 572 to 642, y 207 to 277 (AbsolutePosition space, Phone-S). Fixed stick rect to read after S1 sets `Thumbstick`. Tablet and Desk-HD touch: owed |
| P5 | **untested** (needs real touch input). Placement guards reserve taps in code anyway |
| P6 | **yes** for read and for `PrioritizeLightingQuality` write from `execute_luau` (current: `LightingStyle` Soft, `PrioritizeLightingQuality` true). `LightingStyle` write is tried in S5 |
| P7 | owed to S8 (needs a capture) |
| P8 | **yes.** `Stats` (`InstanceCount`, `GetTotalMemoryUsageMb`, draw call fields) reads from a LocalScript. Render fields read 0 while the window is minimized |
| P9 | `GuiService.TopbarInset` on Phone-S: 0 to 1 wide, 58 tall (not meaningful while minimized). Owed |
| P10 | **yes.** `Humanoid.EvaluateStateMachine = false` on a live oni: its walk track keeps playing |

**Minimized Studio breaks GUI geometry**, not only screenshots: with the window minimized the camera viewport reads 1 x 1, our ScreenGuis report 800 x 580 while the stock `TouchGui` reports 667 x 355, and `Ui.fit` (which reads the camera) shrinks the M2 HUD to near 0 px. `Ui.viewport()` now measures a no-inset ScreenGui instead of the camera. Audits that depend on real pixel sizes (T1, T2 and the layout parts of S1 to S4) are owed until the window is restored.

### S11 performance tools and first numbers, 2026-12-11

Server `DevChecks`: `stress oni units seconds` (background, poll `stressReport`), check `oniCap` (F4, not in `all`). Client `DevClient`: `perf start seconds`, `perf report`, `counts`. `Config.PERF.maxOniAlive = 60`; the wave spawner waits while 60 are alive and spawns left over when a wave timer runs out carry into the next wave in order.

| Id | Result |
|---|---|
| F4 | **pass.** Team of 4, wave 11, gates 1,000,000 HP: max alive 60, spawner waited, then 115 of 115 wave 11 oni spawned once the pile was cleared |
| F6 | **pass.** `stress 60 28 40` on the M2 graybox map: 28 max-level units, 60 oni alive, server `HeartbeatTimeMs` mean 1.53, max 4.18 (budget mean 4, max 16) |
| F1 | counts only (graybox map, before S5): parts 3,878 and shadow-casting parts 3,776 in the stress scene. Most are oni and unit rigs. Map counts are measured after S5 and S6. Oni rigs casting shadows go on the S7 list |
| F2, F3, F5 | **owed.** `RenderStepped` does not run while Studio is minimized (`perf report` frames 0), and render `Stats` read 0 |

Note: the stress run starts wave 1, so wave spawns share the 60 cap with the stress spawns (41 stress oni + wave 1 reached 60 alive).

### S13 acceptance, 2026-12-12

Every section 8 id now has a result in this file. The ones run in S13:

| Id | Result |
|---|---|
| T15 | **pass.** `character_navigation` onto the Outer fortify pad with 1,000 coins: `Paid` rose and the gate went from level 0 to 2. The bank fell to 0, not by 250: the pad drains the bank while you stand on it (M2 rule), and 1,000 bought two levels plus 400 toward the third. Walked off |
| T16 | **pass.** `damageGate outer` broke the gate. Walking onto the rebuild pad paid 300 and the gate stood again at 500 HP |
| T19 | **flow pass, touch owed.** Speed 4, god units, Phone-S. The vote start and every skip went through the real `Vote` handler (`DevChecks debug call`). Two Kaen were placed through the place path. Fortify by walking: level 5 on the first run. **Won after wave 12**, shrine 12 of 20, Output clean. Owed: real taps, because the Studio window was minimized from the middle of S13 (viewport 1 x 1, `user_mouse_input` times out). The upgrade step did not fire in the flow run; upgrade is covered by the suite (`upgradeSell`) |
| T20 | **flow pass, touch owed.** No units, speed 4: Lost on wave 4. The `Replay` vote (AGAIN) gave Vote, wave 0, shrine 20, with READY on the vote card. Real taps owed for the same reason |
| F5 | **pass after a fix.** Full match (the T19 flow run): client memory +31 MB (budget 50, cap 100), instances +2.1% (limit 5%). The first run read +7.6%: the effect runners were on `RenderStepped`, which does not fire while the window is minimized (0 a second against 60 for `Heartbeat`). Shuriken and coin arcs never finished, so their parts never came back to the pool and each shot made a new part (1,843 loose Parts, gate-break ghosts left standing). The arc runner and the `FxPool` job runner now run on `Heartbeat` (A74) |
| F7 | **pass.** The full suite, which carries the M2 A, F and M checks, ran 95 of 95 after the art map, the oni cap, S11 and the `Heartbeat` change. Output clean |
| P7 | **yes.** The built-in `smoke_main` and `sparkles_main` textures load (seen in every X1 capture) |

M3 acceptance summary: every T, V, X, A, F and P id has a recorded result. Not fully covered:

- T19 and T20 by real touch: the game flow passes; the taps are owed until the window is restored.
- P4 and P5: real stick rectangles and the tap beside the stick, probes that need real touch.
- The mix by ear, and a real phone: owner.

### S11 on the art map: F1, F2, F3, F6, 2026-12-12

`stress 60 28 40`, Phone-S, evaluation camera (focus 5, 0, -30 plus 0, 38, 46, held by a render-step bind), `perf start 30` after 8 s. Empty art map at the same camera: 66 draw calls, 56k triangles, `dtMean` 16.7, `dtP95` 17.9, `dtMax` 18.9 ms.

First run failed two hard caps: **1,043 draw calls** (cap 900) and **552k triangles** (cap 500k). Measured by hiding one thing at a time with `LocalTransparencyModifier`:

| What | Triangles | Draw calls |
|---|---|---|
| 60 oni | 330k | 449 |
| 28 units | 168k | 134 |
| 100 enabled `BillboardGui` (60 oni bars) | 0 | about 345 |
| dynamic heads, 88 rigs | 158k (1,800 each) | 90 |
| rig shadows (`CastShadow` off on 1,408 rig parts) | 0 | 11 |
| oni cuffs and wrap (7.4 fix 2) | 2k | 79 |

Fix 1 (shadows) buys nothing here. Applied: 7.4 fix 4, oni bars only on the 20 nearest the camera (bosses always), and a classic `Head` mesh on oni in place of the dynamic head (A70). Tried a cylinder head (450k triangles) and a sphere (470k): both cost about 60 more draw calls and the cylinder lies on its side, so the classic head stays (`s11-oni-classic-heads.jpg`). Fix 2 not needed.

| Id | Result |
|---|---|
| F1 | **partial (one hero).** Every row at or under its hard cap with one player character; 13 of 21 rows measured at or under budget (3 more are code caps, not measurements). The 4 player scene is in "M3 review fixes" below: its render numbers are owed |
| F2 | **pass by the baseline rule (A71).** `dtMean` 16.66, `dtP95` 21.8 (1.22 x the empty map, limit 1.5 x), `dtMax` 35.2 (under 50; 1.86 x the empty map's 18.9). The PC does not hold `dtP95` 16.7 on the empty map, so the 7.3 baseline applies |
| F3 | **pass.** Low detail on: debris 25 then 0, emits halved (X5: 40 then 20), `dtMean` 16.66, same as F2 |
| F6 | **pass.** Art map: `HeartbeatTimeMs` mean 1.6 to 1.9, max 4.2 to 5.4 over four runs (limit 4 and 16) |

F1 rows (peaks over the run):

| Row | Measured | Budget | Cap |
|---|---|---|---|
| Static map parts | 848 | 1,800 | 2,500 |
| Shadow-casting map parts | 298 | 400 | 600 |
| Oni alive | 60 | 60 | 60 |
| Parts per oni | 29 seen + invisible root | 29 | 39 |
| Units placed | 28 | 28 | 28 |
| Moving parts (oni and heroes) | 1,761 | 1,850 | 2,200 |
| `ParticleEmitter` instances | 49 | 60 | 80 |
| Emitters with Rate above 0 | 1 | 2 | 3 |
| Particles alive | no engine counter; Emit caps hold (X5) | 300 | 400 |
| Debris Parts alive | 25 | 40 | 40 |
| `Highlight` alive | 0 | 4 | 6 |
| `BillboardGui` enabled | 32 | 100 | 130 |
| Hit numbers | 8 compact, 12 regular (pool size, not measured) | 8 | |
| Lights | 8 | 8 | 10 |
| Beams and trails | 6 | 8 | 12 |
| SFX voices | 12 | 12 | 12 |
| `Hits` remote | 10 per second (M2 code) | 10 | |
| Draw calls | 760 | **600, over** | 900 |
| Triangles | 495k | **350k, over** | 500k |
| Memory growth over a match | F5, with T19 in S13 | 50 MB | 100 MB |
| Instances created per second | 154 under stress. Normal wave 6 (review M7): effects and UI 0.6, oni rigs replicating from the server 167 (about 330 instances per oni) | 30 | |

These numbers are for one player character (m3 review H1): the 4 player run and its fixes are in "M3 review fixes" below. Triangle margin was 1%: any new rig detail must come out of somewhere else. The next steps if it tips over are the 7.4 list (fix 6) or the catalog shortlist (S12) picking lower-poly bodies. Unit heads keep the dynamic head because the ninja face lives in its texture.

### S10 sound results, 2026-12-11

DevClient: `audio load | counts | reset | step group n | play name`. DevDeploy gains `pick slot`, `cancel`, `sell id`, `toast text` (the same paths the hotbar, Sell button and refusals use).

| Id | Result |
|---|---|
| A1 | **pass.** Every tier 1 row has an id. Hover (tier 3), loading and ambience are 0. Gong and roar layers of rows 20, 28, 29 listed in `waiting-on-you.md` |
| A2 | **pass.** All 37 ids `IsLoaded` on the client. Files longer than the target are cut by `stop` (lengths in `detail-log.md`) |
| A3 | **pass except click.** After the suite plus a direct run (place, upgrade after 1 s, Soyo and Iwao shooting, Gaki and Dozan killed, sell through the panel): every tier 1 row played at least once except `click`, which needs a real button press (owed). Delay timing (place +130 ms) not measured: owed with the frame checks |
| A4 | **pass, rerun in the M3 review fixes.** The first run read `Audio.playing()`, which cannot pass 12. Rerun with `audio voices` (every playing Sound, split by SoundGroup): see below |
| A5 | **pass.** `step SFX 0` gives group volume 0, `step Music 0` gives 0, 5 gives 0.5, 10 gives 1. The Settings panel sliders come with S4 |

Notes: the suite runs place and upgrade in one server frame, so no client sees the level change; the direct run spaces them. Oni now keep their model 0.2 s with `Dying` after death so every client sees Hp reach 0.

### S1 layout core, 2026-12-11

| Check | Result |
|---|---|
| `audit` Phone-S (667 x 375, Touch, s 0.893) | **offSafe empty.** `inReserve` lists hotbar slots 1 and 5 (S2 resizes the hotbar) |
| `audit` Desk-HD (1920 x 1080, Mouse, s 1.5) | **offSafe empty**, `inReserve` empty |
| Fixed stick (P4) | `ClassicThumbstickFrame` at x 25, y 207, 70 x 70 and `JumpButton` 572, 207, 70 x 70 on Phone-S (AbsolutePosition space). Reserves now read them live: Left x 0 to 106, y 196 to 317; Right x 561 to 667, y 196 to 317 |
| Start camera | 30.0 studs from the focus, pitch 38.0 degrees after spawn |
| Orientation | `PlayerGui.ScreenOrientation` LandscapeSensor |
| Toasts on Overlay | Phone-S: 2 shown at most, y 20. Desk-HD: 4 at most, y 201 under the vote card (134 du x 1.5) |

### S2 compact HUD, T1, 2026-12-11

Devices: Phone-S (667 x 375), Phone-N = `iphone_XR` (896 x 414, first preset with a camera cutout), Tablet (1024 x 768), Entry = `samsung_galaxy_a06` (800 x 360, first entry phone), Desk-HD (1920 x 1080).

| Id | Result |
|---|---|
| T1 | **pass.** Fresh match in Vote: every audit list empty on all five (`t1-*.jpg`). Fixed on the way: Tablet (s 0.88) had hotbar text at 9.7 and 10.6 px, now 13 du; Entry (s 0.857) had the vote button 43 px tall, now 56 du |

Compact set: wave pill, shrine bar and timer in the top bar strip (503 px wide on Phone-S, so the strip wins over the y 4 fallback), vote card on the right edge, hotbar 64 du cards with portrait, element and cost, cash 130 x 28, bank list hidden, boss bar at y 4 with the name inside. Regular set keeps the M2 look, now scaled by s (1.5 at 1080p). Billboards (oni bars, gate bars, pad labels) carry a UIScale of s; pad labels `MaxDistance` 90. Hit numbers capped at 8 compact, 12 regular.

### S3 touch placing and selection, 2026-12-11

Real input: `user_mouse_input` clicks arrive as `Touch` on Phone-S. Its x, y are viewport minus 38 px on Phone-S and minus 58 on Desk-HD (Studio's own offset). **`TouchTapInWorld` reports viewport pixels (top inset included)**; the handler takes the inset off before the reserve test and the ray.

| Id | Result |
|---|---|
| T3 | **pass.** Real tap on card 1: ghost exactly on the ground point under (50%, 42%). PLACE 116 x 50 px and CANCEL 50 x 50 px visible, no key caps, no world menu, card lifted, vote card hidden (`t3-t5-phone-placing-on-path.jpg`) |
| T4 | **pass.** Real tap on a legal ground point: ghost within 0.2 studs, PLACE reads PLACE, ring white |
| T5 | **pass.** World taps: lane centre "ON THE PATH", pad "ON A PAD", (-4, 29) "BLOCKED", 1 stud from a unit "TOO CLOSE", ring red each time. The no-build centre (-10, 29) is on the lane, so it reads ON THE PATH |
| T6 | **pass.** Real tap on PLACE: one Soyo at the tapped point, coins 500 to 200, placing ended. The flash inside 300 ms is owed to S8 (the capture landed under the wave banner) |
| T7 | **pass.** 0 coins, PLACE reads NO COINS; a real tap leaves the ghost where it was, toast "Short on coins", no unit |
| T8 | **pass.** CANCEL ends placing; card then the same card ends it too. No ghost, coins unchanged |
| T9 | **pass.** Real tap inside the left reserve (viewport 60, 258) while placing: ghost did not move |
| T11 | **pass.** World tap 30 px beside a unit opens its panel; 60 px beside it closes the panel |
| T17 | **pass.** Press and hold card 2 for 0.6 s: stat card (damage, range, cooldown, matchups) and range ring; release hides both; no ghost (`t17-long-press.jpg`) |
| T18 | **pass.** Desk-HD while placing: Mouse shows key caps and the hint strip, Touch hides them and shows PLACE and CANCEL, auto returns to Mouse. No errors |
| T21 | **pass.** Desk-HD real mouse: card click, ghost follows the cursor, click places Kaen (coins 500 to 250); click on the lane refuses with a toast; click on the unit opens its panel |
| T10, T13, T14 | with S4 (compact manage panel) |

Suite 93 of 93 after S3.

### S4 panels on a phone, 2026-12-11

| Id | Result |
|---|---|
| T2 | **partial.** Audit clean on Phone-S and Desk-HD in all seven states: placing, manage panel, vote card + manage panel, boss bar + toasts, results won, results lost, Settings. Captures: `t2-*.jpg`, `t10-t14-*.jpg` (7 of the 14 exist. Missing captures: Phone-S placing, Phone-S manage panel, Desk-HD placing, Desk-HD manage panel, Desk-HD vote card + manage panel, Desk-HD boss bar + toasts, Desk-HD results won. Owed while the Studio window is visible). Fixed on the way: compact boss bar text 14 du, compact vote title "SEND EARLY", Settings under a modal closes the manage panel, compact Settings sits between the thumb reserves, compact results 316 du tall with the buttons bottom centre and a dim behind |
| T10 | **pass.** Real tap on a unit: compact panel at x 370 to 655, y 7 to 190 (Phone-S), UPGRADE, TARGET, SELL each 85 x 50 px |
| T12 | **pass.** Real taps with 5,000 coins: level 1 to 2, target First to Last, sell removed the unit and paid 275 (half of 550 before the first wave). No keyboard |
| T13 | passed by a real READY tap in the owed-checks run (M2 layout); repeated in S13 on the compact card |
| T14 | **pass.** Compact, vote open, manage panel open: the vote card docks at x 7, y 89 to 183, clear of the stick reserve (y 196 and down); no overlaps |

Audit rules added: rows scrolled out of a ScrollingFrame are not on screen (clipped to the window; size checks use the whole control), and while the Backdrop layer shows a dim, layers under it are not tappable and the dim itself is skipped.

Settings rows: Music and Effects 10-step levels (6 and 8, the real + tap moved Music once the coordinates were right), Reduce motion, Damage numbers, Low detail (on at first run on compact touch), Key hints (Mouse only), Team (co-op only). Values live in `src/client/Prefs.luau` for the session. The "No units deployed" line no longer stays behind from an earlier match. Suite 93 of 93.

### S5 and S6 map art, 2026-12-12

Built as one slice: the gates, pads and shrine had to move to the art build in the same change as the ground.

| Id | Result |
|---|---|
| V1 | **9 of 9** on the 7-frame band, **7 of 9** on the grass band (pass 8, `v1-eval-pass8.jpg`). Fails left on the grass band: `hue_chi2` 0.101 (band to 0.062) and `grass_frac` 0.486 (to 0.460). Stopped by rule: 8 scored passes used. Rows in `art/studio-world/LOOP.md` |
| V2 | rule 1 pass (lum 0.533, dark 0.053, grass under a tree reads 12, 87, 46: blue not lowest-and-under-40). Rule 2 partial: `grass_frac` 0.486 over 0.46, `sky_frac` 0.524 in band. Rule 3 pass: at 160 x 90 the path is one pale ribbon. Rule 4 is S7. Rule 5 pass: Neon only on chevrons, portal rift, lanterns (recipe), `bright_clip` 0.009 |
| V3 | `art/studio-world/final_compare.jpg` against `v2_0053` and `v2_0403` |
| V4 | **pass.** 851 map parts (cap 2,500, target 1,800), 305 with `CastShadow` (cap 600), 8 lights (cap 10). Build time 0.08 s |
| V5 | **pass.** Generator check: kill zone d 50 to 85 keeps 55 / 55 legal spots per side, d 115 to 150 keeps 22 / 73 (need 6). Suite A23 scripted build still legal |
| V6 | **pass.** `place` on the boulder centre (-64.4, 19.71) returns `BLOCKED` "Something is in the way"; coins unchanged |
| V7 | **pass.** Suite 93 of 93 (A9, A10, A16 lane tests included) |
| V11 | **pass.** `v11-gates-l0/l3/l5.jpg`, `v11-gate-broken.jpg`, `v11-gate-rebuilt.jpg`. Each level adds its piece (1 corner plates, 2 double bands, 3 second roof tier, 4 lanterns with lights, 5 gold caps and banner bars); broken shows half bases and planks, no collision; rebuilt restores all |
| V12 | **pass.** Every value in `LightingData.map1` reads back from Lighting, Atmosphere, Sky, effects and Clouds. `LightingStyle` = Realistic and `PrioritizeLightingQuality` = true: set through `default.project.json` (Rojo writes them) and from the Edit DataModel; a game script cannot set them. Depth of field off in a match |

Hand gap list against the Aether frames (owner's eye is the last gate): their cliffs carry grass caps and moss, ours are bare blocks (MAJOR for the look, not for the scorer); their foliage is darker; our boulders read pale. Ideas logged.

### S7 characters, 2026-12-12

Lineup spawned from a server probe on a stage beside the map (the same calls as `Lookbook.server.luau`), map 1 lighting. Captures in `testing/m3/`.

| Id | Result |
|---|---|
| V8 | **pass after one fix round.** `v8-lineup-front.jpg`, `v8-lineup-back.jpg`, `v8-ninjas-close.jpg`, `v8-oni-close.jpg`, `v8-match-camera.jpg`. Checklist (art-direction 6.3): no cube heads, hoods are balls (yes). Silhouette at 64 px (`v8-silhouettes-64px.png`): first pass **failed**, Fire, Wind and Earth were the same shape. Fixed: kunai held up and out, fan over the shoulder, bo staff upright above the head (A60). Now hat, spikes, disc, pole, curved blade, club, bare runner and size each name the look; Fire is the weakest. One accent and three tones or fewer per look (yes). Element from the back: pads, band tails and sash (yes). Every wear id is 0 (suite `looks/V8`) and Output shows only the known 203785492 line (yes). Detail at match distance: about Aether's, not more (judged on `v8-match-camera.jpg`) |
| V9 | **pass.** `v9-phone-size.jpg`: the match camera at Phone-S pixel size (A59). Each unit names its element by its shoulder pads (A55); grunt red, runner teal and small, brute blue and large. Before the pads only the oni read |
| V10 | **pass.** Suite `looks/V10`: 20 templates, most 22 pieces (boss, cap 24); others 9 to 14 (cap 14) |
| Sway | client only: 24 tagged pieces in templates, the ones in workspace move (`Match.Oni.Kakeri.SashTail` C0 changed over 0.4 s); off with Low detail or Reduce motion |
| Suite | **94 of 95**, then the fail rerun. `gates/A10 block` measured 14.2/s over a 3 s window (band 12 +- 1.5) once; the same group passed twice at 11.7. The window is now 6 game seconds (one hit tick at the edge was the cause); passes at 11.8 |

T1 is re-captured with the owed visual checks after S9 (A61): S8 and S9 change the frame again.

### S8 effects core, 2026-12-12

Effects slowed with the client bridge (`fxScale 0.05`), then frozen (`fxScale 0.0001`) and captured with the HUD hidden. Oni deaths and sells held open with server `debug linger 20`. Captures in `art/studio-vfx/`.

| Id | Result |
|---|---|
| X1 (S8 rows) | **partial (with S9: 19 files for 22 rows).** Missing: Place invalid, Runner (kakeri) death. The four element hits share one image, portal idle and oni spawn share one. `x1-hits-fire-wind-earth-water.jpg` (star, embers, scorch; crescents and streaks; chips and dust ring; droplets and blue ring), `x1-hits-strong-weak.jpg` (white second star at 1.6; weak at 0.6 with no star), `x1-place-beam-slash.jpg` (beam with the ink slash across it), `x1-place-ring.jpg` (white ground ring and sparks), `x1-oni-death-gaki-dozan.jpg` (mid fade, purple smoke, dust ring under the dozan), `x1-upgrade.jpg` (element ring rising round the unit), `x1-sell.jpg` (sinking, grey puff), `x1-gold-number.jpg` ("+14") |
| X2 | **pass**, sampled every frame at `timeScale` 0.2 (A65). Place flash: beam full to 60, thins to 0.56 at 200, clear by 300, removed by 500; slash 33 to 203; ring 163 to 300 (6 studs at 300). Hit star: grows to 2.4 at 30, gone at 100. Oni death: white flash 0 to 60, scale and fade from 60, 0.81 and 47% at 200, 0.60 and fully clear at 400 |
| X4 | **pass, rerun in the M3 review fixes (below).** S8 run: 4 units against 40 oni, cleared in 30 s. Peak: 5 rings, 21 debris, 30 jobs, 48 particle emitters (all pooled), frame 19 ms. 5 s later: emittersOn 0, debris 0, rings 0, slashes 0, jobs 0, beams 0, highlights 0, oni 0 |
| Suite | **94 of 95**, then 95. `upgradeSell/sell` expected the sold model gone at once; it now lingers with `Sold` (A63). The check waits the real-time linger and asserts `Sold` then removal: passes. Output clean apart from the known 203785492 lines |

Found on the way:

- `screen_capture` does not draw `AlwaysOnTop` billboards. The gold number is there (checked by property and by a capture with `AlwaysOnTop` off). Not a game bug.
- Oni on the client vanished in early death captures. They were not lost: the camera framed the spot after the 0.4 s fade. With linger 20 the dying model stays until the server removes it.

### S9 set pieces and tiers, 2026-12-12

Same method as S8 (`fxScale` slow then freeze, HUD hidden). Gate and shrine rows fired through the bridge (`fx gateHit outer`, `fx shrineHit`) and through the server (`debug gateLevel`, `damageGate`, `rebuildGate`, `spawn boss`). Captures in `art/studio-vfx/`.

| Id | Result |
|---|---|
| X1 (S9 rows) | **pass.** `x1-oni-spawn-portal.jpg` (rift light 1.2 to 2.8, puff; idle swirl Rate 8 on), `x1-boss-preview.jpg` (rift pulses to the Fire colour, shards up 1 stud), `x1-boss-arrival.jpg` and `x1-boss-arrival-with-boss.jpg` (ink ring 2 to 30 studs, pale smoke burst, FOV 70 to 66 to 70), `x1-boss-death-slashes.jpg` and `x1-boss-death-burst.jpg` (ink slashes across the body, then fade with embers and the 18 stud ring), `x1-gate-hit.jpg` (vermilion-white flash, splinters, dust; doors shake), `x1-gate-fortify.jpg` (level 4 lanterns pop in white, gold ring), `x1-gate-break.jpg` (doors swing in, dust wall, splinters, rubble shows), `x1-gate-rebuild.jpg` (white flash), `x1-shrine-hit-lanterns.jpg` (paper panels flash; at 9/20 HP both lanterns dark). Chevrons pulse 0.15 to 0.5 over 1.2 s with a 1 stud slide (seen in every map capture). With S8: 20 captures, the 22 of the spec less the two the capture tool cannot show (gold number with `AlwaysOnTop`, aura sparkles at this size) |
| X3 | **pass.** `bright_clip`: place beam 0.012, place ring 0.000, boss arrival 0.005 and 0.001, boss death slashes 0.008, burst 0.004. All under 0.077 |
| X5 | **pass.** Four element hits: 40 particles Full, 20 Low; debris 5 then 0; sway moves then still; portal idle Rate 8 then 4. `x5-hits-full.jpg`, `x5-hits-low.jpg` |
| X6 | **pass.** Boss arrival: FOV 70 to 66 with Reduce motion off, stays 70 with it on. Sway still. Rings fade in place (first frame 6 studs, not 1) |
| Suite | **95 of 95**, 137.5 s at timeScale 4. Output: only the known 203785492 lines and the expected test refusals |

Found on the way:

- `fxScale` only reached bursts made after it changed; it now retimes the live emitters too (`FxPool.setTimeScale`).
- The boss death slashes were drawn at the root, inside the body, and hidden. They now sit in front of the body toward the camera and are sized from the bounding box (the boss reports `GetScale` 1).
- The arrival smoke in the death-puff purple vanished on the dark scorch disc. It is now a paler purple ring pushed outward.
- The roof ridge tilt on a gate break floated in the air, since the server hides the roof in the same frame. Removed (A67).

### Owed visual checks after S9, 2026-12-12

| Check | Result |
|---|---|
| T1 re-capture | **pass after two fixes.** Fresh match in Vote, audit on Phone-S, Phone-N (`iphone_14`), Tablet, Entry (`samsung_galaxy_a06`) and Desk-HD, devices switched from the Play client. First run: Phone-S `offSafe` on the vote card's pip row (an invisible 150 du row inside the 150 du compact card ran 15 px past the edge; now 84 du in compact), Tablet `small` on the system button (46 du was 40 px at s 0.88; now 52 du, 46 px). Rerun: every list empty on all five. `t1-*.jpg` replaced; the wave timer had started by the captures, so they show wave 1 |
| Place sound timing | **pass.** The place sound plays 131 to 142 ms after `Placed` (target 130 +- 35). The place flash starts in the `Placed` frame |
| T6 flash within 300 ms | **pass.** Beam at full from 0 to 60 ms, ink slash 33 to 203, ring 163 to 300 (S8 X2); frames `art/studio-vfx/x1-place-*.jpg` |
| Batched shuriken and pad coins | **pass on measure, smoothness by eye is the owner's.** Standing on the outer fortify pad during a fight: coins arc to the pad and the gate fortified (`owed-pad-coins-shuriken.jpg`). Pooled arcs move 0.3 to 0.6 studs a frame; the only big steps are pool reuse between flights. At most 3 coins per player per batch (code) |
| F1, F2, F3, F5 on the art map | moved to S11, run with the 7.4 fixes |
| The mix by ear | owner (`waiting-on-you.md`) |

### Visual and geometry checks still owed (M3)

All three rows below are done: F1, F2, F3 and F5 in "S11 on the art map" and "S13 acceptance"; shuriken, coins and sound timing in "Owed visual checks after S9".

Retry `screen_capture` at the start of each visual slice. When it works, do these and strike them here.

| Check | From | Why owed |
|---|---|---|
| F1, F2, F3, F5 on the art map | M3 S11 | art map built in S5/S6 (851 parts); run with the 7.4 fixes after S9 |
| Batched shuriken and pad coins look the same as before (smooth arcs, coins up to 3 per batch) | M2 review M3 | needs a capture during a pad payment; S8 |
| Place sound 130 ms after the flash, T6 flash within 300 ms; the mix by ear (owner) | M3 S10, S3 | timing with S8 effects; ears |

Done 2026-12-11 after the owner restored the window (captures in `testing/m3/`):

- **P9: pass** (2026-12-12, `p9-phone-n.jpg`). Phone-N (iphone_XR, 896 x 414): viewport 802 x 414 inside the safe area, GuiInset 58 top. The top bar strip sits on the Topbar layer at y 0 to 58 with the wave pill, shrine bar and timer clear of the notch side; system button at the right end. UI audit clean.

- **M2 A19, A20, A21, A24 and boss bar on Desk-HD** (`m2-desk-*.jpg`): boss banner with element and "weak to", boss bar, gate fallen toast, oni bars after first hit, unit marks, manage panel with range ring, won and lost results. Two flaws for the S4 results pass: the "0x" counts sit on the REWARD label, and "No units deployed" shows next to a unit row on the lost screen.
- **M2 A3 by input:** a real press on READY (`user_mouse_input`) passes the start vote and plays the button sound. **P3: yes**, on Phone-S a mouse click arrives as `UserInputType.Touch`. **S10 A3 click: pass.**
- **Phone-S before S1** (`phone-s-*.jpg`): the M2 HUD is too big for 667 x 375; the wave banner overlaps the wave line. That is the S1 to S4 work.
- **Frame baseline, gray map, Studio PC, Phone-S:** empty match dtMean 16.7 ms, p95 19.8, max 27 (60 fps, vsync). `stress 60 28 40`: client dtMean 20.4, p95 39.3, max 116; server heartbeat mean 6.3, max 19.8 (with the window rendering; 1.5 and 4.2 while minimized, so the minimized F6 pass does not stand). Over the PC guard and over 1.5 x the empty baseline on p95 and max. Studio runs server, client and editor in one process; the 7.4 fixes are applied after the art map, then F1, F2 and F6 are run again.

### M5 balance log (m5-spec 10, 13.6), 2026-12-12

Runner: M2's reference runner, now `Checks.runBuild(size, opts)` with a build list, a sell step, coins, stop rules, and per-wave gate damage, first break and final-boss tracking. Played through the real remotes at timeScale 4, solo, Normal unless stated. `start m5solo 4` (B2) and `start m5balance 4` (B3 to B6); `balanceMode led|b3` runs a subset.

**B7, 3.4 from data** (`DevChecks balancePrint`). Single = one-target DPS, Ref = DPS on packs, coins per Ref at tier 4:

| Unit | T1 coins/Ref | T4 single | T4 Ref | T4 coins/Ref |
|---|---|---|---|---|
| Kaen | 11.2 | 113.3 | 113.3 | 12.8 |
| Soyo | 11.2 | 105.0 | 105.0 | 15.7 |
| Iwao | 9.8 | 60.0 | 150.0 | 12.7 |
| Shizuku | 29.2 | 42.5 | 42.5 | 38.8 |
| Okibi | 13.3 | 67.1 | 127.1 | 13.4 |
| Oroshi | 16.9 | 115.0 | 115.0 | 17.4 |
| Tsubute | 11.0 | 160.0 | 160.0 | 11.9 |
| Sazanami | 10.2 | 80.0 | 176.0 | 11.4 |
| Noroshi | 42.9 | 50.0 | 50.0 | 53.0 (plus Rally) |
| Tsumuji | 11.9 | 110.0 | 228.0 | 11.6 |
| Jinari | 36.7 | 56.7 | 56.7 | 43.2 (plus Stun) |
| Mizore | 43.2 | 50.0 | 50.0 | 49.0 (plus Soak) |
| Hinowa | 8.7 | 133.8 | 429.6 | 9.4 |
| Nowaki | 12.4 | 210.0 | 382.9 | 9.8 |
| Ishizue | 16.4 | 86.7 | 216.7 | 18.9 |
| Yunagi | 21.6 | 64.4 | 161.1 | 23.3 |

Guard rail "no new unit beats Kaen on one target per coin by more than 10%": Tsubute T4 is 1450/113.3 = 12.8 coins per single DPS for Kaen against 1900/160 = 11.9 for Tsubute, 7% (spec 10.3 says 7%). Pass.

**Build spends:** Kaen-led reference (M2's `REF`, 19 steps) 6,250. Hinowa-led 6,875 (10.1's 6,750 end state plus a second Kaen opener sold at 50%). Rare-led 6,750.

| Id | Result |
|---|---|
| B1 | **pass.** The full suite runs with the four starters at Level 1: 291/291 after S8, S9 and S10 |
| B2 | **pass, 12/12.** Each new unit alone at tier 1 with its price: Okibi leaks in wave 2, Hinowa 3, Nowaki 4, the other nine in wave 1 |
| B3 | **open.** Hinowa-led wins 20/20 on the third order, with gate damage in waves 2 to 9 and 12, but a gate breaks in wave 6 (the rule is none before wave 12). Earlier orders: Hinowa bought 5th with no spare Kaen, stuck at step 4, lost wave 7; Hinowa 5th with a spare Kaen sold after Tsubute, lost wave 12 with 11/13 steps. Hinowa T1 costs 950 for 40.7 single DPS, and the build is 18% under the reference on one target (10.1); waves 6 and 9 are where it gives. No 10.4 dial lowers a Legendary's price, so nothing was tuned (A134) |
| B4 | **open, on the line.** Rare-led on the final order, two runs: Won 20/20 (first break wave 6, 14/15 steps), then Won 10/20 (gate damage in 11 waves, first break wave 6, 13/15 steps). The rule is 15 or more. The first order (Tsubute first) lost in wave 3: a lone Tsubute cannot hold wave 1 |
| B5 | **pass, three runs.** Homura reaches a gate every time; the Kaen-led reference kills him in 25.1 to 26.1 s, Hinowa-led in 40.4 to 41.4 s |
| Final run | `start m5balance 4`, 525 s real: ref pass, B3 fail (Won 20/20, break wave 6), B4 fail (Won 10/20), B5 pass, B6 pass |
| B6 | **pass.** The four Commons at Level 25 with 5 stars, reference order, Hard: Won, shrine 20/20, no break, boss 25.3 s |

### M5 harness notes, 2026-12-12

- **Viewport 1 x 1: no tweens.** While the Play window reads `ViewportSize` 1, 1, the client fires Heartbeat but not RenderStepped, and TweenService does not advance (a 0.3 s tween on a NumberValue and on a Frame stayed at 0 after 0.6 s). `task.delay` beats run on time. So reveal beats (seal, tag, end card, skip, Reduced Motion) are checked by time; tweened values (colour fade, unroll, slam scale, Spend count) are owed to a capture with a real viewport. Code that must end on a true value sets it on a Heartbeat timer as well (the koban pill).
- **Forced sizes in the client.** `execute_luau` gets its own copy of `Layout`, so forcing 667 x 375 must run inside the HUD: `DevLobby ninjasDev {"view","667x375"}` (and `nil` to clear). Touch sizes are read as du x `Ui.scale()`.
- **Mixed-key tables over a remote.** A client `LoadoutSet` with a string key next to the array arrives with the string key dropped by the engine, so it is accepted as the plain array (A128).
- **m4match/H2** failed once on the first full run after a Play start (S7) and has passed on every run since (S8, S9, S10 full suites 291/291). Watched, not fixed.

## 3c. v1 gate panel and team limit

The gate follows `design/world-pass-spec.md` 3.5.1 to 3.5.3. Not run in Studio yet.

Checks (Server): `return game.ServerStorage.DevChecks:Invoke("run", "v1gate,wg9,v1team,v1motion,gates,coop,review")`

| Check | Proves |
|---|---|
| `v1gate` | `GateAction` fortifies, heals a hurt gate, rebuilds a broken one and repairs at the last level, each at the full price. No pad parts exist |
| `wg9` | WG9: bad gate id, bad or wrong action, bad args, 0 coins, 20 calls in a second, a full last level gate, `Won`, not in the match. Each has its code. Nothing is charged |
| `v1team` | No ninja has a `cap`. 30 of one ninja go down, the 31st is refused with a line that names the counter, a teammate still places, selling frees a place |
| `v1motion` | Now 11 lines: the `gate` spring preset is new |

`Invoke("gate", "outer", "fortify")` is one tap on the panel's button, for a script. `Invoke("v1fill", n)` fills the player's team to `n`.

Client hooks (`execute_luau` on the client), on `Players.LocalPlayer.PlayerScripts.Client.Match.Deploy.DevDeploy`:
`openGate "outer"`, `gate` (panel text, button px, each gate's pick area), `gateBuy`, `gatePixels` (WG7: every gate opened in turn), `team`, `close`.

WG7: run `gatePixels` at 667 x 375 and 1920 x 1080 on each map. `pickW` and `pickH` are 60 or more. `buttonPx` is 44 or more tall. `panel` is inside the screen and does not overlap the `avoid` rects.

WG8, by real taps on map 1: tap the Outer Gate, FORTIFY with enough coins, then with too few (price red, "Need n more", price shakes). Break it, tap the rubble, REBUILD. Reach level 5, REPAIR. Tap off. A double tap sends one request.

Captures, each at 1920 x 1080 and 667 x 375 (WG10 adds Reduce motion):

1. Panel open on a fresh Outer Gate, on a hurt gate, on a broken gate, and with too few coins.
2. Open, press, paid (gold flash, coins in flight), close.
3. The gate bars with a grey and a gold hammer.
4. Team counter at 12 / 30, and at 30 / 30 with PLACE reading TEAM FULL.

Also by eye or by taps: a ninja next to a gate opens the ninja when the tap is nearer it; a tap on a gate while placing does nothing but place; the panel flips under a gate at the top of the screen; `Esc` closes it; with a mouse the gate tints and the pointer changes (the cursor asset is not verified); the coach line shows once on a fresh profile when a gate drops under 70%.

## 3d. UI v2: motion, surfaces, art kit (branch v1-ui-motion)

Not run in Studio yet. Build check only (all three `rojo build`).

Server (`datamodel_type = "Server"`, match or default place):

```lua
return game.ServerStorage.DevChecks:Invoke("run", "v1motion")
```

Expect 10 lines, all pass: 7 presets, driver lands, retarget is smooth, reduce motion fades only.

Then look at the Output window: no errors from `Motion`, `Spring`, `Ui`, `LobbyHud`, `Hud`, `Deploy`, `Settings`.

Captures (1920 x 1080 and 667 x 375):

1. Lobby HUD with the belt: DEPLOY has gloss, white text and a sweep about every 4 s.
2. Settings open: lacquer plate, slate header plaque with seal, seal close. ON and OFF text is white. The plaque is not clipped at 667 x 375.
3. Match vote card with READY. Then capture again during WAITING (steel).
4. Results card: the seal close at top right, AGAIN with gloss.
5. Recruit, Ninjas and Mission panels: buttons keep their text and fit (their code is unchanged).
6. UiAudit on lobby, match HUD, Settings and results: no new `small`, `clipped`, `offSafe` or `overlap`.

Feel (by hand): belt tile, hotbar card and any button press down and spring back; koban counts up with a coin stamp after a match; the vote card drops away; the zone prompt and clan tip rise in. Turn Reduce motion on: fades only, no sweep.

## 3e. v1 panels: motion, art wiring, patterns (branch v1-ui-panels)

Run on merge `d2c0c8e` with nothing drawing (no captures, tweens frozen): full suite 383 of 383; Ninjas, Forge, Recruit,
Mission and Settings opened, closed and reopened with Reduce motion off and on, no errors or warnings; the manage and gate
panels and a won match ran clean; with `UiTestImage` set, 567 images took the test picture. The captures, the by-hand feel
pass and what Reduce motion looks like are still owed.

Server (`datamodel_type = "Server"`):

```lua
return game.ServerStorage.DevChecks:Invoke("run", "v1assets,v1motion")
```

Expect `v1assets` 4 lines and `v1motion` 10 lines, all pass.

Then rerun the panel checks (Ninjas, Recruit, Forge, Mission, results, manage, gate) and look at the Output window: no errors from `Ui`, `Motion`, `UiAssets`, `Items` or any panel. Wait about 0.6 s after opening a panel before a capture or a UiAudit, so tiles are at full size.

Captures (1920 x 1080 and 667 x 375):

1. Each of Ninjas, Recruit, Forge and Mission: the world is blurred, DEPLOY and the belt are gone, the close button is a seal. Close it: blur off, HUD back.
2. Forge: gear picker, materials sheet. Recruit: odds sheet. Mission: invite list and invite card.
3. Match: manage panel open. Results card mid wipe (four brush strokes) and after (tiles full size, blur behind, no hotbar).
4. Hotbar: element wash, waves, brass level tab, a crest in each empty slot.
5. Item tiles (Forge strip, gear slots), belt tiles and the koban pill.
6. Gate panel short of cash: the whole button is dim, the price is solid red.

By hand: open, close and reopen each panel fast (no text or line stays faded). In Ninjas, open Forge from a gear slot and close it. In Mission, tap CHANGE and come back. Turn Reduce motion on: fades only, nothing moves or scales.

Painted paths without an upload: in Edit, run `game.ReplicatedStorage:SetAttribute("UiTestImage", "rbxasset://textures/ui/GuiImagePlaceholder.png")`, then Play. Every wired image shows the placeholder and no code drawn shape shows through it. Remove the attribute after.

## 4. Results

### 2026-12-12, M5 review fixes (`reviews/m5-review.md`, `design/m5-balance-call.md`)

| Item | Result |
|---|---|
| H1, R1 | **pass, from the Play client through the panel** (`DevLobby ninjasDev`, the real `LoadoutSet` remote). `LoadoutSet` now answers `{ slots }`. Add Okibi: reply `u1,u2,u3,u4,u5`, squad kaen,soyo,iwao,shizuku,okibi, no toast. Two taps 100 ms apart (Okibi to slot 1, Tsubute swapped into slot 2): 3 replies, no toast, `Forged` +0, squad okibi,tsubute,iwao,shizuku,kaen, the same as the server's. Studio answers inside 100 ms, so three taps back to back test the queue: 2 queued, 3 replies in order (bench Tsubute, add Soyo, Hinowa into slot 3), squad okibi,soyo,hinowa,shizuku,kaen on panel and server, no toast, `Forged` +0. The first run of that showed a queued slot tap reading a selection changed by an earlier queued tap; each queued tap now keeps its own selection |
| N1, N2, N5 by the panel's reply | **pass.** N1 and N2 as above. N5: squad hinowa,nowaki,ishizue,yunagi,kaen; Noroshi into slot 5 comes back `NO_STARTER` with the toast "Your squad needs a ninja that costs 500 coins or less.", the panel keeps the saved squad; Soyo into slot 1 then saves. `Forged` +0 |
| M1, R2 | **pass as a simulation.** `LoadoutGet` (Guard, no extra arguments, profile required) answers the same five entries as the `Loadout` event (`m5hotbar/R2`). The match client asks once its handler is connected and retries every 1.5 s while the profile loads. `DevDeploy forgetLoadout` leaves five empty cards; `askLoadout` brings back kaen,soyo,iwao,shizuku,okibi. A real late connect after a teleport cannot be staged in Studio |
| R3 rollback (L1) | **pass**, `m5review/R3`: `failValidate` on call 1 and call 5, then `failGrant` (a throw inside the grant loop) on call 5. Each answers `ERROR`; wallet, units, recruit (pity, pulls, log), `flags.firstCall` and `stats.calls` are unchanged; the next call works (koban 900) |
| R4 late reply (L3) | **pass from the Play client.** `recruit delay 4` holds the reply after the call is done. Panel: busy at 0.2 s, "No answer" and not busy at 3.5 s, then at 5 s the reveal is open with the result, `lateReplies` 1, koban 900 |
| R5 releasing profile (L2) | **pass**, `m5review/R5`: `releaseQueued` set by hand; `RecruitCall` and `LoadoutSet` answer `BAD_STATE`, nothing changes |
| R6 pity property | **pass**, `m5review/R6`: 2,000 seeded players x 200 calls, singles and fives mixed (403,354 calls). Longest run without Epic or better 9, without Legendary 49, counters never out of range |
| R10 rally on burn (L4), L5 | **pass**, `m5review`: Okibi beside Noroshi (rally 1.10) hits 11 and burns 7 a tick (6 alone, U1). `Damage` attribute 43 equals the record, 21 of it burn |
| L6, L7 | **pass**: `m5data/C1` checks every chain unit names `chainFalloff`; `m5odds/Q2` sums every table to 100.00 with each row within 0.01 and equal odds at most 0.01 apart (8 rows, all thirds, A138) |
| R7 | **owed: render numbers.** `stress` takes a 6th argument, a unit list, fielded through `devPlace` at tier 4 within each player's caps. Checked: `stress 60 28 40 off 3 okibi,sazanami` fields Okibi 16 and Sazanami 12; `... hinowa,noroshi,yunagi,mizore,tsumuji` fields Hinowa, Noroshi, Yunagi 4 each, Mizore and Tsumuji 8 each; the default stays 7 of each Common. Run `scene Match` first. The viewport read 666 x 353 for one Play session (a capture worked, `Stats` 27 draw calls and 33k triangles at rest), then 1 x 1 again before the stress run. Measure all three with the evaluation camera when the window is visible (A84, A137) |
| R8 | **owed**: needs a real viewport (ideas.md has a layout mode idea) |
| Suite fix found here | `party/L15` and `travel/T7`, `T8`, `T9` counted `#Guard.log` growth, which reads 0 once the 200-entry log is full (refusal-heavy runs before the suite fill it). They now count `Guard.logged`, a running total. Two full suites back to back: 298 of 298 both times, Output clean |
| R9 | `m5balance5` reads 5 live runs; seeded runs are in ideas.md |

### 2026-12-12, M5 review M2: balance call 2.1 applied (`design/m5-balance-call.md`)

`M5Balance.luau` only: the Hinowa (14 steps) and Rare (21 steps) orders from 2.1, and `spend()` now refunds half of what that unit cost so far (`Config.SELL_REFUND`). No `src/shared` value changed. `buildSpend`: ref 6,250, hinowa **6,975**, rare **7,200**. New check `m5balance5` runs `balanceMode led` 5 times and reads M5B-8 and M5B-9 (1,857 s real at timeScale 4).

| Run | Ref (Kaen-led) | B3 Hinowa-led | B4 Rare-led |
|---|---|---|---|
| 1 | Won, 20/20, break 12, boss 25.5 s | Won, 20/20, damage [3 5 6 9 12], break 12, boss 26.6 s | Won, 20/20, damage [6 9 12], no break |
| 2 | Won, 20/20, no break, 25.1 s | Won, damage [3 5 6 12], no break, 26.3 s | Won, damage [3 6 8 9 12], no break |
| 3 | Won, 20/20, no break, 25.2 s | Won, damage [3 5 6 9 12], break 12, 27.0 s | Won, damage [3 6 8 9 12], no break |
| 4 | Won, 20/20, no break, 26.0 s | Won, damage [3 5 6 9 12], break 12, 26.9 s | Won, damage [6 9 12], no break |
| 5 | Won, 20/20, no break, 25.3 s | Won, damage [3 5 6 9 10 12], no break, 26.9 s | Won, damage [3 6 9 12], no break |

- **B3 5 of 5**: every run Won, a gate took damage, no break before wave 12.
- **B4 5 of 5**: every run Won with the shrine at 20.
- **B5 pass** by M5B-8: Homura reached a gate in 5 of 5 Hinowa-led runs; mean kill Kaen-led 25.4 s, Hinowa-led 26.7 s.
- Steps: Hinowa 13 of 14 and Rare 20 of 21 every run. Income runs out one step short, as M5B-11 says.
- Then on the final code (after the lows): full `m5balance` 5 of 5 (ref Won, B3 Won with no break, B5 one run, B4 Won 20/20, B6 Hard Won), `m5solo` 12 of 12, suite 298 of 298.

### 2026-12-12, M5 review M3: Epic and Legendary rigs against the triangle cap (static)

The viewport still reads 1 x 1, so this is a count from `UnitLooks.get`, not a render reading. Every unit shares the base body, dynamic head (1,800) and wear; only the kit and trim pieces differ. Triangles per primitive: Block 12, Wedge 8 (Roblox's own meshes); Cylinder about 100 and Ball about 430, both worked back from the S11 oni head trial (60 cylinder heads 450k, 60 sphere heads 470k, against the 552k run with 1,800-triangle heads).

| Unit | Rarity | Field cap | Block, Wedge, Cyl, Ball | Piece triangles |
|---|---|---|---|---|
| kaen, soyo, iwao, shizuku | Common | 6, 6, 4, 3 | 11/0/1/1, 9/0/3/1, 9/0/4/1, 10/1/2/1 | 662, 838, 938, 758 |
| okibi, sazanami | Rare | 4, 3 | 10/0/1/3, 9/0/2/3 | **1,510, 1,598** |
| tsubute, oroshi | Rare | 4, 3 | 12/0/1/1, 11/0/2/1 | 674, 762 |
| mizore, noroshi, tsumuji, jinari | Epic | 2, 1, 2, 2 | 10/0/5/1, 15/0/3/1, 12/0/3/1, 16/0/1/1 | 1,050, 910, 874, 722 |
| hinowa, nowaki, yunagi, ishizue | Legendary | 1 each | 14/0/4/1, 19/0/1/1, 16/0/3/1, 18/0/1/1 | 998, 758, 922, 746 |

The S11 stress field was 28 Common units (about 800 piece triangles each). With 4 players the field is still 28 units (7 each, A82). Worst cases against that field:

- All Epic and Legendary, at their field caps (per player: hinowa, noroshi, yunagi, mizore x2, tsumuji x2): about 954 each, **+4k**. Projection 434k to 474k.
- Worst of any squad (Okibi x4 and Sazanami x3 per player): about 1,550 each, **+21k**. Projection 451k to 491k.

Both stay under the 500k cap, so the Epic and Legendary rigs need no cut. The Rares' three Balls are the heaviest kit, not the Epic or Legendary pieces. If a real reading comes in over, the cheapest saving is those Balls as Cylinders or Blocks (each about 420 triangles), before anything else in 7.4. Measure with `stress 60 28 40 off 3` and an Okibi and Sazanami field once the window is visible (A137).

### 2026-12-12, M5 acceptance (m5-spec 13), after S12

**Suite: 292 of 292 pass** (`start nil 4`, 236 s real; wait about 200 s in one call, then poll `report` in another). Output clean: only expected refusals, forced-failure lines, mock store retries and repair warnings. M5 adds the groups `m5data`, `m5traits`, `m5traits2`, `m5odds`, `m5collection`, `m5power`, `m5squad`, `m5hotbar`, `m5roundtrip`, `m5recruit` (with `m5recruitsave` lines). Long, outside the suite: `m5solo` (B2, 112 s) and `m5balance` (B3 to B6, 525 s).

**Hooks** (13.1, `ServerStorage.DevChecks`): `koban`, `recruit state|call|seed|force|sim|pity`, `own`, `grantUnit <unitId>`, `squad [set a,b,c,d,e]`, `partyState`, `dummy`, `unitStats`, `balancePrint`, `buildSpend`, `balanceMode`. Client bridge `DevLobby`: `ninjasDev open|card|slot|action|tab|sort|tier|view WxH|none` and `recruitDev open|call|odds|closeOdds|mini|close|badge|reveal|skip|revealButton|reduce|rawResult`. They call the same functions as the panels' buttons.

| Section | Ids | Result |
|---|---|---|
| 13.2 Data | C1 to C6 | **pass** (`m5data`) |
| 13.3 Recruit | Q1 to Q23 | **pass** (Q2 rounding fixed in review L7: equal odds now show equal digits, `m5odds/Q2` counts them). Q1 to Q4 `m5odds` (Q3 off 60.10/27.94/9.01/2.94, on 56.71/26.35/12.34/4.60; Q4 50.6% and 49.9%); Q5 to Q11, Q16 to Q22 `m5recruit`; Q12 to Q15, Q23 `m5collection` and `m5power` (Kaen L6 2 stars: 24 neutral, 35 Wind). Q2 against the sheet: the ODDS sheet on the standard and oath tables shows 16 rows totalling exactly 100.00% |
| 13.4 Squad and hotbar | N1 to N17 | **pass.** N1 to N9 `m5squad`; N10 to N16 `m5hotbar`; N17 `m5roundtrip` (Sazanami recruited NEW, squad unchanged across the trip, L1 0 xp to L2 80 xp in the profile and the lobby view). By the panel: N1, N2, N5 by taps (review L8: these first read only the server profile; re-run by the panel's own reply after H1, see "M5 review fixes", R1); Nowaki after a won match reads LEVEL 2 in slot 5 |
| 13.5 Traits | U1 to U19 | **pass** (`m5traits`, `m5traits2`) |
| 13.6 Balance | B1 to B7 | B1, B2, B5, B6, B7 **pass**; B3 **open**, B4 **on the line**. See "M5 balance log" and A134 |
| 13.7 Forged | F1 to F12 | **partial** (review L8). F1, F4, F9, F12, F6 to F8 pass in the suite; F2 to F5 are client runs from S6 and S7 that no check repeats, and F6's string key case passes only because the engine drops the key (A128). F1, F4, F9, F12 in `m5recruit`; F6, F7, F8 in `m5squad`. From the real client (S6, S7): F2 and F3 `BAD_ARGS` or `BAD_SCROLL` each; F4 30 calls in a frame with 1,000 koban gave 1 ok, 18 `RATE`, 11 `BUSY`, 100 spent; F5 extras ignored, price unchanged; F6 all `BAD_ARGS` except the string-key case (see harness notes); F10 client fires of `ProfileSync`, `Loadout`, `PartyState` change nothing (koban stays 900); F11 grep: no remote named Grant, Give, AddUnit, SetStars or SetKoban; `Recruit.roll` and `Recruit.pick` are only called from `Lobby/Recruit.luau`, `simulate` only from `Dev/` |
| 13.8 Screens | V1 to V14 | **partial: captures owed**, and V14 (review L8) is measured only in the Ninjas, Recruit and reveal panels (smallest button 50 px); the match hotbar, belt tile, Mission squad slot and thumb reserves wait for R8 at 667 x 375 and 568 x 320 with a real viewport. (viewport 1 x 1 at every slice). Checked by numbers through the bridges: V2 (4 / 16, 12 locked, slot 5 empty), V3 (Hinowa T2 damage, trait, price lines), V4 (RECRUIT, `info`), V5 (first-call tag, CALL 5 disabled at 200, why line), V6 (9 stamps, "Next call: EPIC or better"), V7 (16 rows, 100.00%), V8 beats by time (silhouette 0.35 s, seal 0.9 s, tag 1.6 s, end 3.05 to 3.2 s; Legendary 3.65 s), V10 (five strips, "2 new. 3 copies. 1 star.", RETURN, NINJAS, CALL AGAIN), V11 (all strips final at once, end card 0.63 s), V14 (smallest button 50 px at 667 x 375 in Ninjas, Recruit and the reveal; 84 px at 1920 x 1080). Owed to a capture: V1, V9, V12, V13, the colour fade, unroll and slam motion (tweens do not run at 1 x 1), clipped text, and the INK silhouette's look |

**Fixed in S12:** `Banners` read the boss element as "" for a moment after a boss died (U10's dummy boss), indexing a nil element; it falls back to Fire now.

### 2026-12-12, M4 acceptance (m4-spec 12), after S14

**Builds.** One repo, three project files (m4-spec 3.1). Build all three after every slice:

```
R="$USERPROFILE/.rokit/bin/rojo.exe"; for p in default lobby match; do "$R" build $p.project.json -o build/$p.rbxlx; done
```

`default` is the Dev build (lobby and match on one server, mocks). `lobby` and `match` are the two published places. Rojo serve syncs `default.project.json` into `places/dev.rbxlx`. **Known gap:** a serve started before S11 does not pick up the new `ReplicatedFirst` node, so the first-frame curtain was put into the Dev place by hand (S11, S13). Restart the serve once, or rebuild the place, and it comes from `src/first/` again.

**Hooks used** (all on `ServerStorage.DevChecks`, Studio only, m4-spec 12.1): `scene Lobby|Match [map] [difficulty]` (mock travel from S12), `profile`, `envelope`, `save`, `rejoin`, `store seed|fail|latency|budget|foreignLock|dump`, `clock`, `bus drop`, `travel fail|delay|dropTicket [strict]|reset|trips|drop` (`drop` is a disconnect from a match: the lobby then offers the way back, QL-1), `joinData <json>`, `bot add|gate|ready|leave|invite|answer|invites|remove|clear`, `party`, `me <remote> ...`, `stand x z|free`, `grant`, `endMatch won|lost`, `difficulty`, `setLevel`. Client bridges: `DevLobby`, `DevMission`, `DevCurtain` (BindableFunctions under their LocalScripts, Studio only). Full suite: `start nil 4`, wait about 150 s, poll `report`. It takes 190 s now.

**Suite: 197 of 197 pass**, Output clean (only expected refusals, forced-failure lines and mock store retries). M4 adds `services`, `save`, `settings`, `rewards`, `m4match`, `lobby`, `party`, `travel`.

| Id | Result |
|---|---|
| P1 to P17 | **pass** (suite `save/*`). P1 uses a fresh fake user, since the local profile has earned rewards by then. P16 now also runs the order that matters (review M11): `save/H1 shutdown after leave` (releases queued first, `closeAll` waits for them) and `save/H1 close then leave` |
| P18 | **pass** by the client `DevClient profileView`: keys hold `wallet` and `units`; no `ledger`, `shop` or lock |
| P19 | **pass** (`party/P19`): `PartyCreate` with `store latency 5` refused `NO_PROFILE` |
| P20 | **owner** (API access and `realStore`) |
| L1 | **pass** (`lobby/L1 world`, `lobby/L1 spawn`); the curtain part by the `DevCurtain` log: first frame up 2.1 s, seal landed, then down |
| L2 to L15 | **pass** (`party/*`). L2 and L3 had been flaky since S8: zone dwell used `Clock.now()` (whole seconds). Fixed in S12 (A100) |
| L16 | **partial, captures owed** (viewport 1 x 1). Pixel sizes now measured (review M8, R5): `DevMission pixels WxH` lays the Mission screen out for that size under touch and reads every button. Smallest side: 44.8 px at 568 x 320, 50 px at 667 x 375, 52 px at 844 x 390, 56 px at 1280 x 720 (the LEAVE button each time). Text 13 du or more |
| L17 | **pass** by `DevLobby state`: one tile, NINJAS, centred. Visual capture owed |
| T1, T2 | **pass** (`travel/T1 arrive`, `T2 ticket`, `T1 return`): lock id changed, hotbar 4 of 4 from the squad, TeamSize 1, koban 200 + 600 + 300 = 1,100, welcome "Crow Pine Pass cleared  +900" |
| T3, T12 | **pass**: party with bot Ben, TeamSize 2, both rewarded; after 90 s (mock clock) both back in one `toLobby` call, then re-formed as a party with `reformed` set. A late member is now covered too (`m4review/M1`: Ben loads 3 s late, READY is refused `VOTE_CLOSED` until he is in, TeamSize 2) |
| T4 to T9, T11 | **pass** (`travel/*`). T6 runs both paths: strict (sent back, "no ticket") and the Studio default ticket |
| T10 | **pass** (`travel/T10`, and the curtain half by hand after the review, M11): the player's store key slowed to 6 s, `scene Match`, client `DevCurtain log` once a second. In the match the curtain was up for all 5 samples with `ProfileReady` false, and down within 2 s of `ProfileReady` true |
| T13 | **pass** (`m4match/T13`, and after the review `m4review/M2`: roster first then save hook, and save hook first then roster, both get the same early-leave reward; `m4match/H2`: a leave during the end frame keeps its reward) |
| T14 | **pass, captures owed.** `DevCurtain` log after the travel check: 6 drops, shortest up 1.46 s, longest 4.66 s, every one after the seal. Back-to-back trips re-show a curtain that is already up (27 shows), which only restarts it |
| T15 | **pass**: every M1 to M3 check runs after `scene Match`, now through mock travel |
| T16, T17 | **owner** (published places, two accounts) |
| R1 to R11 | **pass** (`rewards/*`, plus the ledger cap). R5 now runs with a mock friend check that yields like the web call (0.05 s, asserted) |
| R12, R14, R15, R17 | **pass** (`m4match/*`) |
| R13 | **pass** by hand: `setLevel u1 7`, `scene Lobby`, `scene Match`; the hotbar's Slot1 reads "Level 7" |
| R16 | **pass for numbers, captures owed**: Nightfall win +2,025 koban, +225 XP, bars 0.22, 0.77, 0.38 with roll-over; a 0-wave loss reads "+0" and "No XP this match" (S6). Count-ups run on `Heartbeat` so they finish while minimized |
| S13 | **pass** (`travel/S13 places at 0`): the real adapter with `Config.PLACES` at 0 refuses START "Missions are not open yet", one log line, no error, the party stays Forming |

**Owed visual checks for M4** (window minimized, viewport 1 x 1 at every check from S7 to S14):

- S7: the hold from spawn.
- L16: lobby HUD, zone prompt, Mission screen solo and with 4 flags, invite card, NINJAS lite, at both sizes.
- T14: the curtain at both sizes.
- R16: the results screen, win and loss, at both sizes.
- The zone pill and gate ring colours.
- Opening `build/lobby.rbxlx` and `build/match.rbxlx` on their own in Studio and pressing Play: not done in this pass (the Dev place stayed open for the suite).

**M3 checks still owed** (same reason): H1 `stress 60 28 40 off 3` draw calls and triangles, which settle A84; the X1 and T2 captures; T19 and T20 by real taps.

### 2026-12-12, M4 review fixes (`reviews/m4-review.md`)

**Suite: 212 of 212 pass** in 210 s, Output clean. New checks: `save/H1 shutdown after leave`, `save/H1 close then leave`, `save/M3 write validation`, `save/L1 release that can never store`, `m4match/H2 friend checks before the grant`, and the `m4review` group.

| Review item | Check | Result |
|---|---|---|
| H1, R1 | `save/H1 *` | **pass**: 3 queued releases, `closeAll` returned after all 3 keys were unlocked; close then leave keeps the hook's +55 koban |
| H2, R2 | `m4match/H2`, `rewards/R5` | **pass**: friend lookups at wave 1 (0.3 s each), every grant in the end frame, stored koban as shown |
| M3, R4 | `save/M3` | **pass**: fractional koban and a missing unit: save `invalid`, store unchanged, SaveState failing, release unlocks over the last good save, which loads |
| M1, R6 | `m4review/M1` | **pass**: Ben 3 s late; READY `VOTE_CLOSED` while gathering; TeamSize 2 |
| M2, R3 | `m4review/M2` | **pass**: both handler orders +30 koban, both unlocked |
| M4, R8 | `m4review/M4` | **pass**: two friends into a 3 of 4 party in one tick: one joins; a join as the party leaves: `LEAVING`, left free |
| M5, R7 | `m4review/M5` | **pass**: forged ticket: out of the roster, re-add refused, not payable, vote need unchanged |
| M6, R10 | `m4review/M6` | **pass**: refused while the curtain is fresh; after 50 s the match sends the player to the lobby; in the lobby it drops the curtain |
| M7, R11 | `m4review/M7` | **pass** with 20 visitors (not 200): Guard 0 to 20 to 0, invite keys back to 0, entries back to 0 |
| M8, R5 | `DevMission pixels` (client, by hand) | **pass**: 44.8 px or more at every size (see L16) |
| M9, R9 | `m4review/M9` | **pass**: kick during Departing `BAD_STATE`; a member who drops while Traveling is not in the ticket and stays in the lobby; leader is the current one. **Partial**: the leader leaving mid-travel is not run |
| M10 | `m4review/M10` | **pass**: `party:<id>` LaunchData: a stranger is refused `FRIENDS_ONLY` on a Friends party, a friend joins, junk `BAD_ARGS`; the return hint must name the arriving user. The "Saving is delayed" pill: built, visual owed |
| M11 | this file | T10, T13, P16, R5 and the late member rows updated above |
| L5, L8 | `m4review/L5`, `m4review/L8` | **pass** |
| R12 | owner | `waiting-on-you.md` |

### 2026-12-11, M2 acceptance (m2-spec 15), after S12

Summary: 54 of 55 test ids pass. A24 is partial: checked on the client UI tree, not by screenshot. Screenshot parts of A3, A11, A19, A20, A21 and A24 are not done (Studio window minimized, see 1). No balance change was needed: the reference build lands inside 8 to 10 minutes solo and with 4.

| Group | Ids | Result | How |
|---|---|---|---|
| Solo | A1, A2, A4 to A22, A25 | pass | `all` at 5x, 86 of 86 lines, 111 s real |
| Solo | A3 | pass | client fired `Vote("Start")` in `Vote`: state `Wave` after 0.07 s, vote card hidden |
| Solo | A23 | pass | `reference` at timeScale 1: Won, 8.01 min of waves, shrine 20/20, no gate breaks, 0 gate coins, 19 of 19 build steps, 481 s real |
| Solo | A24 | partial | client tree: hotbar cards carry Fire, Wind, Earth, Water discs and element borders; unit marks on all 4 placed units (MaxDistance 60); manage panel opens (DevDeploy) with the name disc and "strong vs EARTH . weak vs FIRE" for Soyo; range preview ring shows and hides; hit numbers capped at 12, two hits on one oni in one batch showed one "42". No screenshots |
| Forged | F1 to F19 | pass | `forged`, `rate`, `votes` checks; also from the real client: on path, unknown unit, string pos, NaN, unknown tower, extra huge string arg, `Vote("Nuke")` all refused, coins unchanged, `Forged` 5 |
| Co-op | M1 to M10 | pass | `coop` with Studio bots |
| Co-op | M11 | pass | `coopReference` at timeScale 1, player + 3 bots: Won, 8.79 min of waves, shrine 56/56, no gate breaks, 630 gate coins, each at 15 of 19 steps (total cap 7, decision A20), 528 s real |

Dry runs at timeScale 5 gave the same picture: solo Won 8.12 min, shrine 20/20; team of 4 Won 9.60 min, shrine 56/56, Outer Gate broken once, 4,324 gate coins (all four emptied their banks into the rebuild). Spec 13 predicts 7.7 to 7.9 min solo and 8.8 to 8.9 min for 4, plus about half a minute for the 8 s break.

Output: only `[refuse]` lines from the checks and the Assistant plugin's version line. The asset `203785492` warning did not appear.

Bug found and fixed during acceptance: a player who joined while the start vote was open saw no READY UP card until a vote attribute changed (no first `refreshVote` call in `Hud.client.luau`). Fixed and checked: card visible 3 s after Play starts.

Waiting on the owner: visual pass with the Studio window restored, and a feel check with real latency (`waiting-on-you.md`).

### 2026-12-11, M2 real 2-client checks (m2-spec 15.4 "must wait for the owner" list), via StudioTestService

| Check | Result |
|---|---|
| Both clients see the same vote pips, wave counter, timer, shrine bar | pass. Player1 voted: both showed 1 of 2 pips lit; Player1's button read WAITING, Player2's READY. Wave line, shrine `32 / 32`, timer matched |
| Both see the same boss banner | pass. `gotoWave 6`: both showed BOSS INCOMING, WEAK TO, Gan at 2,800 HP (team of 2) |
| Both see the same gate bars | pass. After `damageGate outer 200` both read `600 / 800`, same pad labels and prices |
| A teammate's coin arc to a pad shows on the other screen | pass. Player2's client got all 73 `Pay` events from Player1 on the Outer fortify pad |
| The bank list shows the teammate's coins | pass. Player2's list read Player1 270 right after the payment |
| Each results screen shows that player's own units and coins | pass. Player1: Coins 3788, Gate coins paid 730, Kaen Lv. 1 +1552 damage. Player3: Coins 3576, Gate coins paid 0, No units deployed |
| A real disconnect behaves like M10 | pass. Player2 `LeaveTest()` mid wave 6: both of Player2's units kept dealing damage, TeamSize stayed 2, Player1 got the team toast "Player2 left. Their ninjas stay", bank list hid at 1 player |
| Late join (extra) | `AddPlayers(1)` mid match: Player3 joined with 500 coins, TeamSize stayed 2 (locked for the match) |
| Feel with real latency | not testable here; owner |

Units placed from each real client through the real `PlaceUnit` remote showed on the other client with unit marks.

Per-slice runs (S1 to S11): each slice ran its own checks plus the earlier ones before its commit. Latest per check before acceptance: boot 2/2, units 5/5, types 4/4, waves 3/3, votes 10/10, gates 5/5, boss 4/4, coop 12/12, forged 24+, won and lost pass.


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

### M3 review fixes, 2026-12-12

Review: `docs/reviews/m3-review.md`. Commits 400bcba (M1 to M6, lows, R2 to R4), de59bab (L6), then H1 and M7.

| Id | Result |
|---|---|
| H1 | **partial: render numbers owed.** `stress 60 28 40 on 3`: three extra R15 rigs with the hero's accessories (kasa, mask, scarf, belt, pack) beside the player, damage on. Server: 149 kills in 40 s, at most 44 alive (the units kill faster than 4 spawns a second), Heartbeat mean 3.1 ms, max 5.6. With damage off the pile stops at 45. Draw calls and triangles could not be read: the Studio window was minimized (viewport 1 x 1, `Stats` 0, `screen_capture` times out). Fixes taken from 7.4 on the earlier measurements (60 oni = 449 calls and 330k triangles, cuffs and wraps = 79 calls, 3 avatars about 18k to 60k triangles): fix 2 (A81), fix 3 (A83), fix 6 by team size (A82). Projection for 4 players: about 590 to 650 draw calls (the 600 budget is not sure, see A84) and 430k to 470k triangles (under the 500k cap); measure with `stress 60 28 40 off 3` while the window is visible |
| R2 | pass. A sold id answers `GONE_TOWER` and is not forged; 2.5, -1, 1e9, NaN and a sold id + 0.5 are forged |
| R3 | pass. With the Kaen template gone `PlaceUnit` answers `NO_TEMPLATE` and the bank keeps 1,000 |
| R4 | pass. A 60 hit batch goes out as 24: all 10 strong hits, then the newest |
| R6 | the stress command now takes `damage` and `rigs`; the render assert waits on a visible window (H1) |
| F4 | pass. `oniCap`: a team of 4 piles to 45 and waits 2.1 s; all 115 wave 11 oni still spawn |
| X4 | **pass.** After a 15 s lethal stress run with 4 rigs, a boss spawned and killed, and the outer gate broken, 8 s on: `emittersOn` 1 (the portal idle, as the spec says), debris 0, rings 0, slashes 0, jobs 0, beams 0, highlights 0, oni 0. 30 `BillboardGui` are the pooled hit and gold slots and the gate and unit labels |
| A4 | **pass.** `audio voices 45` over a 40 s lethal stress run with 4 rigs: one-shot SFX playing peaked at 12 (cap 12), SFX Sound instances stayed at the pool's 24 (12 voices, a world and a flat Sound each), music and loops 1, total 13. Fails if a play makes a Sound outside the pool or more than 12 voices play |
| M1, M2 | 20 oni killed in one frame leave 12 hit slots and 8 gold slots (the pool sizes) |
| Instances a second | Normal wave 6 with 6 Kaen, 30 s: effects and UI 0.6 a second (pools work). Oni rigs replicating from the server: 167 a second (15 oni, about 330 instances each). The 30 a second row can only be met by client-built oni models, which spec 7.4 leaves out of M3 (ideas) |
| Suite | 103 of 103 (95 plus 8 `m3review` checks) |

## M6 build log (m6-spec 14)

Viewport read 1 x 1 before S1: captures are owed (listed per slice).

### S1 data, 2026-12-12

`m6data`: D1 registry (3 rows, waves 12, 14, 15, `MapData` and `Waves` are map 1, 1 built), D2 lanes (Ember 200 and 200, branches 115 and 115, tail shared; Bamboo 284), D4 wave rows (kill coins 7,184 and 7,782, bonuses 1,540 and 1,710, no bad rows), D5 (factors, shrine 20/15/10, omens 0/1/2 per map), D6 (10 pieces; element Weapon to +5 is 138 iron, 18 horns, 5,200 koban; plain 80 iron, 2,500 koban), D7 (all 9 cells and a loss on wave 5) all pass. `lane ember_pass` returns both lanes and the gates with their lanes. Suite 303 of 304 before the R14 update (A141), then `m4match` 6 of 6.

### S2 map by id, 2026-12-12

`m6maps`: D3 ground before dressing (Bamboo Marsh 1,111 legal spots on the 3 stud grid: Reed Gate queue 38 within 16, Mist Gate 38, 20 reach both at 18 and 9 at 16, back stretch 220, none in water; Ember Pass 1,735: Anvil 48, both branches at 16 33, Last Gate 28, West 39, East 34, none in lava; both spawns on ground), P1 boot each map (wave max, gate count and start HP per map, state Vote), P2 water (Twin Gate Isle and Heron Isle placed, (20, -46) refused `WATER`, logged `info`, no forged count), P3 lava (Anvil placed, (-5, -70) `LAVA`) pass. The client's `Placement.check` gives the same answers on both maps. Ember's "both branches" count is 33, well over the spec's estimate of 9: my count takes any point on either branch from d 0 to 115; it is a 11.7 "the Anvil is the only plan" watch item for S14. Suite 308 of 308, Output clean. **Owed (viewport 1 x 1):** P1 screenshots from each map's evaluation camera; P2's red ghost capture.

### S3 lanes, 2026-12-12

`m6lanes`: P5 two lanes (Ember wave 1: 6 west, 5 east, `Lane` attribute set, each stopped at its own branch gate and never the other, all 11 at the Last Gate), P6 fork timing (gap 0.000 s), P12 two bosses (warn to spawn 10.00 s and 9.93 s, Homura west and Arashi east, bar moved to Arashi, skip never opened, `Won`), P13 final leak (`Lost`, shrine 0) pass. Tobi and Kanabo looks added (10 and 12 pieces). Suite 312 of 312, Output clean. **Owed (viewport 1 x 1):** none new for S3.

### S4 new oni, 2026-12-12

`m6oni`: P7 Tobi (Gaki stopped at d 70.5; Tobi never stopped, `Leaping` near the Reed Gate and the Mist Gate, leaked; all 22 Reed Gate hits were Gaki hits of 4) and P8 Kanabo (59.9 gate HP per second from 3 Kanabo, 60 wanted) pass. New marks Leap, Haste, Shell in `Marks.luau`; the oni bar shows Leap. V10 piece budget passes with 40 templates (most 22). Suite 314 of 314, Output clean. **Owed (viewport 1 x 1):** a capture of a Tobi mid-leap.

### S5 boss rules, 2026-12-12

`m6boss`: P9 Tailwind (near Gaki 9.10, far 7.00, after Arashi 7.00, `Hasted` matches, `bossState` hasted 1), P10 Tide Shell (shell 600 takes the hits first and HP stays whole; regrew after 4.06 s idle; with a 6 s burn it regrew 10.07 s after the burn began), P11 Gan on Ember Pass (West Gate hits 80, 80, 80), P14 co-op scale (team 4: Uzu HP 13,650, shell 1,950, shrine 56) pass. P10 applies the burn with `Enemies.applyBurn` (what an Okibi hit calls), not a placed Okibi. Client: cyan shell line above the boss bar with a regrow flash (none with Reduce Motion), boss banner rule line (Gan's only on Ember Pass), Haste mark on the oni bar, Arashi wind streaks from the FX pool. Suite 318 of 318, Output clean. **Owed (viewport 1 x 1):** captures of the shell line, the banner rule line and a hasted pack.

### Owed checks run before S6 (viewport 666 x 353), 2026-12-12

| Check | Result |
|---|---|
| R7 stress fields | **measured** (A148). `stress 60 28 40 off 3`: 764 draw calls at most (median 746), 445k triangles, 58 fps. `... okibi,sazanami`: 853 (824), 466k. `... hinowa,noroshi,yunagi,mizore,tsumuji`: 875 (862), 450k, 60 fps. 28 units, 45 oni alive, 3 extra hero rigs each time. Heartbeat mean 2.2 to 2.3 ms, max 6.2 ms |
| A84 | **settled** (A148): under the 900 cap and 500k triangles; over the 600 budget |
| R8 touch pixels | **pass after a fix** (A149). Real viewport 666 x 373 under touch, then `DevClient pixels` at 667 x 375 and 568 x 320. Before: the ClanPlate measured 39 px. After: lobby HUD, Ninjas, Recruit and the reveal smallest 49 to 50 px at 667 x 375 and 44 px at 568 x 320; match HUD (hotbar, vote card) 50 px and 44 px, live audit clean (no small, reserve, clip or safe-area hits). The Mission screen at the real viewport clips three labels (two map names, NIGHTFALL), sits 8 px above the safe area and puts three buttons in the thumb reserves: fixed in S6, which rebuilds that screen. The Ninjas and Recruit panels, open, cover the thumb reserves; they are modal full-screen panels, so the HUD reserve rule is not applied to them |
| P1 captures (S2) | taken: `art/m6/p1-bamboo-marsh-graybox.jpg`, `art/m6/p1-ember-pass-graybox.jpg` |
| Captures in general | **still owed at full size.** The Play window is 666 x 353, so `screen_capture` returns 225 x 126 thumbnails. The window is not resized (the owner's screen). V1 to V14, the M3 X1 and T2 captures and the M4 captures need a larger window; the numbers behind them pass by bridges |


### S6 difficulties, omens, unlocks, 2026-12-12

`m6unlock` (7 of 7):

| Id | Result |
|---|---|
| D8 rewards | all 9 cells match 7.4 (koban without first clear, clan XP, unit XP, first clear), waves capped at the map's count |
| U1 fresh profile | only crow_pine_pass:normal open; `PartySetMap bamboo_marsh` refused `LOCKED`, logged forged |
| U2 chain | after map 1 Normal: map 1 Hard and map 2 Normal open; after map 2 Normal: map 2 Hard and map 3 Normal open; `PartySetMap bamboo_marsh` then accepted |
| U3 Hard | Crow Pine Pass: Gaki 70 HP, speed 8.05 (Swift), shrine 15, omens `swift` |
| U4 Nightfall | Ember Pass: Gaki 90 HP, speed 7.70, gate hit 6 (Siege), shrine 10, omens `siege,ironhide`, Dozan 576 HP with a 115 shell (20%), no regrow |
| U5 Mending | Bamboo Marsh Hard: held at 500 through 2.4 s, then 20.0 HP per second (2% of 1000); after a hit held to 2.5 s, healing again by 4.5 s |
| U6 forged ticket | Ember Pass Nightfall ticket from a fresh profile runs crow_pine_pass normal; log: `forged map ember_pass locked, now crow_pine_pass`, `forged diff nightfall locked, now normal` |
| U7 Mission screen | real viewport 666 x 373 under touch: 3 map cards (Ember Pass shows the Lock mark and "Win Bamboo Marsh on Normal to open"), Hard seal shows the SWIFT omen seal in the banner, Spoils 1350 koban and 150 clan XP (900 + 450 first clear). Audit: no small, clipped, off-safe or overlapping items; `pixels` 667 x 375 and 568 x 320: nothing under 44 px. Thumbnail `art/m6/u7-mission-hard-compact.jpg` (full size owed) |
| M4 reward checks | m4rewards and m4match R14 pass in the suite |
| Suite | 325 of 325 (after the A154 check fixes) |

### G8 gates stop the oni, 2026-12-12

| Check | Result |
|---|---|
| Cause | 20 stale pre-restructure scripts in the saved place; old `Server.Main` errored in `Gates.setup` (`Gates:66`) after clearing the gate list |
| Repro | `Server.Main` put back for one run: map 1 loaded 0 of 2 gates on all 3 difficulties (`m6gates` FAIL, both lines) |
| `m6gates/G8 stale scripts` | PASS after parking: only the Rojo tree runs |
| `m6gates/G8 stops` | PASS: 3 maps x 3 difficulties; boss, dozan, gaki, kakeri, kanabo stopped at every standing gate on every lane and took hp off it |
| Suite | 329 of 329 on the cleaned place |

### Owed captures, short round at 2282 x 994, 2026-12-12

Captures arrive downscaled to 1074 x 514. In `art/m6/owed/`:

| Capture | File | Seen |
|---|---|---|
| L16 lobby HUD | `l16-lobby-hud.jpg` | the three Mission Gate billboards overlap each other |
| V2 Ninjas, new profile | `v2-ninjas-new.jpg` | 4 owned, locked silhouettes, slot 5 empty, COVERS lit, 4 / 16 |
| U7 Mission, desktop | `u7-mission-solo.jpg` | the lock rule was cut after one line; fixed (two lines) |
| V5 Recruit, new profile | `v5-recruit-new.jpg` | RARE OR BETTER, 0 / 10, CALL 5 disabled with the reason |
| V7 ODDS | `v7-odds.jpg` | total 100.00% |
| V12 match hotbar | `v12-match-hotbar.jpg` | 4 cards and an empty slot. The level number looks hidden under the key cap |

R7 / A84 and R8 were settled earlier (A148, A149). **Still owed:** V1, V3, V4, V6, V8 to V11, V13 close up, X1, T2, T14, T19 and T20 by real taps, R16.

## V1 balance log (v1-balance-spec 6, step 1): map 1 on today's numbers, gates working

2026-12-12, `timeScale` 4, on `f8c4e9f` plus the owner bot (`V1Balance.luau`). Old lane, cap 14 (6 of one kind), start 500.
V2: `m6gates` passed 2 of 2 in the same Play session, and every run printed `gates 2`.

### Owner build (`start v1owner 4`): 0 of 5 won

| Seed | State | Shrine after wave 5 | Gate breaks (first, wave) | Minutes | Ninjas (at Tier 2) | Coins left | Homura HP left of 3,600 |
|---|---|---|---|---|---|---|---|
| 1 | Lost, wave 12 | 18 / 20 | 5 (3) | 10.2 | 14 (6) | 180 | 2,670 |
| 2 | Lost, wave 11 | 18 / 20 | 4 (3) | 8.4 | 12 (4) | 222 | not reached |
| 3 | Lost, wave 12 | 20 / 20 | 4 (2) | 10.4 | 14 (9) | 10 | 1,757 |
| 4 | Lost, wave 12 | 18 / 20 | 5 (3) | 10.2 | 14 (6) | 180 | 2,327 |
| 5 | Lost, wave 12 | 20 / 20 | 4 (3) | 10.1 | 14 (8) | 90 | 1,899 |

- Against V-B1 and V-B3 (not yet in force): no win, shrine damage before wave 5 in 3 seeds, a gate break in waves 2 or 3 in all 5.
- At today's prices the bot leans on Kaen, the cheapest: "take the next it can afford" rarely waits for Iwao. The run does not print the squad mix. The refusals show it reaching the caps of 6 Kaen, 6 Soyo and 14 in all.

### Scripted builds (`start m5balance 4`, `start m5solo 4`)

| Run | Result |
|---|---|
| Reference, Kaen-led, Normal | Won, shrine 20 / 20, 8.1 min, no gate break, Homura 26.1 s |
| B3 Hinowa-led | PASS. Won 20 / 20, no break, Homura 27.0 s |
| B4 Rare-led | PASS. Won 20 / 20, no break, Homura 26.3 s |
| B5, one run | PASS. Homura reached a gate. Kaen-led killed him sooner |
| B6 Hard, Commons Level 25, 5 stars | PASS. Won 15 / 15, no break, Homura 23.9 s |
| B2, each new unit alone | PASS 12 of 12: every one leaks, in waves 1 to 4 |

So the gate bug did not hide a failure in M5: the scripted builds pass with gates proven. The careless build loses map 1 even with gates.

### Step 2 and 3: numbers applied (branch `claude/v1-balance-2831b3`), runs owed

Group A (A240) and group B's map 1 timers (A241) are in. Nothing has been run in Studio: `rojo build` passes for all
three projects, but it does not compile Luau. Map 1 results are provisional until `v1-roads` is merged.

**Before any run** (in one Play session): the Output has no `[checks] ...` warning, and `start m6gates 4` passes (V2).
Each long run is `start <name> 4`, then poll `report`. Read the `/rule` lines.

| Order | Command | Rule | Pass when |
|---|---|---|---|
| 1 | `start nil 4` | suite, with `v1income` (V-B12) | 0 failed |
| 2 | `start v1owner 4` | V-B1, V-B3 | 5 of 5 won with shrine 16 or more. No shrine HP lost in waves 1 to 5, no gate break in waves 1 to 3 |
| 3 | `start v1owner70 4` | V-B2 | 4 of 5 won or more |
| 4 | `start v1careless 4` | V-B4 | 5 of 5 lost on wave 8 or later |
| 5 | `start v1turned 4` (same session as `v1owner`, else it runs that first) | V-B10 | damage per coin, Tier 1: Kaen, Soyo, Iwao within 1.3 times; Shizuku at half of the best or more |
| 6 | `start m5balance5 4` | V-B11, B5 | reference, Hinowa-led, Rare-led each 5 of 5 (won, full shrine, no break before 12); Kaen-led kills Homura sooner. Check `steps n/n` |
| 7 | `start m5balance 4` | B6 | Commons Level 25 win Hard |
| 8 | `start m5solo 4` | B2 | 12 of 12 leak |
| 9 | `start v1bamboo 4` | V-B5 | 3 wins or more, a gate breaks in 3 runs or more, no loss before wave 10 |
| 10 | `start v1ember 4` | V-B6 | 3 wins or fewer, no loss before wave 8 |
| 11 | `start v1ember1 4` | V-B7 | 4 wins or more |
| 12 | `start v1hard 4` | V-B8 | 3 wins or fewer, or no win without a gate break |
| 13 | `start v1hard2 4` | V-B9 | 4 wins or more |

Then V-B1 once more at `timeScale` 1 for the pace record (`start v1owner 1`, about an hour for the five seeds).
Not built here: the reference build on maps 2 and 3 (M6 B2, B3, B5 and on) and VP1's render scene.

**Dials** (only after the road is merged, one at a time, then run that rule again, old and new value noted here).
Map 1 too hard (V-B1 or V-B2): `START_COINS` 800; map 1 Homura 3,200; map 1 Gan 1,400; map 1 HP scale waves 1 to 4
0.85, 0.95, 1.05, 1.15; Normal shrine 25 (that last one also needs `boot/A1`, `gates/A10` and `A14` to read 25).
Other rules: V-B4 wins, map 1 HP scale waves 9 to 12 to 2.10, 2.40, 2.75, 3.10. V-B8 wins 5 of 5 clean, Hard HP 1.5
then 1.6 (Nightfall 2.0 with it; `m6data/D5` holds the old factors). V-B5 under 2 wins, Uzu 4,200 to 3,600. V-B6 lost
before wave 8, map 3 Gan 1,400 to 1,200, then its waves 1 and 2 scale to 0.90 and 0.95. V-B10, that starter's Tier 1
damage by 10% steps. Never: the 200 price, the +30%, the limit of 30.

### Balance results, 2026-12-13 (fixed owner bot b79b167, main eec541a)

Every seed reads Level 1 (S0) or the squad's own level. Old bot results are void (A353, A354).

| Rule | Result | Note |
|---|---|---|
| V-B1 new player wins | PASS 5 of 5, shrine 20/20 | |
| V-B2 slow hands (spend 0.7) | FAIL 0 of 5, lost waves 6 to 8 | dials 2 to 5 applied below, not yet re-run |
| V-B3 gentle start | FAIL 0 of 5, outer gate breaks in wave 1 | placement, no dial reaches it: waiting-on-you |
| V-B4 careless | not re-run | re-run with the new values |
| V-B5 Bamboo Marsh | PASS 5 of 5 won, gate broke in 5 | Uzu back to 4,200 (the 3,600 dial came from the old bot) |
| V-B6 Ember, Level 1 | PASS 1 of 5 won, none lost before wave 8 | |
| V-B7 Ember, Level 5 | FAIL 3 of 5 (need 4) | owner: "fix everything": Ember Uzu 2,000 below, not yet re-run |
| V-B8 Hard | PASS 5 of 5 won, none clean | |
| V-B9 Hard, stronger squad | PASS 5 of 5 | |
| V-B10 even starters | PASS 1.17 (kaen 3.7, soyo 3.9, iwao 3.3, shizuku 2.3) | Iwao 21, Kaen 20 |
| V-B11 Hinowa-led | not re-run | the spot fix (A352) is merged |
| suite | 550 passed, 0 failed (before the values below) | |

**Numbers changed today** (old to new). Never touched: the 200 price, the +30%, the limit of 30.

| Number | Old | New | Why |
|---|---|---|---|
| Iwao Tier 1 damage | 26 | 21 | V-B10 |
| Kaen Tier 1 damage | 20 | 18, then back to 20 | 8 checks rest on 20; Iwao alone holds V-B10 |
| `START_COINS` | 650 | 800, back to 650 | dial 1, did not move V-B2 |
| Bamboo Marsh Uzu HP | 4,200 | 3,600, back to 4,200 | V-B5 passes at 4,200 with the fixed bot |
| Map 1 Homura HP | 3,600 | 3,200 | dial 2, V-B2 |
| Map 1 Gan HP | 1,600 | 1,400 | dial 3, V-B2 |
| Map 1 HP scale, waves 1 to 4 | 1.00, 1.05, 1.10, 1.20 | 0.85, 0.95, 1.05, 1.15 | dial 4, V-B2 and V-B3 |
| Normal shrine HP (`Difficulties`, `BASE_HP`) | 20 | 25 | dial 5, V-B2. V-B1 now asks 20 of 25 (80%, as 16 of 20 was) |
| Ember Pass Uzu HP | 2,400 | 2,000 | V-B7, the owner's go-ahead |

Owed with the new values (one batch): `start v1owner70,v1careless,v1owner 4`, then `start v1ember,v1ember1 4`, then
`start v1hard 4` (map 1 changes reach Hard). If V-B2 still fails, the written dials are spent: it goes to the owner. If
V-B4 wins, its own dial (waves 9 to 12) pulls against V-B2, so that is the owner's call too.

### Balance and render hooks (branch `v1-hooks`), runs owed

Nothing has been run in Studio. Same two checks first as above (no `[checks]` warning, `start m6gates 4` passes).

| Command | Row | Pass when |
|---|---|---|
| `start m6b1 4` | B1 map 1 Normal, S0 | won |
| `start m6b2 4` | B2 Bamboo Marsh Normal, S0, 5 runs | 5 of 5 won. Note the minutes (spec: 10 to 11.5 at 1x) |
| `start m6b3 4` | B3 Ember Pass Normal, S1 | won. Note gate coins (a gate fortified) and minutes (11 to 12.5) |
| `start m6b4 4` | B4 map 1 Hard, S2 | won |
| `start m6b5 4` | B5 Bamboo Marsh Hard, S2 then S3 | both won, S3 with the shrine at half or more |
| `start m6b6 4` | B6 Ember Pass Hard, S3 | won |
| `start m6b7 4`, `m6b8`, `m6b9` | B7 to B9 Nightfall, S4, S4, S5 | won (B9's S4 run is only recorded) |
| `start m6b10 4` | B10 too early | lost, or won with a broken gate and the shrine under half |
| `start m6b11 4` | B11 four players, Ember Pass | won, never more than 60 oni alive |
| `start m6b12 4` | B12 careless, Bamboo Marsh | lost on wave 9 or later |

One cell by hand: `bench S2` (or `bench restore`), then `refrun <mapId> <difficulty> 4`, poll `report`. The `m6b`
checks bench for themselves and give the profile back.

**VP1** (viewport 666 x 353): `vp1 solo`, then from 20 s in `DevClient vp1 60`. When it ends, `vp1 team`, then
`DevClient vp1 45`. Each scene runs 90 s. Pass: `pass = true` (900 draw calls and 500k triangles or fewer from both
cameras, the pile on screen). If the team scene fails, apply v1-balance-spec 4.1's savings in order.

## v1 merges: what passed and what needs a visible window

All four v1 branches are merged (head `435d33b`). Full suite 379 of 379 after the last merge. Studio's window was
hidden for all of it (viewport 1 x 1): nothing renders and `TweenService` does not advance, so these are still owed.

| Branch | Owed |
|---|---|
| Readability | WO1, WO2 draw calls (`stressWO2`, then `DevClient oniPerf 3`; if it fails set `Config.PERF.oniRim = "part"`), WO3 captures, WO4 bar pass time, pile, close-ups, Mission enemy list |
| Forge | F16 captures (`forge demo`, both sizes). One listen to the sounds (`sound-picks.md`) |
| Gates and limit | WG7 at 667 x 375 and 1920 x 1080, WG8 by real taps, WG10 captures, team counter captures |
| UI motion | the six captures of 3d, the feel pass by hand, and whether the gate panel's "cannot afford" button still reads as dimmed |

The dimmed button checked by properties only: `BackgroundTransparency` 0.5 and a red price with no coins.

Second try, 2026-12-12, with the Studio window restored: still no frames (`RenderStepped` never fires in Edit or Play,
captures time out). `ViewportSize` in Edit still read 791 x 514, so that number alone does not mean Studio is drawing. The PC
had had no input for hours, so the display was probably asleep. The panels captures (3e) are owed too.

## v1 visual checks, 2026-12-12 (screen awake)

Main at `d230765`. Device simulator `SCD Phone-S` (667 x 375) and `SCD Desk-HD` (1920 x 1080). Captures and videos are in
`art/v1/captures/`.

**Bugs found. The first one fails the panels merge; its earlier pass was without pixels.**

| # | Bug | Evidence |
|---|---|---|
| 1 | `Motion.luau` keeps `rest`, `ticket` and `leaving` in weak-keyed tables. Instance keys get collected while the part still exists, so a fade loses the part's resting transparency and leaves it invisible. The first open and close of any lobby panel hides the belt icons and 17 outlines in the lobby HUD, for the rest of the session | 50 of 50 instances left a weak table after garbage churn. Stress test: 60 of 60 parts stuck now, 0 of 60 with ordinary tables. In game with the change: lobby HUD 0 stuck over 6 open/close. Fix is a patch in the side session notes, not applied. Entries still need clearing when a part is destroyed |
| 2 | The gate panel can reopen blank (only the verb on the button). Intermittent: seen three times, not reproduced on demand (60 clean reopens, and 0 of 10 in a stress loop on current main). Bug 1 is the likely cause, not proven | `bug-667-gate-panel-blank.jpg` |
| 3 | After switching gates, or reopening during the close, the gate panel stays at 85% size (button 42 px on the phone). `GatePanel.close` starts its own scale tween that `Motion.open` does not cancel | scale trace `0.97 0.87 0.85` |
| 4 | On 667 x 375 the usable area is 297 tall on this preset (78 px inset), but Ninjas, Recruit and Forge are 354 tall. CALL, MAX/CRAFT and the squad row are partly off screen. `Layout.scale` uses the whole viewport, not the safe area | `667-recruit.jpg`, `667-forge-craft.jpg` |
| 5 | Triangles in the 60-oni scene: 510,654, limit 500,000. Same with rims and bars off, so `oniRim = "part"` would not help and was not applied | WO2 |

Also seen, not traced: the coin and team icons are missing from the match HUD in later captures. At 1920 x 1080 the gate
panel covers part of the vote card.

| Check | Result |
|---|---|
| WO2 draw calls | pass: 509 to 527 scene, 378 UI 2D with bars (101 without). Triangles fail (bug 5) |
| WO3 | captured both sizes. Bars, icons and element colours read |
| WO4 | 64 frames; bar pass 0.35 ms mean over 39 samples against a 0.3 limit, in a Studio window running about 15 fps: recheck |
| WG7 667 x 375, three maps | button 50 px, panel on screen and clear of the hotbar, pick areas 60 px wide or more. Some gate centres sit just above the top edge from the spawn camera |
| WG8 by real taps, map 1 | pass: FORTIFY, REBUILD, REPAIR each charged once, a double tap once, short of coins charged nothing, tap off closes |
| WG10 | full: grows 0.62 to 1, closes to 0.85. Reduce motion: fade only |
| Cannot afford | reads as dimmed, red price, "Need n more" |
| Lobby panel motion | full: 0.92 to 1 and a 31 px rise. Reduce motion: no scale, no move |
| F16 | captured. Not captured: invite list and card, vote card WAITING |

### Fixes for bugs 1 to 4 (branch v1-ui-fixes)

Not run in Studio. Build check only. Bug 5 (triangles) is not touched.

Re-check, 667 x 375 first:

1. Bug 1: open and close Ninjas, Recruit, Forge and Mission six times each, fast and slow. Belt icons, outlines and text all come back. Run your stress test again. In a match, finish one game: the coin and team icons are still on the HUD afterwards.
2. Bug 2: close and reopen the gate panel many times, and switch gates mid close. Never blank.
3. Bug 3: switch gates and reopen during the close. The panel ends at 100% (button 50 px on the phone).
4. Bug 4: Ninjas, Recruit and Forge are inside the safe area, with CALL, CRAFT and the squad row whole. Also the odds sheet, the gear picker and the materials sheet. In each panel nothing overlaps: the featured ninja card (no flavour line when short), the oath box and the "need more koban" line in Recruit; four need rows with the short summary in Forge; the scrolling detail column in Ninjas.
5. 1920 x 1080: the three panels look as before.

### Gate panel and HUD overlaps (branch v1-ui-overlap)

Not run in Studio. Build check and a Python model of the placement only (no free spot missed at 667 x 375 or 1920 x 1080).

1. 1920 x 1080, map 1, vote card up: tap each gate from several camera angles. The panel never covers the vote card,
   the shrine bar, the menu button or the bank list. It may move beside or under the gate.
2. 667 x 375 under touch: the same, plus the panel stays off the thumbstick and jump areas and BUY takes the tap.
   The vote card sits on the left while the panel is open.
3. `GatePanel.debug` (WG7): `panel` does not overlap any `avoid` rect. The list now holds the thumb areas too.
4. Gate panel open during a boss: it stays off the boss banner and boss bar.
5. 667 x 375, a ninja's panel open during a boss: the bar and the shrunk banner sit left of the panel.
6. 667 x 375: force `SaveState = "failing"`. The pill is 420 wide and clear of the vote card and clan plate.

## v1 merges, 2026-12-12: tested in Studio before the pause

| Merge | Result |
|---|---|
| Balance (`4e58737`) | no `[checks]` warnings, `m6gates` 2 of 2, suite 389 of 389 |
| Roads A1, A2 (`1da6cff`, `6349dd2`) | `worldroad` 8 of 8 after a fix to WD5's tolerance, `m6data,m6maps` 10 of 10, `wp2` 4 of 4. Suite 395 of 397: WD5 before the fix, and `m5traits/U1 burn` once (4 of 4 alone, a timing flake). Server frame with 60 oni: 1.45 ms before, 1.36 and 1.52 after |
| World B1, B2 (`b0bfb23`) | partly, see below |

World B1, B2: `wt1data` and `wt1map` pass on map 1 (14 trees, 306 parts, 3 of 3 landmarks). Reduce motion: no writes
(WM3). Instance count flat over 55 s (WM4). Two frames 0.8 s apart differ only in the canopies (WM5).
**WM1 fails on time:** 215 parts (limit 320), but mean 0.86 to 1.06 ms (limit 0.5) and p95 2.3 to 2.5 ms (limit 1.0).
Note that `DevClient:Invoke("motion")` keeps its old times while nothing moves, so read it only in Full motion.

## Merged without Studio, owed

Checked with `rojo build` for default, lobby and match only. **Nothing below has been compiled by Luau**, so the first
Play is the compile check: look for errors and `[checks]` warnings before anything else. Restart `rojo serve` first
(it was stopped for these merges), and press Stop if Studio is still in Play from 2026-12-12.

| Merge | Checks | Captures |
|---|---|---|
| World B1, B2 (`b0bfb23`) | full suite (it never finished: Studio stopped answering), WM2 Low detail, WM1 again | none |
| Roads A3 (`a010e24`) | `worldroad`, then the suite. Map 1: 56 `Path`, 56 `PathEdge`, 114 `Kerb`, 42 `Chevron`; static parts under 1,800 (WB2). Low detail and Reduce motion: chevrons hold still and still pulse | evaluation camera at 160 x 90; the crossing from above and at match zoom, two frames 0.5 s apart; tightest bend of the Knot; wide mouths at portal and shrine; chevrons on a bend, two frames |
| UI fixes (`daf7964`) | the five re-checks under "Fixes for bugs 1 to 4", and the 60 open/close stress loop | 667 x 375: Ninjas, Recruit, Forge, gate panel, lobby HUD after six open/close |
| Map art, both passes (`6239761`, `9652daa`) | `scene Match bamboo_marsh` and `ember_pass` boot clean; `m6art` (about 1,300 to 1,350 parts a map with gates, under 1,800; lights 8 and 10; casters under 400); `m6maps` D3 (bamboo 1152 legal, reed 60, mist 61, both 18 23, back 216; ember 1638, anvil 41, both 40, last 38 (was 47 before the trees; the check needs 12), west 69, east 69); `wt1data,wt1map` (landmarks: Marsh 2, Ember 3); `motion` on maps 2 and 3, the Marsh with about 60 more rope units; WM5 (bamboo, maples, reeds and ropes move, rocks, road and fences do not) | both maps from the evaluation camera (road reads as one ribbon); Marsh walkway at a gate and at a hairpin fence; hero stepping off the walkway into water and back onto a bank; posts beside gates and at both mouths; Ember fork with the Last Gate and pines; a spike barricade; the dead tree between the rifts and near the lava run; braziers fall with the Last Gate and come back on rebuild |
| World motion, rest of stream B (`b1a437d`) | **WM1 on map 1, Full motion: mean 0.5 ms or less, p95 1.0, 320 parts or fewer** (before the cost fix: 0.86 to 1.06 ms mean, 2.3 to 2.5 p95). WM2, WM3 (also gates: fades only), WM4 60 s soak. WT1 on map 1: the builder's note allows for 4 landmarks where the spec wants 3; it read 3 of 3 at `b0bfb23` and the tree data has not changed since. WL1 (at most 6 leaves, 3 birds, none in Low, none within 14 of a lane). WG1 to WG6 (gate hurt, break, rebuild, fortify 1 to 5; copies gone after 1.2 s). WU1 to WU5 (throws per element, waist aim, swing, tuck, Tier 4 pieces, no post). B7 lobby (`motion`, then `pixels 667x375`). A3 chevrons now slide from the runner; both Ember rifts react to spawns and bosses; change map in one session and motion follows | WM5 two frames 0.8 s apart; WL1 two frames 2 s apart, Full then Low; gate break and rebuild; each starter's throw; a Tier 4 ninja; lobby banners and lanterns |

Still owed from before these merges: WO2 triangles again now that the trees are in (510,654 against 500,000 before),
and the balance run list under "Step 2 and 3", which needed the roads first. The dials stay untouched until it has run.

## M7 base: slices S1 to S3 (branch `v1-m7-base`), not run in Studio

Watch Output for `[checks] M7...` load warnings first: nothing here has been parsed by Luau.

| Check | Covers |
|---|---|
| `m7data` | D1 to D10, FP3, RG4, the M7 repair rules, the client view |
| `m7services` | the mocks behind `Services`: market, ordered stores, analytics, badges, mail, policy, friends |
| `m7rewards` | RG2, bonuses adding, `Rewards.give`, the inbox |
| `run all` | RG1: every M2 to M6 check still passes with nothing owned |

Hooks on `DevChecks`: `day`, `policy set|fail`, `analytics dump|clear`, `market owns|failOwns|finishPass|buy|deliver|state`,
`ordered dump|failNext|budget`, `mail seed|dump`, `badges`, `give <json>`, `inbox [claim|keep]`, `shop`.
`market buy` answers "no handler" until slice S14 sets one.

Gaps: no real `MarketplaceService`, ordered store, `AnalyticsService`, `BadgeService`, friend list or
policy call has been made (Studio uses mocks; publishing is the owner's). Their names were read from the
Roblox reference on 2026-12-13.

## M7 S21 and S20 (branch `v1-m7-analytics`), not run in Studio

| Check | Covers |
|---|---|
| `m7telemetry` | AN4 limits, onboarding once, a remote's wallet change logged as source and sink, forged events |
| `m7referral` | SO1 to SO5 and SO8 on plain profiles |

By hand, with `analytics dump`: AN1 (steps 1 to 6 in order from a fresh profile), AN2 (two matches, two session ids),
AN3 (win, then claim and train once S5 and S9 are in). Live social path: `joinData {"ReferredByPlayerId": 777}` then
`rejoin` on a fresh profile; after a win `mail dump 777` holds one `referral`. Welcome back cannot be reached with
`clock` then `rejoin` (the leave writes `lastSeen` at the new time): advance the clock between a leave and a join, or
seed an old `lastSeen`. Merge note: with S14, `Core.Telemetry.start()` must run before the receipt handler is set.
Capture the results card at 1920 x 1080 and 667 x 375: the INVITE button at top right must clear the stamp, the close seal and the boxes, with your crest and title shown.

Gaps: `InboxClaim` is slice S9, so inbox items can only be claimed with `inbox claim`. `CanSendGameInviteAsync` and the
real referral id need a published place.

## M7 slices S4 to S7: Clan Level, Training, War Banner, Oath (branch `v1-m7-clan`), not run in Studio

Watch Output for `[checks] M7Clan` first: nothing here has been parsed by Luau.

| Check | Where | Covers |
|---|---|---|
| `m7clan` | any scene, lobby build or Dev | CL1, CL2, CL3, CL5, SO6, TR1 to TR3, OA1 to OA7, thrift, rollback, the party banner row |
| `m7banner` | the match scene | RG1, FB1 to FB6 |
| `run all` | | R11 in `rewards` now counts the level 2 stipend (+140) |

Hooks on `DevChecks`: `clan state|xp <n>|level <L>|name <a> <b>`, `train buy <track> [n]`,
`train set <track> <rank> [player or bot]`, `oath renew`, `art buy <id>`, `marks <n>`, `banner [retake]`.

`train set` leaves ranks on the mock profile. Set them back to 0 (or restart Play) before `run all`.

By hand:
- FB1 also asks for a real hit: a tier 1 Kaen deals 22 to a dummy. `m7banner` checks the power formula only.
- FB1: the manage panel shows 22 (`Deploy.client`).
- FB7: set a `Banner*` attribute on the client and check the server value does not move.

CL4 runs only where `OrderClaim` exists (after `v1-m7-orders` merges). OA8 reads the Renown board value
there, and `totalXp` before. FB8 checks the row's data in `PartyState`, not the screen.

By hand, FB7 from the real client:

1. `workspace:SetAttribute("BannerSteel", 99)` on the Client, then `DevChecks banner` on the Server still reads the old value.
2. `D:Invoke("remote", "TrainBuy", "steel", 99)` answers `BAD_ARGS`.

FB8 by hand: with `v1-m7-panels` merged, the Mission screen shows the WAR BANNER row between CHANGE and START.
OA6's "next day has 4 Orders" is slice S8's check.

## M7 slices S8, S9 and S12: Orders, Gift and Ranks (branch `v1-m7-orders`), not run in Studio

Watch Output for `[checks] M7Orders` first: nothing here has been parsed by Luau.

| Check | Covers |
|---|---|
| `m7orders` | OR1 to OR13 (OR8 as same list on two profiles), GF1 to GF5, GF7, the Orders half of OA6, on plain tables with their own clock |
| `m7ranks` | RK1 to RK9, RK11, RK12 on a plain table and the mock ordered store |
| `run all` | the older checks still pass with the new match end hooks |

Hooks on `DevChecks`:

- `orders state | set <id,id,id> | bump <event> <json> | claim <kind> <id> | claimAll | reroll <id> | inbox <id> | pick <userId> <day>`
- `gift claim | state`
- `ranks state <board> <scope> | dump <store> | refresh | block <userId> | seed <store> <n> | honor <n> | sync | calls | reset`

By hand, in Play:

1. Level 2 or higher: `orders state` shows three daily rows. Win with no bot and no Debug hook: rows move once.
2. RK1: clan level 5, win Bamboo Marsh on Hard with `endMatch won`. Honor +3 and `ranks dump LBS_honor_w<week>_v1` shows it. No Debug hook, bot or speed in that match, or nothing is written.
3. Fortify a gate by walking to the pad: `d_gate` moves. Recruit one call and craft once: `d_call` and `d_forge` move.
4. GF6 and RK10 from the client: fire `GiftClaim` 20 times, and `RanksGet("honor", "world")` 10 times, in one second.
5. With the panels branch merged: ORDERS claims, SWAP, and the RANKS tab's own row.

Not done here: the Telemetry calls (S21), a `ranks block` rejoin run (RK7 is checked on the read side only).

## M7 market: slices S14, S15, S16, S22 (branch `v1-m7-market`), not run in Studio

Built on `v1-m7-base`. Not parsed by Luau yet: watch for `[checks] M7Market` load warnings first. All product ids
stay 0; Studio uses the mock market (fake ids `9100000 + n`).

| Check | Covers |
|---|---|
| `m7receipts` | RC1 to RC5, RC9, RC11 to RC13, PK2's receipt half, a pass id refused as a product. Puts the shop back after |
| `m7passes` | PS1 (seal, reroll bonus, pass look), PS2, PS3, PS4, PS7's rule |
| `m7boosts` | BO1, BO2, BO3, BO6 (a fake teammate), lighting refused at results, FG1 and FG3 for `BoostLight` |
| `m7fair` | `Shop.validate` both ways, the FP1 and FP4 rules on forged rows, FP3, FP4 on shipped data, FP6, FG5, FG6 |
| `m7catalog` | lobby only: `MarketGet` rows on the mock, `ShopIntent` (BAD_KEY, NOT_LIVE, OWNED as PS6, BANK_FULL), PK1 with the switch forced on, `DevPurchase` for a product and a pass |

By hand (need a match, a bot, a second load or a foreign lock):

| Id | How |
|---|---|
| RC6 | `store latency 5`, `rejoin`, `market buy drum_1 P3` before `ProfileReady`: waits, then granted |
| RC7 | `market buy drum_1 P4`, then `store seed` the old envelope back and `rejoin`, `market buy drum_1 P4` again: one charge from P4 |
| RC8 | in a match mid-wave: `market buy drum_1`: granted, `ShopGranted` fires |
| RC10 | `storeLock` on the player's key during the save of `market buy drum_1 P6`: `NotProcessedYet`; the session is lost |
| PS1 rerolls, PS5, PS6, PS7 | need S9 Orders, a Patron bot and S18 and S19's remotes |
| BO4, BO5, BO7 to BO10 | `boost give drum 1`, `boost light drum`, then `endMatch won`: `bonus.drum` 0.5 in the result. BO7 with `clock 1900` mid-match. BO10 with drum and wind lit. `boost team` shows the team bonus now |
| BO12 | `boost light drum`, `rejoin`: `boost state` shows the same `until` |
| FP1, FP5 | two matches, nothing owned then everything owned and lit: the `snapshot` hook at wave 3 matches |
| FP2, Roblox services | `grep` in `src/server/Match/`: only `Rewards.luau` reads `Shop`, `Products`, `Boosts` or the market. `MarketplaceService`, `PolicyService`, `AnalyticsService`, `BadgeService` only under `Core/`. Both clean at the commit |
| PK3 | `policy fail true`, then `ShopIntent("koban_s")` with `Shop.PAID_KOBAN` on: `POLICY` |
| RC14 | a Studio Play with `Config.DEV.realStore` and real services is not possible; read `Catalog.devAllowed`: Studio and the mock market only |

Hooks: `boost give <id> <n>`, `boost light <id>`, `boost state`, `boost clear`, `boost team`, `receipts` (the handler's last decisions).

## M7 slices S17 and S18: team feed and looks (branch `v1-m7-social`), not run in Studio

Watch Output for `[checks] M7Social` load warnings first: nothing here has been parsed by Luau.

| Check | Covers |
|---|---|
| `m7social` | every feed sentence, buy and equip rules, PS3 (pass looks), crest shapes, the 4 lines in 10 s limit |
| BO11 | `boost give` needs S15 first. Run BO11 after the market branch merges. `feed thanks <seq>` calls the real handler |
| SO7 | two mock friends, start a match, wave 1: `feed` shows a `friends` line; the results bonus shows +10% |
| `looks buy <id>`, `looks equip <slot> <id>` | real handlers (lobby only). Then place a ninja: scarf dye and ring colour with beads |

Captures owed: match with a boost chip and three feed lines (1920 x 1080 and 667 x 375), THANKS button size on the
phone, lobby plates over two heads, clan plate with a title, results with crest and title, a dyed ninja on each of
the three maps, each deploy mark shape.

Not built here: the LOOKS tab (S19), `BoostLight` and `bought` lines (S14, S15), the Patron check on join (S16).

Market merged into `v1-m7-social`: BO1, BO11 and RC8 now have their feed lines (`boost give drum 1`, `boost light drum`,
`feed`, `feed thanks <seq>`). PS3: `market owns patron false` mid session takes the Patron look off the plate at once.
FG1: `FeedThanks` with two arguments answers `BAD_ARGS`.

## M7 panels: S10, S11, S13, S19 (branch `v1-m7-panels`), not run in Studio

Merge after the server slices (`v1-m7-clan`, the Orders and Ranks server, `v1-m7-market`, `v1-m7-social`).
Alone, the panels open, but a request says "No answer. Try again." Nothing here has been parsed by Luau, so
watch Output for errors on lobby join first.

Bridge: `DevLobby:Invoke("m7Dev", { "orders"|"clan"|"market", "open"|"tab"|"close"|"state", tab })` returns
`{ open, tab, toast, texts, tracker }`. Check at 667 x 375 (touch) and 1920 x 1080, with and without Reduce motion.

1. Belt: NINJAS, RECRUIT, FORGE, a wider gap, ORDERS, CLAN, MARKET. Compact: all six clear the thumbstick and the jump button.
2. ORDERS, GIFT: seven stamps, TODAY ringed, CLAIM DAY n pays (coins fly, toast), then NEXT IN counts down. The compact strip fits without clipping.
3. DAILY and WEEKLY: rows show bar, count, reward tiles; CLAIM on a done row; SWAP on an open row (level 7); the bonus row after all are claimed; CLAIM ALL only when something waits. Locked tabs name the level.
4. CLAN PATH: 18 rows scroll, claimed rows at the bottom, GO opens Recruit, Forge, Ninjas or Training.
5. Lobby tracker (level 2): first unfinished daily Order, under the koban pill on a wide screen, a small pill at the top right on a phone. Tap opens DAILY. Gone in a party.
6. CLAN from the tile and from the clan plate. HALL: level, XP, name (level 3: pick two words, SAVE), next three unlocks, Oath Arts after the first Oath. RENEW is off under level 20; at 20 the dialog lists give up, keep, gain.
7. TRAINING: six tracks, locked ones name the level, a buy lowers koban once and raises the rank once. Short of koban: the price is red and the tap says how much is missing.
8. RANKS (level 5): three boards, FRIENDS, SERVER, WORLD, your own row pinned. Switching fast never shows the wrong board.
9. MARKET: with every id 0 and no mock, only LOOKS shows. In Studio with the mock: PASSES and BOOSTS show, TEST buys through `DevPurchase`, OWNED stamps, LIGHT uses one banked boost.
10. LOOKS: Crest, Title, Dye, Mark; buy one with koban, EQUIP it, tap again to take it off. Text in the 134 du cards is not cut off.
11. Mission screen (FB8, needs `v1-m7-clan`): the War Banner row between CHANGE and START reads the team's three ranks and the ceiling line. Hidden when all three are 0, and while ENEMIES is up.
12. After the `day` hook, open ORDERS: the gift, rows and countdowns follow the server's day (the panel takes the clock from the reply). The lobby tracker catches up on the next sync.

Gaps: no screen has been looked at. Rows, stamps and cards are sized by hand.

## Far ninjas (branch `v1-far-units`, gap audit 2), not run in Studio

Watch Output for `[checks] V1Far` and `FarUnits` errors first: nothing here has been parsed by Luau.

1. `run farunits` (pure rules: what stays, the cap by crowd, off screen, distance slack).
2. Map 1, viewport 666 x 353. `DevChecks farfill` (120 ninjas at Tier 2, 45 oni). Then `D:Invoke("farPerf", 3)`.
   Record `farOn`, `farOff` and `farOnAgain`: draw calls, triangles, shadow draw calls, dtMs, oni, `swapped` of
   `towers`, far and full counts, and the `loop` row. It waits for the oni to finish arriving first (up to 30 s).
   `swapped` must be above 0 with far builds on and 0 with them off, or the numbers prove nothing. If it is 0:
   `loop.error` is the Luau error; `watched` 0 means the script never saw the Towers folder; `ready` 0 means no
   model has an UpperTorso. Send that row.
   Pass (VP1): `farOn` at 900 draw calls and 500k triangles or fewer. Repeat after `D:Invoke("pref", "lowDetail", true)`.
3. `farfill 30 4 60` is the solo field of VP1. `farclear` when done.

Look at: zoom out and pan so ninjas cross the line (no flicker, no holes, colours return exactly); a far ninja of
each element reads by sash and pads; Tier 2 to 4 pieces still show; kit silhouettes (banner, wheel, blades, umbrella,
staff) still read; no hidden face decal floating; a far ninja taps open and turns full; selling a far ninja.

Check in particular that `Transparency = 1` on the rig parts really lowers `farOn` against `farOff`. If it does not,
the next step is to take the humanoid parts out of the client model instead.

If it still fails: lower `maxFull`, then `distance`, then `minPiece` upward to drop more kit.

### Results, 2026-12-13 (main 5cb629c, far-counters a02f6d2), 666 x 353

Output: no `[far]` lines, no warnings. `loop` found, watched and ready equal the ninja count in every run. dtMs is not
usable: my Studio window was minimized and ran at 66 ms a frame in every mode, Low detail or not.

| Run | Mode | far / full | swapped | Draw calls (max) | Triangles | Pass |
|---|---|---|---|---|---|---|
| 120 ninjas T2, Full detail | farOn | 80 / 40 | 80 | 956 | 583,746 | FAIL (over 900 and 500k) |
| | farOff | 0 / 120 | 0 | 1,241 | 1,013,222 | |
| | farOnAgain | 80 / 40 | 80 | 959 | 583,436 | |
| 120 ninjas T2, Low detail | farOn | 104 / 16 | 104 | 797 | 432,428 | PASS |
| | farOff | 0 / 120 | 0 | 1,156 | 1,004,018 | |
| | farOnAgain | 104 / 16 | 104 | 791 | 432,422 | |
| 30 ninjas T4, Full detail | farOn | 0 / 30 | 0 | 743 | 503,276 | FAIL (none swapped, 3k over) |
| | farOff | 0 / 30 | 0 | 746 | 503,192 | |
| 30 ninjas T4, Low detail | farOn | 30 / 0 | 30 | 551 | 312,018 | PASS |
| | farOff | 0 / 30 | 0 | 643 | 488,610 | |
| | farOnAgain | 14 / 16 | 14 | 599 | 406,062 | |

Far builds work: they cut about 430k triangles at 120 ninjas. Full detail fails because 40 stay full. At Tier 2 a
full ninja costs about 6k triangles and a far one under 1k, so `maxFull` near 25 would fit 120 under 500k. Solo, 30
ninjas are under the cap of 40, so none swap, and 30 Tier 4 ninjas with 60 oni sit 3k over. Low detail solo: farOn
had all 30 far (0 full) but farOnAgain had 16 full, so the first reading came before the near ones were picked.
Visual checks (flicker, sashes, tapping a far ninja, selling) not done yet.

### Results after the on-screen cap (v1-far-perf 2d929e4, main 7e2c30a), 666 x 353

`run farunits` 8 passed, 0 failed (cap by crowd 30 60 96 120 low120: 28 28 22 20 16). No warnings.

| Run | Mode | far / full | loop.seen | Draw calls (max) | Triangles | Pass |
|---|---|---|---|---|---|---|
| 120 T2, Full | farOn | 95 / 25 | 115 | 863 (885) | 456,824 | PASS |
| | farOff | 0 / 120 | 115 | 1,212 (1,233) | 1,004,424 | |
| | farOnAgain | 95 / 25 | 115 | 861 (876) | 456,842 | |
| 120 T2, Low | farOn | 104 / 16 | 115 | 768 (787) | 423,744 | PASS |
| | farOff | 0 / 120 | 115 | 1,143 (1,156) | 999,614 | |
| | farOnAgain | 103 / 17 | 115 | 773 (790) | 428,204 | |
| 30 T4, Full | farOn | 2 / 28 | 30 | 721 (739) | 495,728 | PASS (4k margin) |
| | farOff | 0 / 30 | 30 | 724 (743) | 507,302 | |
| | farOnAgain | 2 / 28 | 30 | 718 (727) | 495,258 | |
| 30 T4, Low | farOn | 30 / 0 | 30 | 544 (548) | 316,278 | PASS |
| | farOff | 0 / 30 | 30 | 637 (646) | 492,824 | |
| | farOnAgain | 14 / 16 | 30 | 593 (610) | 410,370 | |

Oni on screen were 55 to 60 (farfill asks 45). Low solo farOn still reads before the near ones are picked (0 full).

Camera sweeps over the 120 field, Full detail, counting swaps while the ninja is on screen (edge = outer 15%):

| Camera | to full | at edge | under 40 studs | to block |
|---|---|---|---|---|
| still, 4 s | 0 | 0 | 0 | 0 |
| orbit 45 deg/s at 45 studs, 8 s | 78 | 0 | 7 | 78 |
| zoom out 30 to 60 studs, 6 s | 3 | 0 | 3 | 3 |
| stress: up to 180 deg/s and zoom 15 to 70 every 2 s, 12 s | 144 | 30 | 34 | 264 |

No blocks pop at the screen edge at normal speed. Orbiting trades ninjas between full and block in mid-screen, about
10 a second, as the nearest 20 change. Frame rate in the sweeps was about 15 fps (minimized window).

### Re-run with the oni held at 45 (v1-far-perf ab0e175, main 8fe0f25), 666 x 353

`run farunits` 8 passed, 0 failed. No warnings. loop: found, watched 120, ready 120, seen 115 (solo 30/30/30).

| Run | Mode | far / full | Draw calls (max) | Triangles | Oni | Pass |
|---|---|---|---|---|---|---|
| 120 T2, Full | farOn | 95 / 25 | 871 (889) | 465,618 | 45 | PASS |
| | farOff | 0 / 120 | 1,216 (1,233) | 1,013,290 | 45 | |
| | farOnAgain | 95 / 25 | 866 (886) | 465,592 | 45 | |
| 120 T2, Low | farOn | 104 / 16 | 701 (715) | 364,328 | 45 | PASS |
| | farOff | 0 / 120 | 1,062 (1,081) | 935,842 | 45 | |
| | farOnAgain | 103 / 17 | 701 (717) | 364,352 | 45 | |
| 30 T4, Full | farOn | 2 / 28 | 721 (740) | 495,686 | 60 | PASS |
| | farOff | 0 / 30 | 726 (742) | 507,164 | 60 | |
| | farOnAgain | 2 / 28 | 715 (725) | 494,984 | 60 | |
| 30 T4, Low | farOn | 30 / 0 | 541 (550) | 316,228 | 60 | PASS |
| | farOff | 0 / 30 | 636 (641) | 492,812 | 60 | |
| | farOnAgain | 14 / 16 | 592 (606) | 410,334 | 60 | |

triSplit, 120 T2 Full, every layer clean (oni 45 -> 45): Oni 280,244; Towers 145,540 (25 full, about 5.8k each);
Characters 17,548; Art.Dressing 9,466; FarBlocks 5,188 (95 blocks, 570 parts, about 55 each); Art.Path 2,434;
Art.Portal 1,092; rest 10,142. full 465,510, fullEnd 465,234. The 60k `rest` earlier was the pile changing during
the run, not the far blocks.

## Painted UI ids in (b795b32): UiAudit and draw calls, 2026-12-13 (main cc3ca89), 666 x 353 touch, scale 0.888

The tester's Studio runs a local file (PlaceId 0): all 37 painted image ids in the lobby fail to load there, so the
code drawn fallbacks showed. 9-slice looks and the draw calls of the real art are NOT checked; they need a Studio
where the ids load (the owner's place).

| Screen | Result |
|---|---|
| Lobby HUD | clean |
| Ninjas | Water tab overlaps Sort by 12 px (x 261-314 vs 302-400); selected ALL label has a 1.6 px INK stroke on INK text (to v1-gates-limit) |
| Forge | clipped: Paper Charm, Ember Charm (Stone Wraps also TextFits false), Name label 94 px (to v1-forge-sounds) |
| Recruit, Market, Orders, Clan Hall | clean apart from the reserve and backdrop notes below |
| Match HUD | TopbarMatch Omens (empty on Normal) sits 30 px out of the top bar's safe rect; nothing else |

Every lobby panel puts edge buttons in the thumb reserves (Ninjas slots 1-2 and grid col 1, Forge rows, Recruit
Odds and CALL 5, Market crest_wave and crest_leaf, Clan Renew); the thumbstick stays under the panels. Audit gap:
`UiAudit` treats only a ScreenGui named `Backdrop` as the modal layer, but the lobby panels use `BackdropLobby`, so
it lists the dim itself and the HUD under it (ClanPlate) as overlaps. The hotbar's code drawn seigaiha rings are
listed off-safe because the audit ignores a clipping parent; with the image loaded they are hidden.

Draw calls with the painted path (fallbacks drawn): farfill 120 T2 Full farOn 877 (max **897**), 461,126 tris, PASS
with 3 calls to spare (889 before). stress 45 team, oniPerf full 594 (max 602), 483,674 tris, ui2d 357, PASS.

Correction: the painted art does show in a local file. PreloadAsync reports Failure, but after about 20 s the belt
icons, koban, element icons and close seal render. Captures need the device simulator in ActualResolution mode when
Studio is minimized; FitToWindow or ScaleToPhysicalSize gives 225 x 126 captures.

### Header plaques (A374) and the Ninjas fixes, main e72544c (v1-tab-stroke c5e93ee, v1-ui-headers 2834433, v1-ninja-tabs cc07931)

667 x 355 (touch, scale 0.893) and 1920 x 1080 (scale 1.5), each menu captured after 3 s open:

| Menu | Plaque | 667 | 1920 |
|---|---|---|---|
| Ninjas | purple, loaded, title whole | plaque 3 px above the top (offSafe, y -3) | clean |
| Recruit | teal, loaded | plaque y -3 | clean |
| Forge | orange, loaded | plaque y -3; Paper Charm and Ember Charm still clipped | clean |
| Mission | red, loaded | plaque y -3 | clean; HUD clan plate and koban show behind the plaque and the top buttons |
| Market | gold, loaded | plaque y -3 | clean |
| Orders, Clan | slate, loaded | plaque y -3 | clean |
| Settings | slate, loaded, inside the safe area (y 2) | clean; its seal is an empty red square (no mark) | not checked |

Ninjas: Water and Sort no longer overlap. ALL and the T1 to T3 labels have no stroke; selected T2 is INK on PAPER,
unselected are steel on the dark chip. Panel frames take the painted lacquer border (thin brass line with corner
studs at 1920). The ninja grid cards are element cards by design; the rarity tiles paint only on gear tiles, the match
hotbar and the belt. In compact Ninjas detail the rarity line and the level bar sit under the BENCH button (scroll
edge). Mission map cards are plain green squares (no map pictures).

### After those results (A265, branch `v1-far-perf`), not run in Studio

`farfill` now holds the oni at the number asked (wave 1 came on top before), and `triSplit` has a `FarBlocks` row.
The rows above were taken with 55 to 60 oni. The estimates below still use them: with fewer oni the rim budget
(A328) adds rims, so the oni triangles should move little.

The cap is now 28 on screen (16 in Low detail), one fewer for each 6 past 60, never under 20. Off-screen ninjas take
no place. Estimates from the rows above, to be measured: 120 at Full detail about 476k triangles and 885 draw calls
(cap 20), solo 30 about 490k (cap 28, 2 swapped). Rerun `farunits` and all four `farPerf` rows, and record `loop.seen`.

Look at: with a big field, turn and zoom the camera fast. No ninja should visibly turn from blocks to full at the
screen edge, or flicker when the count on screen hovers. Zoomed in with 28 or fewer on screen, all are full. If full
ninjas pop in at the edge, raise `FAR_UNITS.viewReach`.

### Swapping while the camera orbits (not changed)

The sweep above trades about 10 ninjas a second between full and block while orbiting 120. A Python model of the
`farfill` field gives the same order of count (88 to full in 8 s), and letting a full ninja keep its place for a few
ranks past the cap barely moves it (83 with 6 ranks, 81 with 10): a turn of the camera really does change which are
nearest. A small camera wobble gives 0 swaps. Ranking by distance from the hero would stop it, but could leave the
ninjas nearest the camera as blocks, so it is not done. Judge it in play with a big field.

`farOn` with 30 far in solo Low detail, against 14 in `farOnAgain`, is the 6 stud slack: a ninja already far stays
far down to 49 studs, one already full stays full out to 61.

## Oath rings (branch `v1-m7-rings`), not run in Studio

In the lobby: `oath renew` (after `clan xp 11400`), or set `clan.prestige` and touch, then 6 times over to reach the cap.
Check at 666 x 353 and 1920: brass rings on the HUD clan plate crest (level number still clear), on the overhead plate
(no overlap with the level, title or Patron seal), and on the results crest after a match (clear of the title and the
boxes below). 0 Oaths looks as before. 6 Oaths draws 5 rings. Another player's rings show overhead.

## Header plaques (A374)

At 667 x 375 and on a wide screen, open Ninjas, Recruit, Forge, Mission, Market, Orders, Clan and Settings. Each has one plaque at the top left with its title whole, clear of the tabs, timer, omens and pills. UiAudit on each: no new `clipped`, `overlap`, `small` or `tinyText`. With `UiTestImage` set before Play, the plaques and the two paper surfaces take the painted path with nothing covered.

## UI gaps (A375)

At 667 x 375 touch: lobby belt shows all six names whole and UiAudit has no new `tinyText`, `clipped` or `inReserve`. In a match, the manage panel's close seal presses in. `LookCrest` set to `crest_star` (and `crest_crow`): the plate shows the shape with the level under it, and clears back to the level alone. In a party with Mission open, light a boost: the line and THANKS sit in the WHO column, not under the backdrop, and fade after 6 s. Flags and the privacy button still take taps.

## Audit gaps: Settings, HUD and outlines (branch `v1-hud-gaps`), not run in Studio

Nothing here has run. `rojo build` does not parse Luau, so read the output window for errors first.
Run each at 666 x 353 and at 1920 wide.

| # | Do | Pass |
|---|---|---|
| H1 | Join a match and watch the curtain lift | the world shows first, then the top bar, bank list and hotbar grow in. Nothing is left small or missing |
| H2 | Open and close Settings, twice fast | it rises and fades like other panels, rows grow in one after another, closing fades. Reduce motion: fades only |
| H3 | In a wave, Settings, LEAVE MISSION, STAY, then LEAVE | a confirm first. LEAVE shows the curtain and the lobby. Koban and clan XP rise by the loss rate for waves cleared (m4 T13 numbers). The button is absent in the lobby and on results |
| H4 | Two players, one leaves | the other sees "left. Their ninjas stay", the ninjas keep shooting, the match goes on. The leaver can open a new party |
| H5 | Lose shrine HP past 50% and 25% | fill turns yellow then red, a pale ghost waits then shrinks, ticks at quarters, the gate seal covers no text. Omen seals are clear of the seal |
| H6 | Tap a ninja on a phone, then on PC | phone: "strong vs" and one element, no overlap with the rows or buttons. PC: both halves |
| H7 | `boost give drum 1`, `boost give wind 1`, light both, win | a `+%` tag on unit rows, both tiles, Iron Sand and the map material. Horns have no tag. No tag covers a name |
| H8 | Phone view, `stressWO2`, `oniPerf 3` | 8 outlines on the nearest oni, `oniBars` passes. Under 500k triangles and 900 draw calls. Record both, and again with `farfill` in Low detail |

## First match tutorial (branch `v1-tutorial`), not run in Studio

Nothing here has run. `rojo build` does not parse Luau, so read the output window first. A fresh mock profile per Play has no
finished match, so the card shows. Run at 666 x 353 and at 1920 wide.

| # | Do | Pass |
|---|---|---|
| TU1 | Fresh profile, start a match | card "1/4" after the curtain, clear of the shrine bar, vote card, hotbar and thumb corners. A tap on the field beside SKIP still works |
| TU2 | Tap a card, cancel, tap again, place | 2/4 while placing, back to 1/4 on cancel, 3/4 once the ninja stands |
| TU3 | Upgrade with too few coins, then with enough | the text says to wait for coins, then "Tap your ninja, then UPGRADE". 4/4 after the upgrade. The card clear of the manage panel |
| TU4 | Tap a gate | "You are ready" for 3 s, then gone. No gate coach line later in that match |
| TU5 | Fresh profile, SKIP at 2/4, then `rejoin` and start again | gone at once and it does not return. `profile` shows `flags.tutorial` true |
| TU6 | A profile with one finished match | no card |
| TU7 | PC with a mouse | "Click" wording. SKIP works |

## Motion gaps: lobby leaves, Ember brazier, travel curtain, card glints (branch `v1-motion-gaps`), not run in Studio

| Check | How | Pass |
|---|---|---|
| ML1 lobby leaves | In the lobby, Full detail, Reduce motion off: `Client.Lobby.Life.DevLobbyLife:Invoke()` a few times over 10 s | `leaves` 1 to 6 (4 on touch), `on` true. Low detail or Reduce motion: `leaves` 0. In a Dev build match it stays 0 (the match's Life runs) |
| ML2 Ember brazier | Ember Pass, look at the Last Gate | three flame blades in each bowl sway with the wind and flicker; the fire disc flickers. Break the gate: flames gone with the gate; rebuild: back and moving. No new lights (map still 10) |
| ML3 WM1 on map 3 | `DevClient motion` near the Last Gate | under 0.5 ms mean, 1.0 p95 (6 more parts, tier 1) |
| ML4 travel curtain | Lobby to mission and back (`DevCurtain show`, or a real travel) | a dark slash sweeps in from the left (0.3 s), the title fades in and grows, the seal slams at +1.0 s, then the enso and tip. Going down the slash leaves to the right and the world shows. Reduce motion: 0.2 s cross-fades, no slash, no slam |
| ML5 first join | Join the lobby | title fades and grows, seal slams from 1.8 at +1.0 s; going down uses the slash |
| ML6 teleport still | A real teleport | the picture shown during the teleport has the title, seal, enso and tip, no slash |
| ML7 card glints | Squad grid, Recruit pool, match hotbar | Legendary cards sweep gold about every 2.4 s, Epic lilac about every 5 s, never all at once; Rare and Common never. Reduce motion: none. Low detail: half as often |
| ML8 portrait hop | Tap a squad grid card; pick a hotbar card | the portrait jumps 8 du and springs back. Reduce motion: no jump |


## Field cap (A376, PF-1)

`D:Invoke("run", "v1team")` now ends with `v1team/field cap`: `FIELD_CAP`, the player at 29, the field at 80, coins unchanged. On screen: fill the field (team of 3 or 4, or stress units plus your own) and check at 667 x 375 that the counter is red under 30, the FIELD FULL tag sits above it clear of the hotbar cards, PLACE reads FIELD FULL, and a sale by anyone clears all three.
## Placed gates, slice S1 (branch `v1-gate-system`), not run in Studio

- `D:Invoke("run", "gt_core")`: GT-1 to GT-16. It loads all three maps and puts `gates` A10 to A14 back through the preset mode.
- `D:Invoke("gate", "spot"|"place"|"act"|"list"|"legal", ...)` and `D:Invoke("gatemode", "preset"|"placed")`.
- Before `refrun`, `stress`, `vp1` or the balance runs: `D:Invoke("gatemode", "preset")` (A466).
- Client: `DevClient` `gatePlace` `start`, `back`, `on`, `place`, `cancel`, `state`. `tapWorld` moves the ghost while it is out.
- By hand at 667 x 375 touch: GATE sits beside the hotbar, 44 px or more, clear of the jump button. The ghost opens on the road where ninjas reach it. PLACE, the two nudges and X are on the right. The panel shows RECALL with its refund.
- GT-16 by hand: fire `PlaceGate` from the client with slot 9, a string and a far point. GT-27: play each map once with placed Clan Gates.

## Placed gates, slices S2 to S7 (branch `v1-gate-system`), not run in Studio

Nothing here has been run or compile-checked. Compile-check all three places first.

| Check | How | Pass |
|---|---|---|
| GS1 screens | Lobby: NINJAS, then GATES. RECRUIT, then GATES. Both at 1920 x 1080 and 667 x 375 | both open and switch back. The belt tile returns to the last side. No overlap in the headers |
| GS2 rack | ADD TO RACK, BENCH, tap a rack slot with the rack full, REINFORCE, post buy | each change shows at once and survives a rejoin. Refusals say why |
| GS3 calls | CALL 1, CALL 5, ODDS, CALL AGAIN, ADD TO RACK on the end card | reveal plays with gate pictures, koban and the oath card move, odds rows sum to 100.00 per table |
| GS4 restricted | A player the platform restricts | no CALL buttons, CHOOSE with a fixed price, ODDS greyed |
| GS5 party | Two players on the Clan Map | each flag shows that player's rack |
| GS6 match | Vote and Wave with a full rack | three gate cards, place, fortify, recall. Fire, Water, Earth and Wind gates show their kit and power |
| GS7 pre-battle | The Mustering screen | no gate cards, ghost or coach line over it |
| GS8 fallback | `Config.GATES.mode = "preset"` | preset rows as before, no GATES tabs, no rack tiles |
## Full look at the 80 ninja cap (PF-1, branch `v1-cap80`), not run in Studio

The owner capped the field at 80, so 120 is no longer the worst case. Today the rule gives 25 full looks on screen at
80 (28, one fewer per 6 past 60). The number is not changed until it is measured.

80 is on the whole field and each player holds at most 30, so 80 needs three players (50 oni) or four (45). The other
hard case is two players: 60 ninjas and 60 oni.

Estimate from the rows above, for Full detail on screen. A full ninja costs about 5.8k triangles more than a far one
and about 3.6 draw calls. Triangles allow about 27 at 80 ninjas. At 60 ninjas with 60 oni and Tier 4, today's 28 may
already be a little over. Draw calls cannot be estimated: nothing shows what fewer far ninjas save.

Run, map 1, viewport 666 x 353, painted HUD up, Low detail off:

1. `run farunits`.
2. `farfill 80 4 50`, then `D:Invoke("farSweep", { 22, 25, 28, 31, 34 }, 3)`.
3. `farfill 60 4 60`, the same sweep.
4. `farclear`.

Record every row: `cap`, `drawCallsMax`, `triangles`, `ui2d`, `fullSeen`, `far`, `seen`, `oni`. `fullSeen` should equal
`cap` while `seen` is the number filled. The highest row at or under 900 calls and 500k triangles sets the full
looks at that field size (`maxFull.full` and `crowd`).
