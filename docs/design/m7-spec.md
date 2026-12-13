# Shadow Clan Defense: M7 design spec (meta and social) and Ship prep

Written 2026-12-11 by the designer. Covers milestone M7 and the Ship row of `docs/06-autonomous-plan.md`.

Scope: clan level curve and unlocks, Training (permanent upgrades) with the co-op fairness rule, Renew the Oath (prestige), daily gift, daily and weekly Orders, the Clan Path, leaderboards, friend bonus and social touches, team feed, Market with passes, boosts and looks on placeholder ids, safe receipt handling, a fair-play rule set, analytics events, and a release checklist for the owner.

Not in scope: real Robux prices, real product ids, uploads, publishing, a season pass, trading, gifting, new match mechanics. No number in M2 to M6 changes when a player owns nothing from M7.

Reference ids like [R18] point to section 1. Every major choice cites what it is grounded in. Names, numbers and layouts are ours.

The look of every screen is owned by `docs/design/ui-system.md` (4.5 belt, 4.9 Orders, 4.10 Clan, 4.11 Market, 4.12 Settings, 2.5 toasts). This spec owns rules, numbers, data, flows and server behaviour. Where both give a size, `ui-system.md` wins. Where both give a rule, this spec wins [R2 A8].

---

## 0. What changes from M6

| Today (after M6) | M7 |
|---|---|
| Clan Level is a number on the plate with no effect [R2 M4-11] | each level pays koban, and set levels open Orders, Training, Ranks, looks and the Oath |
| Power comes from Level, stars and gear, all capped [R6] | Training adds uncapped ranks. A ceiling per difficulty and a shared team banner keep co-op fair (section 5) |
| No reason to come back tomorrow | daily gift, 3 daily Orders, 3 weekly Orders, the Clan Path |
| Belt shows NINJAS, RECRUIT, FORGE | adds ORDERS, CLAN, MARKET [R7 4.5] |
| Friend bonus is one results line [R4 7.1] | it is announced in a team feed, with boosts, thanks and first clears |
| Nothing can be bought | Market with passes, team boosts and looks. Every Robux id is a placeholder. Prices are blank [R2 A2] |
| `PolicyService` is read and not used [R2 M5-18] | it gates the one switch the owner may turn on later (10.9) |
| No leaderboards | three boards in ordered data stores |
| No analytics | onboarding funnel, match funnel, shop funnel, economy and progression events |

One rule sits above the rest: **paid things never change what happens inside a match.** Section 10.2 makes that a data check.

---

## 1. References

