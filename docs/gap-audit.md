# Gap audit (2026-12-13)

Checked main at `b32c730` against the asks and specs. Skipped: m7-spec (being built) and anything the owner cut.

## How this was checked

- Code and docs only. Nothing ran in Studio.
- Specs were checked feature by feature, by finding each one in `src/` or in `testing.md`. Not every number or pixel size was re-read.
- "Sure" means the code was searched and it is not there, or a test result says so.

Sure: **high**, **medium**, **low**. Matters: **high** (hurts play or ship), **medium** (a player will notice), **low** (polish).

## Fixed on this branch

| # | Gap | From | Fix |
|---|---|---|---|
| F1 | Shelled oni look unhurt. The Ironhide omen gives Dozan, Kanabo and bosses a shell that takes damage first. The oni bar never showed it, so the bar stood still under fire | m6-spec 7.3, G2 | A thin cyan strip above the bar, on Uzu and every shelled oni (A321) |
| F2 | Nightfall oni did not have red eyes | m6-spec 7.2 | `Difficulties` row carries the eye colour (A322) |
| F3 | Element marks over ninjas had no budget. A team can now field 120. A84 costed 28 marks at about 97 draw calls | A84, A169 | Only the nearest 28 show (12 in Low detail) (A320) |
| F4 | Bar pass read 0.35 ms against a 0.3 limit | WO4, testing.md | An unmoved bar is no longer written each frame (A323). Not measured yet |
| F5 | Co-op replay gave no feedback (was gap 5) | m2-spec 12, m3-spec 2.7 | AGAIN shows the vote count, and WAITING once you voted (A324) |
| F6 | The leader could not kick (was gap 6) | m4-spec 5.1 | Tap a member's flag, then tap again on KICK? (A325) |
| F7 | No party invite setting (was gap 7). Saved settings also showed their defaults in the panel | m4-spec 5.2 | A PARTY row steps Everyone, Friends, Nobody. Rows re-read on open (A326) |
| F8 | Results lost gate coins paid (was gap 11) | m2-spec 12, A14 | A line in the Mission box (A324) |
| F9 | A too-close spot did not mark who is in the way (was gap 12) | Aether teardown 7 | A red disc under each ninja inside the spacing (A327) |

## Open gaps

| # | Gap | From | Sure | Matters | Owner |
|---|---|---|---|---|---|
| 1 | Balance is unproven. No run shows map 1 is winnable by a first-timer, or the ramp on maps 2 and 3. V-B runs and M6 B1 to B12 are owed | G3, G10, G11, Q1, m6-spec 13.7 | high | high | tester, then balance |
| 2 | A team of 4 can field 120 ninjas. Render cost was measured with 28. There is no cheaper far-ninja build, which G9 asked for if the caps went. VP1 has not run. `UnitLooks.luau:6` still says field limits keep heavy kits rare, and they are gone | G9, A169, balance spec VP1 | high (unmeasured) | high | tester runs VP1, then world or units |
| 3 | 60-oni scene is over the triangle cap: 510,654 against 500,000. Same with bars and rims off. Note: the scene is 60 oni with 4 players, and play caps that team at 45 (A82). Measure a 45-oni team and a 60-oni solo before cutting art | WO2, testing.md bug 5 | high | medium | world art |
| 4 | World motion was over its time budget (0.86 to 1.06 ms mean against 0.5). A fix is merged and not re-measured | world WM1 | medium | medium | tester |
| 8 | The gate panel covers part of the vote card at 1920 x 1080 | testing.md | high | medium | gates (already overnight row 11) |
| 9 | Base expansion is in the first interview's MVP list. No spec ever took it up, and nobody cut it | 02-interview | high (absent) | owner decides | owner |
| 10 | The painted UI is not showing. The 49 images wait for upload, so icons, frames and patterns are still code drawn | ui-v2 4, U2-2 | high | medium | owner |

Gaps 5, 6, 7, 11 and 12 are fixed on this branch (F5 to F9).

## Built but not yet seen

Code exists. These still need a Studio run or a capture, so they are not gaps in code.

- All 60 oni show a rim (WO1). The rest of WO1 to WO4, the pile and the close-ups.
- World checks WM2, WM3, WL1, WG1 to WG6, WU1 to WU5, WB2, and captures for roads and map art.
- UI fixes re-check (bugs 1 to 4), team counter captures, forge captures.
- The newest entries in `testing.md` ("Merged without Studio, owed") are the full list.

## Waiting on the owner

The list is `waiting-on-you.md`. The biggest: publish the places and send ids, upload the UI images, phone test, listen to the sounds, set real prices.

## Checked and found done

G1, G2, G4 to G9 (G8 has a check on every map), Q2 to Q12, the M3 touch pass, M4 lobby, party and save (but F6, F7), M5 roster and recruit, M6 maps, omens and forge (but F1, F2), world pass roads, trees, gate states, unit tiers and lobby, UI v2 motion and surfaces (but gap 10), Aether's loading screen, zone rings, panel motion, toasts, results wipe, wave banner and boss preview.

## Checks for this branch (tester)

