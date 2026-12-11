# M2 code review

Range: `03338b7..HEAD`, `src/` only. Read against `docs/design/m2-spec.md` (section 11, section 15) and the standing rules in `docs/06-autonomous-plan.md` section 4. Read-only review, nothing was run.

Result: 1 high, 5 medium, 9 low.

What held up (checked in code): every request remote runs through `Guard.wrap` (rate, arg count, finite numbers, string length, roster, state) before its handler. Coins only change in `Economy` and `Towers` (spend is checked, refund is computed from the server's own `spent`). No yields between a check and a write in `Towers.place/upgrade/sell`. Votes handle leavers and recount. Element wheel, splash, slow, boss half slow, gate prices, shares and remainders match the spec numbers. Dev hooks are all behind `RunService:IsStudio()` (`Debug`, `Dev/Checks.attach`, `Roster.addBot`, `Debug.timeScale`, client `Dev/Client`, `DevDeploy`).

---

## High

### H1. Roster has no upper limit; co-op math breaks above 4 players
- `src/server/Match/Roster.luau:17-23, 112-118`, `src/server/Match/Economy.luau:22-24, 36-50`, `src/server/Match/Votes.luau:17-19`, `src/server/Main.server.luau:256-262`
- `Roster.add` accepts every joining player. `places/dev.rbxlx` has `MaxPlayers` 30, and nothing in `src/` caps it. `TeamSize`, shares, caps, vote need and scaling are all clamped to 4, but `Economy.award` pays every entry in `Roster.list`.
- Failure: a 10 player server. Each oni pays 0.26 x reward to all 10 players (2.6x reward per oni, spec intends 1.04x team income). Wave counts, gate HP and shrine HP stay at the 4 player values. Votes need 3 of 10, so three players can start, skip (and take the early call) or replay for everyone. Coin inflation is also a repeatable duplication path for any extra player.
- Fix: add `Config.MAX_TEAM = 4`. In `Roster.add`, refuse a 5th player (kick with a "match full" message, or park them as a spectator that is not in `Roster.list`). Until M4 lobby parties exist, also set the place's MaxPlayers to 4 in Game Settings.

---


## Medium

### M1. Leave and rejoin gives a fresh bank, fresh caps, and orphans the player's units
- `src/server/Main.server.luau:256-262`, `src/server/Match/Economy.luau:126-132`, `src/server/Match/Towers.luau:75-83, 101-109, 178` (owner is the `Player` instance), `src/client/Deploy.client.luau:535, 543`
- A rejoining player is a new `Player` instance. `Economy.setup` hands out `START_COINS` again and zeroes `Earned`. Towers store `owner = Player instance`, so the old units no longer count for the new instance (`countFor`, `owned`), and the new instance cannot sell or upgrade them.
- Failure A (coin dupe): in a 2 to 4 player match a player with 0 coins leaves and rejoins at wave 8 for 500 more coins, repeatable. Failure B (cap bypass): unit and total caps are per instance, so the rejoin places a full second set; team max goes above 28 (spec 9.4). Failure C (false forged lines): the client decides "mine" by `Owner == player.UserId`, so it shows Upgrade and Sell on the old units, the server answers `NOT_OWNER` and counts a forged refusal against an honest player.
- Fix: key bank, ownership and caps on `UserId`. Keep `{coins, earned, remainder}` per UserId for the match (clear on Replay) and restore on rejoin; store `ownerId` on the tower and compare ids.

### M2. A failed or slow template build or oni spawn stalls the match for good
- `src/server/Match/Waves.luau:229-241, 283, 138-140`, `src/server/Match/Enemies.luau:63-81, 95-100`, `src/server/Match/Towers.luau:36-65`, `src/server/Rig.luau:75-76`
- `Enemies.spawn` waits forever on `ready` (`while not ready do task.wait()`). `ready` is only set if all 16 `Rig.spawn` calls finish; `Players:CreateHumanoidModelFromDescription` is a web backed call that can throw or time out, and there is no `pcall`. `spawnNow` decrements `pendingSpawns` only after `Enemies.spawn` returns, with no `pcall`, and `Waves.reset` never clears `pendingSpawns`.
- Failure: one template build errors at server start. Every spawn hangs, `pendingSpawns` stays above 0, `allOut` is never true, waves never clear or open the skip window, and wave 12 (no timer) can only end in Lost. Replay does not repair it. In `Towers.setup` the same error aborts `Main.server.luau` before remotes are parented and before `OnServerInvoke` is set, so the game is dead on arrival.
- Fix: wrap each template `Rig.spawn` in `pcall` with 2 retries and a log, set `ready` regardless, skip missing templates with a plain fallback. In `spawnNow` use `pcall` and always `pendingSpawns -= 1`. Reset `pendingSpawns = 0` in `Waves.reset`.

### M3. `Shot` and `Pay` are fired to everyone per event; the spec's batching goal is only met for `Hits`
- `src/server/Main.server.luau:110-112, 116-120`, `src/client/Fx.client.luau:31-48, 158-191`, spec 11.3
- `Towers.onShot` fires `Shot:FireAllClients` for every throw. At 4 players with Soyo at 0.2 to 0.3 s the team sends roughly 100 to 160 events per second to each client. `Pay` fires on every 10 coin chunk, up to about 33 per second per paying player (tick floor 0.03 s). Each event makes the client create a Part and a `RenderStepped` connection.
- Failure: 4 player match at wave 10: 150 or more remote events per second per client plus about 150 short lived Parts and connections per second. This is the "28 units sending 60 events per second" case the spec says batching exists to prevent.
- Fix: batch shots like hits (one `Shots` array per 0.1 s, client spawns visuals from it, drop shots beyond a per client cap such as 20 per batch). Send `Pay` at most 8 per second per player, with the chunk count in the payload. Use one shared `RenderStepped` connection that walks a list of arcs instead of one connection per projectile.

### M4. Repair pad (and any fortify pad) keeps charging a player who stands on it at full HP
- `src/server/Match/Economy.luau:101-114`, `src/server/Match/Gates.luau:49-56, 174-185`
- After level 5 the pad is a repair pad. Nothing stops payment when `hp == max`. After each completion `mine[pad] = nil`, a new pay state starts on the next frame, and the player keeps paying 970 or 1,360 repeatedly for no effect.
- Failure: a player parks on the Inner Gate pad with 3,000 coins after level 5 and loses all of it to "repairs" of a full HP gate, with one toast per repair for the whole team.
- Fix: in `Economy.update` skip a pad when `pad.skip and pad.skip(pad)`; set `skip = function() return g.level >= LEVELS and g.hp >= g.max end` on the fortify pad.

### M5. 60 oni are moved with `Model:PivotTo` on full R15 Humanoid rigs every frame
- `src/server/Match/Enemies.luau:123-138, 242-245`, `src/server/Rig.luau:63-76, 120-138`
- Each oni is a cloned R15 Humanoid model (about 15 body parts plus welded pieces) with a server side `Animator` track, repositioned every Heartbeat. Wave 11 solo has 41 oni, 4 players about 115 spawns over the wave, 60 or more alive at once is realistic at wave 9 to 11. That is thousands of multi part moves per second and the same volume of replication.
- `docs/testing.md` has no server frame time or network figure with 60 oni, so this is unmeasured, not proven. Treat as a risk until measured.
- Failure: server Heartbeat time and data rate climb with the oni count; late waves in a 4 player match stutter for everyone.
- Fix: measure first (`Stats.HeartbeatTimeMs`, network out). If bad: move oni on the server only as `{d, speed, spawnTime}` attributes and let each client interpolate its own models, or move distant or stopped oni at 15 to 20 Hz, and drop the Humanoid (use an `AnimationController`).

---

## Low

### L1. `UNKNOWN_TOWER` is classed as forged, but an honest double tap triggers it
- `src/server/Match/Guard.luau:12-20`, `src/server/Match/Towers.luau:173-181`, `src/client/Deploy.client.luau:634-652`
- `request()` has no busy flag. Tap Sell twice (or sell at the same moment a Replay clears the board): the second call finds no tower, returns `UNKNOWN_TOWER`, which `warn`s and raises the honest player's `Forged` count.
- Failure: any future kick or ban rule on `Forged` hits fair players; Output shows false forged warnings.
- Fix: add a `busy` guard in `request()`. Server side, treat `UNKNOWN_TOWER` as forged only when `towerId` was never issued (`id > nextId`), otherwise log it as info.

### L2. Early call card shows the full amount; co-op pays the bonus share
- `src/client/Hud.client.luau:145-151` vs `src/server/Main.server.luau:239-249`
- Client shows `min(40, secondsLeft)`. Server pays that through `Economy.award("bonus")`, so 4 players get 70% (28), 2 players 80%. Spec 7.5/9.3 puts early call under the bonus share, so the server is right and the card is wrong. The 40 is also a literal in the client.
- Fix: publish the amount as `workspace` attribute `EarlyCall` computed by the server, or multiply by `Config.COOP.bonusShare[TeamSize]` and read `Config.EARLY_CALL.max` on the client.

### L3. Bank list is torn down and rebuilt on every coin change of any player
- `src/client/Hud.client.luau:71-104`
- `refreshBanks` destroys all rows and recreates them on each `Coins` change. A paying player changes coins up to about 30 times per second, and every kill pays every player.
- Failure: in a 4 player match the client creates a few thousand GUI instances per second during pad payments and kills.
- Fix: build rows once per roster change and update only the text of the changed row (`row.Coins.Text = ...`).

### L4. Rate limit buckets and last-RATE-log tables keep every player instance for the whole server life
- `src/server/Match/Guard.luau:51-52, 86-101, 65-70`
- `buckets[entry]` and `lastRateLog[entry]` are keyed by the Player instance and never removed. `Roster.onRemoved` does not tell Guard.
- Failure: slow leak of Player instances on a long lived server with many joins; tiny, but it holds references to removed players.
- Fix: add `Guard.forget(entry)` and call it from `Roster.onRemoved`.

### L5. Normal-play refusals (`NO_COINS`, `TOO_CLOSE`, ...) are not rate limited in the log
- `src/server/Match/Guard.luau:58-84`
- Only `RATE` is deduplicated. A client can send 8 refused requests per second per player (the rate limit) and each one writes a `print` line and a log entry.
- Failure: 4 abusive clients write about 32 lines per second to Output for the whole match, drowning real warnings.
- Fix: dedupe by `(entry, remote, code)` to one line per second, keep the count in `Guard.counts`.

### L6. Units can be placed inside the shrine and the portal
- `src/shared/Placement.luau:38-67`, `src/server/Match/Map.luau:140-146`
- Placement only keeps `laneWidth/2 + 2` from the lane. The shrine block (10 x 8 x 6) sits at the lane end plus 4 studs, and the portal sits 2 studs before the first point. A point 6 studs from the lane end is legal and lies inside the shrine mesh.
- Failure: a unit stands inside the shrine and gets a free spot with full range on the last 20 studs of the lane.
- Fix: add the shrine and portal footprints as no-build circles in `MapData` and test them in `Placement.check`.

### L7. Constants outside `Config` (standing rule: all numbers live in `src/shared`)
- `src/client/Hud.client.luau:150` (40), `src/client/Gates.client.luau:145` (30 stud bar radius), `src/server/Match/Towers.luau:161` (first cooldown 0.3) and `:301` (3 shots per frame), `src/server/Main.server.luau:289-290` (1600 base HP and "Gan" in the spawn hook, Studio only), `src/server/Match/Gates.luau:202` (1e-3).
- Failure: a balance pass in `src/shared` silently misses these.
- Fix: move to `Config` (`EARLY_CALL.max` already exists, add `GATE_BAR_RADIUS`, `FIRST_SHOT`, `MAX_SHOTS_PER_FRAME`).

### L8. Departures from spec build notes
- `src/server/Main.server.luau` still holds game rules: boss attribute tracking (130-160), early call payout (239-249), Studio hooks and `state()` (285-338), 342 lines. Spec section 16 says "By S7 it only wires modules and remotes". Move boss attributes to `Waves`/`Enemies`, early call to `Votes` or `Waves`, hooks to `Debug`.
- `BossWarn` is a one shot `FireAllClients` (`Main.server.luau:126-128`). A player who joins during the 10 s warning never sees the banner, and the banner is not cancelled if the match goes Lost or is replayed during the warning (`src/client/Banners.client.luau:236-240` hides it only by timer). Fix: also publish `BossWarnAt`/`BossWarnId` as workspace attributes so late joiners and resets can read the state.
- `Waves.reset` leaves `skipWasOpen` and `EnemiesLeft` from the previous match (`Waves.luau:200-217`). Harmless today (the HUD hides the count in `Vote`, and the first wave frame corrects `skipWasOpen`), but reset them for clarity.

---

### L9. Idle towers scan every oni every frame; `Placement.pads()` allocates per call
- `src/server/Match/Towers.luau:233-253, 296-316`, `src/server/Match/Enemies.luau:46-59, 157-159`, `src/shared/Placement.luau:20-27, 51`
- A tower with `cd <= 0` and nothing in range runs `pick` each frame (cd is reset to 0 each time). `pick` calls `Enemies.position` per oni, which re-samples the path and builds vectors. 28 towers x 60 oni is about 1,700 samples per frame. `Placement.pads()` builds a new table on every call, and the client calls `Placement.check` for the ghost on every `RenderStepped`.
- Failure: no wrong result, only wasted time at the exact moment (60 oni, 28 units) the server is already busiest.
- Fix: cache each oni's world `Vector3` once per frame (`e.pos` set in `Enemies.update`, read in `Towers`). Give idle towers a re-scan timer of 0.1 s. Build the pad list once at require time.

(Stacks with M5 when the server is already busy.)


## Checked and found fine (no finding)
- Remote args: NaN, inf, huge Vector3 and number values, extra args, strings of 32 or more characters, wrong types, unknown ids, non integer ids. All refused before any handler runs.
- State gating: all four function remotes only run in Vote, Wave, Break; Vote kind must match the open vote; pads only update in those states.
- Vote counts 1 to 4, leaver recount, replay, skip close on wave start, no skip while a boss is queued or alive, wave 12 has no skip and no timer.
- Wave timer, clear, break, bonus once per wave, early call only with oni alive, boss warn timing (`item.at - t` at the warn frame, scaled by `timeScale`), co-op count and gap scaling, boss HP factor, shrine and gate scaling, kill and bonus shares with remainders (0.26 x 100 rounds to 26 correctly).
- Gate stop rows, release on break, rebuild with oni already past the line, price lists (250, 350, 490, 690, 970 and 300, 380, 480, 600), shared pads, partial payment kept.
- Match reset: Enemies, Towers, pending hits, Gates, Economy, Guard counts, votes are all cleared; client panel, marks and bank connections are released.

## Tests worth adding to section 15
1. Rejoin: same UserId leaves and rejoins, bank and caps must not reset (covers M1).
2. 5 players: the 5th is refused or the economy stays at the 4 player values (covers H1).
3. Spawn failure: force a `Rig.spawn` error and assert the wave still ends (covers M2).
4. Repair pad at full HP does not take coins (covers M4).
5. Early call in a 4 player team: bank rise equals `floor(secondsLeft x 0.7)` and the card shows the same number (covers L2).