How to read: the five Aether frames in R11 to R15 were opened for this spec. Roblox docs were read on 2026-12-11 through a page reader that summarises. Where a page was long the reader saw only part of it, and those rows say so. Guide sites and search summaries are marked **unverified**. No number here depends on an unverified fact alone.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/06-autonomous-plan.md` | M7 row: "clan level, permanent upgrades with prestige, daily rewards and quests, leaderboards, friend bonus, monetization scaffolding (passes, boosts, cosmetics) with placeholder product ids". Accept line "systems work end to end with test ids". Ship row. Standing rules: server owns state, numbers in data modules, touch first, outward-facing choices wait for the owner |
| R2 | `docs/decisions.md` | A2 no paid gacha, no prices. A6 belt. A8 mechanics specs win on rules. M2-5 kill rewards split by team size. M2-7 start coins. M3-9 catalog ids stay 0. M4-8 koban. M4-9 rewards. M4-11 clan level has no effect yet. M4-14 friend bonus. M5-4 recruit costs koban only. M5-5 odds shown. M5-10 no trading. M5-11 squad slot 5 open to all. M5-18 policy read, not used. M5-19 no presets. M6-10 difficulties. M6-13 map unlocks by wins. M6-14 map reward factor. M6-15 fixed drops |
| R3 | `docs/02-interview.md` | Meta: "Clan level and unlocks, permanent stat upgrades (uncapped, with prestige reset), daily rewards and quests." Social: "Party join with friend coin bonus, leaderboards, lobby hub." Monetization: "Cosmetics, game passes, consumable boosts. Boosts help the whole team, shown in a team feed." Open item: "Uncapped upgrades versus co-op fairness between new and veteran players. Proposal for Phase 4: matchmaking by clan level or a soft cap per difficulty." Tone 13+ |
| R4 | `docs/design/m4-spec.md` 6.3 to 6.8, 7.1 to 7.5, 12.1 | Schema v1 with `clan`, `upgrades`, `quests`, `shop`, `social`, `ledger`, `inbox`. Schema rules 1 to 11. Session lock, checkpoint save, `Services` table and mocks, `ProfileSync`. Reward formulas. Friend bonus +10% per friend, cap +30%. Clan XP curve `150 + 50 x (L - 1)`. Reward grant with a `matchId` guard. DevChecks hooks |
| R5 | `docs/design/m5-spec.md` 6, 10.4, 11 | Recruit costs koban (100, 450). Odds shown before the spend. Scrolls change at 00:00 UTC. `Core/Policy.luau` caches `paidRandomRestricted`. Soft spot: koban piles up after the collection is full, and M7 upgrades are named as a sink. Request table shape, normal against forged codes, one-frame writes with a snapshot |
| R6 | `docs/design/m6-spec.md` 7, 9, 11.5, 11.7 | Three maps, three difficulties, reward factors `f` and `m`. Fixed material drops. Power formula and gear caps. Benchmark squads S0 to S5 and the `E / P` table. Soft spot: "Nightfall gap from S3 to S4 is too long" |
| R7 | `docs/design/ui-system.md` 2.5, 4.5, 4.9, 4.10, 4.11, 4.12, 7.4 | Orders: tabs GIFT, DAILY, WEEKLY, CLAN PATH, claim on the row, CLAIM ALL, 7-day stamp strip. Clan: HALL, TRAINING, RANKS, "RENEW THE OATH", ranks tabs FRIENDS, SERVER, WORLD. Market: PASSES, BOOSTS, LOOKS, "WHOLE TEAM" tag, OWNED stamp, price from product info. Toast kinds `reward` and `team`. "A tile that is not built yet is not shown" |
| R8 | `src/shared/Config.luau`, `src/server/Match/Guard.luau`, `Economy.luau` (read, not edited) | What exists today: one config, the Guard wrapper, per-player banks. M7 adds files and edits none of M2's numbers |
| R9 | `docs/testing.md` | Studio MCP: one server, one client, `execute_luau` on both, the `DevChecks` bridge, fresh `require` cache per call, `run` and `start` with `report` |
| R10 | `docs/04-aether-teardown.md` sections 3, 5 and `docs/aether/v1a-log.md` (rows 173 to 260, numbers section) | Quests: tabs GUIDE, DAILY, WEEK, EVENT. Daily list: "Complete all daily (0/4)", clear a map, obtain gold, play 10 minutes, summon 10. Guide reward 500 coins, 5 gems, 100 exp. Claim has no coin fly. Shop is all Robux: crates 79 and 699, VIP 199, Luck+ 149, 2x Coins, 2x Speed, currency packs. Battle pass: 50 tiers at 300 XP, free and premium rows |
| R11 | `docs/aether/frames/v1a_0325_quest.jpg` | Quest list left, description and one CLAIM right, three reward tiles per row, a pin per row, a red "!" on a tab with a claim, a tracker card top right |
| R12 | `docs/aether/frames/v1a_0418_battlepass.jpg` | Two reward rows (FREE over PREMIUM), tier columns, SKIP and +1 TIER and +10 TIERS and MAX TIERS buttons, GET PREMIUM with a gift button, an exclusive skin as the finale |
| R13 | `docs/aether/frames/v1a_0257_shop.jpg` | Two wide cards per row. "Open to receive one random reward." BUY with a Robux price, an ODDS button, a gift button. Sections SKIN CRATES and CONSUMABLES with a NEW tag |
| R14 | `docs/aether/frames/v1b_0608_dreamite_shop.jpg` | A second shop for an earned currency: two cards (a crate for 500, an emote for 5,000), an "owned" count and "x1" on each card, the balance in the header |
| R15 | `docs/aether/frames/v1a_0259_gift_popup.jpg` | Gifting needs a ticket bought with Robux, a player list and a username field for offline players |
| R16 | `docs/ideas.md` | Parked ideas this spec adopts: welcome back gift through `inbox`, a daily first win reward (as a daily Order), matchmaking by clan level or a soft cap (the soft cap). Others stay parked |

### Roblox platform docs

| Id | Source | What it informed |
|---|---|---|
| R17 | Developer products guide. https://create.roblox.com/docs/production/monetization/developer-products | One `ProcessReceipt` callback, set once by one server script. Grant, then return `PurchaseGranted`. Return `NotProcessedYet` when the player is not in the server or the grant fails. "Do not use the PromptProductPurchaseFinished event to process purchases." Prompt from a LocalScript. Read prices on the client so players see their own price. A product must be Listed and have a correct handler to be sold outside the game. Roblox flags products whose handler looks wrong |
| R18 | MarketplaceService reference. https://create.roblox.com/docs/reference/engine/classes/MarketplaceService | Receipt fields: `PurchaseId`, `PlayerId`, `ProductId`, `PlaceIdWherePurchased`, `CurrencySpent`, `CurrencyType`, `ProductPurchaseChannel`. "The user must be on the server for the ProcessReceipt callback to be invoked." No timed retry: it is called again when the user buys another product or rejoins. A yielding callback has no timeout. Pending receipts arrive in no fixed order. "Unresolved developer product purchases are not removed or refunded after the escrow period expires." The sample keys a record on `PurchaseId` and notes a duplicate grant is still possible if the grant succeeds and the record fails, and that cross-server duplicates need session locking. `BindReceiptHandler` is a newer path and takes precedence when bound. `GetProductInfo` is deprecated for `GetProductInfoAsync`. `UserOwnsGamePassAsync` results are cached. `PromptGamePassPurchaseFinished` on the server updates that cache |
| R19 | Game passes guide. https://create.roblox.com/docs/production/monetization/game-passes | A pass is "a one-time Robux fee to access special privileges". Repeat purchases belong in developer products. "You must manually assign pass privileges." "Call UserOwnsGamePassAsync every time access matters, such as on join, on spawn, and when the benefit is used." "Pass ownership can end at any time, such as when a trial ends, a purchase is refunded." Do not grant permanent currency or data store unlocks from a pass check. Pass icon up to 512 x 512 |
| R20 | Paid random items policy. https://create.roblox.com/docs/production/monetization/paid-random-items | Covers random items bought with Robux or "with paid in-game currency". Then: every outcome with numerical odds as percentages that total exactly 100%, shown before the spend. Odds boosters must be explained before purchase. For a user with `ArePaidRandomItemsRestricted`, the creator must pick a treatment: a free earnable path, a fixed order, direct purchase, hide it, block the purchase with a message, or move the user away. Restricted users may not trade paid items. Randomized rewards earned with no Robux or paid currency need no odds |
| R21 | PolicyService reference. https://create.roblox.com/docs/reference/engine/classes/PolicyService | `GetPolicyInfoForPlayerAsync` yields, use `pcall`. Fields include `ArePaidRandomItemsRestricted`, `IsPaidItemTradingAllowed`, `IsEligibleToPurchaseCommerceProduct`, `IsEligibleToPurchaseSubscription`. Errors after more than 100 calls in flight |
| R22 | Content maturity. https://create.roblox.com/docs/production/promotion/content-maturity | Labels Minimal, Mild, Moderate, Restricted. Minimal and Mild are open to the youngest tiers, Moderate to ages 9 to 15 and 16+. A game with no ratings is restricted for everyone. The questionnaire has an app type part, IARC questions and Roblox questions. Answer for "the most mature or extreme content players can encounter". Redo it when an update changes an answer. Playable gambling is banned. The gambling category "does not apply to paid random items", which are declared under digital purchases. "Free-form user creation" is 16+ only |
| R23 | Publishing guide. https://create.roblox.com/docs/production/publishing/publish-experiences-and-places | New games are private. Release steps. A game released after answering "no age-restricted content" with no full questionnaire gets "Content May Vary" and reaches only age-checked 16+. To reach all ages: verified account, 2FA, a subscription for 2 months or a one-time refundable 1,000 Robux fee, a full questionnaire with a Minimal, Mild or Moderate rating, and passing the evaluation for the younger tiers. Place size limit 100 MB. Up to 5 releases a day |
| R24 | Thumbnails. https://create.roblox.com/docs/production/publishing/thumbnails | 16:9, ideally 1920 x 1080. Up to 10 images or videos. Images are free. 2 to 5 active thumbnails turn on home page personalization. Videos must be real gameplay, 3 uploads a month. No heavy bloodshed, no violent contact, no horrifying characters. Keep text off the bottom edge |
| R25 | Icons. https://create.roblox.com/docs/production/publishing/experience-icons | Square, at least 512 x 512. Shown as small as about 150 x 150. One per locale. Same content rules as thumbnails |
| R26 | OrderedDataStore reference. https://create.roblox.com/docs/reference/engine/classes/OrderedDataStore | Values must be integers. `GetSortedAsync(ascending, pagesize, minValue, maxValue)`, page size default 50, max 100. No versioning, no metadata, no `userIds` argument |
| R27 | Data store limits. https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits | Ordered stores, per server per minute: read `60 + players x 40`, write `30 + players x 5`, list (`GetSortedAsync`) `5 + players x 2`. Per experience: list `300 + users x 2`. Queues hold 30 requests. Key names 50 characters |
| R28 | AnalyticsService reference. https://create.roblox.com/docs/reference/engine/classes/AnalyticsService | `LogOnboardingFunnelStepEvent`, `LogFunnelStepEvent` (session id for recurring funnels, repeated steps ignored), `LogEconomyEvent`, `LogProgressionEvent`, `LogCustomEvent`. Limits per experience: 10 funnels, 100 steps, 5 currency types, 20 transaction types, 100 item SKUs, 8,000 custom field combinations |
| R29 | Player reference (first 100,000 characters read). https://create.roblox.com/docs/reference/engine/classes/Player | `IsFriendsWithAsync` yields and caches. `GetJoinData().ReferredByPlayerId` is the inviter: "Use this data to identify the referrer and trigger reward logic." The same page warns join data is sent by the client and "can still potentially be abused by an exploiter" |
| R30 | SocialService reference. https://create.roblox.com/docs/reference/engine/classes/SocialService | `CanSendGameInviteAsync` before `PromptGameInvite`. `PromptLinkSharingAsync` is server only and carries `LaunchData` |
| R31 | BadgeService reference. https://create.roblox.com/docs/reference/engine/classes/BadgeService | `AwardBadgeAsync(userId, badgeId)` is server only, `50 + 35 x users` per minute, the player must be present and must not own it. `AwardBadge` is deprecated |

### Other games

| Id | Game and page | Facts used |
|---|---|---|
| R32 | Anime Last Stand, daily rewards. https://www.ginx.tv/en/?p=60710 | 7-day cycle: 50, 75, 100 gems, 50 EXP, 125, 150 gems, 100 EXP. Reset seen at 01:00 UTC. A missed day resets the streak to Day 1 |
| R33 | Tower Defense Simulator wiki, Quests (search summary, **unverified**). https://tds.fandom.com/wiki/Features | "There are four daily quests and two weekly quests." Rewards are coins, EXP, gems and skin crates |
| R34 | Anime Vanguards guides (search summaries, **unverified**). https://allthings.how/anime-vanguards-how-to-max-the-meliodas-battle-pass-fast/ and https://www.sportskeeda.com/roblox-news/anime-vanguards-neon-chrome-battle-pass-all-rewards-premium-price | Daily quests give about 150 gems, weekly about 500, against 50 gems a summon. Quests reset whether or not you log in. Seasons have free and premium tracks of 25 to 50 levels. A VIP pass gives a summon discount and +10% XP. Leaderboards pay rewards |
| R35 | All Star Tower Defense, passes (search summary, **unverified**). https://sportskeeda.com/roblox-news/exploring-gamepasses-roblox-all-star-tower-defense | A VIP pass that doubles the daily prize |
| R36 | Bloons TD 6, co-op (search summaries of https://www.bloonswiki.com/Co-op_(BTD6) and https://bloons.fandom.com/wiki/Co-Op_Mode_(BTD6). The first page refused direct reading. **unverified**) | One wiki says Monkey Knowledge "upgrades apply to all players, even to those who have not unlocked them yet, if at least one player has them unlocked". The other says only one instance of a shared upgrade is used. Both describe a veteran's permanent upgrades lifting the whole team |
| R37 | Clash Royale, Global Tournaments. https://support.clashroyale.com/hc/en-us/articles/49484915041435-Global-Tournaments (search summary) | "All cards and towers are capped at level 11 to keep things even." Levels above the cap are reduced to it. Levels below it are unchanged |
| R38 | Cookie Clicker, Ascension. https://cookieclicker.wiki.gg/wiki/Ascension | A reset that keeps prestige levels and the upgrades bought with the prestige currency. The currency comes from all-time progress. Kept upgrades are economy and quality of life |
| R39 | DevForum threads on global leaderboards (search summaries, **unverified**). https://devforum.roblox.com/t/global-leaderboard-review-question/4821316 and https://devforum.roblox.com/t/ordered-data-stores-advice/1617963 | One ordered store per board. Keep only the top few hundred. Filter banned players while paging. `SetAsync` from two servers can overwrite a newer value |
| R40 | DevForum threads on Studio test purchases (search summaries, **unverified**, reports disagree). https://devforum.roblox.com/t/marketplaceserviceprocessreceipt-is-not-called-in-team-test/3983692 | Studio shows "This is a test purchase; your account will not be charged". `CurrencySpent` may be 0. Several reports say `ProcessReceipt` does not fire in Team Test |
| R41 | ProfileStore, developer products page (search summary, **unverified**). https://madstudioroblox.github.io/ProfileStore/devproducts | Keep the purchase ids inside the player's profile so the grant and the record are saved by one write |

### Gaps

- The Roblox pages were read through a summariser. The builder checks every API name in Studio in slice S2 before relying on it: `ProcessReceipt`, `BindReceiptHandler`, `GetProductInfoAsync`, `UserOwnsGamePassAsync`, `AnalyticsService` method names, `AwardBadgeAsync`.
- The audience tiers in [R22, R23] are new and were read once. The owner should read both pages before the release. "13+" in the interview [R3] is our tone, not a Roblox label.
- `UserService:GetUserInfosByUserIdsAsync` (display names for a list of ids) and `Players:GetFriendsAsync` were not read today. Both sit behind `Services.Social`, so a change costs one file.
- Tower Defense Simulator and Bloons wikis refuse automated reading, as in earlier specs. R33 and R36 shaped choices and set no number.
- No Roblox tower defense with a published co-op fairness rule for permanent upgrades was found. The rule in section 5 joins two known shapes [R36, R37] and is ours.
- Studio test purchases [R40] were not tried. All acceptance tests use the mock store and the mock market. A real test purchase waits for the owner (section 17).
- No footage of Aether's daily gift, leaderboards or a boost in use. Those flows are ours.

---

## 2. Names

All names are ours. None repeats an Aether string [R7 7.4.5].

| Thing | Name | Note |
|---|---|---|
| Permanent upgrades | Training | the TRAINING tab [R7 4.10] |
| One level of a Training track | rank | "Rank 12". Not "level" [R4 7.4] |
| Training that acts in a match | Field Training | three tracks |
| Training that acts on rewards | Hold Training | three tracks |
| The cap on Field Training per difficulty | ceiling | "Ceiling 10 on Normal" |
| The team's shared Field Training | War Banner | "banner" in code |
| Prestige | Renew the Oath | button text from [R7 4.10] |
| Times renewed | Oaths | `clan.prestige` |
| Prestige currency | Oath Marks | `clan.marks` |
| Upgrades bought with Oath Marks | Oath Arts | kept forever |
| Quests | Orders | "CLAN ORDERS" tracker [R7 4.5] |
| One-time milestone list | Clan Path | tab from [R7 4.9] |
| Daily reward | Gift | 7 stamps |
| Leaderboards | Ranks | tabs FRIENDS, SERVER, WORLD |
| Weekly score | Honor | |
| All-time score | Renown | total clan XP |
| Shop | Market | tabs PASSES, BOOSTS, LOOKS |
| Cosmetics | looks | crest, title, scarf dye, deploy mark |
| Boosts | War Drum, Forge Wind, Fortune Bell | |
| VIP pass | Clan Patron | |
| The in-match log of social events | team feed | |

Ids are lower case with underscores. A product is named by a **key** (`drum_1`), never by its Roblox id, in every file except `Products.luau`.

---

## 3. Clan Level

### 3.1 Curve

Unchanged from M4 [R4 7.3]. No cap.

| Item | Value |
|---|---|
| XP from level L to L + 1 | `150 + 50 x (L - 1)` |
| Total XP to reach level L | `100 x (L - 1) + 25 x (L - 1) x L` |
| XP sources | matches [R6 7.4], Orders bonuses (7.5), nothing else |

| Level | Total XP | Normal wins on map 1 alone | Opens |
|---|---|---|---|
| 2 | 150 | 2 | Daily Orders |
| 3 | 350 | 4 | Training (2 tracks), clan name |
| 5 | 900 | 9 | Ranks |
| 8 | 2,100 | 21 | all 6 Training tracks |
| 10 | 3,150 | 32 | |
| 15 | 6,650 | 67 | |
| 20 | 11,400 | 114 | Renew the Oath |
| 30 | 24,650 | | |
| 50 | 66,150 | | |

Real play is faster than the "Normal wins" column: later maps and difficulties pay up to 3.4 times more clan XP [R6 7.4], and Orders add about 30 a day. Level 20 lands near 60 to 70 wins, which is when M6 expects a Master squad [R6 11.5].

### 3.2 What each level pays

Every level up pays koban at once: `min(600, 100 + 20 x L)` where L is the level reached. Level 2 pays 140. Level 25 and above pay 600. The sum from level 2 to level 20 is 6,080 koban.

Why: a level that pays nothing is a number. A flat payout scales badly, a rising one with a cap stays a treat. This also gives a renewed clan (section 6) its payouts again.

### 3.3 Unlock table

`src/shared/Clan.luau`. When a level is reached the server writes `clan.unlocks[unlockId] = true`. Unlocks are stored, not derived, so Renew the Oath can drop the level without closing a screen (section 6).

| Level | Unlock id | Opens |
|---|---|---|
| 1 | `hall`, `gift`, `market` | Clan (HALL tab), Orders (GIFT tab), Market |
| 2 | `orders_daily` | DAILY tab, 3 Orders a day, the lobby tracker, the Clan Path tab |
| 3 | `train_1` | TRAINING tab with Sharper Steel and Full Purse |
| 3 | `clan_name` | the clan name picker (9.4) |
| 4 | `orders_weekly` | WEEKLY tab |
| 5 | `ranks` | RANKS tab |
| 5 | `look_crest_pines` | crest "Twin Pines" |
| 6 | `train_2` | Stout Gates and Quick Study |
| 7 | `reroll` | 1 free Order reroll a day |
| 8 | `train_3` | War Chest and Iron Tithe |
| 10 | `look_dye_indigo`, `look_title_gatekeeper` | scarf dye "Indigo", title "Gatekeeper" |
| 12 | `look_mark_inkring` | deploy mark "Ink Ring" |
| 15 | `look_crest_crow`, `look_title_warden` | crest "Crow in Flight", title "Warden" |
| 20 | `oath` | Renew the Oath |
| 20 | `look_crest_oath` | crest "Oathkeeper" |
| 25, 30, 40, 50 | `look_title_25` ... `look_title_50` | titles "Elder", "Shadow Elder", "Mountain Shadow", "Legend of the Hold" |

- Nothing in this table is power in a match. Maps unlock by wins [R2 M6-13]. Squad slot 5 is open to all [R2 M5-11]. Those rules stand. The draft lines "Lv 8 Squad slot 5, Lv 10 Map, Lv 12 Forge tier 2" in [R7 4.10] were placeholders and are replaced by this table.
- Level gates are a genre norm: Tower Defense Simulator ties some towers to account level (M5 spec, its R18) [R5]. Ours ties screens and looks, never units.
- Belt tiles ORDERS, CLAN and MARKET show from level 1, because each has a tab open at level 1. A locked tab shows a Lock mark and "Clan Level 3" [R7 7.4.4]. No "coming soon" tile [R7 4.5].
- The NEXT UNLOCKS list on HALL [R7 4.10] shows the next three rows of this table.
- An existing player from M4 to M6 gets every unlock at or below their level on first load after M7 (a reconcile step in `Clan.sync`, not a migration). No stipend is back-paid.

---

## 4. Training

### 4.1 Tracks

`src/shared/Training.luau`. Six tracks. Every rank is worth 1% of something. Ranks have no cap [R3].

| Id | Name | Group | Each rank | Opens at clan level |
|---|---|---|---|---|
| `steel` | Sharper Steel | Field | +1% damage for every ninja | 3 |
| `purse` | Full Purse | Hold | +1% koban from matches | 3 |
| `gates` | Stout Gates | Field | +1% max HP for every gate | 6 |
| `study` | Quick Study | Hold | +1% unit XP from matches | 6 |
| `chest` | War Chest | Field | +1% start coins, rounded to the nearest 5 | 8 |
| `tithe` | Iron Tithe | Hold | +1% Iron Sand from matches | 8 |

- **Field** tracks change the match. They pass through the ceiling and the War Banner (section 5).
- **Hold** tracks change only the buyer's own rewards. They are personal and have no ceiling, because they touch nobody else.
- Damage is additive in M6's power formula [R6 9.3]: `power = 1 + 0.02 x (Level - 1) + 0.04 x stars + gear + 0.01 x steel`. Additive keeps a deep rank from multiplying with a maxed ninja.
- No track changes range, cooldown, prices, field limits, shrine HP or squad size. Same reasons as M4 and M6: those move where a ninja stands and what a player learned [R4 7.2, R6].
- Clan XP has no Training track. Clan Level is the pace of the whole meta.

### 4.2 Cost

Koban only. `cost(r) = round10(base x 1.10 ^ r x thrift)` to go from rank `r` to `r + 1`. `round10(x) = floor(x / 10 + 0.5) x 10`. `thrift` is 1 minus the Oath Art discount (6.4).

| Group | `base` |
|---|---|
| Field | 300 |
| Hold | 200 |

| Field rank bought | Cost | Total so far (about) |
|---|---|---|
| 1 | 300 | 300 |
| 5 | 440 | 1,830 |
| 10 | 710 | 4,780 |
| 25 | 2,950 | 29,500 |
| 50 | 32,020 | 349,000 |
| 75 | about 346,900 | 3.8 million |

Why this shape: the effect is linear and the cost is geometric, so "uncapped" [R3] has a soft end without a hard wall. Rank 10 costs about 8 Normal wins. Rank 25 costs about 20 Nightfall wins. Koban had no sink after the collection filled [R5 10.4]. This is the sink.

One purchase buys one rank. There is no "buy 10" and no refund.

---

## 5. The fairness rule

The interview left this open: uncapped upgrades against fairness between new and veteran players, with two proposals, matchmaking by clan level or a soft cap per difficulty [R3].

### 5.1 The rule

**F1. Ceiling.** Each difficulty counts Field Training only up to a ceiling.

| Difficulty | Ceiling (ranks counted per Field track) |
|---|---|
| Normal | 10 |
| Hard | 25 |
| Nightfall | none |

**F2. War Banner.** In a match, every player uses the same Field ranks: for each Field track, the highest rank any teammate owns, then the ceiling.

`banner[track] = min(ceiling[difficulty], max over the team of upgrades[track])`

**F3. Snapshot.** The banner is fixed when the match server has loaded every arriving profile, before the start vote. It does not change if a player leaves.

**F4. Nothing else is shared or capped.** Level, stars and gear stay personal [R4, R5, R6]. They are bounded at x1.83 [R6 11.5].

**F5. No matchmaking by clan level.** Parties form from friends and from whoever stands at a gate [R4]. A rule that splits a veteran from a new friend is worse than any power gap.

### 5.2 Why

| Problem | What solves it |
|---|---|
| A veteran makes Normal trivial for a friend's first matches | F1. On Normal at most +10% damage counts. M2 tuned Normal with 20% to spare [R6 11.5], so Normal stays a game |
| A new player feels useless beside a veteran | F2. Their ninjas hit with the veteran's Field ranks. Kill coins are already split evenly by team size, whoever lands the hit [R2 M2-5]. Koban and XP come from waves cleared, the same for all [R4 7.1] |
| Veterans get nothing for deep ranks | Nightfall has no ceiling. It is the summit [R6 11.5]. Deep ranks also make a veteran the teammate everyone wants |
| Friends want to play together | F5 |
| The rule must be explainable on a phone | one line on the Mission screen: "War Banner: Steel 10, Gates 10, Chest 8. Ceiling 10 on Normal." |

Grounding: a cap that lowers high levels and leaves low ones alone is Clash Royale's tournament standard [R37]. Sharing a veteran's permanent upgrades with the whole team is how Bloons TD 6 co-op treats Monkey Knowledge [R36]. The interview's own second proposal is the soft cap [R3].

### 5.3 Effect on M6's balance

| Cell [R6 11.5] | Before | With the banner at the ceiling |
|---|---|---|
| Normal, any map, S0 | `P` 1.00 | 1.10 at most. Still inside "wins with clean play" to "comfortable" |
| Hard, S2 | `P` 1.34 | up to about 1.60, once a player has spent near 29,500 koban on Steel. By then they are S3 anyway |
| Nightfall, S3 | `E / P` 1.43, "not yet" | Steel 25 gives `P` near 1.90 and `E / P` 1.22. Training is the dial that closes the S3 to S4 gap M6 flagged [R6 11.7] |
| Nightfall, deep ranks | | becomes easy in the long tail. That is what "uncapped" buys |

Guard rail: with every `upgrades` value at 0, every M2 to M6 check passes unchanged (test RG1).

### 5.4 Where it applies in code

| Value | Where | Formula |
|---|---|---|
| Ninja damage | `Match/Towers` power factor | `+ 0.01 x banner.steel`, for every placed unit of every player |
| Gate max HP | `Match/Gates` at match setup | `x (1 + 0.01 x banner.gates)`, after M2's team scale [R2 M2-6] |
| Start coins | `Match/Economy` at match setup | `round5(START_COINS x (1 + 0.01 x banner.chest))` for every player |

`Match/Banner.luau` computes the banner once and sets match attributes `BannerSteel`, `BannerGates`, `BannerChest`, `BannerFrom` (the display names that supplied each maximum) and `BannerCeiling`. The client reads them. It sends nothing.

Shown: on the Mission screen as one row of three seals with numbers and the ceiling line. In the match under Settings, TEAM [R7 4.12]. On the team feed at match start (section 11).

---

## 6. Renew the Oath

### 6.1 Rules

| Item | Value |
|---|---|
| Opens | Clan Level 20 (`clan.unlocks.oath`) |
| Needs | Clan Level 20 or more now. Scene is Lobby. Not in a party that is departing |
| Resets | `clan.level` to 1, `clan.xp` to 0. Every Training rank, less what Lasting Memory keeps (6.4) |
| Keeps | everything else: koban, ninjas, Levels, stars, gear, materials, map and difficulty unlocks, `clan.unlocks`, `clan.totalXp`, Oath Arts, looks, passes, boosts, Orders, Ranks scores |
| Pays | Oath Marks: `5 + (L - 20)` where L is the clan level at the moment of renewal. `clan.prestige + 1` |
| Oath bonus | each Oath gives +2% koban from matches, forever, up to +20% at 10 Oaths |
| Look | the crest gains one ring per Oath, up to 5. The clan plate shows "Oaths 3" |

- Koban is kept. Koban is also the recruit and forge currency, and wiping a wallet punishes the wrong thing. The sting of a renewal is that Training must be bought again.
- Level stipends (3.2) are paid again on the way back up. Unlock looks are not granted twice.
- Waiting past level 20 pays one more Mark per level. A player picks their own moment.
- The shape (reset the run, keep a currency earned from long-term progress, spend it on kept upgrades that are economy and comfort) is the standard one [R38].

### 6.2 What it is not

Renewing never raises power in a match directly. Oath Arts are discounts, comfort and looks. The War Banner and the ceilings do not read `clan.prestige`.

### 6.3 Confirm dialog

Two taps, no hold [R7 4.10]. The dialog lists, from live data:

```
RENEW THE OATH?
You give up     Clan Level 23  >  1
                Sharper Steel 18  >  3      (Lasting Memory keeps 3)
                Full Purse 9  >  1
                ...
