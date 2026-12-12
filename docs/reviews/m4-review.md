# M4 code review

Range: `8a22097^..5978136` (M4 S0 to S14, 16 commits), `src/` plus the M4 results in `docs/testing.md`. Read against `docs/design/m4-spec.md` (sections 5 to 9, 12), decisions A85 to A103 and the "M4 acceptance" section of `docs/testing.md`. Read-only review, nothing was run. Every item below was checked in the code; things I could not confirm were dropped (a few go in "Not confirmed" at the end).

Result: 2 high, 11 medium, 9 low, 12 missing tests.

What held up (checked in code):
- Session lock: `load` takes the lock in one `UpdateAsync` with a per-call lock id, a retry that reuses the same id (so a write whose reply was lost is recognised as ours), `newer` and `unreadable` cancel without writing, a live foreign lock is never written over before `CFG.steal` (40 s), a dead lock (600 s) is taken at once, and the old holder's next write sees a different `lock.id`, goes `lost`, kicks and never writes again (`Save/init.luau:100-180, 288-320, 406-423`). The transform resets its upvalues on every call, so a re-run by the real store is safe.
- No path saves a default profile over real data. `Template.new()` is used only when `old == nil` inside the same `UpdateAsync` that sets the lock. Every other failure (error, `locked`, `newer`, `unreadable`, timeout, `closing`) returns nil with no write, and `Guard` refuses every lobby remote with `NO_PROFILE` until a profile is adopted (`Guard.luau:238`, `Boot.server.luau:62`).
- Writes are one at a time per key, queued, and the copy is taken inside the transform at the moment of the write. A release is never dropped. A checkpoint follows every grant (`Progression.luau:332`). The mock store rejects NaN, mixed and sparse tables and the real adapter calls the same `encode` inside the transform, so a bad value cancels the write instead of storing garbage.
- Migration 0 to 1 is pure, moves `coins` into `wallet.koban` and `lifetime.koban`, and runs inside `Schema.load` before reconcile and validate. Reconcile never overwrites or removes and does not top up the player's own collections (`Schema.luau:42-54`).
- Reward math matches spec 7.1 to 7.3 line by line: `Progress.reward` (koban 10 per wave + 480 on a win, clan XP 5 + 40, unit XP 10 + 60, all times `f`, friend bonus on koban only, cap 0.30), `firstClear` 300 x f on the first win of a map and difficulty, unit need `100 + 50 (L - 1)`, clan need `150 + 50 (L - 1)`, level factor `1 + 0.02 (L - 1)`, cap 25 with XP forced to 0. The 600, 100, 180, 660, 780, 1,350, 225, 405 and 675 figures all come out. A87 (spec R7 slip, 135 not 35) is right.
- Grants are idempotent by match id (`ledger.matches`, cap 20), run in one frame after the friend count, and `Waves.cleared` is the server's own count (A89). `AGAIN` gets a new GUID in `Waves.onReset` and clears `cur.granted` and `Waves.cleared`, so a second grant for the same results is impossible and a grant after reset pays nothing.
- Lobby and settings remotes all go through `Guard.wrap` with C1 rate, C2 types (`string64` for the party id, finite numbers) and a loaded profile. Leader, state, map, difficulty and unlock are re-checked on the server (`Party.setDifficulty`, `Party.start` re-check `unlockedFor` against the leader's profile, A6 again on arrival). A client cannot pick a locked difficulty, an unknown map, a unit outside its saved squad (`Towers.place` reads the profile, never the ticket) or a settings key outside the whitelist. `PartyAnswer` needs a live invite for the caller.
- Arrival checks A1 to A7 are in the order the spec gives, a missing ticket is refused outside Studio, A5 and A6 fall back instead of trusting the ticket, and tickets carry choices only.
- Nothing outside `Core/Real` touches `DataStoreService`, `TeleportService` (server), `MessagingService` or `IsFriendsWithAsync`. The only client calls are `SetTeleportGui` and `GetArrivingTeleportGui` (A102). `Config.PLACES` is `0, 0`, no project file carries a place or universe id, `Services` selects mocks in Studio unless `DEV.realStore` or `DEV.realTravel` is on, and no new asset id was added. `Dev/*` ships in the published projects but `Checks.ENABLED` is `IsStudio()`, so the M4 hooks are inert live.

---

## High

### H1. `BindToClose` does not wait for releases that `PlayerRemoving` already queued
- `src/server/Core/Save/init.luau:230-233` (`enqueue`), `:402-404` (`release`), `:444-460` (`closeAll`), `:524-536` (`leave`), `:551-553`
- `enqueue` answers a second release for a profile with `releaseQueued` at once: `finish(job, "released")`, `job.done = true`. `closeAll` counts a profile as pending only until `self:release(profile)` returns, and that return is immediate for any profile whose player already left.
- Failure: the server shuts down (an update, or the last player leaves a match). Roblox fires `PlayerRemoving` for everyone and runs `BindToClose`. Each `Save.leave` has queued its release write, which is still in `UpdateAsync` (200 to 1000 ms real). `closeAll` sees every `release` return, `pending` is 0, the callback returns, and the platform ends the server with the writes in flight. The lock stays set (the next load waits 40 s and steals) and the last data, which is the early-leave reward from `Progression.grant` plus the match checkpoint, can be lost. If `BindToClose` runs first the other way round is also wrong: `closeAll` queues the release, then `PlayerRemoving` runs `beforeRelease` and the early-leave grant mutates `profile.data` after the release has started, and its own checkpoint is swallowed by the same `releaseQueued` branch.
- P16 passes only because its 3 profiles have no queued release and `closeAll` is the first release (`Dev/M4Save.luau:288-306`).
- Fix: keep `profile.releaseJob`. When a release is queued twice, return that job (`enqueue` should hand back `profile.releaseJob`, so `wait` blocks on the real write). Run `beforeRelease` hooks once, from one place, before the first release is queued, and make `closeAll` call `leave` (hooks, then release) instead of `release`. Add R1.

### H2. Match rewards are computed after a web call, on a profile captured before it, so a quick RETURN, a leave or an AGAIN can drop them while the player is told they were paid
- `src/server/Match/Progression.luau:309-331` (`Progression.grant`), `:343-350` (`finish`), `:376-382` (`beforeRelease`), `src/server/Core/Rewards.luau:108-119` (`countFriends`), `src/server/Core/Real/Social.luau:137-147`, `src/server/Core/Save/init.luau:529-535`
- `grant` takes `local prof = Save.of(entry)` first, then `Rewards.countFriends` runs `IsFriendsWithAsync` for each other team member inside `pcall`. In a published game that is a yielding web call (the mock `isFriend` never yields, so every test passes). `finish` runs the 4 grants one after another from `Waves.onFinished`, and the state is already `Won` or `Lost`, so RETURN and the replay vote are live ("Buttons are live from the start", spec 10).
- Failure 1: 4 players win. Players 1 to 3 take 9 lookups (about 1 to 2 s). Player 4 taps RETURN (or drops) during that time. `Arrival.toLobby` runs `Save.leave`, the profile is released and removed from `profiles`. Then `grant` for player 4 resumes with its stale `prof`, `Rewards.grant` changes the dead table, `Save.main:enqueue(prof, "checkpoint")` returns `"released"` without writing, and `MatchResult` still shows "+600 koban". The lobby shows the old balance. The ledger entry is gone with the table, so nothing repairs it.
- Failure 2: the replay vote passes during the same window. `Waves.reset` runs `newMatch`: new `cur.id`, `Waves.cleared = 0`. The players still waiting in `finish` are granted against the new match with 0 waves cleared and get "nothing".
- Failure 3: early leave. `beforeRelease` calls `grant`, which yields on friend lookups for a player who is already in `PlayerRemoving` (so the lookup may also error and count as no friends). The release write is held up behind it, at shutdown too.
- Fix: do the friend count once when wave 1 starts (spec 7.1 says so) and keep `cur.friends[userId]`. `grant` then has no yield between `Save.of` and `Rewards.grant`. Re-read `Save.of(entry)` after any yield and refuse if `prof.released` or `prof.lost`. Add R2.

---

## Medium

### M1. The start vote ignores the team gather, so the first arrival can start the match for a team of one
- `src/server/Match/Arrival.luau:164-201` (`gather`), `src/server/Match/Votes.luau:15-40, 74-92`, `src/server/Match/Start.luau:253-263`, `src/server/Match/Waves.luau:313-318`
- `Waves.hold` only freezes the vote timer. `Votes.need()` uses `Roster.count()`, which counts players as soon as they join, not when their profile is in. `Arrival.gathering` is read by tests only. In a published match the first player to load taps READY, `need` is 1, `Votes.onPass` calls `Waves.startWave(1)`. Wave 1 runs with `TeamSize` 1, and `cur.team` (friend bonus) is taken from the roster at that moment. When `gather` ends it overwrites `TeamSize` mid wave (`Arrival.luau:198`), which breaks the M2 rule that team size is locked at wave 1.
- Spec 9.1 step 7: the match goes to the vote state when every member has arrived and loaded, or 20 s after the first arrival.
- Fix: `Votes.cast` refuses `Start` (`VOTE_CLOSED`) while `Waves.hold` is true, and the client greys READY. T3 should add "tap READY on arrival of the first of two".

### M2. The early-leave reward depends on `PlayerRemoving` handler order and on a roster that may already have removed the player
- `src/server/Match/Progression.luau:376-382`, `src/server/Match/Roster.luau:168`, `src/server/Boot.server.luau:63`, `src/server/Match/Start.luau:306-313`
- `Save.start` connects its `PlayerRemoving` first, `Roster.start` connects later. Roblox does not define the firing order of connections. If `Roster.remove` runs first, `Roster.has(entry)` is false in the hook and the leaver gets nothing (and `Towers`' view of their units, which `placedFor` reads, is also in flux). The T13 check calls `Save.main:leave(bot)` directly and never goes through the real signals (`Dev/M4Match.luau:120-138`).
- Fix: do not read `Roster` in the hook. Track `cur.present[userId] = true` when the profile joins the match and use that. Better: one `PlayerRemoving` handler in `Match/Start` that grants, then calls `Save:leave`. R3.

### M3. The write path never validates, so one bad in-memory value can lock a player out
- `src/server/Core/Save/init.luau:288-308` (`_write`), `src/server/Core/Profile/Schema.luau:78-123, 140-151`
- `Schema.validate` runs only in `load`, and it is strict (whole numbers, every slot names an owned unit, `partyInvites` one of three values). `_write` copies `profile.data` and writes it after only the store's JSON check. A value that passes JSON but fails `validate` (a fractional koban from a future multiplier, a slot left pointing at a unit M5 released, a negative balance from a spend bug) is stored, and the next `load` returns `unreadable`: the player is kicked "Your clan data could not be read" every time, until the owner restores a version (R19). The spec's "never overwrite what we cannot read" protects the data; nothing protects the writer from producing it.
- Fix: in `_write`, run `Schema.validate(data)` on the copy. On failure do not write, set `SaveState` to `failing`, keep `profile.lastError`, and keep the last good envelope (release then writes a repaired copy of the last good snapshot kept in memory, or leaves the lock to expire). Cheap, and the M5 and M6 inventory work will depend on it. R4.

### M4. `Party.join` does not re-check after the friend lookup yields
- `src/server/Lobby/Party.luau:269-303` (`canJoin`, `join`), `src/server/Lobby/Zones.luau:136-149`
- For a `Friends` party the check yields on `IsFriendsWithAsync` between the size and state checks and the `table.insert`. The mock never yields. Failure: a 3 player Friends gate party, two strangers dwell in the ring in the same 0.2 s tick (or one is mid lookup while the leader presses START). Both pass `#members < 4`, both are added (5 members), or one is added to a party that went `Departing` or `Traveling` and was then dissolved. The late joiner has `Party.byUser[uid]` set to a party id that no longer exists, `lock(e, true)` (movement 0), `PartyId` set, no party in `Party.list`. `Party.of` is nil so the zone check lets them try again, but until `PartyCreate` + leave they are stuck standing still.
- Fix: run the friend check before taking any state, then repeat the size, state and `Party.list[party.id] == party` checks after it and before inserting.

### M5. A refused arrival stays in the match roster
- `src/server/Match/Arrival.luau:33-45` (`refuse`), `:214-278`, `src/server/Match/Roster.luau:168`, `src/server/Match/Progression.luau:343-350`
- `refuse` only defers `Travel.toLobby`. A refused player is already in `Roster` (the Match build gives every player `Scene = Match`, `Roster.follow` adds them). Until the teleport lands, and for good if it fails (`TeleportInitFailed`, `Config.PLACES.lobby = 0`, a flooded place), they count toward `Votes.need`, `TeamSize` (oni HP) and the 4 slot cap (a legitimate member arriving next is kicked "match is full"), can vote and place (with a profile of their own), and `Progression.finish` pays them the full match as a loss or win. The early-leave reward also pays any roster entry for waves cleared before they arrived.
- Reserved servers make this rare in a published game. A3 and A4 still fail for real on a 5th teleport, a stale ticket after the server was emptied, or a retry into a different match.
- Fix: on `refuse`, `Roster.remove` the player (and leave `Scene` unchanged), add a `refused` attribute that `Roster.add` respects, set `ProfileReady` false, and kick with the lobby message if `toLobby` returns 0. Grant only players the ticket names (`table.find(Arrival.ticket.members, uid)`).

### M6. The 45 s RETURN TO HOLD button on the curtain does nothing
- `src/client/core/CurtainCtl.client.luau:81-86`, `src/ui/kit/Curtain.luau:11, 52-53, 81`, spec 8
- The client fires `remotes.CurtainEscape`, but no server file creates or listens to that remote (`grep CurtainEscape` finds only the client). `FindFirstChild` returns nil, nothing happens, and the curtain stays. Spec 8: "after 45 s the client shows a RETURN TO HOLD button that asks the server to cancel (lobby) or go back (match)". S11 lists "long-wait tip and escape button". Nothing in `testing.md` says the escape was not built.
- Failure: a teleport that hangs without `TeleportInitFailed`, or a match arrival where `MatchReady` never comes. The player sees the button, taps it, and has to close the app.
- Fix: add `Remotes.event("CurtainEscape")` in `Core`. Lobby: cancel the party's `Traveling` state for that player and drop the curtain. Match: `Arrival.toLobby({p})`. Rate limit and require the curtain to be up (server flag set by `Curtain(true)`).

### M7. Lobby memory: rate buckets and party maps keep every player ever seen
- `src/server/Core/Guard.luau:96-97, 163-166`, `src/server/Lobby/Party.luau:495-535, 598-605`, `src/server/Lobby/Welcome.luau:229, 269-286`
- `Guard.forget` is called only from `Roster.onRemoved` (`Match/Start.luau:312`). The lobby build has no roster, so `buckets[entry]` and `lastLog[entry]` hold each Player instance for the life of the server. `Party.invite` sets `Party.entries[tid]` for an invitee who may never join, and `Party.forget` does not clear it, so the Player stays (and `entryOf` later returns that stale instance for the same user id rejoining); `Party.inviteSent` is keyed by party id plus target and never pruned. A lobby server runs for hours. Each retained Player keeps its (destroyed) descendants and attribute tables alive.
- The per-party invite limit is also bypassed by leaving and creating a new party, because the key includes the party id.
- Fix: `Players.PlayerRemoving` in `Core/Guard` calling `forget`; make `buckets` and `lastLog` weak keyed; only set `Party.entries[uid]` for members; key `inviteSent` by sender and target and prune on a timer.

### M8. Mission screen buttons fall below 44 px at the spec's own test size
- `src/ui/panels/Mission.luau:33` (LEAVE 48 du), `:107` and `:435` (privacy 44 du), `:112` and `:433-434` (CHANGE 44 du in compact), `:134` (JOIN 48 du), `:524` (INVITE 44 du), `src/ui/Layout.luau:76`, `docs/testing.md` L16
- `Layout.scale` is `min(Y/420, X/740)` in compact, so 667 x 375 (the L16 size) is 0.893. 44 du is 39 px, 48 du is 43 px. There is no `MinSize` on `Ui.button`. The acceptance table says "every button 44 du or more", which is design units, not pixels (this is M3 M5 again, now on the new screens). The smallest phones (568 x 320, s 0.8) put LEAVE and JOIN at 38 px and INVITE at 35 px.
- Fix: 56 du for LEAVE, JOIN, INVITE, CHANGE and the privacy button, or a `UISizeConstraint` MinSize of 44 x 44 px inside `Ui.button`. Add 568 x 320 and 667 x 375 to L16 and assert pixels (R5).

### M9. A member who leaves or is kicked while the party is `Traveling` stays in the ticket and the trip
- `src/server/Lobby/Start.luau:59-77`, `src/server/Core/Travel/init.luau:56-72`, `src/server/Core/Real/Travel.luau:225-249`, `src/server/Lobby/Remotes.luau:122-135`, `src/server/Lobby/Party.luau:313-354, 440-457`
- `PartyLeave` refuses `Traveling`, but `PartyKick` has no state check and a disconnect (`Party.forget`) is allowed. The trip's `entries` and the ticket's `members` were taken before `curtainLead` and the teleport retries (0.35 s up to about 5.5 s). A member who left is still in `members`: the match waits the full 20 s `gatherSeconds` for someone who will never arrive while `Waves.hold` is true. A kicked player is no longer in the party but is still teleported (movement unlocked, "You left the party" toast, then the curtain). If the leader left, `t.leader` is gone, `entryFor(t.leader)` is nil, `settleDifficulty` returns without checking, and A6 never runs for that match.
- Fix: refuse `PartyKick` and `PartyInvite` unless `Forming`. Build the ticket from entries still present and in the party at the moment `TeleportAsync` is called, and put the current `party.leader` in it. If a member left in `Traveling`, either abort back to `Forming` or drop them from `members`.

### M10. Two spec features are not built and are not listed as owed
- `src/shared/Strings.luau:11` (`save.failing`, read by nothing), `src/ui/panels/Mission.luau:206-214` (`actions.inviteFriends`), spec 6.4 and 5.2
- The "Saving is delayed. Your progress is safe on this server." pill (spec 6.4, `SaveState` `failing`) has no client: `grep SaveState` finds only the server setting the attribute. A player whose store is down sees nothing and loses progress when the server closes.
- INVITE FRIENDS sends `LaunchData = "party:<partyId>"`, but no server code reads `LaunchData`. `Lobby/Start.luau:89-92` reads only `TeleportData` hints with `kind == "return"`. A friend who joins through the prompt lands in the lobby and is not put in the party; spec 5.2 says the lobby reads it on arrival and puts them in the party if it still exists and has room (this part is also untestable until published).
- Fix: build the pill on the Overlay layer from the `SaveState` attribute. For LaunchData, read `GetJoinData().LaunchData` in `Welcome.arrive`, accept only `^party:(%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x)$`, and join only if the party is `Forming`, has room, and the inviter had an open invite for that user, so a guessed or replayed id does nothing. Record both in `testing.md` as owed until built.

### M11. Several section 12 results are marked pass on less than the spec asks
- `docs/testing.md` "M4 acceptance", `src/server/Dev/M4Travel.luau:296-310`, `M4Match.luau:120-138`, `M4Save.luau:288-306`
  - **T10** asks "curtain stays until `ProfileReady`, then drops". The check asserts `ProfileReady` false, `NO_PROFILE` on place and ready later. The curtain half is not asserted (only L1 and T14 read `DevCurtain`, with the profile already loaded).
  - **T13** is marked pass, but it runs `Save.main:leave(bot)` on a bot in the roster. The real path is `PlayerRemoving` with the roster and friend lookups in play (M2, H2).
  - **P16** shows 3 profiles released by `closeAll` with nobody in the roster. The path that matters, `PlayerRemoving` first, is not run (H1).
  - **R5** (friends) tests the count and the math with the mock, which never yields (H2).
  - **L1, T3, T12** do not exercise a team where one member arrives late (M1).
  - **L16, L17, R16** and the T14 captures are owed, as the file says. Note that the L16 line "every button 44 du or more" is not the 44 px rule (M8).
- Fix: add R1 to R6 below and change the rows to "partial" until they run.

---

## Low

### L1. A profile that cannot be encoded is retried forever and blocks its own player's next join
- `src/server/Core/Save/init.luau:342-375`, `src/server/Dev/M4Save.luau` (P17)
- `_run` for a release keeps trying with the last wait (16 s) until it works or the server closes. A deterministic error (NaN, a mixed table, 105 over 4 MB) never works. The profile stays in `profiles`, so a rejoin to the same server sees its own old lock id as foreign for 40 s before it steals, and no other server can write. There is no fallback to the last good snapshot (see M3).
- Fix: after the retry ladder, release with a copy of the last successfully written data, or release with the lock only and report.

### L2. A checkpoint can wait behind an autosave that is waiting for budget, and can lose its exemption
- `src/server/Core/Save/init.luau:224-243, 329-339`
- A started autosave sleeps in the budget loop (10 s steps, no limit). A checkpoint queued behind it waits for that job. A checkpoint that is still queued when an autosave is queued behind it is dropped and its waiters move to the autosave, which then needs budget. With a low budget the match-end checkpoint (the one that "costs nothing after a crash") is the one that waits.
- Fix: a superseding job inherits the strongest kind; the budget wait gives up when a checkpoint or release is queued, not only a release.

### L3. Tunables outside `src/shared`
- `src/server/Core/Real/Travel.luau:196` (Flooded 15 s, other 1 s), `src/server/Lobby/Welcome.luau:308` (20 s wait for the profile), `src/server/Match/Arrival.luau:190, 330` (0.1 and 0.25 s polls), `src/ui/kit/Curtain.luau:8-10` (`MIN` 1.2, `STILL` 20, `ESCAPE` 45), `src/server/Core/Profile/Template.luau:231` (`CAPS.ledgerMatches` 20 next to `Progress.LEDGER_CAP` 20, two sources), `START_KOBAN` 200
- Fix: move the retry waits, the welcome wait and the curtain times into `Config.TRAVEL` and `Config.UI`, and delete `CAPS.ledgerMatches` (or read `Progress.LEDGER_CAP`). `src/first/Curtain.client.luau` may keep its copies, but only if it says so.

### L4. `SettingsSet` is not debounced and a refused value is lost
- `src/client/core/Prefs.luau:41-56`, `src/shared/Config.luau:37` (`RATE_LIMIT` 8 per second, burst 12, shared by every remote), `src/server/Core/Guard.luau:24-25`
- A slider drag fires one `InvokeServer` per step, the bucket is shared with `PlaceUnit`, and `RATE` is in `Guard.FORGED`, so honest slider use raises `Forged` and logs `warn`. The last value of a drag can be the one that is refused; the client shows it and the profile keeps the one before. A change made before `ProfileReady` is dropped with `NO_PROFILE`, also silently.
- Fix: send the final value 0.3 s after the last change, retry once on `RATE` or `NO_PROFILE`, and keep `RATE` out of `Forged` for settings.

### L5. RETURN can be spammed, and a failed return is shown as a failed mission
- `src/server/Match/Arrival.luau:310-343, 356-359`, `src/server/Core/Real/Travel.luau:155-162, 252-269`, `src/client/match/Hud.client.luau:808`
- `ReturnToLobby` has only the rate limit. Each call runs `Real.toLobby` for the same player, so a second `TeleportAsync` for a player already teleporting fails 5 times and `failed(p)` drops the curtain and shows "Couldn't reach the mission" while the first teleport is in flight. The 90 s auto return makes one attempt; if the teleport fails nothing schedules another.
- Fix: a per-player `returning` flag cleared on `failed` or `PlayerRemoving`, a return specific string, and re-run the auto return once.

### L6. The return hint is client-forgeable and is trusted for more than it needs
- `src/server/Lobby/Welcome.luau:261-303`, `src/server/Lobby/Start.luau:89-92`
- A client can call `TeleportService:Teleport` to the lobby with its own teleport data (the platform only protects server teleports). `reform` uses `hint.party` as a map key with no length cap and joins with `viaInvite = true`, which skips the `Friends` check. Two colluding players can form a "re-formed" party with no gate, or join one that exists for an old party id they know. Impact is small (they could `PartyCreate` anyway), but the hint is the only unauthenticated input to party state.
- Fix: validate the hint as A2 does for tickets (version, kind, string under 64 characters, `members` contains the arriving user), and apply `canJoin` without `viaInvite` to arrivals.

### L7. `PartyInvite` and `PartyKick` do not check party state
- `src/server/Lobby/Remotes.luau:111-135`
- Spec 5.5 gives only `PartyLeave` a `BAD_STATE`. A kick during `Departing` returns the party to `Forming` with the others still ready (the leader can start a new departure at once); an invite sent during `Traveling` is accepted by `Party.invite` and fails only at `answer`. Covered by M9 for the travel case; this is the same missing guard for the 3 second window.
- Fix: same as M9.

### L8. A saved unit in two loadout slots would earn XP twice
- `src/server/Core/Rewards.luau:170-181`, `src/server/Core/Profile/Schema.luau:103-109`
- `grant` walks `loadout.slots`; `validate` allows the same uid in two slots. Not reachable in M4 (the squad is fixed, A88), but M5 edits it.
- Fix: dedupe by uid in `grant` and reject duplicates in `validate`.

### L9. A profile finished loading after `closeAll` scanned is never released
- `src/server/Core/Save/init.luau:157-158, 444-460`
- `closeAll` copies the set of profiles when it runs. A `load` already inside its `UpdateAsync` that succeeds a moment later gets `_adopt`ed (the `closing` check is at the top of the loop only), holds the lock, and no release is ever queued unless `PlayerRemoving` fires. The next load waits 40 s and steals.
- Fix: check `self.closing` after the `UpdateAsync` returns, and release at once if set.

---

## Missing tests worth adding

- **R1.** Shutdown order: load 3 profiles for real entries, run `leave` for all three (so releases are queued, store latency 1), then `closeAll`. Assert `closeAll` returns after the 3 envelopes are unlocked, not before. Second case: `closeAll` first, then `leave`, with an early-leave grant: assert the grant is in the stored envelope (H1).
- **R2.** A yielding friend check: a mock `Social.isFriend` that waits 0.3 s. Four players win; player 4 `Save.leave`s during player 2's lookups. Assert either the koban is in the store or `MatchResult` was never sent to player 4. Also: replay vote passes during `finish`, assert every player gets the original match's reward (H2).
- **R3.** Early leave through the real signals: add a real fake player to `Roster` and `Save`, fire the `PlayerRemoving` connections in both orders, assert the loss rate reward lands in both (M2).
- **R4.** Write validation: put `wallet.koban = 12.5` and a slot naming a missing unit in `profile.data`, force a save. Assert nothing is stored that `Schema.load` refuses, `SaveState` is `failing`, and the old envelope still loads (M3).
- **R5.** Pixel sizes: in L16 read each `GuiButton`'s `AbsoluteSize` at 568 x 320, 667 x 375 and 800 x 360 and assert both sides are at least 44 px (M8).
- **R6.** Staggered arrival: party of 2, member B loads 6 s after A. A taps READY at once. Assert the vote does not pass until B is in, `TeamSize` is 2 at wave 1 and was never rewritten mid wave (M1).
- **R7.** Refused arrival: forge a bad ticket for a 5th entry on a full match. Assert it is out of `Roster`, not in `Votes.need`, not paid, and the next legitimate member is not kicked "match is full" (M5).
- **R8.** Party race: a `Friends` party with a mock friend check that yields; two non-friends enter in one tick, and one enters while the party goes `Departing`. Assert size at most 4, no member in a party that is not in `Party.list`, no movement lock left (M4).
- **R9.** Mid-travel leave: member leaves, then member kicked, then leader leaves during `Traveling`. Assert the ticket's `members` and `leader` match who actually travelled, and the gather does not wait 20 s (M9).
- **R10.** Curtain escape: show the curtain 46 s on the mock clock, tap the escape, assert the server answers and the curtain comes down in both scenes (M6).
- **R11.** Lobby memory: join and leave 200 mock players in the lobby build with remote calls and invites. Assert `Guard` buckets, `Party.entries` and `Party.inviteSent` return to 0 (M7).
- **R12.** Real adapter smoke, owner: `Config.DEV.realStore` on `Profiles_studio` runs P1 to P3, then repeat P16 with two real Studio test clients leaving at once (P20, T16). This is the only run that proves H1 against the platform's shutdown order.

---

## Not confirmed (dropped from the list)

- Whether Roblox fires `PlayerRemoving` before or after `BindToClose` callbacks on every shutdown. H1 is a defect in both orders, but the severity in the second order depends on timing I could not check by reading.
- Whether a client self-teleport into the lobby is accepted in a place with Access Control set to "Secure within universe only" (L6 assumes it is).
- Whether `PlayerRemoving` handlers fire in connection order. M2 only needs the order to be undefined.
- Profile size: the spec estimate (under 60,000 characters) holds for M4 data. `Template.CAPS` lists caps for `receipts`, `inbox` and `presets` that nothing enforces yet; that is M5 to M7 work and no M4 code can grow them.
- `Real.Store` passes the user ids as the second return of the `UpdateAsync` transform, which is the documented shape. I could not verify it against a real store.