| Fix | Run | Pass |
|---|---|---|
| F1 | `scene Match ember_pass nightfall`, then `dummy dozan Fire 2000` near a ninja. `D:Invoke("oniBars")` | `pass` (it now checks the strip). Capture: cyan strip shrinks first, then the bar |
| F2 | Same scene. Look at an oni's eyes. Then a Normal match | red on Nightfall, yellow on Normal |
| F3 | `stress 60 40 40 off 3 kaen,soyo,iwao,shizuku` (40 ninjas). Count enabled marks in `PlayerGui.UnitMarks` | 28 enabled, the nearest. 12 in Low detail |
| F4 | `D:Invoke("oniPool", "start", 60)`, then `"report"` | bar pass 0.3 ms or less |
| F5, F8 | 2 test clients, finish a match. One presses AGAIN | both read `1/2`, the voter reads `WAITING 1/2` in grey. The other presses it and the match restarts. Gate coins line matches what that player paid. Capture 667 x 375 |
| F6 | Lobby, a party of 2. Leader taps the member's flag twice | first tap: `KICK?`. Second: the member is out and reads the toast. One tap then 3 s: back to normal. A member sees no cross |
| F7 | Settings, Party invites. Set Nobody, rejoin, open Settings | the button reads NOBODY |
| F9 | Place a ninja, then move the ghost beside it | a red disc under it. Gone when the ghost leaves or placing ends |
| A328 rims | `stressWO2` then `oniPerf 3` (60 solo), and `stress` then `oniPerf 3` (team of 4, 45). Then `oniBars` and `oniWatch` in a normal wave | full mode at or under 900 calls and 500k triangles (about 3 rims at 60, 17 at 45). Normal wave: every oni rimmed while 24 or fewer. Capture both widths zoomed in and at match zoom: no rim flicker as oni pass each other |
| All | full suite | no new failures |

## Second pass: m7-spec against v1-integrate (235f259)

Code read only. Every remote in m7-spec 13.1 has a server handler and a client caller, except where noted below. All analytics events and onboarding steps in section 15 are called, `rank_bound` too. All eight team feed kinds are sent. F1 to F9 and the A328 rims are still in the merged tree.

### Fixed on top of v1-integrate

| # | Gap | From | Fix |
|---|---|---|---|
| F10 | Results ignored the bonus shares the server sends | 10.6, 12 | A `+N%` tag on the koban and clan XP tiles |
| F11 | The Mission screen had no boosts row | 10.6, 12 | Seals with minutes beside the WHO title, sent in PartyState |
| F12 | Settings TEAM did not show the War Banner or who supplied it | 5.4, 12 | One line in a match, shown solo too |
| F13 | A boost could not be lit in a match. The server took `BoostLight`, no button sent it | 10.4, 10.6 | A LIGHT row per banked boost in Settings TEAM (A329) |
| F14 | No Patron seal on results or the lobby plate, no Oaths on the plate | 6.1, 10.3 | Both added. Oaths shows on regular screens only |
| F15 | `RecruitCall` never answered `POLICY` | 10.9, PK2 | A restricted player with bought koban is refused. Dormant while `PAID_KOBAN` is false |

### Open

| # | Gap | From | Sure | Matters | Owner |
|---|---|---|---|---|---|
| 11 | M7 has not run in Studio. Sections 16.2 to 16.16 are all owed | 16, testing.md | high | high | tester |
| 12 | The release capture set (`docs/release/captures/`: 3 icons, T1 to T5) does not exist | 17.2 | high | medium | tester, then owner picks |
| 13 | Order, Clan Path and boost texts sit in `Orders.luau` and `Boosts.luau`, not in `Strings`. Fixed on `v1-m7-strings` (A372) | 12 | high | low | M7 panels |
| 14 | The crest ring per Oath shows on the Clan HALL only, not on overhead plates or results | 6.1 | high | low | looks |

Gaps 1 to 4 and 8 to 10 above after the merge: 2 has a far-ninja build now (`farfill`, `farPerf`), still unmeasured. 3 and 8 have fixes in code, unseen. 9 is an open owner question. The others stand.

### Checks for these fixes (tester)

| Fix | Run | Pass |
|---|---|---|
| F10 | `boost give drum 1`, light it, win a match. Capture 667 x 375 and 1920 | XP tile reads `+50%`. Koban tile has no tag without a koban bonus. Nothing clipped |
| F11 | Lobby party, open Mission, then light a drum from the Market | `DRUM 30m` appears beside WHO without reopening |
| F12, F13 | Match with `boost give drum 2` and `train set steel 8`. Open Settings | TEAM shows the banner line and `War Banner` names, and `War Drum x2` with LIGHT. Tap: toast, `x1`, the boost chip appears by the wave counter. A lit teammate's drum answers ALREADY_LIT. No row after results |
| F14 | `market owns patron true`, `rejoin`, then an Oath | seal on the lobby plate and on results. `Oaths 1` on the plate at 1920 |
| F15 | `paidKoban true`, `policy set ArePaidRandomItemsRestricted true`, `market buy koban_s`, then call a ninja | `POLICY` with the free-path text, koban unchanged |
