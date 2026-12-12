# M5 code review

Range: `git diff 1a6878f 69a3f9a` (M5 S1 to S12, 12 commits, 49 files), read against `docs/design/m5-spec.md`, decisions A118 to A134 and the M5 sections of `docs/testing.md`. Read-only review, nothing was run (no Studio). Every item below was checked in the code. Things I could not confirm are in "Not confirmed" at the end.

Result: 1 high, 3 medium, 8 low, 10 missing tests.

What held up (checked in code):
- Recruit RNG is server only. One `Random.new()` in `Lobby/Recruit.luau:21`, used only by `RecruitServer.rollOne`. `Recruit.roll`, `pick` and `simulate` are called from nowhere else outside `Dev/`. The client sends `scrollId` and `count` and nothing else. The only client-readable data is the odds table, which is the same table the server rolls.
- Odds are 60/28/9/3 (`Recruit.TABLES.standard`). The sheet, `RecruitGet.odds` and the roll all read `oddsList` and `pool`, so what is shown is what is rolled. The first, Oath and Legend tables match spec 6.4. Featured weight 3 gives exactly 50% of Epic and of Legendary.
- Pity is right and has no off-by-one. `tableFor` uses `oath >= 9` and `legend >= 49`, so the 10th and 50th call are sealed. `advance` clears `oath` on Epic or Legendary and both on Legendary, and caps at 9 and 49. First call beats both, Legend beats Oath (spec order). A CALL 5 runs `tableFor` and `advance` on a working copy per roll, so a guarantee can land mid batch, and `flags.firstCall` is flipped after roll one inside the batch.
- A call is one frame with no yield (`Lobby/Recruit.luau:92-146`, `158-195`): checks, roll on a counter copy, price, grant, counters, `Schema.validate` over the whole profile, snapshot restore on failure, checkpoint. Koban is subtracted once and the grant happens in the same frame. A double tap cannot grant twice: the second call is `BUSY` (in flight or under 0.5 s) or `RATE`, and the client also holds `st.busy`. A failed or slow save cannot grant twice because the memory profile is the truth and `_write` validates the copy before it stores.
- Duplicate to stars to koban: `Collection.grant` uses `Rarity.COPIES` and `Rarity.REFUND` as in spec 5, merges in the same step, stops at 5 stars and 0 copies. `Schema.validate` enforces stars 0 to 5, copies below the next need, one instance per unit id.
- No koban loop. The refund pays about 41 koban per call at the real rarity mix (56.7/26.4/12.3/4.6 times 20/40/80/200) against 90 to 100 paid. The spec line "at most 200 against 90" is the wrong comparison, but the loop is closed.
- Squad security: `LoadoutSet` and `RecruitCall` go through `Guard.wrap` (rate, type, finite number, string under 32, no extra args, `NO_PROFILE`). `Squad.shape` accepts only an array of exactly 5 strings under 16 characters, `Squad.validate` checks ownership against the caller's own `units.owned`, one uid and one unit id once, at least one ninja and one that costs 500 or less. Scene must be Lobby and the party must not be Departing or Traveling. `PlaceUnit` takes the unit id from the squad map built from the player's own profile (`Progression.loadoutOf`), never from the ticket or a client message. The match hotbar is built from the server's `Loadout` payload and an empty card has `Active = false`. The remotes do not exist on the Match build.
- Persisted data: `Template` pity is `{ oath, legend }`, `log` is capped at 20, `Schema.validate` covers `recruit` and the new unit fields, `Schema.repair` runs before it on load, and `_write` validates the copy (M4 M3 fix) so nothing that would not load is stored. Every path that edits the squad (`Loadout.set`, `Progression.readSquad`, `Recruit.apply`) leaves a profile that passes `validate`.
- Traits, in the one hit path (`Towers.applyHit`): the formula order is `tierDamage x power x rally x soak x chainStep x wheel`, rounded once; chain never repeats an oni and uses `falloff^j`; burn ticks are fixed at apply time, one per oni, a weaker burn is refused and an equal one keeps the tick clock (two Okibi never tick faster); a dead oni is skipped by `tickBurn`; stun immunity runs from the stun's end (3.0 s) and bosses take a quarter, so no stun lock is possible (a stun is at most 0.8 of every 3.8 s per oni); rally excludes itself, counts only the strongest, and is recomputed on place, upgrade, sell and dev place (nothing else removes a tower, so no stale aura). `power = 1 + 0.02 (L-1) + 0.04 stars` matches spec 5 (L25, 5 stars is 1.68; Kaen L6 2 stars is 24 and 35).
- All 12 new unit rows in `Units.luau` match spec 3.4 (damage, range, cooldown, cost, trait numbers, caps, `prefer`, `target`, `chainFalloff`). `Rarity.COPIES` and `REFUND` match spec 5.
- No Robux path: no `MarketplaceService`, product id, price or game pass in the diff. `Policy.luau` wraps `GetPolicyInfoForPlayerAsync` in `pcall`, caches per player, treats a failed lookup as restricted, and nothing acts on it, as spec 6.8 says. No new asset id (sound rows are id 0).
- Dev hooks (`recruit force`, `failValidate`, `devPlace`, the `M5*.luau` check modules, the Studio bridges in `LobbyHud`) are reachable only when `Checks.ENABLED = RunService:IsStudio()`.
- Touch targets in the new panels: every button in Ninjas, Recruit, ODDS and the reveal is 56 du or more, and `Layout.scaleFor` clamps compact scale to 0.8 or higher, so at 667 x 375 (0.893) they are 50 px. Belt tiles are 56 x 52 du (50 x 46 px). Hotbar cards are 64 du compact (57 px).