You keep        koban, ninjas, gear, maps, looks, Orders
You gain        8 Oath Marks.  Oaths 2  >  3.  Koban bonus +4%  >  +6%
                         [ NOT NOW ]   [ RENEW ]
```

### 6.4 Oath Arts

`src/shared/Oath.luau`. Stored in `upgrades` under ids the data module marks `kept = true` [R4 6.8]. Bought with Oath Marks on the HALL tab, under the crest.

| Id | Name | Each rank | Max | Mark cost per rank |
|---|---|---|---|---|
| `art_thrift` | Thrift | Training costs -4% | 5 | 3, 5, 8, 12, 17 |
| `art_memory` | Lasting Memory | keeps 10% of each Training rank through a renewal, rounded down | 5 | 4, 6, 9, 13, 18 |
| `art_lore` | Clan Lore | +5% clan XP from matches | 5 | 3, 5, 8, 12, 17 |
| `art_gift` | Open Hand | +10% koban from the daily Gift | 5 | 2, 3, 4, 5, 6 |
| `art_order` | Fourth Order | a fourth daily Order slot | 1 | 10 |

All five together cost 170 Marks. A first renewal at level 20 pays 5. That is the long tail.

---

## 7. Gift and Orders

### 7.1 Clock

| Item | Value | Why |
|---|---|---|
| Day | `floor(t / 86400)` with the server clock, UTC | schema rule 10 [R4]. The Calling Scrolls already turn at 00:00 UTC [R5 6.3]. One reset for everything |
| Week | `floor((day + 3) / 7)`. Weeks start Monday 00:00 UTC | day 0 was a Thursday |
| Source | `Services.Clock` only | the client clock is never read. Tests use `clock` and `day` hooks |
| Roll | lazy. `Quests.roll(profile, now)` runs on load and before every read, bump or claim | no timer per player. A match that crosses midnight just counts toward the new day |

Quests reset whether or not the player logs in [R34].

### 7.2 Daily Gift

Seven stamps [R7 4.9]. One claim per UTC day.

| Stamp | Gift |
|---|---|
| 1 | 100 koban |
| 2 | 20 Iron Sand |
| 3 | 150 koban |
| 4 | 2 horns of the element of today's Calling Scroll |
| 5 | 200 koban |
| 6 | 40 Iron Sand |
| 7 | 400 koban and 1 War Drum |

A full strip is 850 koban, 60 Iron Sand, 2 horns and a War Drum. That is about one and a half Normal wins [R4 7.1].

| Rule | Detail |
|---|---|
| Fields | `quests.gift = { day, streak, claimedDay }` [R4 6.8]. `day` is stamps claimed in this strip, 0 to 6. `claimedDay` is the UTC day of the last claim. `streak` is days claimed in a row |
| Can claim | `claimedDay < today` |
| On claim | grant stamp `day + 1`. `day = (day + 1) % 7`. `streak = streak + 1` if `today - claimedDay == 1`, else 1. `claimedDay = today` |
| **A missed day does not reset the strip** | the strip only moves forward. A miss costs the streak number, nothing else |
| Streak | shown as "streak 3 days" [R7 4.9]. It feeds two Clan Path rows (7 and 30). It pays nothing by itself |
| After claiming | the button reads "NEXT IN 09:14:05" from `endsAt` sent by the server [R7 4.9] |
| Open Hand | koban stamps x `(1 + 0.10 x art_gift)` |

Why not reset on a miss: the common pattern sends a player back to Day 1 [R32]. For a 13+ game [R3] a loss-driven streak is pressure we do not want. The strip is a welcome, not a leash. Open question 5.

### 7.3 Daily Orders

Three a day, four with the Fourth Order art. Tower Defense Simulator runs four daily and two weekly [R33]. Aether runs four dailies plus "complete all daily" [R10].

Pool, `src/shared/Orders.luau`:

| Id | Text | Need | Reward | Group | Shown only if |
|---|---|---|---|---|---|
| `d_win` | Win a mission | 1 | 150 koban | win | |
| `d_waves` | Clear 20 waves | 20 | 120 koban | play | |
| `d_slay` | Slay 150 oni with your team | 150 | 100 koban | play | |
| `d_element` | Win with a <element> ninja on the field | 1 | 150 koban | win | element = today's scroll. You own a ninja of it |
| `d_lord` | Defeat 2 oni lords | 2 | 80 koban, 1 horn of today's element | boss | |
| `d_gate` | Fortify gates 3 times | 3 | 100 koban, 10 Iron Sand | gate | |
| `d_team` | Finish a mission with a teammate | 1 | 150 koban | social | |
| `d_call` | Call 2 ninjas | 2 | 100 koban | lobby | |
| `d_forge` | Craft or temper once | 1 | 60 koban, 20 Iron Sand | lobby | `flags.forgeSeen` |
| `d_hard` | Win on Hard or Nightfall | 1 | 200 koban | win | any Hard unlocked |
| `d_new_map` | Win on Bamboo Marsh or Ember Pass | 1 | 180 koban | win | map 2 unlocked |

| Rule | Detail |
|---|---|
| Pick | `Random.new(userId + day x 7919)`. Draw from the rows the player qualifies for, at most one per group. The same player gets the same list on every server |
| Stored | `quests.daily = { day, list }`, list rows `{ id, n, done, claimed }` [R4 6.8]. New fields `rerolls` (used today) and `bonus` (claimed today), default 0 and false |
| All done | when every Order of the day is claimed: a bonus row pays 150 koban and 30 clan XP |
| A day's worth | about 370 koban from three Orders plus the bonus: about 520 koban and 30 clan XP. Just under one Normal win. Anime Vanguards' dailies are worth about 3 summons [R34]. Ours are worth about 5 calls [R5] |
| Reroll | swaps one Order that is not done for the next draw from `Random.new(userId + day x 7919 + rerollIndex x 104729)`, skipping ids already in the list. Free rerolls per day: 1 from clan level 7, +1 for a Clan Patron. Nothing sells more |
| Unclaimed at the roll | a done, unclaimed Order is paid into `inbox` with kind `order`, then the list is replaced. Nothing a player earned is lost |
| `d_call` | pays back half of what two calls cost. It cannot loop koban [R5] |

### 7.4 Weekly Orders

Three a week from clan level 4. Same pick rule with the week number.

| Id | Text | Need | Reward | Shown only if |
|---|---|---|---|---|
| `w_wins` | Win 10 missions | 10 | 600 koban | |
| `w_waves` | Clear 150 waves | 150 | 500 koban | |
| `w_daily` | Claim 12 daily Orders | 12 | 300 koban, 1 War Drum | |
| `w_lords` | Defeat 10 oni lords | 10 | 4 horns, one of each element | |
| `w_team` | Finish 3 missions with a teammate | 3 | 500 koban | |
| `w_temper` | Temper gear 3 times | 3 | 60 Iron Sand | `flags.forgeSeen` |
| `w_hard` | Win 3 times on Hard or Nightfall | 3 | 400 koban, 2 horns of today's element | any Hard unlocked |

All three claimed: 500 koban, 100 clan XP and 1 Forge Wind. A week is worth about 2,000 koban. No weekly reroll.

### 7.5 Clan Path

One-time milestones, `quests.story[id] = { n, claimed }` [R4 6.8]. Aether's GUIDE tab plays this role with five rows [R10, R11]. Ours is longer and hands out most of the free looks.

| Id | Text | Reward |
|---|---|---|
| `p_first_win` | Win your first mission | 200 koban |
| `p_call` | Call a ninja | 100 koban |
| `p_squad` | Put a new ninja in your squad | 100 koban |
| `p_map1` | Win on Crow Pine Pass | title "Pass Keeper" |
| `p_map2` | Win on Bamboo Marsh | 300 koban, scarf dye "Reed" |
| `p_map3` | Win on Ember Pass | 400 koban, scarf dye "Cinder" |
| `p_forge` | Craft a piece of gear | 40 Iron Sand |
| `p_team` | Win a mission with a teammate | 200 koban, title "Comrade" |
| `p_hard` | Win on Hard | 400 koban, deploy mark "Brush Stroke" |
| `p_night` | Win on Nightfall | 600 koban, crest "New Moon" |
| `p_train` | Buy 5 Training ranks | 300 koban |
| `p_star` | Raise a ninja to 3 stars | 1 Fortune Bell |
| `p_gift7` | Reach a 7-day Gift streak | 1 War Drum, title "Faithful" |
| `p_gift30` | Reach a 30-day Gift streak | crest "Thirty Dawns" |
| `p_summit` | Win on Ember Pass, Nightfall | crest "Summit", title "Nightwalker" |
| `p_oath` | Renew the Oath | deploy mark "Oath Seal" |
| `p_thanks` | Be thanked 10 times in the team feed | title "Benefactor" |
| `p_recruiter` | Bring in 3 new clan members (9.3) | title "Recruiter" |

Rows whose condition is already true on first load after M7 are marked done, unclaimed. The player still gets to tap CLAIM.

### 7.6 How progress is counted

No client ever reports progress. `Core/Quests.bump(player, event, n, ctx)` is called by server code only.

| Event | Fired from | Feeds |
|---|---|---|
| `match_end` with `{ won, wavesCleared, mapId, difficultyId, teamSize, placedElements, lordsKilled, slainTeam, fortifies }` | the reward grant [R4 7.5], inside the same `matchId` guard, same frame | `d_win`, `d_waves`, `d_slay`, `d_element`, `d_lord`, `d_gate`, `d_team`, `d_hard`, `d_new_map`, all weekly rows, Clan Path |
| `call` | `Lobby/Recruit` after a call is applied [R5 11.2] | `d_call`, `p_call` |
| `craft`, `temper` | `Lobby/Forge` | `d_forge`, `w_temper`, `p_forge` |
| `squad_new` | `LoadoutSet` when a non-starter enters | `p_squad` |
| `order_claim` | this module | `w_daily` |
| `gift_claim`, `train_buy`, `oath`, `thanked`, `referral` | their handlers | Clan Path |

- `slainTeam` counts every oni the team killed. `fortifies` counts the player's own pad payments. `placedElements` is the set of elements the player placed at least once.
- `d_team` and `w_team` need `teamSize >= 2` at match end and at least one ninja placed by the player.
- A player who leaves early gets `match_end` with `won = false`, as M4 pays the loss rate on leave [R4 7.1].
- Because `bump` runs inside the reward grant's guard, a repeated grant cannot count twice.

### 7.7 Claiming

Rewards go through one function, `Rewards.grant(profile, bundle, source)`, used by Gift, Orders, Clan Path, level stipends and the inbox. A bundle is `{ koban, clanXp, mats = { [id] = n }, boosts = { [id] = n }, looks = { id, ... } }`. It writes in one frame with no yield, then queues a checkpoint save and a `ProfileSync` [R4 6.4].

Claim motion on the client: coins fly to the pill and the pill counts up, under 0.8 s [R7 4.9]. Aether has none of this [R10].

### 7.8 Inbox

`inbox` holds things kept for the player: Orders that rolled over unclaimed, mail (9.3), the welcome back gift (9.5). Cap 50 [R4 6.8]. It shows as a "KEPT FOR YOU" strip at the top of the GIFT tab, one row per item with CLAIM. An empty inbox shows nothing. When the cap is hit the oldest item is granted automatically, then dropped.

---

## 8. Ranks

### 8.1 Boards

`src/shared/Ranks.luau`. Three boards. Each is one ordered data store [R26, R39].

| Id | Name | Score | Resets | Store name |
|---|---|---|---|---|
| `honor` | Honor | Honor earned this week | Monday 00:00 UTC | `LB_honor_w<week>_v1` |
| `renown` | Renown | `clan.totalXp`, which survives a renewal | never | `LB_renown_v1` |
| `nightwatch` | Night Watch | Nightfall wins, all maps | never | `LB_nightwatch_v1` |

Honor for one win: `difficulty points + map points`.

| | Normal 1 | Hard 2 | Nightfall 3 |
|---|---|---|---|
| Crow Pine Pass +0 | 1 | 2 | 3 |
| Bamboo Marsh +1 | 2 | 3 | 4 |
| Ember Pass +2 | 3 | 4 | 5 |

- A loss pays 0. A win pays the same to every teammate who placed at least one ninja [R4 7.1 "eligible"].
- The weekly store name carries the week number, so nothing ever has to be reset. Last week's store is left alone.
- New field `progress.weekly = { week, honor }`. It rolls lazily like Orders.
- Best-time boards are not built. Time depends on device speed and team size, and invites speed exploits. Ideas.
- Key is `u<UserId>`. Studio uses the prefix `LBS_` so a test never touches a live board [R2 M4-4].

### 8.2 Writing

The profile is the truth. A board is a view of it.

| Rule | Detail |
|---|---|
| Who writes | the server, from values it computed. No remote carries a score |
| Call | `SetAsync(key, value)` with the full value from the profile. Never `IncrementAsync`. A repeated write is harmless, and a board that drifted heals itself |
| When | after the reward grant on the match server. On profile load in the lobby. Only if the value differs from `progress.lb[boardId]` (new field, the last value sent, plus the week for Honor) |
| Rate | at most one write per player per board per 60 s. A pending value is flushed on leave |
| Budget | ordered writes per server per minute are `30 + players x 5` [R27]: 50 on a 4 player match server. A match end is at most 12 writes |
| Failure | logged, retried at the next write. Never blocks rewards, never shows an error |
| Two servers | a newer value from another server can be overwritten for a moment [R39]. The session lock means only one server holds a profile [R4 6.3], and the next write fixes it |

### 8.3 Reading

| Scope | Source | Cost |
|---|---|---|
| WORLD | lobby servers only. `GetSortedAsync(false, 50)` per board, every 120 s, the three boards staggered 40 s apart. The top 50 is cached and served to every client | 1.5 list calls a minute against `5 + players x 2` [R27] |
| SERVER | the live profiles of players in this lobby server. No store call | free |
| FRIENDS | `Services.Social.friends(userId)`, first 30 ids, then one ordered read each. Cached 10 minutes per player | 30 reads against `60 + players x 40` [R27] |

- Match servers never read boards.
- Names and headshots: `Services.Social.names(ids)` once per refresh for the 50 ids. Headshots are Roblox thumbnails loaded on the client [R7 4.10].
- Own row is pinned at the bottom [R7 4.10]. Rank shows 1 to 50, or "50+" with the player's own score.
- A row is `{ rank, userId, name, score, oaths }`. No free text.

### 8.4 Anti-abuse

| Risk | Rule |
|---|---|
| A client sends a score | there is no such remote. `RanksGet` takes a board id and a scope only |
| A match run with dev tools | Studio writes only `LBS_` stores. A match touched by any `Debug` hook, bot or `timeScale` other than 1 is marked `tainted` and writes nothing. Those hooks do not exist outside Studio [R9] |
| Idle teammates collecting Honor | Honor needs a win and at least one ninja placed |
| Impossible values | bounds in `Ranks.luau`. Honor: at most 5 per match and 10,000 a week (2,000 wins). Night Watch: at most `progress.stats.wins`. Renown: must equal `clan.totalXp`. A value past a bound is not written, `flags.lbReview` is set, and `rank_bound` is logged to analytics |
| A cheater on the board | `src/shared/RanksBlock.luau`, a list of user ids. A blocked id is skipped on write, filtered on read, and its key is removed with `RemoveAsync` when that player next loads |
| Paid advantage | boosts and passes change koban, XP and materials only (10.2). Honor and Night Watch read wins. Renown reads clan XP, which War Drum can raise. So Renown is labelled "all-time clan XP" and Honor is the competitive board. Open question 8 |
| Reward farming | boards pay nothing. Open question 9 |

---

## 9. Friend bonus and social touches

### 9.1 Friend bonus

Unchanged: +10% koban per Roblox friend on the team when wave 1 starts, cap +30% [R2 M4-14, R4 7.1]. M7 adds only how it is shown and how it stacks.

- Shown: a team feed line at wave 1 for each player with a friend on the team. The results line stays [R4 10].
- Stacks: additively with the other koban bonuses (10.6). It never multiplies with them.

### 9.2 Thanks

A boost line in the team feed carries a THANKS button for everyone except the buyer. One tap per line per player.

| Rule | Detail |
|---|---|
| Effect | a feed line "Bo thanks Aki". The buyer's `progress.stats.thanked + 1`. Feeds `p_thanks` |
| Pays | nothing else. It is a gesture |
| Text | built on the client from string keys and display names. No typed text anywhere, so nothing needs filtering |

### 9.3 Bringing in friends

Roblox tells the server who invited a joining player [R29]. The same page warns that join data comes from the client and can be forged. So the reward is small, capped, and useless to forge.

| Rule | Detail |
|---|---|
| Recorded | on a profile's first ever session only (`meta.sessions == 1`): `social.referredBy = ReferredByPlayerId` if it is a positive id and not the player's own |
| New member | a welcome item in the inbox: 200 koban |
| Inviter | when the new member wins their first mission, the inviter gets mail: 300 koban and `referral + 1`. At most 5 paid referrals per inviter, ever (`social.referrals`, new field) |
| Mail | a small data store `Mail_v1`, key `User_<id>`, an array of `{ id, kind, payload, t }`, cap 20. Written with `UpdateAsync` |
| Reading mail | on profile load: read the key, add items whose `id` is not in `ledger.mail` (new field, cap 50) to `inbox`, record the ids, checkpoint save, then remove those ids from the key. A crash between the steps repeats them safely |
| Owner use | the same store is how the owner sends a make-good gift to one player later |

Worst case for abuse: five throwaway accounts each win a mission to pay one account 1,500 koban once. That is under three Normal wins.

### 9.4 Clan name

Picked from two word lists, 24 words each, in `src/shared/ClanNames.luau`: "Crow" + "Pine" gives "Crow Pine Clan". Stored as `clan.name = "crow|pine"`.

Why no typed names: free-form user creation raises the audience to 16+ [R22], and typed text needs filtering and moderation. Two lists give 576 names with no risk. Changing it is free.

### 9.5 Small touches

| Touch | Detail |
|---|---|
| Overhead plate in the lobby | crest, Clan Level, title, the Patron seal if owned. M4 shows the level only [R4 7.3] |
| Welcome back | 7 days or more since `meta.lastSeen`: an inbox item with 300 koban and 1 War Drum. Once per absence [R16] |
| Invite | the INVITE button on the Mission screen exists [R4]. M7 adds it to the results screen beside AGAIN, behind `CanSendGameInviteAsync` [R30] |
| Badges | `Services.Badges.award(player, key)`. Keys: `first_win`, `map2`, `map3`, `hard`, `nightfall`, `summit`, `oath`, `full_roster`. Ids are 0 until the owner creates the badges. A key with id 0 does nothing [R31, R2 M3-9] |

---

## 10. Market and monetization scaffolding

### 10.1 What is built and what is not

| Built in M7 | Not built, waits for the owner |
|---|---|
| The catalog as data, with keys, effects and id 0 | real product ids, prices, icons |
| The Market screen and the purchase flow | which candidates go live |
| A receipt handler that is safe to repeat | a real test purchase |
| Pass checks, boosts, looks, team feed | paid koban of any kind (10.9) |
| A mock market so all of it runs in Studio | season pass, gifting |

With every id at 0 a published game shows only the LOOKS tab with koban prices, and the PASSES and BOOSTS tabs are hidden. A card with id 0 is never shown [R7 4.5, R2 M3-9].

### 10.2 Fair-play rules

These are rules for data, checked by a test (FP1 to FP4).

| # | Rule |
|---|---|
| FP1 | Nothing bought with Robux changes a value inside a match: damage, range, cooldown, traits, coins, prices, HP, speed, wave timing, squad size, field limits, placement, votes |
| FP2 | A Robux boost changes rewards only, for the **whole team**, for a **limited time** [R3] |
| FP3 | Every boost that is sold can also be earned by playing (Gift, Orders, Clan Path) |
| FP4 | A Robux product gives koban only as a koban pack behind `Shop.PAID_KOBAN` and its `paidKoban` flag (10.9, MON-1). Koban buys random recruits [R5], and the policy counts "paid in-game currency" [R20] |
| FP5 | No Robux product changes odds, guarantees or the scroll [R20] |
| FP6 | Looks are looks. A paid look has no stat |
| FP7 | Ranks read nothing a boost can inflate, except Renown, which is labelled (8.4) |
| FP8 | A purchase is never lost. A receipt that arrives at a bad moment is banked, not refused (10.5) |
| FP9 | No timers that pressure, no fake discounts, no pop-up offers. The Market opens only when the player opens it |

How FP1 is enforced: every catalog row has an `effects` table, and each effect has a `kind` from a fixed list: `reward_bonus`, `boost_charges`, `look_bundle`, `reroll`, `seal`. `Shop.validate()` fails if any row has another kind, or a `reward_bonus` on a field outside `{ clanXp, unitXp, iron, mapMat }` (plus `koban` only when `PAID_KOBAN` is true). `Match/` never requires `Shop`, `Passes` or `Boosts`, except `Match/Rewards` at match end. A grep proves it.

MON-2 (the owner's passes) overrides FP1, FP4 and FP5 for `luck`, `koban_2x` and `speed_2x` only: `Shop.validate()` allows each new effect kind on its own row and nowhere else. `Match/Speed` requires `Shop` and `Passes`, the one exception to the grep rule. Best times are counted in match seconds, so speed does not improve them.

### 10.3 Candidates

Price is blank on purpose [R2 A2]. "Build" says what M7 builds. The owner picks which go live.

**Game passes** (one-time [R19])

| Key | Name | What it does | Fair-play | Build | Price |
|---|---|---|---|---|---|
| `patron` | Clan Patron | A Patron seal on the plate, overhead and results. Patron's Blessing: when a Patron is on the team, the **whole team** gets +10% clan XP and unit XP (one Patron counts, more do not stack). +1 free Order reroll a day. Looks: crest "Golden Crow", title "Patron", deploy mark "Gold Ring" | ok. Rewards and looks only | yes | |
| `looks_ink` | Ink Master Looks | 4 crests, 3 scarf dyes, 2 deploy marks, 2 titles | ok. Looks | yes | |
| `looks_storm` | Storm Looks | a second bundle of the same size, for a later season | ok. Looks | data only | |
| `luck` | Luck | Epic weight x1.25 and Legendary x1.5 on the holder's calls (`Recruit.LUCK`), guarantees unchanged. Every odds screen shows the holder's real numbers. Hidden and never applied where paid random items are restricted | overrides FP4, FP5 (MON-2) | yes, id 0 | |
| `koban_2x` | 2x Koban | double koban from match rewards (not match cash, not the level stipend). The extra counts as paid koban (10.9). Hidden where paid random items are restricted | overrides FP1, FP4 (MON-2) | yes, id 0 | |
| `speed_2x` | 2x Speed | the match at 2x in waves and breaks. Server held; any holder in the match switches it; everyone sees it; off when the last holder leaves and on a new match | overrides FP1 (MON-2) | yes, id 0 | |
| `presets` | Strategist's Scrolls | 5 squad presets | ok. Comfort. Needs the presets screen M5 left out [R2 M5-19] | no | |
| `swift` | Swift Council | lets the team vote for x1.5 match speed | unclear. It changes the match for everyone. Needs a speed system and a phone test | no | |

**Developer products** (repeatable [R17])

| Key | Name | What it does | Fair-play | Build | Price |
|---|---|---|---|---|---|
| `drum_1`, `drum_3` | War Drum x1, x3 | banks charges. Lit: whole team +50% clan XP and unit XP for 30 minutes | ok | yes | |
| `wind_1`, `wind_3` | Forge Wind x1, x3 | banks charges. Lit: whole team +50% Iron Sand and map material for 30 minutes. Horns are not boosted | ok | yes | |
| `bell_1`, `bell_3` | Fortune Bell x1, x3 | banks charges. Lit: whole team +25% koban for 30 minutes | not sold (A289). The Bell itself exists and is earned free | data only, hidden | |
| `koban_s`, `koban_m`, `koban_l` | Koban pouches | adds koban | sold (MON-1). Makes recruiting a paid random item [R20] | yes, ids 0 | |
| `reroll_5` | Fresh Orders x5 | 5 Order rerolls | ok. Comfort | data only | |

**Looks for koban** (LOOKS tab, earned currency, the koban sink beside Training)

| Slot | What it changes | Count in M7 | Koban each |
|---|---|---|---|
| Crest | the seal design on the clan plate, overhead plate and results | 6 for koban, plus unlock and pass crests | 1,500 |
| Title | a line under the name on the plate and results | 6 for koban | 800 |
| Scarf dye | the accent colour of the scarf on all your ninjas (`units.owned[uid].skin` is left for per-ninja skins later) | 6 for koban | 1,200 |
| Deploy mark | the ink style of the ring under your placed ninjas. Same size and brightness for all, so it never hides range | 3 for koban | 2,000 |

All looks are code-drawn marks and Part recolours [R2 A4, M3-9]. No uploads. A second shop for an earned currency is Aether's Dreamite shop [R14].

**Declined by the fair-play rules.** Listed so the owner sees what was ruled out and why.

| Idea (seen in the genre) | Why not |
|---|---|
| Luck pass [R10] | changes odds for Robux. FP5 [R20] |
| Paid crates with random rewards [R13] | paid gacha. A2 |
| Paid ninjas, bigger squad, higher field limits | FP1 |
| Paid start coins, paid revive, paid shrine heal | FP1. A team revive is still buying the win |
| Tier skips on a paid track [R12] | paying to skip play. Needs a season pass first. Ideas |
| Gift tickets [R15] | a second purchase to give a purchase. Later, if at all |
| Double daily Gift for VIP [R35] | the Gift pays koban. FP4 |

### 10.4 Purchase flow

```
card tap  >  ShopIntent(key)  >  server checks  >  { ok, id, kind }
          >  client calls the Roblox prompt (pass or product)  >  Roblox dialog
          >  product: Roblox calls the receipt handler on the server (10.5)
             pass: PromptGamePassPurchaseFinished on the server (10.7)
          >  server grants, saves, sends ShopGranted(key, bundle)
          >  client: reward toast. Boost cards show the new charge count
