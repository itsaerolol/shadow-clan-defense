# Overnight run (started 2026-12-13)

Owner is asleep. Goal: finish everything discussed. At least one agent must always be working.
Heartbeat: cron in the coordinator plus a background sleep (also keeps the computer awake).
Never push, publish, upload, spend or set prices. Owner-only items go in `waiting-on-you.md`.
Builders hand finished branches straight to the tester. The tester sends failures straight back.

| # | Work | Who | Waits for | Done |
|---|---|---|---|---|
| 1 | Run every check owed on main, screenshots | m2-build (tester) | | done: all owed checks run, captures in art/v1/captures; WM1 and WO2 now pass |
| 2 | Map 1 to 3 balance test games, turn dials if a rule fails | tester | 1 | done: fixed bot runs, dials applied (testing.md "Balance results"), one re-run batch owed; V-B3 waits on owner |
| 3 | M6 acceptance (S14, S15) and world performance (WS10) | tester | 2, 4 | perf done at 666x353: WM1 0.33/0.74 ms, 60 oni 488k tris, 45 oni 487k, far ninjas pass after the on-screen cap (A265): 466k / 889 max calls at 120 Full with 45 oni, solo 496k / 740; orbit swaps sent to v1-map-art. S14 (m6b runs) deferred, S15 next |
| 4 | Test commands for maps 2 and 3 and the render scene | v1-balance | | merged, suite passes; m6b and refrun not run yet |
| 5 | M7 base: data, services, rewards (S1 to S3) | v1-forge-sounds | | merged, booted, suite 550/0 |
| 6 | Clan level, training, war banner, renew the oath (S4 to S7) | v1-balance | 4, 5 | merged, booted, suite 550/0, Clan panel checked |
| 7 | Daily gift, orders, ranks boards (S8, S9, S12) | v1-roads | 5 | merged, booted, suite 550/0, gift claim and Orders checked |
| 8 | Shop receipts, passes, boosts, fair play (S14 to S16, S22), all ids 0 | v1-world | 5 | merged, booted, suite 550/0, test boost purchase checked |
| 9 | Clan, orders, ranks, market panels (S10, S11, S13, S19) | v1-gates-limit | 6, 7 | merged, booted, all four panels checked at 802x372 |
| 10 | Team feed, looks, social, analytics (S17, S18, S20, S21) | v1-map-art, v1-forge-sounds | 5 | merged, booted, suite 550/0, feed line and crest on plate checked |
| 11 | Gate panel no longer covers the vote card | v1-gates-limit | | merged, gate panel clear of the send-early card |
| 12 | Gap audit: every ask and spec against the code | v1-readability | | merged; gap 9 in waiting-on-you |
| 13 | Fix what the tester and the audit find | owner of the area | 1, 12 | |
| 14 | M7 acceptance (S23), final screenshots, show-and-tell | tester, coordinator | all | |

Now (1:40 pm): owner grilled. New work: gate system spec (design agent), character model research, Clan Map build (v1-roads), paid rolls and three passes (forge-sounds), 80-ninja cap (gates-limit), tutorial (readability). Audit gaps in progress. Tester merges and tests. Private GitHub backup is live.

Owner-only: upload 49 UI images, publish places and send ids, phone test, listen to sounds, real product prices.

## Owner's answers (2026-12-13, before sleeping)

- M7 meta and social: build all of it. No real prices, ids stay 0.
- Release prep (icon, thumbnails, description, questionnaire): not tonight. Game only.
- If Studio stops responding, the tester may force-close and reopen it.
- Agents may tune balance within the written dials. 200 price, 30% income and limit 30 never change. List every number changed.

Note for the morning: Studio was reopened around 6 am and the Rojo panel came up empty, so the tester ran from a rebuilt copy of the place. Check which file is open before saving.