---

## High

### H1. A successful `LoadoutSet` returns no slots, so the Ninjas panel treats every success as a failure and the next tap can overwrite the first
- `src/server/Lobby/Loadout.luau:40` (`return true`), `src/server/Core/Guard.luau:282`, `src/server/Lobby/Remotes.luau:149-157`, `src/ui/panels/Ninjas.luau:575-585`, spec 11.1 ("data on success: `{ slots }`")
- `Loadout.set` ends with `return true` and no fifth value, so `Guard.wrap` returns `true, nil, nil, nil` and the client gets `reply == nil`. `send` in the panel only accepts `ok and type(reply) == "table" and type(reply.slots) == "table"`. Anything else takes the failure branch: `st.slots = nil` and `Ui.toast(text or Strings["code.nil"] or "Not right now", "error")`. The panel comment says it "draws the reply's slots, never a guess".
- Failure scenario 1: a player taps ADD TO SQUAD in NINJAS. The server saves the squad, and the client shows a red "Not right now" toast and redraws from `ProfileView.data`, which is the old squad until the next `ProfileSync` (up to 1 s, `Config` `syncEvery`). Every squad edit does this.
- Failure scenario 2 (lost update): inside that second, the player taps a second ninja. `panel.tapSlot` and `tapAction` build the new array from `slots()`, which now reads the stale profile, so the array drops the first change. If the second tap re-adds the same uid the server answers `DUPLICATE` (a forged-level code that increments the honest player's `Forged` attribute and logs a `warn`); otherwise it silently reverts the first edit.
- The tests do not see it because `Dev/M5Squad` calls the handler and reads the profile, and the bridge `ninjasDev` returns `ninjas.snapshot()`, not the toast. "By the panel: N1, N2, N5 by taps" is marked pass.
- Fix: `Loadout.set` returns `true, nil, nil, nil, { slots = table.clone(prof.data.loadout.slots) }` (spec 11.1). Make the panel's failure branch keep the last good local slots instead of falling back to stale profile data, and have `ProfileView` ignore a view older than the last reply. Add R1.

---

## Medium

### M1. The match hotbar exists only if one `Loadout` event arrives, and nothing resends it
- `src/server/Match/Progression.luau:71-85, 234-253`, `src/client/match/Deploy.client.luau:1100-1119`, `:276-298`
- In M4 the cards came from `Config.HOTBAR` and the event only set level labels. M5 deleted `Config.HOTBAR`: `buildCard(i, nil)` draws five empty inactive cards, and a card becomes real only inside the `Loadout.OnClientEvent` handler. The server fires once per `ProfileReady` change and once per scene change to Match (`Progression.sendLoadout`). There is no client ready message and no resend (`grep sendLoadout` shows three call sites, all server triggered). On a real teleport the server joins the player and loads the profile while the client is still loading the place, so the one fire can precede `WaitForChild("Loadout"):Connect`.
- Failure: a player whose client connects after the event sees five empty cards for the whole match and cannot place anything. Whether Roblox drops or queues a remote fired before the handler connects is not something I could verify without a run (see "Not confirmed"), but the code has no recovery either way. The M5 results only exercise the path inside Studio where both sides are up.
- Fix: the Deploy script fires a `LoadoutGet` (or the existing `Hits`-style ready event) when its handler is connected and the server answers with `sendLoadout`; also resend on `MatchReady`. Add R2.

### M2. Two section 13.6 criteria are open, the second is a coin flip, and the long balance runs are outside the suite
- `docs/testing.md` "M5 balance log" (B3, B4, "Final run"), `docs/decisions.md` A134, spec 13.6
- B3 (Hinowa-led: no gate break before wave 12) fails: a gate breaks in wave 6. B4 (Rare-led, shrine 15 or more) won 20/20 once and 10/20 on the next run with the same build, so it is below the line half the time. Both give on waves 6 and 9 where single target damage decides, which means the Legendary is weaker than the spec's own 10.1 table promised, not a measurement quirk. A134 leaves `Units.luau` untouched and hands the choice to the orchestrator, but the headline "292 of 292 pass" does not include `m5solo` and `m5balance`, so a future change cannot break or fix them unseen.
- Failure: M5 ships with the top rarity under the reference build on one target and a coin flip on the Rare-led acceptance. Players who recruit Hinowa as their first Legendary field a unit that loses to four Kaens.
- Fix: take the A134 numbers (Hinowa T1 850 and T2 1,100 keeps the T4 total) or the Tsubute cost curve, rerun B3 to B6 three times, and add the `m5balance` run to the acceptance list as a gate with its seeds. Add R9.

### M3. New kit parts on match rigs were never measured against the triangle cap
- `src/shared/UnitLooks.luau` (Epic and Legendary kits), `docs/decisions.md` A119 and A123, `docs/testing.md:279` and the M3 "H1" row (line 685), `docs/design/m3-spec.md:529`
- M3 left the 4 player run as "partial: render numbers owed", projected 430k to 470k triangles against a 500k hard cap, and wrote "any new rig detail must come out of somewhere else" (testing.md:279). M5 adds up to 7 (Epic) and 12 (Legendary) parts over 14 on rigs that run to 28 units per match, many of them `Ball` and `Cylinder` pieces (Okibi 2 balls, Sazanami 2 balls and a cylinder, Hinowa 3 cylinders, Mizore 4 cylinders). A123 argues from part counts, but part count is not triangle count, and no M5 check reads `Stats.SceneTriangleCount` or draw calls. C5 only counts pieces.
- Failure: a 4 player Hard match with Epic and Legendary kits fielded pushes the scene over 500k triangles or 900 draw calls, which the M3 acceptance calls a fail, on exactly the phones the project targets.
- Fix: run the M3 `stress 60 28 40 off 3` with a squad of the heaviest kits (Hinowa, Mizore, Noroshi, Sazanami) at the per player caps and record triangles and draw calls; if over, merge the stacked ring and wrap pieces (Hinowa's 3 cylinders, Mizore's 4) into single parts. Add R7.

---

## Low

### L1. `apply` has no `pcall`, and the rollback it promises is never exercised
- `src/server/Lobby/Recruit.luau:92-146, 189-192`, `:135` (`RecruitServer.failValidate`)
- Spec 11.2 step 6: on a failed validate, restore and reply `ERROR`. The code does that, but `failValidate` is read at line 135 and set nowhere in `src` (grep), so the rollback and the `ERROR` reply have never run. Separately, `call` sets `inFlight[e] = true`, runs `apply` bare, and clears it after. A throw anywhere after `d.wallet.koban -= price` (for example `Collection.grant`'s `assert` on a unit id) leaves the player charged with no grant and `inFlight` stuck, so every later call is `BUSY` until they rejoin. No input I could find reaches that throw today, so it is a guard, not a live bug.
- Fix: wrap `apply` in `pcall`, restore the snapshot on error, always clear `inFlight`. Add R3.

### L2. Recruit and squad edits are accepted while the profile is already being released
- `src/server/Lobby/Recruit.luau:180-195`, `src/server/Lobby/Loadout.luau:29-38`, `src/server/Core/Save/init.luau:238-245, 396-399`
- `Save.of` returns the profile until its release write finishes (`profiles[uid] = nil` is set after the write). At shutdown, or between `PlayerRemoving` and the write, a connected client can still call `RecruitCall`. The write takes its copy inside the transform, so a call that lands after it is shown with a reveal and never saved (koban not charged either, so nothing is exploited, but the player sees a ninja that is gone next session). `enqueue` for a queued release returns that release job, so no second write is made.
- Fix: refuse with `BAD_STATE` when `prof.releaseQueued or prof.lost or Save.main.closing`.

### L3. The Recruit panel drops a reply that arrives after 3 s
- `src/ui/panels/Recruit.luau:18, 334-363`
- `TIMEOUT = 3`. After it, `st.busy` is cleared and the late reply returns at `st.token ~= token or not st.busy`. The server has already charged and granted, so on a slow mobile link the player pays, gets "No answer. Check your ninjas." and never sees the reveal (a Legendary included). The `recruit.log` has the result but nothing shows it.
- Fix: on timeout call `RecruitGet` and keep a late reply for the reveal: accept a reply whose `data.state.pulls` is higher than the last known `pulls`. Add R4.

### L4. Rally does not buff burn ticks
- `src/server/Match/Towers.luau:370`, `src/server/Match/Enemies.luau:310-318`, decision A120, spec 3.3 ("every other ninja ... deals x (1 + aura)")
- A burn tick is `burn x 0.5 x power x wheel` fixed at apply and soak at tick. Rally is in the hit formula only. A Noroshi next to Hinowa or Okibi adds nothing to the burn that is most of their damage (spec 3.4 counts burn as always on in Single and Ref). The spec's "Worth" line for Noroshi ("20% of the damage of every ninja inside 14 studs") is not true for the two burners.
- Fix: owner call. If rally should apply, store `t.rally` into the burn at apply time (`base x rally`) and add a check; if not, change the Noroshi text in spec 3.4 and the ninja detail line.

### L5. Burn damage never reaches the unit's `Damage` attribute
- `src/server/Match/Enemies.luau:314-317`, `src/server/Match/Towers.luau:431-432`
- `tickBurn` adds to `b.by.damage` but only `land` writes the `Damage` attribute the Manage panel reads. A burner whose oni all die to other units shows a frozen Damage number, and after a sale the tower record keeps counting burn that nothing reads.
- Fix: set the attribute in `tickBurn` (rate limited with the 0.5 s tick), or read the attribute from a per tick sum once per second.

### L6. Tunables outside `src/shared`
- `src/server/Lobby/Recruit.luau:24` (`FLOOR = 0.5`), `src/server/Match/Towers.luau:411` (`chainFalloff or 0.7`), `src/ui/panels/Recruit.luau:18` and `Ninjas.luau:22` (`TIMEOUT = 3`), `src/ui/panels/RecruitReveal.luau:20-21` (every reveal beat), `src/server/Core/Guard.luau:90` and `src/shared/Strings.luau:68` (the number 500 written into the NO_STARTER text, a copy of `Config.START_COINS`)
- If `START_COINS` changes the text says the wrong number and Q4 changes silently. If a unit loses `chainFalloff` it falls to 0.7 with no warning.
- Fix: `Config.RECRUIT = { floor = 0.5, timeout = 3 }`, require `chainFalloff` on every chain unit (C1 check) instead of a default, build the NO_STARTER text with `string.format` from `START_COINS`, move the reveal beats to `Config.UI`.

### L7. ODDS sheet: equal odds show different digits, and the rules text is one stamp off
- `src/shared/Recruit.luau:101-127` (`percentList`), `src/shared/Strings.luau:85`
- On the Oath table the three non featured Legendaries are each 416.67 bp. Largest remainder gives two of them 4.17% and one 4.16% (collection order: on the fire scroll Yunagi shows 4.16%). The Legend table does the same (16.67, 16.67, 16.66). The error is under 0.01 point and the total is exactly 100.00 as spec 6.8 asks, so Q2 passes, but three ninjas with one chance show two numbers.
- `recruit.rules` says "Ten stamps seal an Epic or better". The real rule is nine stamps set, then the tenth call is sealed. A reader counts ten failed calls then a sealed eleventh. The heading `recruit.oath` ("10 calls seal an EPIC or better") is right.
- Fix: show 3 decimals on rows whose odds are not exact to 2 places, or print "about" with the footer; change the rules line to "The tenth call is an Epic or better if the first nine were not".

### L8. Some section 13 rows marked pass rest on less than the row asks
- `docs/testing.md` "2026-12-12, M5 acceptance"
  - N1, N2, N5 "by taps" pass, but the check reads the server profile and never the panel's reply handling (H1).
  - V14 "nothing under 44 px, nothing in the thumb reserves, no clipped text" is checked as "smallest button 50 px" in Ninjas, Recruit and the reveal only. The match hotbar, the belt, the Mission squad row and the thumb reserve are not measured. Captures V1, V9, V12, V13 are owed (testing.md says so).
  - F2 to F6 "from the real client" are quoted from S6 and S7 runs I cannot reproduce from the repo, and F6's string key case "passes" because the engine drops the key (A128), so the server never sees the forged table.
  - Q2 "each entry equals the weights to 2 places" is checked to a 0.01 tolerance (L7).
- Fix: mark these "partial" until R1, R5 and R8 run.

---

## Missing tests worth adding

- **R1.** Panel round trip for H1: through the real `LoadoutSet` remote from a Play client, assert `reply.slots` equals the saved squad, no error toast fires, and two taps 100 ms apart both land (no `DUPLICATE`, `Forged` stays 0).
- **R2.** Late client (M1): fire `Loadout` before the Deploy script connects (delay the client script 5 s on the mock) and assert five real cards after it connects.
- **R3.** Recruit rollback (L1): set `RecruitServer.failValidate`, call 1 and call 5. Assert koban, `units`, `pity`, `pulls`, `log`, `flags.firstCall` and `stats.calls` are unchanged, the reply is `ERROR`, `inFlight` is clear, and the next call works. Add a variant where `Collection.grant` throws.
- **R4.** Late reply (L3): hold the `RecruitCall` reply 4 s on a mock link. Assert the player still sees the reveal or a toast that names the result.
- **R5.** Closing profile (L2): queue a release for a profile, then call `RecruitCall` and `LoadoutSet`. Assert `BAD_STATE` and no change.
- **R6.** Pity property run: 2,000 seeded players, 200 calls each in mixed singles and fives. Assert no gap of 10 calls without Epic or better and none of 50 without Legendary, and pity counters stay in range after every call.
- **R7.** Triangles and draw calls with the heaviest kits at the per player caps, 4 players (M3).
- **R8.** Touch pixel assert at 667 x 375 and 568 x 320 for the hotbar card, belt tile, Mission squad slot and the three M5 panels, read from `AbsoluteSize`.
- **R9.** Balance gate: B3 to B6 three runs each with fixed seeds in one acceptance command, B4 asserted on the minimum of the three.
- **R10.** Rally and burn decision (L4): whichever way it goes, one check with Okibi next to Noroshi and its tick value.

---

## Not confirmed (dropped from the list)

- Whether Roblox drops or queues a `RemoteEvent` fired to a client before its handler connects. M1 stands on the code having no resend; the severity depends on this.
- Whether M5 acceptance F2 to F6 really ran from a `datatype Client` session as testing.md says. I only checked the server side.
- Hotbar fit inside the iPhone notch safe areas: the compact Recruit sheet is 730 du (652 px at 667 wide) and the squad row 5 cards plus a button; M4 owns the safe area rule and I did not measure it.
- `Rig.luau` appears in the grep for product words (`rbxassetid`). It is the M3 rig, not an M5 change.
- The real `UpdateAsync` timing for a checkpoint after a call: the spec's "checkpoint before any other action" (Q21) passes on the mock; the live store was not exercised.