```

| Step | Rule |
|---|---|
| Price label | the client reads `GetProductInfoAsync` for each shown card, once per session, so the player sees their own price [R17, R18]. Three pips until it loads [R7 4.11]. The server never needs a price |
| Prompt | called on the client [R17]. The dialog is Roblox's own [R7 4.11] |
| `ShopIntent` | a courtesy check, not a gate. A client can open a prompt without it. So the handler in 10.5 must accept any valid product at any time |
| Waiting | after the dialog closes with a purchase, the card shows pips for up to 30 s. If nothing arrives: "Your purchase is safe. It will arrive shortly." Never an error |
| `PromptProductPurchaseFinished` | used only to stop the pips when the player cancels. Never to grant [R17] |
| In a match | the Market is not on the match HUD. Boosts are lit from the feed chip (10.6). A receipt that arrives in a match is handled the same way |

### 10.5 Receipts

`src/server/Core/Market/Receipts.luau`. One handler for the whole game, set once in `Boot` on every place [R17]. It uses `ProcessReceipt`, the path the docs describe in full [R18]. `BindReceiptHandler` is not used. Open question 3.

The grant and the record of the grant live in the same profile and are saved by the same write, under the session lock [R4 6.3, R18, R41]. That is what makes it safe to repeat.

| # | Step | If it fails |
|---|---|---|
| 1 | Find the player by `PlayerId` in this server | not here: return `NotProcessedYet`. Roblox calls again on their next join [R18] |
| 2 | Wait up to 30 s for the profile to be loaded and the lock held | no profile: `NotProcessedYet` |
| 3 | Look up `ProductId` in `Products` | unknown id: `warn`, log `receipt_unknown`, `NotProcessedYet`. Never guess a grant |
| 4 | If `PurchaseId` is in `shop.receipts` and the save that wrote it has succeeded: return `PurchaseGranted` | |
| 5 | If `PurchaseId` is in `shop.receipts` but not yet saved: go to step 8 | |
| 6 | In one frame, no yield: apply the product's bundle with `Rewards.grant`, append `PurchaseId` to `shop.receipts` (drop the oldest past 100), set `shop.spent = shop.spent + 1` | validator fails: restore the snapshot, `NotProcessedYet`, `warn` [R5 11.2] |
| 7 | Send `ShopGranted` and the feed line. The player has the item now | |
| 8 | Force a save and wait for the result | save fails: `NotProcessedYet`. The item stays in memory. The id in `shop.receipts` stops a second grant in this session |
| 9 | Save succeeded: return `PurchaseGranted` | |

Why each case is safe:

| Case | Result |
|---|---|
| Roblox delivers the same receipt twice | step 4 or 5. One grant |
| The server crashes after step 6, before the save | the grant and the id are lost together. Roblox delivers again on the next join. One grant |
| The save succeeds but the return value is lost | the next delivery hits step 4. One grant |
| The player leaves during step 8 | the release save carries both. Its result decides the return. "The user does not have to be on the server for the result to be recorded" [R18] |
| The receipt arrives on the match server | same handler, same profile. `PlaceIdWherePurchased` is logged only |
| The receipt arrives before the profile | step 2 waits, then defers |
| The session lock is lost during step 8 | `Save` fires `onLost` and never writes [R4 6.3]. `NotProcessedYet`. The new server gets the receipt and grants once |
| Two receipts at once | each runs steps 6 and 7 in its own frame. Order does not matter [R18] |
| A product whose key the build no longer has | step 3. The row stays in `Products` as `retired = true` with its bundle, so old receipts still resolve. Ids are never reused [R4 rule 4] |
| `CurrencySpent` is 0 | Studio test purchases may report 0 [R40]. The handler never reads the amount |

Nothing in the handler depends on the scene, the party, a cap or a policy flag. FP8.

### 10.6 Boosts

`src/shared/Boosts.luau`, `src/server/Core/Boosts.luau`.

| Id | Name | Team effect | Minutes | Sold | Earned from |
|---|---|---|---|---|---|
| `drum` | War Drum | +50% clan XP and unit XP | 30 | yes | Gift stamp 7, `w_daily`, `p_gift7`, welcome back |
| `wind` | Forge Wind | +50% Iron Sand and map material | 30 | yes | weekly all-done bonus |
| `bell` | Fortune Bell | +25% koban | 30 | no (10.9) | `p_star` |

| Rule | Detail |
|---|---|
| Stored | `shop.boosts[id] = { until, charges }` [R4 6.8]. `charges` are banked and never expire. `until` is a server time |
| Buying or earning | adds charges. Nothing starts by itself. A timer never runs while the player is away unless they lit it |
| Lighting | `BoostLight(id)`, in the lobby or in a match. `charges - 1`. `until = max(now, until) + 30 x 60`. Refused if that would put `until` more than 120 minutes ahead |
| One per kind per team | if a teammate's same boost is active, lighting is refused with `ALREADY_LIT` and the charge is kept. Different kinds stack |
| Counts for a match | if it was active for any teammate when wave 1 started **or** when the match ended. A match begun under a boost finishes under it. The server stores the start set and checks again at the end |
| Team-wide | the bonus applies to every player's rewards in that match [R3]. The match server reads each arriving profile's `shop.boosts`, as it reads the squad [R4 7.6] |
| Shown | a seal chip beside the wave counter, 28 du like the omen seals [R6 7.3], with minutes left. On the Mission screen as a row of seals. On results beside each boosted number |
| Bank limit | the Market stops offering a boost at 99 banked. A receipt that arrives anyway is still granted |

Reward formulas, replacing nothing in M6 when every bonus is 0 [R6 7.4]:

| Reward | Formula |
|---|---|
| Koban | `round(base x f x m x (1 + friend + purse + oath + bell))` |
| Clan XP | `round(base x f x m x (1 + drum + patron + lore))` |
| Unit XP | `round(base x f x m x (1 + drum + patron + study))` |
| Iron Sand | `round(base x f x m x (1 + wind + tithe))` |
| Map material | `round(base x f x (1 + wind))` |
| Horns | unchanged |

`friend` is 0 to 0.30. `purse`, `study`, `tithe` are `0.01 x rank`, personal. `oath` is `0.02 x Oaths`, cap 0.20. `lore` is `0.05 x art_lore`. `bell` 0.25, `drum` 0.50, `wind` 0.50, `patron` 0.10 are team-wide. All bonuses add. None multiply each other. `MatchResult` gains `bonus = { friend, purse, oath, bell, drum, patron, lore, study, wind, tithe }` so the results screen can show where a number came from.

### 10.7 Passes

`src/server/Core/Market/Passes.luau`.

| Rule | Detail |
|---|---|
| Check | `Services.Market.ownsPass(userId, passId)` in `pcall`, on join and again at each use that matters: match end (Blessing), Order reroll, equipping a pass look [R19] |
| Cache | `shop.passes[key] = true` is only the last known answer. It is used when the call fails, so a Roblox outage does not strip a Patron. A successful `false` clears it [R19 "ownership can end at any time"] |
| Bought while playing | `PromptGamePassPurchaseFinished(player, passId, wasPurchased)` on the server. If `wasPurchased`, call `ownsPass` again (up to 3 tries, 2 s apart) and grant only on `true` [R18] |
| What a pass grants | entitlements read live from a server table: the seal, the Blessing, a reroll, the right to equip the pass looks. Nothing is written as owned for good, so a refund or a trial ending takes it away cleanly [R19] |
| Pass looks after the pass is gone | they unequip to the default. The equipped ids stay saved, so they return with the pass |
| Blessing | counts if a Patron was on the team at wave 1 or at match end. One Patron counts |

### 10.8 Team feed

Section 11.

### 10.9 The paid koban switch

`Shop.PAID_KOBAN = true` (MON-1, the owner's decision; it was off through M7). Koban packs are on the BOOSTS tab, so recruiting is a paid random item [R20]. Product ids stay 0 until the owner creates them, so nothing is for sale yet.

The Fortune Bell stays unsold (A289): a teammate's bought Bell would add bought koban to a player who may not be sold it.

| Need [R20] | What is in place |
|---|---|
| Odds before the spend | the ODDS sheet [R5 6.8]: the next call's table and every later table, 4 places where a share does not end, with a rounding note. ODDS is on the Recruit panel, on CALL AGAIN's row and on each koban pack |
| Restricted players | `Policy.paidRandomRestricted(player)` [R5]. A failed lookup counts as restricted. For a restricted player: koban products are hidden, `ShopIntent` answers `POLICY`, and `RecruitCall` answers `POLICY` if `lifetime.paidKoban > 0` (new counter, written by the receipt handler). The message offers the free path: every ninja can still be earned by play |
| No trading of results | there is no trading [R2 M5-10] |
| The questionnaire | the digital purchases answers change. Resubmit [R22] |

Checks PK1 to PK3 cover a restricted player, a refused call and a failed lookup.

---

## 11. Team feed

Boosts "shown in a team feed" is the interview's line [R3]. The feed is also where the social touches surface.

| Item | Value |
|---|---|
| Where | match HUD and the Mission screen's party column. Toast kind `team` [R7 2.5]. Proposal for the match: top left under the Roblox bar, 3 lines, each 28 du, a line fades after 6 s. `ui-system.md` decides the final place |
| Transport | one event `TeamFeed` to the team: `{ seq, kind, userId, args }`. The client builds the sentence from `Strings` and display names |
| Rate | the server sends at most 4 lines per 10 s per team. Extra lines of kind `thanks` are dropped first |

| Kind | Line | When |
|---|---|---|
| `banner` | "War Banner: Steel 10, Gates 10, Chest 8. Ceiling 10." | match start, once |
| `friends` | "Aki and Bo are friends. Koban +10%." | wave 1, per friend pair, at most 3 lines |
| `boost` | "Aki lit a War Drum. Whole team: XP +50% for 30 min." with THANKS | on lighting, and at match start for boosts already active |
| `patron` | "Aki is a Clan Patron. Whole team: XP +10%." | match start, once |
| `bought` | "Aki added 3 War Drums to the clan stores." | a boost receipt granted while in a party or match. No price, no prompt for others |
| `thanks` | "Bo thanks Aki." | on THANKS |
| `first_clear` | "First clear of Ember Pass on Hard." | match end |
| `level` | "Aki reached Clan Level 12." | results |

A `bought` line never carries a buy button. The feed informs. It does not sell. FP9.

---

## 12. Screens

Layouts are in `ui-system.md` [R7]. This section fixes content and states only.

| Screen | Tab | Content | Empty or locked state |
|---|---|---|---|
| Orders | GIFT | inbox strip (7.8), 7 stamps, claim button, streak, countdown | always open |
| | DAILY | 3 or 4 rows, the all-done bonus row, REROLL on rows not done (a small `steel` button with the count left) | "Clan Level 2" |
| | WEEKLY | 3 rows, bonus row, "resets in 3d 4h" | "Clan Level 4" |
| | CLAN PATH | 18 rows, done ones sink to the bottom | "Clan Level 2" |
| Clan | HALL | crest with Oath rings, level, XP bar, name (tap to change), Oaths, NEXT UNLOCKS, Oath Arts list, RENEW THE OATH | Arts show from the first Oath |
| | TRAINING | 6 rows: name, rank, "now > next", cost. A Field row adds "counts up to 10 on Normal, 25 on Hard" | rows lock by level. Tab "Clan Level 3" |
| | RANKS | board picker (Honor, Renown, Night Watch), scope tabs FRIENDS, SERVER, WORLD, own row pinned | "Clan Level 5". "No ranks yet" |
| Market | PASSES | one stall card per live pass, OWNED stamp | hidden when no live pass |
| | BOOSTS | one card per sold boost: WHOLE TEAM tag, banked count, LIGHT (if banked), price buttons for x1 and x3 | hidden when no live boost. A boost with charges and no live product still shows with LIGHT only |
| | LOOKS | slot chips (Crest, Title, Dye, Mark), cards with koban price, OWNED, EQUIP | always open |
| Lobby HUD | | Orders tracker shows the first unfinished daily Order [R7 4.5]. Badges on ORDERS (a claim waits) and CLAN (a Training rank is affordable, at most once per session) | tracker hidden before level 2 |
| Mission | | a War Banner row and a boosts row (5.4, 10.6) | banner row hidden when all three are 0 |
| Results | | bonus tags beside koban and XP, material tiles, INVITE | |
| Settings | TEAM | the banner numbers and who supplied them [R7 4.12] | |

Settings added by M7: "Team feed" on or off (default on), "Show my title" on or off (default on).

Strings: every line in `src/shared/Strings.luau` [R7 7.4.5]. Feed lines, Order texts and refusal texts are keyed.

---

## 13. Server authority

The server owns the wallet, levels, ranks, Marks, Orders, the Gift clock, boards, boosts, passes, looks and every grant. The client owns taps, panels and prompts [R1]. Nothing a client sends contains a price, an amount, a score, a reward, a time or a product id.

### 13.1 Requests

All go through `Core/Guard` with C1 and C2 (rate limit, argument types and sizes) and C3 (profile loaded, `NO_PROFILE`) [R4, R5 11.1]. "Lobby" means check C4L: the player's `Scene` is `Lobby`, else `BAD_STATE`. Functions return `ok, code, text, data`.

| Remote | Where | Arguments | Checks, in order | Codes |
|---|---|---|---|---|
| `OrdersGet` | Lobby | none | roll first | none of its own |
| `GiftClaim` | Lobby | none | `gift` unlocked. `claimedDay < today` | `LOCKED`, `NOT_YET` |
| `OrderClaim` | Lobby | `kind: string, id: string` | `kind` is `daily`, `weekly`, `story`, `daily_bonus` or `weekly_bonus`. `id` under 24 characters and present in that list (ignored for bonus kinds). Tab unlocked. Row is done. Row is not claimed | `BAD_ARGS`, `NO_ORDER`, `LOCKED`, `NOT_DONE`, `CLAIMED` |
| `OrderClaimAll` | Lobby | none | none. Claims every done row and bonus. Returns the merged bundle, which may be empty | |
| `OrderReroll` | Lobby | `id: string` | `reroll` unlocked. `id` is in today's daily list. Row is not done. Rerolls left today | `BAD_ARGS`, `LOCKED`, `NO_ORDER`, `DONE`, `NO_REROLL` |
| `InboxClaim` | Lobby | `id: string` | `id` under 40 characters and in `inbox` | `BAD_ARGS`, `NO_ITEM` |
| `ClanGet` | Lobby | none | | |
| `TrainBuy` | Lobby | `trackId: string` | `trackId` is one of six. Its unlock is set. Party is not `Departing` or `Traveling`. Koban covers `cost(rank)` computed on the server | `BAD_TRACK`, `LOCKED`, `BAD_STATE`, `NO_KOBAN` |
| `ArtBuy` | Lobby | `artId: string` | `artId` exists. `clan.prestige >= 1`. Rank below max. Marks cover the cost | `BAD_ART`, `LOCKED`, `MAXED`, `NO_MARKS` |
| `OathRenew` | Lobby | `expectLevel: number` | `oath` unlocked. `clan.level >= 20`. Not in a party. `expectLevel` equals `clan.level` (the dialog showed the truth). No other request by this player in flight | `LOCKED`, `LOW_LEVEL`, `BAD_STATE`, `STALE`, `BUSY` |
| `ClanNameSet` | Lobby | `a: string, b: string` | `clan_name` unlocked. Both are ids in the two lists | `LOCKED`, `BAD_NAME` |
| `RanksGet` | Lobby | `boardId: string, scope: string` | `ranks` unlocked. Board id is one of three. Scope is `world`, `server` or `friends`. Own floor: 1 call per 2 s | `LOCKED`, `BAD_BOARD`, `BAD_SCOPE`, `BUSY` |
| `MarketGet` | Lobby | none | returns only rows with a live id, plus looks, plus banked boosts | |
| `ShopIntent` | Lobby | `key: string` | `key` exists, is not retired, has a live id. A pass is not already owned. A boost bank is under 99. Policy allows it (10.9) | `BAD_KEY`, `NOT_LIVE`, `OWNED`, `BANK_FULL`, `POLICY` |
| `LooksBuy` | Lobby | `lookId: string` | exists. Its source is `koban`. Not owned. Koban covers the price | `BAD_LOOK`, `NOT_FOR_SALE`, `OWNED`, `NO_KOBAN` |
| `LooksEquip` | Lobby | `slot: string, lookId: string` | slot is one of four. `lookId` is `""` or a look of that slot that is owned, unlocked, or covered by a pass the server just checked | `BAD_SLOT`, `BAD_LOOK`, `NOT_OWNED` |
| `BoostLight` | Lobby and Match | `boostId: string` | id exists. In a match: state is before results. `charges >= 1`. No teammate has the same boost active. The new `until` is within 120 minutes | `BAD_BOOST`, `BAD_STATE`, `NO_CHARGE`, `ALREADY_LIT`, `MAX_TIME` |
| `FeedThanks` | Match and Lobby party | `seq: number` | `seq` is a whole number and a `boost` line of this team from the last 120 s. The caller is not its buyer. The caller has not thanked it | `BAD_ARGS`, `NO_LINE`, `SELF`, `DONE` |
| `SettingsSet` (exists) | any | adds keys `feed`, `title` | booleans only | `BAD_ARGS` |

There is no remote for: adding progress to an Order, setting a score, granting a product, ending a boost, setting a streak, or asking for a reward by amount.

Server-only entry points, never reachable by a client: the receipt handler, `PromptGamePassPurchaseFinished`, `Quests.bump`, `Rewards.grant`, `Ranks.write`, `Mail.send`.

### 13.2 Normal and forged

| Kind | Codes | Logged as |
|---|---|---|
| Normal play | `NOT_YET`, `NOT_DONE`, `CLAIMED`, `DONE`, `NO_REROLL`, `NO_KOBAN`, `NO_MARKS`, `MAXED`, `LOW_LEVEL`, `STALE`, `BUSY`, `BAD_STATE`, `OWNED`, `BANK_FULL`, `POLICY`, `NOT_LIVE`, `NO_CHARGE`, `ALREADY_LIT`, `MAX_TIME`, `NO_LINE`, `NO_ITEM` | `print`, level `info` |
| Forged | `RATE`, `BAD_ARGS`, `NO_PROFILE`, `LOCKED`, `NO_ORDER`, `BAD_TRACK`, `BAD_ART`, `BAD_NAME`, `BAD_BOARD`, `BAD_SCOPE`, `BAD_KEY`, `BAD_LOOK`, `BAD_SLOT`, `NOT_FOR_SALE`, `NOT_OWNED`, `BAD_BOOST`, `SELF` | `warn`, level `forged`, counts on the player's `Forged` attribute |

`LOCKED` is forged because a locked tab has no button to press. `CLAIMED` is normal: two fast taps can race. `NO_KOBAN` is normal: the pill can be a second stale [R5 11.1].

### 13.3 Write rules

Every handler that changes the profile follows M5's shape [R5 11.2]: take a snapshot, change everything in one frame with no yield, run the validator on the changed parts, restore and answer `ERROR` if it fails, queue a checkpoint save, send `ProfileSync`.

| Rule | Detail |
|---|---|
| `OathRenew` | the one request that removes progress. It writes `ledger.oath = { t, level, marks, ranks }` (new field, the last renewal only) so support can see what happened |
| Time | every time comes from `Services.Clock`. A time from a client is never an argument |
| Client view | `ProfileSync` adds `quests`, `upgrades`, `social`, `progress.weekly`, and from `shop` only `passes`, `boosts`, `cosmetics`. Never `receipts` or `ledger`. `inbox` is sent as id, kind and bundle only [R4 6.7] |
| Roblox services | `MarketplaceService`, `PolicyService`, `AnalyticsService`, `BadgeService`, ordered stores and friend lists are called only inside `Core/`. A grep for those names outside `Core/` and `src/client/core/Prompt.luau` comes back empty [R4 6.5] |

---

## 14. Data and file layout

### 14.1 Schema

Schema v1 already holds M7 [R4 6.8]. **No version bump.** New fields have defaults and are filled by reconcile (rule 2).

| Field | Use in M7 |
|---|---|
| `clan.level`, `xp`, `totalXp` | as M4. `totalXp` never drops |
| `clan.prestige` | Oaths |
| `clan.marks` | Oath Marks balance |
| `clan.unlocks[unlockId]` | section 3.3. Stored, not derived, because a renewal lowers the level |
| `clan.name` | `"a|b"` from the two lists, or `""` |
| `clan.crest` | not used. The equipped crest lives in `shop.cosmetics.equipped.crest` |
| `upgrades[id]` | Training ranks and Oath Art ranks |
| `quests.daily`, `weekly` | `{ day or week, list }`. **New**: `rerolls = 0`, `bonus = false` |
| `quests.story[id]` | Clan Path `{ n, claimed }` |
| `quests.gift` | `{ day, streak, claimedDay }`, meanings in 7.2 |
| `shop.passes[key]` | last known ownership, by our key |
| `shop.boosts[id]` | `{ until, charges }` |
| `shop.receipts` | array of `PurchaseId`, cap 100 |
| `shop.cosmetics` | `owned[lookId] = true`, `equipped[slot] = lookId` |
| `shop.spent` | **new**, default 0. Count of receipts granted |
| `social.referredBy` | as M4 |
| `social.referrals` | **new**, default 0 |
| `progress.weekly` | **new**, default `{ week = 0, honor = 0 }` |
| `progress.lb` | **new**, default `{}`. `[boardId] = last value sent` |
| `progress.stats` | new keys `thanked`, `ordersClaimed`, `trainRanks`, `nightWins` |
| `lifetime.paidKoban` | **new** key in an existing map, only ever written with `PAID_KOBAN` on |
| `ledger.mail` | **new**, default `{}`, array of mail ids, cap 50 |
| `ledger.oath` | **new**, default nil. The last renewal |
| `inbox` | array of `{ id, kind, payload, t }`, cap 50 |
| `flags` | `lbReview`, `welcomeBack` (day number), `m7Sync` |

Validator additions: ranks and Marks are whole numbers at or above 0. An Art rank is at or below its max. Every `upgrades` key, look id, boost id and Order id exists in its data module (an unknown one is kept and ignored, rule 9). `gift.day` is 0 to 6. Lists respect their caps. `charges` is 0 to 9,999. A bad value gets the smallest fix and a `warn`. Nothing a player owns is deleted by the validator.

Size: M7 adds under 6,000 characters to a heavy profile. Far inside M4's estimate [R4 6.9].

### 14.2 Other stores

| Store | Key | Value | Note |
|---|---|---|---|
| `LB_honor_w<week>_v1`, `LB_renown_v1`, `LB_nightwatch_v1` (ordered) | `u<UserId>` | integer | Studio prefix `LBS_` |
| `Mail_v1` | `User_<UserId>` | array, cap 20 | Studio name `Mail_studio` |

### 14.3 Files

| File | Holds |
|---|---|
| `src/shared/Clan.luau` | curve, stipend, unlock table |
| `src/shared/Training.luau` | tracks, cost, ceilings, `banner(team, difficultyId)` as a pure function |
| `src/shared/Oath.luau` | Marks formula, Arts, what resets |
| `src/shared/Orders.luau` | pools, pick, Clan Path, Gift stamps |
| `src/shared/Ranks.luau`, `RanksBlock.luau` | boards, Honor table, bounds, blocked ids |
| `src/shared/Products.luau` | key to Roblox id (all 0), kind (pass or product), bundle, `retired` |
| `src/shared/Shop.luau` | catalog rows with `effects`, `PAID_KOBAN`, `validate()` |
| `src/shared/Boosts.luau`, `Cosmetics.luau`, `ClanNames.luau`, `Telemetry.luau` | data |
| `src/server/Core/Services.luau` | adds `Market`, `Ordered`, `Analytics`, `Badges`, `Mail`. `Policy` and `Social` gain mock controls |
| `src/server/Core/Market/Receipts.luau`, `Passes.luau` | sections 10.5, 10.7 |
| `src/server/Core/Boosts.luau`, `Quests.luau`, `Rewards.luau`, `Ranks.luau`, `Mail.luau`, `Telemetry.luau` | used by Lobby and Match |
| `src/server/Lobby/Orders.luau`, `Clan.luau`, `Market.luau`, `RanksBoard.luau` | remotes |
| `src/server/Match/Banner.luau`, `Feed.luau` | sections 5.4, 11 |
| `src/client/core/Prompt.luau` | the only client file that calls `MarketplaceService` |
| `src/ui/panels/Orders.luau`, `Clan.luau`, `Market.luau`, `src/client/match/Feed.client.luau` | screens |

`Core` still never requires `Lobby` or `Match` [R4 3.2].

### 14.4 Services added

| Service | Real | Mock | Mock extras for tests |
|---|---|---|---|
| `Market` | `MarketplaceService`: `ProcessReceipt`, `UserOwnsGamePassAsync`, `PromptGamePassPurchaseFinished` | a table. Gives every key with id 0 a fake id `9100000 + n` so the whole flow runs | `deliver(receipt)` calls the registered handler and returns its decision. `setOwns(userId, key, bool)`. `failOwns(n)`. `finishPass(player, key, bool)` |
| `Ordered` | ordered data stores | sorted in-memory tables with the same integer rule and budgets [R26, R27] | `dump(store)`, `failNext(n)`, `budget(n)` |
| `Analytics` | `AnalyticsService` | appends to a list | `dump()`, `clear()` |
| `Badges` | `BadgeService` | a set per user | `dump()` |
| `Mail` | `Mail_v1` data store | through the mock `Store` | `seed(userId, items)` |
| `Policy` (exists) | `PolicyService` | a table | `set(userId, field, bool)`, `fail(true)` |
| `Social` (exists) | friends, names, invites | tables | `setFriends`, `setFriendList(userId, ids)` |

Mocks are the default in Studio [R2 M4-3]. On the client, `Prompt.luau` in mock mode skips Roblox's dialog and fires `DevPurchase(key, accept)`, a remote that exists only in Studio, which calls `Market.deliver` or `finishPass`.

---

## 15. Analytics events

`src/shared/Telemetry.luau` names every event. `Core/Telemetry.luau` is the only caller of `Services.Analytics`. Counts stay inside the limits in [R28]: 3 funnels of 10, 3 currencies of 5, 4 transaction types of 20, under 40 SKUs of 100.

**Onboarding funnel** (once per player, step set in `flags.ob`)

| Step | Name | Fired when |
|---|---|---|
| 1 | `lobby_ready` | first curtain down in the lobby |
| 2 | `mission_open` | Mission screen opened |
| 3 | `match_arrived` | first match scene ready |
| 4 | `first_place` | first ninja placed |
| 5 | `wave1_clear` | wave 1 cleared |
| 6 | `first_match_end` | first results screen |
| 7 | `first_win` | first win |
| 8 | `first_call` | first recruit call |
| 9 | `squad_changed` | first `LoadoutSet` with a new ninja |
| 10 | `second_match` | second match arrived |
| 11 | `first_order_claim` | first Order or Gift claimed |
| 12 | `day2_return` | first session on a later UTC day |

**Recurring funnels** (`LogFunnelStepEvent`, session id in brackets)

| Funnel | Steps |
|---|---|
| `match` [matchId] | 1 `depart`, 2 `arrive`, 3 `wave1`, 4 `first_lord_down`, 5 `final_wave`, 6 `won` |
| `shop` [userId and session start] | 1 `market_open`, 2 `card_tap`, 3 `prompt_shown`, 4 `granted` |

**Economy** (`LogEconomyEvent`)

| Currency | Sources (transaction type, SKU) | Sinks |
|---|---|---|
| `koban` | Gameplay `match`, TimedReward `gift`, Gameplay `order`, Gameplay `level_up`, Gameplay `path`, Onboarding `welcome`, Gameplay `copy_refund` | Shop `call_1`, `call_5`, `train_<track>`, `forge`, `look_<slot>` |
| `iron` | Gameplay `match`, TimedReward `gift`, Gameplay `order` | Shop `forge` |
| `marks` | Gameplay `oath` | Shop `art_<id>` |

**Progression** (`LogProgressionEvent`): path `<mapId>_<difficultyId>`, level = wave number. `Start` at wave 1, `Complete` on a win, `Fail` on a loss with the wave reached.

**Custom events** (`LogCustomEvent`, value 1 unless noted, up to three custom fields)

| Event | Fields |
|---|---|
| `boost_lit` | boost id, scene, team size |
| `oath_renewed` | level, Marks (value) |
| `train_bought` | track, new rank (value) |
| `banner_set` | difficulty, steel after ceiling (value), team size |
| `order_reroll` | order id |
| `receipt_granted` | key |
| `receipt_deferred`, `receipt_unknown` | reason |
| `forged` | code, remote |
| `save_failing` | none |
| `rank_bound` | board |

Robux revenue itself is tracked by Roblox. We do not log amounts.

---

## 16. Acceptance tests

Run through the Studio MCP [R9], with the mock store and the mock market. `DevChecks` commands return JSON. Forged calls are made from the real client with `execute_luau` on `Client` [R9].

### 16.1 New test hooks

Added to `ServerStorage.DevChecks`. Studio only.

| Command | Does |
|---|---|
| `day <n>` | advances the mock clock by n days. `clock <s>` exists [R4 12.1] |
| `clan state`, `clan xp <n>`, `clan level <L>` | the `ClanGet` data. Adds XP through the real grant. Sets a level through the real level-up path |
| `train buy <track> [n]`, `train set <track> <rank> [player]` | the real handler n times. Sets a rank directly, for banner tests |
| `oath renew`, `art buy <id>`, `marks <n>` | real handlers. Sets Marks |
| `orders state`, `orders bump <event> <json>`, `orders claim <kind> <id>`, `orders reroll <id>`, `orders pick <userId> <day>` | real paths. `pick` runs the pure picker |
| `gift claim`, `gift state` | real handler |
| `inbox`, `mail seed <json>` | lists the inbox. Seeds the mock mail store |
| `ranks state <board> <scope>`, `ranks dump <store>`, `ranks refresh`, `ranks block <userId>` | reads, raw mock store, forces a refresh, adds a blocked id for this session |
| `market state`, `market deliver <json>`, `market buy <key> [purchaseId]`, `market owns <key> true/false`, `market failOwns <n>`, `market finishPass <key> true/false` | the mock market. `buy` builds a receipt for the local player and delivers it, returning the decision |
| `boost light <id> [player]`, `boost give <id> <n> [player]`, `boosts` | real handler. Direct charges. Team resolution as JSON |
| `banner` | the match's banner attributes |
| `feed` | the last 20 feed lines sent |
| `policy set <field> true/false`, `policy fail true/false` | mock policy |
| `paidKoban true/false` | flips `Shop.PAID_KOBAN` for this session |
| `analytics dump`, `analytics clear` | the mock analytics list |
| `shop validate` | runs `Shop.validate()` |
| `grant <wavesCleared> <won> [difficulty] [map]` | exists [R4 12.1]. Now returns the `bonus` table too |

### 16.2 Data (pure checks)

| Id | Check | Pass when |
|---|---|---|
| D1 | Clan totals | total XP to reach 2, 5, 10, 20 is 150, 900, 3,150, 11,400 |
| D2 | Stipend | level 2 pays 140, level 25 pays 600, level 60 pays 600 |
| D3 | Training cost | Field rank 1, 5, 10, 25 cost 300, 440, 710, 2,950. Hold rank 1 costs 200. Thrift 5 makes Field rank 1 cost 240 |
| D4 | Banner function | team ranks `{12, 3, 0}` on Normal give 10. On Hard 12. On Nightfall 12. Team `{40}` on Hard gives 25. Empty team gives 0 |
| D5 | Marks | level 20 pays 5, level 31 pays 16 |
| D6 | Picker | `orders pick` for the same user and day gives the same list twice. No two rows share a group. A profile with no Hard unlock never gets `d_hard` in 200 days |
| D7 | Week math | 1970-01-05 (day 4) is the first day of week 1. Day 10 is week 1. Day 11 is week 2 |
| D8 | `shop validate` | passes with the shipped data. Fails when a test row gets `kind = "damage"`. Fails when a sold row touches koban with the switch off |
| D9 | Product keys | every key is unique. Every id is 0. No key is reused by a retired row |
| D10 | Unlock ids | every unlock id in 3.3 exists once. Every look named there exists in `Cosmetics` |

### 16.3 Clan Level and unlocks

| Id | Steps | Pass when |
|---|---|---|
| CL1 | fresh profile, `clan xp 150` | level 2, koban +140, `clan.unlocks.orders_daily` true, `ProfileSync` sent |
| CL2 | `clan xp 11400` on a fresh profile | level 20, all unlocks through `oath` set, koban +6,080 |
| CL3 | seed an M6 profile at level 9 with no `unlocks`, `rejoin` | unlocks at or below 9 are set, no koban paid, `flags.m7Sync` set |
| CL4 | level 1 client fires `OrderClaim("daily", "d_win")` | `LOCKED`, logged forged |
| CL5 | `ClanGet` | next three unlock rows match 3.3 |

### 16.4 Training and the banner

| Id | Steps | Pass when |
|---|---|---|
| TR1 | level 3, koban 300, `train buy steel` | rank 1, koban 0. A second buy answers `NO_KOBAN` |
| TR2 | level 3, `train buy gates` | `LOCKED` |
| TR3 | `train set purse 20`, `grant 12 true` | koban is `round(600 x 1.20)` = 720. `bonus.purse` is 0.20 |
| FB1 | solo, `train set steel 30`, match on Normal | `BannerSteel` 10. A tier 1 Kaen at Level 1 shows 22 damage and deals 22 to a dummy |
| FB2 | same on Hard, then Nightfall | 25 and 30. Kaen shows 25 and 26 |
| FB3 | add a bot with `steel 0`. Player has `steel 8`. Normal | `BannerSteel` 8. The bot's Kaen deals the same damage as the player's Kaen |
| FB4 | `train set gates 10`, Normal, solo | each gate's max HP is M2's value x 1.10 |
| FB5 | `train set chest 10`, Normal, with a bot at 0 | both banks start at 550 |
| FB6 | the veteran bot leaves mid-match | banner attributes do not change |
| FB7 | client tries to set a `Banner*` attribute and fires every Field-related remote with forged ranks | nothing changes. No remote accepts a rank |
| FB8 | Mission screen with the team of FB3 | the banner row reads Steel 8 and "Ceiling 10 on Normal" |

### 16.5 Oath

| Id | Steps | Pass when |
|---|---|---|
| OA1 | level 19, `OathRenew(19)` | `LOW_LEVEL` or `LOCKED`. Nothing changes |
| OA2 | level 23, steel 18, purse 9, koban 5,000, `OathRenew(23)` | level 1, xp 0, steel 0, purse 0, koban 5,000, Marks +8, Oaths 1, `totalXp` unchanged, unlocks unchanged, squad, gear and maps unchanged, `ledger.oath` written |
| OA3 | `OathRenew(22)` at level 23 | `STALE` |
| OA4 | with `art_memory` 3 and steel 18, renew | steel 5 |
| OA5 | Oaths 3, `grant 12 true` | koban 636. `bonus.oath` 0.06 |
| OA6 | `ArtBuy("art_order")` with 9 Marks, then with 10 | `NO_MARKS`, then ok and the next day has 4 daily Orders |
| OA7 | renew while in a party | `BAD_STATE` |
| OA8 | after OA2, RANKS | Renown score unchanged |

### 16.6 Gift

| Id | Steps | Pass when |
|---|---|---|
| GF1 | fresh profile, `gift claim` | +100 koban, `day` 1, `streak` 1 |
| GF2 | `gift claim` again | `NOT_YET` with `endsAt` at the next UTC midnight |
| GF3 | `day 1`, claim | stamp 2: +20 Iron Sand, `streak` 2 |
| GF4 | `day 3`, claim | stamp 3 (the strip did not reset), `streak` 1 |
| GF5 | claim on 7 days | the seventh pays 400 koban and 1 War Drum charge. The eighth pays stamp 1 again |
| GF6 | client fires `GiftClaim` 20 times in one second | one grant. The rest are `NOT_YET` or `RATE` |
| GF7 | `art_gift` 2, stamp 1 | 120 koban |

### 16.7 Orders

| Id | Steps | Pass when |
|---|---|---|
| OR1 | level 2, `orders state` | 3 daily rows, all `n = 0` |
| OR2 | `orders bump match_end {"won":true,"wavesCleared":12,...}` with a `d_win` row | row done. `OrderClaim` pays 150 koban once. A second claim answers `CLAIMED` |
| OR3 | claim all three | the bonus row is claimable and pays 150 koban and 30 clan XP |
| OR4 | finish an Order, do not claim, `day 1`, `orders state` | a new list. The old reward is in `inbox`. `InboxClaim` pays it once |
| OR5 | `endMatch won` through the real path, twice with the same match id forced | progress counts once [R4 7.5] |
| OR6 | level 7, `OrderReroll` on a row that is not done | the row changes to an id not in the list. A second reroll answers `NO_REROLL`. With `market owns patron true` a second is allowed |
| OR7 | `OrderReroll` on a done row | `DONE` |
| OR8 | `rejoin` on a "second server" mid-day | same list, same progress |
| OR9 | level 4, bump to finish `w_wins` across two days | weekly progress survives the daily roll. `day 7` replaces the weekly list |
| OR10 | `OrderClaimAll` with two done rows | one merged bundle, both rows claimed |
| OR11 | first load after M7 on a profile with map 2 already won | `p_map2` is done and unclaimed |
| OR12 | client fires `OrderClaim("daily", <id not in list>)` and a 400 character id | `NO_ORDER` and `BAD_ARGS`, both forged |
| OR13 | solo match end | `d_team` does not move. With a bot that placed a unit, it moves |

### 16.8 Ranks

| Id | Steps | Pass when |
|---|---|---|
| RK1 | win Bamboo Marsh on Hard with `endMatch won` | `progress.weekly.honor` +3. `ranks dump LBS_honor_w<week>_v1` shows the value |
| RK2 | lose | no change, no write |
| RK3 | two wins inside 60 s | one write per board at first, the second value written by the flush or the next window |
| RK4 | `ranks refresh`, `ranks state honor world` | rows sorted high to low, own row present with a rank |
| RK5 | seed 60 keys, refresh | 50 rows. A player outside shows "50+" with their score |
| RK6 | `day 7`, win | a new store name. The old store is untouched |
| RK7 | `ranks block <own id>`, `rejoin` | own key removed, own row filtered from WORLD |
| RK8 | set `progress.weekly.honor` to 20,000 by seed, load | no write, `flags.lbReview` set, `rank_bound` in analytics |
| RK9 | `Ordered.failNext(5)`, win | rewards granted, no error shown, value written at the next chance |
| RK10 | client fires `RanksGet("honor", "world")` 10 times in a second | one answer per 2 s, the rest `BUSY`. No extra store calls (`Ordered` call count unchanged) |
| RK11 | a match with `timeScale 5` | nothing written to any board |
| RK12 | `ranks state honor friends` with `setFriendList` of 40 ids | at most 30 reads, cached on the second call |

### 16.9 Receipts

| Id | Steps | Pass when |
|---|---|---|
| RC1 | `market buy drum_1 P1` | decision `PurchaseGranted`. `shop.boosts.drum.charges` 1. `P1` in `shop.receipts` and in the stored envelope |
| RC2 | `market buy drum_1 P1` again | `PurchaseGranted`. Charges still 1 |
| RC3 | `store fail 3`, `market buy drum_1 P2` | `NotProcessedYet`. Charges 2 in memory. Deliver `P2` again after the store recovers: `PurchaseGranted`, charges still 2 |
| RC4 | deliver a receipt for a user id that is not in the server | `NotProcessedYet`. No error |
| RC5 | deliver a receipt with an unknown `ProductId` | `NotProcessedYet`, a `warn`, `receipt_unknown` in analytics, nothing granted |
| RC6 | `store latency 5`, start a load, deliver `P3` before `ProfileReady` | waits, then `PurchaseGranted` |
| RC7 | grant `P4`, then simulate a crash: drop the server's memory without saving (`rejoin` on a new fake server from the old envelope), deliver `P4` again | exactly one charge from `P4` in the final profile |
| RC8 | deliver `P5` while the scene is Match, mid-wave | granted, `ShopGranted` sent, a `bought` feed line |
| RC9 | deliver 101 receipts | all granted once. `shop.receipts` length 100. The first id re-delivered would grant again: recorded as a known limit in `testing.md`, since Roblox does not re-deliver an acknowledged receipt [R18] |
| RC10 | give the profile a foreign lock during the forced save | `NotProcessedYet`. The other fake server, delivering the same receipt, grants once |
| RC11 | deliver two receipts in the same frame | both granted, charges +2 |
| RC12 | deliver `drum_3` | charges +3 |
| RC13 | mark `drum_1` `retired` in a test copy of `Products`, deliver | still granted from the retired row |
| RC14 | load the market module with its Studio gate forced false (a test copy) | `DevPurchase` is not created and the mock is not used |

### 16.10 Passes

| Id | Steps | Pass when |
|---|---|---|
| PS1 | `market owns patron true`, `rejoin` | Patron seal attribute set, 2 rerolls a day at level 7, pass looks can be equipped |
| PS2 | `market finishPass patron true` with `owns` still false | nothing granted. After `owns true` and a second finish: granted |
| PS3 | `market owns patron false`, `rejoin` | seal gone, pass looks unequipped but their ids still saved. `owns true` again brings them back |
| PS4 | `market failOwns 5`, `rejoin` with `shop.passes.patron` true | the Patron keeps the seal. After a successful `false` it clears |
| PS5 | Patron bot on the team, `endMatch won` | every player's `bonus.patron` is 0.10. Two Patrons still give 0.10 |
| PS6 | `ShopIntent("patron")` while owned | `OWNED` |
| PS7 | `LooksEquip("crest", <patron crest>)` without the pass | `NOT_OWNED`, forged |

### 16.11 Boosts

| Id | Steps | Pass when |
|---|---|---|
| BO1 | `boost give drum 1`, `BoostLight("drum")` in the lobby | charges 0, `until` is now + 1,800. A `boost` feed line to the party |
| BO2 | light with 0 charges | `NO_CHARGE` |
| BO3 | light 5 times with 5 charges | 4 succeed. The fifth answers `MAX_TIME` and keeps the charge |
| BO4 | lit drum, `endMatch won` on Normal map 1, solo | clan XP 150, unit XP 270, koban 600. `bonus.drum` 0.5 |
| BO5 | bot with a lit drum, player with none | the player's rewards carry the drum too |
| BO6 | player and bot both hold drums, bot's is lit, player fires `BoostLight("drum")` | `ALREADY_LIT`, the player's charge is kept |
| BO7 | drum lit, `clock 1900` during the match, end | still counted (active at wave 1) |
| BO8 | light the drum in the match after wave 1, end | counted (active at the end) |
| BO9 | drum expired before wave 1, not lit again | not counted |
| BO10 | drum and wind lit | both count. XP x1.5 and Iron Sand x1.5. Horns unchanged |
| BO11 | `FeedThanks(seq)` from the bot side, then again, then from the buyer | one `thanks` line and `thanked + 1`, then `DONE`, then `SELF` |
| BO12 | `rejoin` on a second fake server with a lit drum | `until` unchanged |

### 16.12 Fair play

| Id | Check | Pass when |
|---|---|---|
| FP1 | run a match with nothing owned and take `snapshot` of unit stats, gate HP, banks, oni HP at wave 3. Then own every pass, light every boost, equip looks, and repeat | the two snapshots are identical |
| FP2 | grep | no file under `src/server/Match/` except `Rewards` requires `Shop`, `Passes`, `Boosts` or `Products` |
| FP3 | data | every sold boost id appears as a reward in Gift, Orders or Clan Path |
| FP4 | shipped catalog | every offered row that gives koban has `paidKoban`, no Fortune Bell is offered, and with all ids 0 no PASSES or BOOSTS rows at all |
| FP5 | RANKS after FP1's second run | Honor and Night Watch equal the first run's |
| PK1 | `paidKoban true`, `policy set ArePaidRandomItemsRestricted true` | `MarketGet` hides koban rows. `ShopIntent("koban_s")` answers `POLICY` |
| PK2 | same, deliver a `koban_s` receipt anyway | granted (FP8), `lifetime.paidKoban` above 0, then `RecruitCall` answers `POLICY` with the free-path text |
| PK3 | `policy fail true` | treated as restricted |

### 16.13 Social

| Id | Steps | Pass when |
|---|---|---|
| SO1 | `joinData {"ReferredByPlayerId": 777}` on a first session | `social.referredBy` 777, a welcome item in the inbox |
| SO2 | same on a second session, and with the player's own id | not recorded |
| SO3 | that player wins. Then `rejoin` as user 777 with the mock mail | 777's inbox has 300 koban once. A second load adds nothing. After 5 referrals a sixth pays nothing |
| SO4 | `mail seed` one item, crash between inbox add and mail removal, load again | the item is in the inbox once |
| SO5 | `clock` forward 8 days, `rejoin` | a welcome back item. A second `rejoin` the same day adds none |
| SO6 | `ClanNameSet("crow", "pine")`, then `("crow", "<script>")` | saved as `crow|pine`. Then `BAD_NAME`, forged |
| SO7 | two friends (mock) in a match at wave 1 | a `friends` feed line. Results koban carries +10% in the additive sum |
| SO8 | first win | `Badges.dump` shows `first_win` requested. With id 0 no real call is made |

### 16.14 Analytics

| Id | Steps | Pass when |
|---|---|---|
| AN1 | fresh profile: lobby, mission, match, place, clear wave 1, end | onboarding steps 1 to 6 in order, each once |
| AN2 | play two matches | two `match` funnels with different session ids |
| AN3 | win a match, claim the Gift, buy a Training rank | economy events: koban source `match`, source `gift`, sink `train_steel`, each with the right ending balance |
| AN4 | count distinct currencies, transaction types, SKUs and funnels in `Telemetry` | at or under 5, 20, 100, 10 [R28] |
| AN5 | grep | `AnalyticsService` appears only in `Core/Services.luau` |

### 16.15 Forged requests (from the real client)

| Id | Call | Pass when |
|---|---|---|
| FG1 | every remote in 13.1 with wrong types, extra arguments, 10,000 character strings, NaN, negative and fractional numbers | `BAD_ARGS` or the row's code. No error in Output. Profile unchanged |
| FG2 | every Lobby remote from the Match scene | `BAD_STATE` or the remote does not exist |
| FG3 | 50 calls a second to `TrainBuy`, `OrderClaim`, `BoostLight`, `LooksBuy` | `RATE`. At most the affordable number of grants. Koban never negative |
| FG4 | `OathRenew` fired twice in one frame | one renewal. The second answers `BUSY` or `LOW_LEVEL` |
| FG5 | search the client-visible instances for any remote named like a grant (`Grant`, `Give`, `AddKoban`, `SetScore`, `DevPurchase` outside Studio) | none |
| FG6 | read `ProfileView` on the client | no `receipts`, no `ledger` |

### 16.16 Screens

Captures at 1920 x 1080 and 667 x 375 [R7 7.4.8]: Orders (four tabs, with a claim waiting, with the inbox strip), Clan (HALL before and after an Oath, TRAINING with a locked row, RANKS in each scope, the renew dialog), Market (LOOKS, and PASSES and BOOSTS with mock ids), the lobby HUD with the tracker and badges, Mission with banner and boost rows, the match with a boost chip and three feed lines, results with bonus tags. Checks: nothing in the reserves, no target under 44 px, no text under 11 px, no clipped text.

If the Studio window is minimized, captures time out [R9]. Then check the UI tree and add the visual pass to `waiting-on-you.md`.

### 16.17 Regression

| Id | Check | Pass when |
|---|---|---|
| RG1 | every M2, M4, M5 and M6 check on a profile with empty `upgrades`, no boosts, no passes | all pass unchanged |
| RG2 | `grant 12 true` on map 1 Normal with nothing owned | 600 koban, 100 clan XP, 180 unit XP, 30 Iron Sand, 8 Pine Cord [R6 7.4, 9.2] |
| RG3 | save, reload, and reload on a "second server" after each of: claim, train, renew, receipt, light | the profile is the same on both sides |
| RG4 | an M6 envelope with no M7 fields | loads, reconciles, validates, saves. `v` stays 1 |

---

## 17. Release prep (the Ship row)

The owner publishes [R1]. This is the list. Items marked **owner** go to `waiting-on-you.md`.

### 17.1 Before release

| # | Item | Who | Note |
|---|---|---|---|
| 1 | M4's seven publishing steps (two places, ids, API access, secure within universe, server sizes) | owner | already listed [R4 11.2] |
| 2 | Decide the Market (section 18, items 1 to 4) | owner | or ship with ids at 0: the game is complete without Robux items |
| 3 | Create each chosen pass and product on the Creator Dashboard. Paste ids into `src/shared/Products.luau`. Set prices there, not in code | owner | pass icons up to 512 x 512 [R19] |
| 4 | Keep products unlisted for sale outside the game until the dashboard shows no "handler needs a fix" flag | owner | [R17] |
| 5 | One real test purchase of each product in Studio and in a private live server. Check Output for `receipt_granted` and the charge on the card | owner | Studio says "test purchase". Reports on Team Test differ [R40] |
| 6 | Content ratings questionnaire | owner | answers drafted in 17.3 |
| 7 | Account needs for the audience you want: age check or ID, 2FA, and for the younger tiers a subscription for 2 months or the refundable 1,000 Robux fee | owner | [R23]. Read the page first, the tiers are new |
| 8 | Icon and thumbnails | owner picks, builder prepares captures (17.2) | |
| 9 | Game name, description, genre (Strategy, Tower Defense), devices (phone, tablet, computer. Console only after a gamepad pass) | owner | description draft in 17.4 |
| 10 | Create badges, paste ids into `Services.Badges` data | owner | optional |
| 11 | `Config.DEV` flags are ignored outside Studio. Confirm `ServerStorage.DevChecks` and `DevPurchase` do not exist in a live server | builder (grep), owner (one look in a live server console) | [R9] |
| 12 | Private servers: off or free. Matches run on reserved servers either way [R4] | owner | |
| 13 | Set the experience to Public | owner | up to 5 releases a day [R23] |

### 17.2 Icon and thumbnails

Roblox needs: one square icon of at least 512 x 512 that reads at 150 x 150 [R25]. Up to 10 thumbnails at 1920 x 1080, with 2 to 5 active for home page personalization [R24]. No heavy bloodshed, no violent contact, no horrifying characters, nothing vital on the bottom edge [R24]. Video is optional: real gameplay only, 3 uploads a month [R24].

The builder prepares a capture set in `docs/release/captures/` with the Studio MCP, HUD off, for the owner to pick from and upload:

| Shot | Scene |
|---|---|
| Icon candidates (3) | a clan leader and one ninja per element in front of the gate, square crop, strong silhouette, no text |
| T1 | Crow Pine Pass mid-wave, four elements firing, oni at the Outer Gate |
| T2 | an oni lord with the boss banner up |
| T3 | a team of four at the Mission Gate in the lobby |
| T4 | the reveal of a Legendary ninja |
| T5 | Ember Pass, both branches in frame |

Oni are shown whole and stylised, in a fight at range. No close contact shots, to stay inside the thumbnail rules [R24]. Uploading is the owner's [R1].

### 17.3 Questionnaire: draft answers

For the owner to check against the live form [R22]. Answer for the most extreme content a player can meet.

| Topic | Draft answer | Basis |
|---|---|---|
| Violence | yes, fantasy, against non-human creatures (oni), frequent, not realistic | the whole game |
| Blood, gore | none | ink and smoke effects only [R3] |
| Fear | mild at most: stylised demons | |
| Crude humor, alcohol, strong language, romance | none | |
| Gambling, playable or shown | none | |
| Paid random items | yes: koban packs make a ninja call one (10.9, MON-1). Answer the questionnaire that way before publishing | 10.9 |
| Digital purchases | yes if any pass or product goes live | |
| Social hangout | no | a lobby that exists to start missions |
| Free-form user creation | no | clan names come from lists (9.4) |
| Player text | Roblox chat only. The game adds no text entry | |
| Sharing, media feeds, generative AI | none | |

Expected label: Minimal or Mild. The tone target is 13+ [R3]. If an update changes an answer, resubmit [R22].

### 17.4 Description draft

"Lead a shadow clan against the oni. Recruit ninjas of Fire, Wind, Earth and Water, hold the gates, and break the oni lords. Play solo or with up to three friends across three maps and three difficulties." The owner edits and approves.

### 17.5 After release, first week

| Watch | Where | Act when |
|---|---|---|
| Onboarding funnel drop between steps | Analytics dashboard | a step loses over 30% |
| `save_failing`, `receipt_deferred`, `receipt_unknown` | custom events | any `receipt_unknown`. A deferred rate over 1% |
| `forged` by code | custom events | a code that fair players hit is mislabelled. Fix the label |
| Koban sources against sinks | economy charts | wallets over 20,000 at S2 [R5 10.4]: raise nothing, add looks |
| `rank_bound` and the top of each board | custom events, RANKS | any hit. Add ids to `RanksBlock` |
| Player data requests | Roblox messages | keys are `User_<id>` in `Profiles_v1` and `Mail_v1`, `u<id>` in the boards [R4 6.2] |

---

## 18. Owner-only items

For `docs/waiting-on-you.md`. Work does not wait on any of them.

| # | Item | Needed for |
|---|---|---|
| 1 | Which candidates in 10.3 go live, and the Robux price of each | Market PASSES and BOOSTS |
| 2 | `PAID_KOBAN`: answered. Koban packs are on (MON-1); the Fortune Bell stays unsold (A289) | owner |
| 3 | Yes or no to building `presets` and `swift` later | two candidate passes |
| 4 | Create the passes, products and badges. Paste the ids | real purchases |
| 5 | A real test purchase of each product (17.1 item 5) | proof outside the mock |
| 6 | The questionnaire and the account steps for the audience (17.1 items 6, 7) | release |
| 7 | Pick and upload the icon and thumbnails from the capture set | release |
| 8 | Approve the name, description and genre | release |
| 9 | A real two-account check of the War Banner, a team boost and the feed | Studio MCP drives one client [R9] |
| 10 | A visual pass of Orders, Clan and Market on a real phone | [R9] |

---

## 19. Build slices

Each is half a day or less. `rojo build` passes after each. Checks named are run through the Studio MCP before the commit [R1].

| # | Slice | Files | Checks |
|---|---|---|---|
| S1 | Data modules and pure functions: `Clan`, `Training`, `Oath`, `Orders`, `Ranks`, `Boosts`, `Products`, `Shop`, `Cosmetics`, `ClanNames`, `Telemetry`. Validator and reconcile additions. `ProfileSync` view | `src/shared/*`, `Core/Profile` | D1 to D10, RG4 |
| S2 | Services: `Market`, `Ordered`, `Analytics`, `Badges`, `Mail` with mocks. Policy and Social mock controls. First hooks. Check the real API names in Studio | `Core/Services`, `Dev/Checks` | hooks answer. Gap list in `testing.md` |
| S3 | `Rewards.grant` and the bonus pool in the match reward. All bonuses 0 | `Core/Rewards`, `Match/Rewards` | RG1, RG2 |
| S4 | Clan Level: unlock writes, stipend, M7 sync, `ClanGet`, `ClanNameSet` | `Lobby/Clan`, `Core` | CL1 to CL5, SO6 |
| S5 | Training: `TrainBuy`, Hold tracks into rewards | `Lobby/Clan` | TR1 to TR3 |
| S6 | War Banner: snapshot, ceilings, damage, gates, start coins, attributes | `Match/Banner`, small reads in `Towers`, `Gates`, `Economy` | FB1 to FB7 |
| S7 | Oath: `OathRenew`, Marks, `ArtBuy`, Arts wired (thrift, memory, lore, gift, order) | `Lobby/Clan`, `Core` | OA1 to OA8 |
| S8 | Quests core: roll, pick, `bump`, wiring from match end, recruit, forge, squad | `Core/Quests`, call sites | OR1, OR2, OR5, OR8, OR13 |
| S9 | Gift, claims, reroll, inbox, rollover | `Lobby/Orders` | GF1 to GF7, OR3, OR4, OR6, OR7, OR9 to OR12 |
| S10 | Orders panel, lobby tracker, belt tile and badge | `ui/panels/Orders`, lobby HUD | captures |
| S11 | Clan panel: HALL, TRAINING, renew dialog, Arts list. Belt tile | `ui/panels/Clan` | captures, FB8 |
| S12 | Ranks server: writes, throttle, bounds, block list, world cache, friends | `Core/Ranks`, `Lobby/RanksBoard` | RK1 to RK12 |
| S13 | RANKS tab | `ui/panels/Clan` | captures |
| S14 | Receipts: the handler, the product table, save then acknowledge | `Core/Market/Receipts`, `Boot` | RC1 to RC14 |
| S15 | Passes and entitlements, Blessing | `Core/Market/Passes` | PS1 to PS7 |
| S16 | Boosts: bank, light, team resolve, count rule, reward pool | `Core/Boosts`, `Match/Rewards` | BO1 to BO10, BO12 |
| S17 | Team feed and thanks, boost chip | `Match/Feed`, `client/match/Feed` | BO11, SO7, `feed` |
| S18 | Looks: buy, equip, plate and overhead, scarf dye, deploy mark | `Lobby/Market`, client lobby and match | captures |
| S19 | Market panel, `Prompt.luau`, `ShopIntent`, mock `DevPurchase`. Belt tile | `ui/panels/Market`, `client/core/Prompt` | captures, FP4, PS6 |
| S20 | Social: referral, mail, welcome back, badges, results INVITE | `Core/Mail`, `Lobby`, `Match` | SO1 to SO5, SO8 |
| S21 | Analytics wiring | `Core/Telemetry`, call sites | AN1 to AN5 |
| S22 | Fair-play audit, paid koban path, forged pass | tests, `Shop.validate` | FP1 to FP5, PK1 to PK3, FG1 to FG6 |
| S23 | Full acceptance run, screens, `testing.md`, the capture set for 17.2 | docs, captures | all of section 16 |

Order notes: S3 before anything that pays. S14 before S16 and S19. S6 touches M2 files with three one-line reads, each behind a value that is 0 by default. Helpers may take S10, S11, S13 and S19 in parallel once their server slices are in, since the panels share no files [R1].

---

## 20. Decisions made in this spec

For `docs/decisions.md`, as **Auto**.

| Id | Decision | Reason |
|---|---|---|
| M7-1 | Clan Level pays koban each level and unlocks screens and looks only. Never units, maps or squad slots | M5-11 and M6-13 stand. Levels need a payoff [R4, R2] |
| M7-2 | Unlocks are stored in `clan.unlocks` | a renewal lowers the level and must not close a screen |
| M7-3 | Six Training tracks, 1% per rank, uncapped, koban cost `base x 1.10 ^ rank` | linear effect, geometric cost. The koban sink M5 asked for [R3, R5 10.4] |
| M7-4 | Fairness rule: a ceiling on Field Training per difficulty (10, 25, none) and a shared War Banner (the team's best rank, fixed at match start) | the interview's soft cap [R3], Clash Royale's cap [R37], Bloons co-op sharing [R36] |
| M7-5 | No matchmaking by clan level | it splits friends [R3, R4] |
| M7-6 | Level, stars and gear stay personal and uncapped by difficulty | already bounded at x1.83 [R6] |
| M7-7 | Renew the Oath at Clan Level 20. Resets level and Training. Keeps koban and everything else. Pays Oath Marks and +2% koban per Oath, cap +20% | [R38]. Koban is also the recruit currency |
| M7-8 | Oath Arts are discounts, comfort and looks. No match power | keeps F1 and F2 honest |
| M7-9 | One reset for everything: 00:00 UTC daily, Monday 00:00 UTC weekly, server clock | matches the Calling Scrolls [R5] |
| M7-10 | Gift: 7 stamps, a missed day never resets the strip | kinder than the genre norm [R32], fits 13+ [R3] |
| M7-11 | 3 daily Orders, 3 weekly, picked by a seed of user id and day. One free reroll from level 7 | [R33, R10]. Same list on every server with nothing stored |
| M7-12 | Order progress is counted only by server code inside the reward guard | no client-reported progress [R4 7.5] |
| M7-13 | Done, unclaimed Orders roll into the inbox | nothing earned is lost |
| M7-14 | Three boards: Honor (weekly), Renown, Night Watch. No time boards. No board rewards | [R26, R39]. Rewards invite abuse |
| M7-15 | Boards are written with `SetAsync` from the profile, read only by lobby servers every 120 s | repeat-safe, inside the list budget [R27] |
| M7-16 | Clan names come from two word lists. No typed text anywhere in the game | free-form creation is 16+ [R22] |
| M7-17 | Referral rewards are small and capped at 5 | join data can be forged [R29] |
| M7-18 | Fair-play rules FP1 to FP9, enforced by `Shop.validate()` and a grep | [R3, R2 A2] |
| M7-19 | Replaced by MON-1 and A289: `PAID_KOBAN` is true and koban packs are sold. The Fortune Bell is earned only | owner decision |
| M7-20 | Boosts are banked as charges, lit by the player, 30 minutes, one per kind per team, counted if active at wave 1 or at match end | team-wide and time-limited [R3]. A timer never runs unasked |
| M7-21 | Every sold boost can also be earned | FP3 |
| M7-22 | `ProcessReceipt`, one handler, grant and purchase id in the same profile write, acknowledge only after that save | [R17, R18, R41] |
| M7-23 | A receipt is never refused for scene, cap or policy. It is banked | FP8. An unacknowledged purchase is not refunded [R18] |
| M7-24 | Passes grant live entitlements only. `shop.passes` is a fallback cache | ownership can end [R19] |
| M7-25 | Products are named by key. Roblox ids live in one file and are all 0. A card with id 0 is hidden | [R2 M3-9, A2] |
| M7-26 | Looks are bought with koban or come from unlocks, the Clan Path and two pass bundles | a second koban sink [R14] |
| M7-27 | No season pass, no gifting, no paid crates, no luck pass | [R2 A2], FP5, scope |
| M7-28 | All reward bonuses add. None multiply | no runaway stacking |
| M7-29 | Schema stays at version 1. New fields: `quests.daily.rerolls`, `bonus`, `shop.spent`, `social.referrals`, `progress.weekly`, `progress.lb`, `ledger.mail`, `ledger.oath` | rule 2 [R4 6.6] |
| M7-30 | The draft unlock lines and upgrade names in `ui-system.md` 4.10 and the cards in 4.11 are replaced by this spec's tables | A8 |

---

## 21. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default |
|---|---|---|
| 1 | Is the fairness rule right: ceilings of 10 and 25, none on Nightfall, and the team sharing the best rank? | yes |
| 2 | Should Nightfall also have a ceiling (say 50), keeping "uncapped" for a future endless mode? | no ceiling |
| 3 | `ProcessReceipt` or the newer `BindReceiptHandler`? | `ProcessReceipt`. One file to change later |
| 4 | Should a renewal also reset koban, as many prestige systems do? | no |
| 5 | Should a missed Gift day reset the strip, as the genre does? | no |
| 6 | Are 520 koban a day from Orders and 850 a week from the Gift the right size beside 600 for a Normal win? | yes. Tune in `Orders.luau` |
| 7 | Should Clan Level gate Orders and Training at all, or open everything at level 1? | gate. The first sessions stay simple |
| 8 | Should War Drum be kept off Renown by ranking on unboosted clan XP? | no. Renown is labelled all-time clan XP. Honor is the fair board |
| 9 | Should the weekly Honor top 10 earn a title? | no rewards |
| 10 | Is +10% team XP the right size for Patron's Blessing? | yes |
| 11 | Should boosts last by matches (3 matches) and not by minutes? | minutes. The interview and the task say time-limited |
| 12 | Clan names from lists only, or typed names with Roblox text filtering? | lists only |
| 13 | Should looks include full ninja skins? They need new Part kits per ninja | no. Dyes and marks only in M7 |
| 14 | Should the Market tile be hidden until at least one Robux item is live? | no. LOOKS gives it a purpose |

---

## 22. Ideas for later

Out of M7 scope. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| Season track with a free row and a looks-only premium row | Aether's battle pass shape [R12], kept inside the fair-play rules. Needs a content calendar |
| Endless mode as the true home for uncapped Training, with its own board | gives deep ranks a place where no ceiling is the point [R3] |
| Mentor bonus: a veteran who wins with a player under Clan Level 5 earns a title track | rewards carrying, the best case of the War Banner |
| Best-time boards per map with team size classes and a server-side sanity floor | speed play, once anti-abuse has data |
| Squad presets (and the `presets` pass) | the field exists [R2 M5-19] |
| Team speed vote at x1.5 (and the `swift` pass) | comfort for farming. Needs a phone test |
| Per-ninja skins in `units.owned[uid].skin` | the field exists [R4] |
| Gift a boost charge to a teammate from the feed | a gift with no ticket [R15] |
| Clan Path chapter 2 with Nightfall and Oath goals | more free looks |
| Weekly omen Order: win with an extra omen for bonus Honor | pairs with M6's daily omen idea |
| Open Cloud tool to prune old weekly boards and to send mail | owner tooling |
| Limited-time looks rotation in the LOOKS tab, with no countdown pressure | fresh sinks for koban |
| "Clan stores" lobby prop that shows the server's lit boosts | a social nudge without a pop-up |
| Board of friends' Honor on the lobby wall as a world object | Ranks without opening a panel |
| Catch-up XP: +25% clan XP under level 10 when a teammate is over level 20 | closes the level gap between friends faster |
