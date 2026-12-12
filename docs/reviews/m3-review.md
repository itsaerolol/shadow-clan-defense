# M3 code review

Range: `e562ef9^..722f1a6` (M3 S0 to S13), `src/` only, M2 review-fix commit `169d36c` skipped. Read against `docs/design/m3-spec.md` (sections 2, 6, 7, 8) and `docs/testing.md`. Read-only review, nothing was run. Every item below was checked in the code; things I could not confirm were dropped (a few go in "Not confirmed" at the end).

Result: 1 high, 7 medium, 9 low, 14 missing tests.

What held up (checked in code):
- No new client-to-server remote. `PlaceUnit`, `UpgradeUnit`, `SellUnit`, `TargetUnit` and `Vote` still run through `Guard.wrap` (rate, arg count, finite numbers, roster, state), and `Placement.check` is the same shared code on client and server, so a touch tap cannot place where the server refuses. Touch world taps only move a local ghost. The money path (`Economy.spend`, refund from the server's own `spent`) is unchanged.
- Roster cap (`Roster.add`), rejoin keyed on UserId (`Economy.kept`, `Towers.rebind`, `ownerId`), repair pad `skip`, spawn `pcall` with `pendingSpawns` reset and `spawnGen`, and shot and pay batching all match the M2 review fixes.
- Every Dev hook is behind `RunService:IsStudio()` (`Debug`, `Checks.attach`, `Dev/Client`, `DevDeploy`, `DevSettings`, `Rig.failNext`, `Enemies.failNext`, `Roster.rejoinBot`). No `Script` or asset is inserted at runtime. The only asset ids in `src/` are the 37 sound ids in `Sounds.luau` (allowed by spec 6.2, sources logged in `detail-log.md`) and the two stock R15 animation ids from M2. All `wear` ids in `Looks.luau` are 0. Nothing publishes or uploads.
- Effect runners that hold pooled parts (`FxPool` jobs, coin and shuriken arcs) are on Heartbeat and every borrow has a matching return. Connections made per model are on the model and die with it. `Ui.billboardScale` disconnects on `Destroying`.
- Oni bar budget: `Oni.client.luau:103-124` sorts live bars by camera distance every 0.25 s, bosses first, and enables the first `Config.PERF.maxOniBars`. Dying and dead bars drop out. The logic is right.
- Cap logic in `Waves.update`: the spawner waits, the schedule slides by `dt`, order and totals hold, and leftover carry into the next wave is ordered.

---

## High

### H1. The performance pass was measured with one hero; at 4 players the triangle hard cap is exceeded
- `docs/testing.md` "F1 rows" (Moving parts 1,761, Triangles 495k), spec 7.1 and 7.2 (target is a full 4 player wave 11; budget row counts "+ 5 heroes"), `src/shared/Config.luau:53`
- The stress scene is one client with one R15 avatar: 60 x 29 oni parts + 21 = 1,761 moving parts. The spec budget is 60 x 29 + 5 heroes. Triangles read 495k against a 500k hard cap, a 1% margin, and 760 draw calls against a 600 budget (cap 900) were accepted as "pass, triangles tight".
- By the file's own numbers a ninja rig with a dynamic head costs about 6k triangles (168k for 28 units). Three more player avatars add at least 18k with no accessories, and real players bring their own hats and hair, usually 5k to 30k each. That puts a 4 player match at about 513k to 580k, over the hard cap, with no oni, unit or map change. The oni cap, bar budget and classic heads were tuned to a scene that cannot happen at the target player count.
- Fix: add 3 extra R15 rigs with typical accessories (or 3 bots with `HumanoidDescription`s of real players) to the stress run and re-measure F1. Then take the next saving from spec 7.4 (cap oni at 45 for 4 players via `Config.PERF.maxOniAlive` by team size, or `Highlight`/`Material` simplification, or oni head triangles). Also write the one-hero caveat next to F1 in `testing.md` until that is done.

---

## Medium

### M1. `Hits` batches have no size cap, and the client builds a full billboard per hit before throwing most away
- `src/server/Main.server.luau:80-93`, `src/client/Fx.client.luau:134-212` (`number`, `remotes.Hits.OnClientEvent`)
- The new `Shot` batch is capped (`FX_BATCH.maxShots`); `Hits` is not. A 0.1 s batch holds every hit of 28 units, including every target of a splash.
- For each entry the client runs `number()`. Only 8 (compact) or 12 numbers may live, but when the list is full the code destroys the oldest and creates a new Part, BillboardGui, TextLabel, UIStroke, UIScale, 2 tweens and 2 `task.delay`s anyway. Merge only helps for the same oni within 0.1 s.
- Failure: wave 11, 4 players, a pile of 60 oni at the Outer Gate. A batch of 40 hits creates 40 numbers and destroys 32 of them in the same frame. That is the "instances created per second under 30" row of spec 7.2 (measured 154 under stress, never measured on a normal wave), on the phone hardware the budget is for.
- Fix: server: keep at most `Config.FX_BATCH.maxHits` per batch (prefer strong, kill and boss hits, then newest). Client: before the loop, take only the last `Ui.maxHitNumbers()` entries for `number()`, and pool the anchor and billboard (a free list like `FxPool.part`). Move `MAX_NUMBERS` into `Config`.

### M2. Oni death effects are unbounded per frame and were never in the performance run
- `src/client/Fx.client.luau:704-760` (`deathFx`), `:690, :748` (`model:ScaleTo` inside a per frame job), `docs/testing.md` F1 and F2 (stress run sets `Debug.noDamage`, "nothing dies")
- Each death calls `GetDescendants`, copies parts and colours, runs a 60 ms colour job over about 29 parts, then a 0.29 s job that calls `Model:ScaleTo` (which rescales every part and joint) plus `PivotTo` and writes `LocalTransparencyModifier` on every part, each Heartbeat. `hitEffect` is throttled (12 per 0.5 s); death is not.
- Failure: a Kaen splash or the Outer Gate kill zone clears 15 to 20 oni in one frame. That is 15 to 20 `ScaleTo` calls on 29 part rigs every frame for 17 frames. F1 and F2 pass because no oni ever died in them, so the frame-time guard says nothing about the busiest real moment. `emit()` also reuses 8 round robin anchors; more than 8 smoke bursts in one frame reuse an anchor before its first `Emit` has been simulated (see R5).
- Fix: cap deaths played per 0.1 s (for example 6, the rest just fade by `LocalTransparencyModifier` with no `ScaleTo`), skip the scale shrink in Low detail, and add a "kill 20 at once" step to the F2 run.

### M3. The Reduce motion toggle does nothing for the wave and boss banners
- `src/client/Banners.client.luau:14-19` (own `reduced()`), `:82, :95, :230`; `src/client/Ui.luau:165` (`Ui.reducedMotion`, the one that follows Settings)
- Banners read only `GuiService.ReducedMotionEnabled`. The session setting from Settings goes to `Ui.prefs.reduceMotion` and `Prefs`, which `Banners` never reads. A player who turns Reduce motion on in the Settings panel still gets the banner slide in and out. The results card (`Hud.client.luau`, rotation -3, scale pop, diagonal stripe wipe) has no reduce check at all. Spec 2.10 and X6 only test FOV and sway, which is why testing passed.
- Failure: player with Roblox's setting off turns Reduce motion on. FOV dip and sway stop; banners and results still fly.
- Fix: delete the local `reduced()` and call `Ui.reducedMotion()`. In `Hud.client` show the results card with a plain fade when it is true.

### M4. `Towers.place` charges before it checks the template, and the client indexes a nil template
- `src/server/Match/Towers.luau:161-170`, `src/client/Deploy.client.luau:505`
- M3 made template failure a normal case (`Rig.trySpawn` keeps going, `Towers.setup` is `pcall`ed). `place` runs `Economy.spend(p, unit.cost)` first, then returns `NO_TEMPLATE` when `templates:FindFirstChild(unitId)` is nil. No refund. The coins are gone and no unit exists.
- On the client the same state is a thrown error: `templates:FindFirstChild(unit.id):Clone()` runs after `stopPlacing()` and `closePanel()`, so the card silently does nothing, with no toast.
- Fix: move the template check above `spend`. Client: `local t = templates:FindFirstChild(unit.id); if not t then Ui.toast("This ninja is not ready yet") return end`, before any state change. Grey the card when the template is missing.

### M5. 44 px touch floor holds only down to scale 0.846; some 52 du buttons break it on shorter phones
- `src/ui/Layout.luau:76` (compact scale clamps to 0.8), `src/client/Settings.client.luau:31, :48, :52, :82, :121, :122` (52 du buttons, comment says "keep 44 px at the lowest compact s"), `src/client/Hud.client.luau:445` (results close, 52 du)
- 52 x 0.8 = 41.6 px. s is `min(Y/420, X/740)` clamped to 0.8, so any viewport shorter than about 355 px (iPhone SE class, 568 x 320, 640 x 320 Androids) gets 41.6 px on the system button, the Settings close seal, the +/- steppers and the toggles. The author used 56 du for the cards that matter (PLACE, manage, vote) for exactly this reason, but not here. `UiAudit` passes because the smallest tested screen is 800 x 360 (s 0.857).
- Fix: use 56 du for those buttons, or give `Ui.button` a `UISizeConstraint` with `MinSize = 44 x 44` px. Add a 568 x 320 device to the T1 and T2 runs (R8).

### M6. Tunable numbers live in client scripts, not `src/shared`
- `src/client/Fx.client.luau:124` (`MAX_NUMBERS` 12) and `:329` (12 or 6 hit effects per 0.5 s), `src/client/FxPool.luau:212` (`MAX_DEBRIS` 40), `:350` (rings 6 or 3), the 8 anchors and 6 slashes, `src/client/Audio.luau:12-13` (`MAX_VOICES` 12, `ROLL_OFF` 120), `src/client/Oni.client.luau:31` (`MaxDistance` 140), `src/client/Sway.client.luau:11` (`FAR` 120), `src/client/Deploy.client.luau:249` (long press 0.4 s) and `:897` (pick radius 44 px), `src/client/Ui.luau` (toasts 2 and 4, hit numbers 8 and 12), `src/ui/Layout.luau:50, :76` (compact 500 px, scale 0.8 to 1.1), `src/client/Prefs.luau:29`.
- Most of these are rows of the spec 7.2 budget table (debris 40, voices 12, hit numbers 8 and 12, billboard distance). `Config.PERF` holds only `maxOniAlive` and `maxOniBars`. Two places already disagree: spec 7.2 says oni bar distance 120, code says 140.
- Fix: put each in `Config.PERF` (or `Config.UI`) and read it from there. Treat `docs/design/m3-spec.md` 7.2 as the list.

### M7. Several section 8 results in `testing.md` are marked pass on less than the spec asks
- `docs/testing.md` S8 (X1, X4), S4 (T2), S11 (F1), S13 (A4)
  - **X4 "nothing left running"** was run in S8, before S9 added the portal swirl, the boss aura, gate and hut tints, door shake and the FOV dip. It reads `emittersOn 0`; spec says 1 (the portal idle). S9 does not repeat it, and the S11 table shows 1 emitter on at peak. X4 was never rerun on the final effect set, after a boss fight, after `gateBreak` (cloned parts), or after a stress run, which is what the spec says.
  - **X1** asks for 22 captures; 20 exist (the gold number and aura sparkles are missing) and the row is marked pass. **T2** asks for 14 screenshots; 9 exist, "the rest match the clean audits".
  - **F1 "16 of 21 rows at or under budget"**: three rows are counted from a code constant, not measured (Hit numbers 8 "compact cap in code", `Hits` remote "M2 code", Particles alive "no engine counter"), so measured passes are fewer than 16. Instances created per second (row 21) reads 154 and the "normal wave" figure promised in the table was never written down in S13.
  - **A4** ("`soundsPlaying` never over 12") used `Audio.playing()`, which counts the 12 pooled voices and cannot exceed 12 by construction. `soundsPlaying` in `Dev/Client` also counts the music and the gate loop, so a real run reads 13 or 14. The test cannot fail.
- Fix: rerun X4 and A4 with the spec's own counters after the stress run and a boss fight. Mark X1 and T2 "partial" with the missing ids listed. Fill the instances per second figure.

---

## Low

### L1. A fractional unit id is not counted as forged
- `src/server/Match/Towers.luau:204`
- `if id >= 1 and id <= nextId then return nil, "GONE_TOWER"`. `2.5` passes (finite, in range), so a forged id is logged as an honest double tap and `Forged` does not rise. Only whole numbers can be a sold unit.
- Fix: `if id == math.floor(id) and id >= 1 and id <= nextId`.

### L2. A slow `PlaceUnit` reply can cancel the next placement
- `src/client/Deploy.client.luau:473-483`
- `confirm` yields on `InvokeServer`, then uses the module level `placing`. If the player taps another card while it waits, `placing` is the new one: `placing.busy = false` clears the wrong flag and `if ok then stopPlacing()` ends the new placement.
- Fix: capture `local mine = placing` before the call and compare `placing == mine` after it.

### L3. Hit stars and billboards face the camera from Heartbeat
- `src/client/Fx.client.luau:298-320` (`star`), `src/client/FxPool.luau:424` (frame loop)
- A74 moved the runners to Heartbeat to survive a minimized window, which is right for pooled parts. But the star reads `cam.CFrame` there, one frame behind the camera script's RenderStepped update, so while the camera orbits (one finger drag) the star trails by a frame. Visual only, 100 ms long.
- Fix: leave position and timing on Heartbeat; build the facing CFrame in a `BindToRenderStep` that only the star list uses, or accept it and note it.

### L4. `FxPool` done callbacks are not protected
- `src/client/FxPool.luau:436-439`
- `pcall(j.fn, 1)` is guarded; `j.done()` is not. An error in a `done` (for example `Instance:Destroy` on something already gone) escapes the Heartbeat handler, skips every later job that frame, and leaves that job's pooled part, ring or debris counter unreturned for the rest of the match.
- Fix: `pcall(j.done)` and warn.

### L5. `placedAt` is never pruned
- `src/client/Fx.client.luau:504-511`
- One string key per rounded placement position, never removed. Bounded by map area, so it will not grow without limit, but it is match long state with no reset on Replay.
- Fix: clear it in `Waves` reset (watch `MatchState`), or delete the key once `ringIn` has read it.

### L6. `MaxPlayers` in the place file is still 30
- `places/dev.rbxlx` (`MaxPlayersInternal` 30), `src/server/Match/Roster.luau:22-31`
- M2 H1 advised both the roster cap and `MaxPlayers` 4. The kick works, but a public server will still admit a 5th player who is kicked at once, which hides open seats from matchmaking and shows a "match full" message to players who could have joined another server.
- Fix: set `MaxPlayers` to 4 in Game Settings. Also write it in `waiting-on-you.md` if it must be done by hand.

### L7. `Towers.list[].owner` is a dead reference
- `src/server/Match/Towers.luau:127, :185`
- After the ownership change to `ownerId`, nothing reads `t.owner`. After a player leaves, it holds the destroyed `Player` until the match ends.
- Fix: drop the field and `Towers.rebind`'s assignment (keep the `UnitCount` line).

### L8. Oni bars show for up to 0.25 s before the budget runs
- `src/client/Oni.client.luau:31-60, :103-125`
- A new `BillboardGui` is enabled by default. The budget only runs every 0.25 s, so at 4 spawns per second with 60 oni alive one extra bar (element disc) shows per spawn until the next tick. Each tick also allocates 60 small tables.
- Fix: create the gui with `Enabled = false` and add the bar to the next tick; sort `bars` in place with a cached distance field.

### L9. Place and pad effects may lose their origin when more than 8 bursts happen in a frame
- `src/client/FxPool.luau:157-178`
- (Held as low because it depends on engine behaviour I could not check by reading.) `emit()` moves an anchor then calls `Emit` on it. With 8 round robin anchors, a ninth `emit` in the same frame moves an anchor that may not have simulated its earlier `Emit` yet. This is covered by R5; if it shows, give the emitter a `Position` offset instead of moving the anchor.

---

## Missing tests worth adding

- **R1.** Placement parity: a grid of positions over `Config.PLACE.bounds` (including `MapArtData.blockers`, `MapData.noBuild`, pads and gate clear zones). Assert client `Placement.check` and the server `PlaceUnit` agree on ok and on code. This is the "touch cannot place where the server refuses" guarantee, and today it holds only because both call one function.
- **R2.** Forged codes: fractional, negative, NaN and huge ids on Upgrade, Sell and Target. Assert `Forged` rises for all but a real sold id inside its 0.3 s linger (L1).
- **R3.** Template failure: set `Rig.failNext = 99` before `Towers.setup`, then `PlaceUnit` through `Debug.call`. Assert coins unchanged and a toast (M4). Also assert `startPlacing` on that card does not throw on the client.
- **R4.** Hit batch size: 28 max-level units with splash against 60 oni. Assert the largest `Hits` batch, and instances created per second on the client over 10 s (M1).
- **R5.** Mass death: kill 20 oni in one frame with `Debug.killAll`. Record `dtMax` and check that smoke and ring positions are at the oni, not at the last anchor (M2, L9).
- **R6.** Four player scene: add 3 extra R15 rigs with typical accessories to `stress 60 28 40`. Assert triangles at or under 500,000 and draw calls under 900 (H1).
- **R7.** Reduce motion by setting: turn the session toggle on with the Roblox setting off. Assert the wave banner position does not tween and the results card has no rotation (M3).
- **R8.** Small phones: add a 568 x 320 and a 640 x 360 device to T1 and T2. Assert `small` is empty (M5).
- **R9.** Roster: bot leaves and `rejoinBot` returns with the same bank, units and caps; `Replay` clears the kept banks; a 5th player is kicked and a leaver's slot is reusable at once.
- **R10.** Pools return to baseline after a full match with a boss, a gate break and rebuild, a sold unit and a stress run: `FxPool.stats()` zero, `arcs` empty, anchors at `HIDE`, no `Fx` children over the pool sizes (X4 at the end of S13, not S8).
- **R11.** Oni cap carry: let the wave timer expire while the cap holds the queue, then assert each wave's oni total is unchanged, the boss warn fires once and the boss spawns once.
- **R12.** Bar budget: with 60 oni, sample `Enabled` bars every frame for 10 s. Assert at most 20 (plus bosses) and that no spawn pushes it over for a frame (L8).
- **R13.** `A4` as the spec words it: sample `soundsPlaying` with music on and assert at most 12 SFX voices, or change the spec to count SFX only.
- **R14.** Real device, by the owner: `TouchTapInWorld` coordinates against `GuiService:GetGuiInset()` on a real phone (the inset subtraction was measured only in Studio's emulator, P3 and P5), and the stick reserve on a notched phone.

---

## Not confirmed (dropped from the list)

- Whether a changed `ParticleEmitter` property alters particles already in flight when the pooled emitter is reused every 8 bursts.
- Whether the free Creator Store audio ids (non Roblox creators) will load once the place is published under a different owner. Studio `IsLoaded` is true. Check this first in the owner's phone test.
- Sway weld `C0` writes on 60 oni (about 120 welds per frame) look cheap by count; no timing is in `testing.md`.
