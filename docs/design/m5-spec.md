# Shadow Clan Defense: M5 design spec (roster and collection)

Written 2026-12-11 by the designer. Covers milestone M5 of `docs/06-autonomous-plan.md`.

Scope: 16 ninjas (4 per element, 4 rarities), five new unit traits, look data for the 12 new ninjas, recruiting with koban, odds and pity, duplicates that feed stars, the full Ninjas panel with a 5 slot squad, the Recruit panel and its reveal, the squad on the match hotbar, balance against M2's four, server checks, tests, build slices.

Not in scope: any real-money path, a second saved currency, trading, selling or releasing ninjas, squad presets, skins, forge and gear (M6), quests and clan perks (M7), new maps.

Reference ids like [R13] point to section 1. Every major choice cites what it is grounded in. Names, numbers and layouts are ours.

The look of both panels is owned by `docs/design/ui-system.md` (4.6 Ninjas, 4.7 Recruit, 2.4 cards, 3 motion). This spec owns rules, numbers, data, flows and server behaviour. Where both give a size, `ui-system.md` wins. Where `ui-system.md` 4.7 says "placeholder", the number here is the real one.

---

## 0. What changes from M4

| Today (after M4) | M5 |
|---|---|
| 4 ninjas, all Common, one per element [R11] | 16 ninjas. Each element has a Common, a Rare, an Epic and a Legendary |
| Traits: splash and slow [R7] | Adds burn, chain, stun, soak and rally |
| Every profile owns the 4 starters. Nothing else can be owned [R8] | New ninjas come from the Recruit panel, paid with koban |
| NINJAS is a read-only strip of 4 cards [R8 4.5] | Full panel: squad strip, detail, element tabs, collection grid |
| Squad is fixed. Slot 5 is empty [R7, R8] | The player picks any 5 owned ninjas. Slot 5 is open to everyone |
| Belt shows one tile | Belt shows NINJAS and RECRUIT |
| Unit damage grows with Level only [R8 7.2] | Level and stars. Stars come from duplicate recruits |
| All ninjas share one look with a different accent [R11] | Each ninja has its own weapon, headgear and rarity trim |

Owner rules kept: earned currency only, no prices in Robux [R9 A2]. Four elements [R9 A3]. Part-built looks, catalog ids stay 0 [R9 A4]. UPGRADE, TARGET, SELL stay [R9 A5]. Our panel layouts, not Aether's [R9 A6]. Server owns state. All numbers in `src/shared/`. Touch first, 44 px.

---

## 1. References

How to read: the four Aether frames in R2 to R5 were opened for this spec. Web pages were read on 2026-12-11. Guide sites disagree with each other on some numbers. Those are marked **unverified** and no number here depends on one alone.

### Project sources

| Id | Source | What it informed |
|---|---|---|
| R1 | `docs/04-aether-teardown.md` sections 4, 5, 10 and `docs/aether/v1a-log.md` (summon rows) | Summon costs 100 for one, 900 for ten. Pity counters as text. A 7.4 s reveal that cannot be shortened unless SKIP is on. First open pops in for 2 s. Towers panel: 3/100 cap, detail card, EQUIP. Start state 200 coins, guide quest "Summon 2 Units" |
| R2 | `docs/aether/frames/v1a_0139_summon_panel.jpg` | Three featured units on a stage with rarity words. A "DROP RATE" button with a label. A SKIP toggle. Three pity rows. Banner timer at the top. 10x price in red when short |
| R3 | `docs/aether/frames/v1a_0144_summon_reveal.jpg` | Reveal end state: unit centred, name, rarity word under it, "Tap to close" |
| R4 | `docs/aether/frames/v1a_0206_towers_list.jpg` | Roster before a pick: grid left, empty detail right with zero chips, grey EQUIP, search bar, tool column, hotbar still visible under the panel |
| R5 | `docs/aether/frames/v1a_0233_towers_detail.jpg` | Detail: name, rarity, model, placement limit chip (12), three stat chips, UNEQUIP, skin badge |
| R6 | `docs/design/ui-system.md` 1.2, 2.4, 2.11, 3, 4.5, 4.6, 4.7, 7.3, 7.4, 7.6 | Card border is the element, rarity is pips and a word. Ninjas and Recruit layouts. Reveal beat of 3.2 s. Kit API. "Recruit costs, batch size and guarantee count: M5 spec decides" |
| R7 | `docs/design/m2-spec.md` 4, 5, 9.4, 11, 13 | The four roles and their stat tables. Coins per point of DPS near 12. Caps. Guard checks C1 to C4 and the refusal log. Balance method and the reference build |
| R8 | `docs/design/m4-spec.md` 4.5, 5.5, 6.5 to 6.8, 7, 9.3, 12.1 | Profile schema v1 (`units.owned`, `stars`, `loadout.slots`, `recruit.pity`), schema rules 1 to 11, koban, rewards per match, Level 1 to 25, `Loadout` event, mock services, DevChecks hooks, NINJAS lite panel id |
| R9 | `docs/06-autonomous-plan.md`, `docs/decisions.md`, `docs/02-interview.md` | M5 row and accept line "recruit, equip, deploy a new unit in a match". Standing rules. A2, A3, A4, A5, A6, M4-8, M4-10, M4-12, M4-20. Tone 13+, cool and serious |
| R10 | `docs/testing.md` | Studio MCP: one server, one client, `execute_luau`, the DevChecks bridge, fresh `require` cache per call |
| R11 | `src/shared/Units.luau`, `Looks.luau`, `Elements.luau`, `Config.luau`, `src/server/Match/Towers.luau`, `Enemies.luau` | Unit row shape. `Looks.Piece` and `Looks.Look` types. `Looks.ninja(label, accent)`. The splash loop and `Enemies.applySlow`. `HOTBAR_SLOTS = 5`, `START_COINS = 500` |
| R12 | `docs/design/art-direction.md` 3.4, 3.5 | Rules for Part pieces: no bare box, break the outline by 0.8 stud, three tones, no Neon, sway. The four Common weapons (kunai, fan, staff, naginata) |

### Roblox platform docs

| Id | Source | What it informed |
|---|---|---|
| R13 | Paid random items policy, https://create.roblox.com/docs/production/monetization/paid-random-items | The rule covers random items bought with Robux or with currency that can be bought with Robux. Then: every outcome with its numerical odds as percentages that total 100%, shown before the spend. A pop-up list is allowed if its button has a word on it, not only an icon. Pity and luck boosts count as odds modifiers and must be explained before the spend. Odds must update when they change for that user. Restricted users (`ArePaidRandomItemsRestricted`) need another path or a block, and may not trade the results. Rewards that involve no payment need no disclosure |
| R14 | PolicyService reference, https://create.roblox.com/docs/reference/engine/classes/PolicyService | `GetPolicyInfoForPlayerAsync` yields and is used inside `pcall`. Field `ArePaidRandomItemsRestricted` |

### Other games

| Id | Game and page | Facts used |
|---|---|---|
| R15 | Anime Vanguards, summon rates. https://seemeta.com/en/anime-vanguards/summon-rates | 50 gems per summon. Rare 75.5%, Epic 20%, Legendary 4%, Mythic 0.5%. Legendary guaranteed after 50 summons, Mythic after 400. Featured slots take a fixed share of their rarity |
| R16 | Anime Defenders, pity guide. https://www.gamezebo.com/walkthroughs/anime-defenders-pity-guide/ | Counter shown under the featured units. Legendary at 50, Mythic at 400. Pulling the rarity early resets the counter. A limited banner's counter is lost when the banner ends, which the guide warns about |
| R17 | All Star Tower Defense, summoning guide. https://bloxmeta.gg/games/all-star-td/guides/summoning-guide (**unverified**, one source) | 50 gems for one, 450 for ten (10% off). Top tier 3%. Each batch guarantees a mid tier or better. Hard guarantee at 90. Rate-up banners rotate every 5 to 7 days |
| R18 | Tower Defense Simulator, towers. https://bloxodes.com/wiki/tower-defense-simulator/towers | Two free starter towers. Others are bought outright with coins (100 to 4,000) or need an account level. Placement limits per tower: support towers 4 to 6, strong towers 5 to 10, basic towers unlimited |
| R19 | Bloons TD 6, heroes. https://bloxodes.com/wiki/bloons-td-6/heroes | "Only one hero can be placed per player in each game." Heroes unlock with earned currency plus a level. Each hero has one clear job (economy, long range, close range) |
| R20 | Clash Royale, Supercell blog posts on card levels and max level copies (read through search summaries, **unverified**) | Duplicate cards fill an upgrade meter on the card. Copies of a maxed card turn into another currency. Commons need far more copies than Legendaries |
| R21 | Anime Vanguards, selling and ascension guides (search summaries, **unverified**). https://blog.usro.net/2025/04/how-to-sell-units-in-anime-vanguards-step-by-step-guide/ and https://www.gameskinny.com/tips/how-to-ascend-a-unit-in-anime-vanguards/ | Duplicates sit in the inventory as separate units. Ascension eats copies by hand. Selling is one unit at a time. Guides warn players not to auto-sell |
| R22 | Tower Defense Simulator, loadouts. https://progameguides.com/roblox/best-loadouts-for-roblox-tower-defense-simulator/ (search summary, **unverified**) | A loadout is five towers, locked once the match starts |

### Gaps

- The policy [R13] does not say whether a random item paid for with a currency that can only be earned is covered. Read literally it is not. This spec meets the disclosure rules anyway (6.8), so a later paid path needs no rework. The owner decides any paid path [R9 A2].
- The PolicyService page [R14] lists only some fields. `IsPaidItemTradingAllowed` is named in [R13] only. M5 has no trading, so it does not matter yet.
- All Star Tower Defense duplicate and star rules were not found. Fandom wikis refuse automated reading, as in earlier specs.
- Anime Vanguards and Anime Defenders rates differ between guides [R15, R16]. Only the shape is used: a few percent for the top rarity, a guarantee near 50.
- No footage of Aether's 10x reveal, its drop rate list, or a duplicate summon. Those flows are ours.
- No Roblox tower defense game with stun, soak or rally was read for numbers. Those traits are tuned against M2's own tables (section 10).

---

## 2. Names

All names are ours. Japanese words are plain vocabulary, not characters from another work. None repeats a boss or oni name from M2.

| Thing | Name | Note |
|---|---|---|
| Recruit action | Call | buttons read CALL 1 and CALL 5 [R6] |
| Banner | Calling Scroll | four of them, one per element |
| Epic guarantee | Oath Card | ten stamps [R6] |
| Legendary guarantee | Legend Oath | a bar under the stamps |
| Duplicate | copy | "COPY +1" |
| Duplicate progress | stars | 0 to 5 per ninja |
| The five hotbar ninjas | squad | as in M4 |
| Saved level | Level | unchanged [R9 M4-12] |
| In-match upgrade | Tier | unchanged [R9 M4-12] |

| Element | Common (M2) | Rare | Epic | Legendary |
|---|---|---|---|---|
| Fire | Kaen "flame" | Okibi "ember" | Noroshi "signal fire" | Hinowa "ring of fire" |
| Wind | Soyo "breeze" | Oroshi "mountain wind" | Tsumuji "whirlwind" | Nowaki "autumn storm" |
| Earth | Iwao "rock" | Tsubute "thrown stone" | Jinari "ground rumble" | Ishizue "cornerstone" |
| Water | Shizuku "droplet" | Sazanami "ripples" | Mizore "sleet" | Yunagi "evening calm" |

Unit ids are the names in lower case: `okibi`, `noroshi`, `hinowa`, `oroshi`, `tsumuji`, `nowaki`, `tsubute`, `jinari`, `ishizue`, `sazanami`, `mizore`, `yunagi`.

---

## 3. Roster

### 3.1 The grid

One ninja per element per rarity. 16 in all. A player can read the whole collection as a 4 by 4 grid, and every element has a job at every rarity.

| | Common | Rare | Epic | Legendary |
|---|---|---|---|---|
| Fire | Kaen: Striker | Okibi: Burner | Noroshi: Rally | Hinowa: Inferno |
| Wind | Soyo: Rapid | Oroshi: Sniper | Tsumuji: Chain | Nowaki: Storm |
| Earth | Iwao: Splash | Tsubute: Breaker | Jinari: Stunner | Ishizue: Quake |
| Water | Shizuku: Slow | Sazanami: Wave | Mizore: Soak | Yunagi: Stillness |

| Role | One line | Good against | Weak against |
|---|---|---|---|
| Striker (M2) | single target, medium everything | anything | nothing in particular |
| Rapid (M2) | single target, very fast, short reach | runners | brutes |
| Splash (M2) | hits a radius, slow | packs at a gate | lone bosses |
| Slow (M2) | light damage, slows one oni | protects gates | does little damage |
| Burner | light hit that sets the oni on fire | steady streams of medium oni | a lone boss |
| Sniper | huge reach, heavy hit, very slow | brutes and bosses far from the gate | runners in numbers |
| Breaker | heaviest single hit, shortest reach | brutes and bosses at the gate | packs of grunts (wasted damage) |
| Wave | small fast splash | grunt packs | brutes |
| Rally | weak attacker. Ninjas near it deal more damage | big clusters, co-op | playing alone with few units |
| Chain | each hit jumps to nearby oni | packs | a lone boss |
| Stunner | each hit stops the oni for a moment | gates under attack | bosses (a quarter of the stun) |
| Soak | each hit makes the oni take more damage from everyone | bosses, co-op | small teams |
| Inferno | splash that burns | everything in a pack | a lone boss |
| Storm | very fast chain | packs and runners | costs most of a match's coins |
| Quake | big splash that stuns | packs at a gate | low damage for the price |
| Stillness | slows every oni in a radius | whole waves | does little damage |

Why these: every reference collector gives each unit one clear job and prices support units by what they add to others [R18, R19]. M2's four cover the classic split [R7]. The new ones add the jobs that split cannot do: damage over time, reach, crowd control, and two team buffs that make co-op squads talk to each other [R9 interview: co-op 1 to 4].

### 3.2 What rarity means

| Rarity | Pips [R6] | Match price to place | Field limit per player | Power at equal coins | Recruit odds (6.4) |
|---|---|---|---|---|---|
| Common | 1 | 250 to 400 | 3 to 6 (M2) | baseline | 60% |
| Rare | 2 | 350 to 450 | 3 to 4 | about the same damage per coin, a sharper job | 28% |
| Epic | 3 | 550 to 600 | 2, or 1 for Rally | a strong trait | 9% |
| Legendary | 4 | 900 to 1,000 | 1 | about 25% more pack damage per coin, or a wave-wide effect | 3% |

Rules:

- **Rarer is narrower and denser, not simply better.** A Legendary does the work of two or three Commons in one field slot, but costs most of a match's coins and is poor at something (section 10). A squad of five Legendaries cannot even start a match (7.2).
- **Field limits fall with rarity.** Tower Defense Simulator limits its strong and support towers to 4 to 10 [R18]. Bloons allows one hero [R19]. Aether shows a limit chip per unit [R5]. One Legendary per player keeps co-op fair between a veteran and a new friend [R8 open question 6].
- **The four Commons are never outclassed at their own job per coin.** M2's balance was tuned on them [R7] and every player owns them.
- Card border stays the element. Rarity is pips, the rarity word and the frame treatment in `ui-system.md` 1.2 [R6].

### 3.3 New traits

All traits are fields on a tier row, like `splash` and `slow` today [R11]. One rule covers every trait: **an effect applies to every oni the hit touches** (the main target, splash targets, chain targets). That makes Hinowa, Ishizue and Yunagi fall out of the same code as the simple units.

| Trait | Fields | Rule |
|---|---|---|
| Burn | `burn` (damage per second), `burnTime` | The oni takes `burn x 0.5` every 0.5 s for `burnTime`. The wheel and the attacker's power factor apply, fixed when the burn is applied. One burn per oni. A new burn replaces the old one only if it is as strong or stronger, then the time resets (same rule as slow [R7]). A kill by burn pays the ninja's owner. Bosses burn in full |
| Chain | `chain` (jumps), `chainFalloff`, `Config.CHAIN_RANGE = 8` | After the main hit, the shot jumps to the nearest living oni within 8 studs of the oni just hit that this shot has not touched. Each jump deals the last hit x `chainFalloff`. The wheel applies per oni |
| Stun | `stun` (seconds), `Config.STUN_IMMUNE = 3.0`, `Config.BOSS.stunFactor = 0.25` | The oni does not move and does not attack a gate. When the stun ends the oni cannot be stunned for 3.0 s. Bosses get a quarter of the time. A stunned oni can still be slowed, burned and soaked |
| Soak | `mark` (0.10 to 0.20), `markTime` | The oni takes `x (1 + mark)` from every hit and burn tick, from any player. One soak per oni. Stronger replaces, time resets |
| Rally | `aura` (0.10 to 0.20), `auraRadius` | Every other ninja within the radius, any owner, deals `x (1 + aura)`. Only the strongest rally counts. Worked out when a ninja is placed, upgraded or sold, not every frame |
| Area slow | `splash` with `slow` | From the one rule above. Slows do not stack [R7] |

Target picking. M2's Shizuku prefers oni that are not slowed [R7]. That becomes a data field `prefer`: `"unslowed"`, `"unburned"`, `"unstunned"` (not stunned and not immune), `"unsoaked"`. The ninja picks among preferred oni first, then applies its target mode. A second field `target` sets the default mode: Oroshi and Tsubute start on Strongest. The player can still cycle modes [R9 A5].

Damage for one hit, in this order:

```
floor( tierDamage x power x rally x soak x chainStep x wheel + 0.5 )
power = 1 + 0.02 x (Level - 1) + 0.04 x stars        (section 5)
```

New attributes for the client: oni `Burning`, `Stunned`, `Soaked`. Unit `Rallied`. Marks for them are in 9.5.

### 3.4 Stats

Columns: Damage per hit before the wheel. Range in studs. Cooldown in seconds. **Single** is damage per second on one oni that stays in range (burn counted as always on). **Ref** is the reference damage per second used for balance: splash counts 2.5 oni (Wave 2.2), a chain jump lands 70% of the time, a burn lands on an oni that is not yet burning 60% of the time. **Coins per Ref** is total spent divided by Ref. M2's Commons sit at 11 to 16 on the same measure [R7].

**Okibi** (Fire, Rare, Burner). Field limit 4. Prefers oni that are not burning.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 350) | 10 | 15 | 1.20 | burn 12/s for 3 s | 20.3 | 26.3 | 350 | 13.3 |
| 2 | 250 | 14 | 16 | 1.10 | burn 18/s for 3 s | 30.7 | 42.2 | 600 | 14.2 |
| 3 | 400 | 20 | 17 | 1.00 | burn 26/s for 3.5 s | 46.0 | 74.6 | 1,000 | 13.4 |
| 4 | 700 | 28 | 19 | 0.90 | burn 36/s for 4 s | 67.1 | 127.1 | 1,700 | 13.4 |

**Noroshi** (Fire, Epic, Rally). Field limit 1.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Total spent |
|---|---|---|---|---|---|---|---|
| 1 | (buy 600) | 14 | 16 | 1.00 | rally +10%, radius 10 | 14.0 | 600 |
| 2 | 450 | 20 | 17 | 0.95 | rally +13%, radius 11 | 21.1 | 1,050 |
| 3 | 650 | 28 | 18 | 0.90 | rally +16%, radius 12 | 31.1 | 1,700 |
| 4 | 950 | 40 | 20 | 0.80 | rally +20%, radius 14 | 50.0 | 2,650 |

Worth: at tier 4 it adds 20% of the damage of every ninja inside 14 studs. With 400 DPS around it that is 80 plus its own 50. With a 4 player cluster of 1,000 DPS it is 250. It is a co-op unit.

**Hinowa** (Fire, Legendary, Inferno). Field limit 1.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 950) | 40 | 17 | 1.50 | splash 7, burn 14/s for 3 s | 40.7 | 108.7 | 950 | 8.7 |
| 2 | 700 | 58 | 18 | 1.40 | splash 7.5, burn 20/s for 3 s | 61.4 | 167.9 | 1,650 | 9.8 |
| 3 | 1,000 | 82 | 19 | 1.30 | splash 8, burn 28/s for 3.5 s | 91.1 | 270.8 | 2,650 | 9.8 |
| 4 | 1,400 | 115 | 21 | 1.20 | splash 9, burn 38/s for 4 s | 133.8 | 429.6 | 4,050 | 9.4 |

On one boss it is 30 coins per point of DPS. Kaen is 12.8.

**Oroshi** (Wind, Rare, Sniper). Field limit 3. Default target Strongest.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 450) | 64 | 26 | 2.40 | none | 26.7 | 26.7 | 450 | 16.9 |
| 2 | 300 | 96 | 28 | 2.30 | none | 41.7 | 41.7 | 750 | 18.0 |
| 3 | 450 | 146 | 30 | 2.20 | none | 66.4 | 66.4 | 1,200 | 18.1 |
| 4 | 800 | 230 | 32 | 2.00 | none | 115.0 | 115.0 | 2,000 | 17.4 |

It looks expensive per point. Its reach covers up to 64 studs of the 205 stud lane against Kaen's 44 [R7], so it fires for much more of each wave. M2 measured units firing 45 to 60% of the time [R7 13.2].

**Tsumuji** (Wind, Epic, Chain). Field limit 2. `chainFalloff` 0.7.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 600) | 22 | 15 | 0.80 | 2 jumps | 27.5 | 50.4 | 600 | 11.9 |
| 2 | 450 | 33 | 16 | 0.75 | 2 jumps | 44.0 | 80.7 | 1,050 | 13.0 |
| 3 | 650 | 46 | 17 | 0.70 | 3 jumps | 65.7 | 136.2 | 1,700 | 12.5 |
| 4 | 950 | 66 | 18 | 0.60 | 3 jumps | 110.0 | 228.0 | 2,650 | 11.6 |

**Nowaki** (Wind, Legendary, Storm). Field limit 1. `chainFalloff` 0.6.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 900) | 13 | 16 | 0.30 | 2 jumps | 43.3 | 72.5 | 900 | 12.4 |
| 2 | 650 | 19 | 17 | 0.27 | 2 jumps | 70.4 | 117.7 | 1,550 | 13.2 |
| 3 | 900 | 28 | 18 | 0.24 | 3 jumps | 116.7 | 212.7 | 2,450 | 11.5 |
| 4 | 1,300 | 42 | 19 | 0.20 | 3 jumps | 210.0 | 382.9 | 3,750 | 9.8 |

**Tsubute** (Earth, Rare, Breaker). Field limit 4. Default target Strongest.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 400) | 62 | 13 | 1.70 | none | 36.5 | 36.5 | 400 | 11.0 |
| 2 | 300 | 94 | 14 | 1.60 | none | 58.8 | 58.8 | 700 | 11.9 |
| 3 | 450 | 144 | 15 | 1.50 | none | 96.0 | 96.0 | 1,150 | 12.0 |
| 4 | 750 | 224 | 16 | 1.40 | none | 160.0 | 160.0 | 1,900 | 11.9 |

Better per coin than Kaen on paper. It pays for that with the shortest reach in the game and with damage wasted on small oni (a 62 hit on a 50 HP Gaki).

**Jinari** (Earth, Epic, Stunner). Field limit 2. Prefers oni that can be stunned.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Total spent |
|---|---|---|---|---|---|---|---|
| 1 | (buy 550) | 24 | 15 | 1.60 | stun 0.6 s | 15.0 | 550 |
| 2 | 400 | 34 | 16 | 1.50 | stun 0.7 s | 22.7 | 950 |
| 3 | 600 | 48 | 17 | 1.40 | stun 0.8 s | 34.3 | 1,550 |
| 4 | 900 | 68 | 18 | 1.20 | stun 1.0 s | 56.7 | 2,450 |

**Ishizue** (Earth, Legendary, Quake). Field limit 1.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 1,000) | 44 | 16 | 1.80 | splash 8, stun 0.5 s | 24.4 | 61.1 | 1,000 | 16.4 |
| 2 | 700 | 64 | 17 | 1.70 | splash 8.5, stun 0.6 s | 37.6 | 94.1 | 1,700 | 18.1 |
| 3 | 1,000 | 92 | 18 | 1.60 | splash 9, stun 0.7 s | 57.5 | 143.8 | 2,700 | 18.8 |
| 4 | 1,400 | 130 | 19 | 1.50 | splash 10, stun 0.8 s | 86.7 | 216.7 | 4,100 | 18.9 |

At tier 4 every oni in a 10 stud radius is stopped for 0.8 s of every 3.0 s at most. A pack at a gate deals up to 27% less gate damage.

**Sazanami** (Water, Rare, Wave). Field limit 3.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 450) | 18 | 15 | 0.90 | splash 5.5 | 20.0 | 44.0 | 450 | 10.2 |
| 2 | 300 | 26 | 16 | 0.85 | splash 6 | 30.6 | 67.3 | 750 | 11.1 |
| 3 | 450 | 38 | 17 | 0.80 | splash 6.5 | 47.5 | 104.5 | 1,200 | 11.5 |
| 4 | 800 | 56 | 18 | 0.70 | splash 7 | 80.0 | 176.0 | 2,000 | 11.4 |

**Mizore** (Water, Epic, Soak). Field limit 2. Prefers oni that are not soaked.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Total spent |
|---|---|---|---|---|---|---|---|
| 1 | (buy 550) | 14 | 17 | 1.10 | soak +10% for 4 s | 12.7 | 550 |
| 2 | 400 | 20 | 18 | 1.00 | soak +13% for 4 s | 20.0 | 950 |
| 3 | 600 | 28 | 19 | 0.90 | soak +16% for 5 s | 31.1 | 1,550 |
| 4 | 900 | 40 | 20 | 0.80 | soak +20% for 5 s | 50.0 | 2,450 |

**Yunagi** (Water, Legendary, Stillness). Field limit 1.

| Tier | Upgrade cost | Damage | Range | Cooldown | Trait | Single | Ref | Total spent | Coins per Ref |
|---|---|---|---|---|---|---|---|---|---|
| 1 | (buy 900) | 20 | 18 | 1.20 | splash 7, slow 40% for 3 s | 16.7 | 41.7 | 900 | 21.6 |
| 2 | 650 | 29 | 19 | 1.10 | splash 7.5, slow 45% for 3.5 s | 26.4 | 65.9 | 1,550 | 23.5 |
| 3 | 900 | 41 | 20 | 1.00 | splash 8, slow 50% for 4 s | 41.0 | 102.5 | 2,450 | 23.9 |
| 4 | 1,300 | 58 | 22 | 0.90 | splash 9, slow 55% for 4 s | 64.4 | 161.1 | 3,750 | 23.3 |

Cost shape: as in M2, each upgrade costs more than the last and the first upgrade is about two thirds of the buy price [R7 4.2]. Sell refund, the full refund before wave 1, the total cap per player (14, 10, 8, 7) and "ninjas never die" are unchanged [R7].

### 3.5 Unit row shape

`src/shared/Units.luau` keeps its shape [R11]. New optional fields only. Example:

```lua
{
	id = "hinowa", name = "Hinowa", element = "Fire", role = "Inferno", rarity = "Legendary",
	cost = 950, cap = 1,
	-- optional: prefer = "unburned", target = "Strongest", chainFalloff = 0.7
	levels = {
		{ damage = 40,  range = 17, cooldown = 1.50, splash = 7.0, burn = 14, burnTime = 3.0 },
		{ damage = 58,  range = 18, cooldown = 1.40, splash = 7.5, burn = 20, burnTime = 3.0, cost = 700 },
		{ damage = 82,  range = 19, cooldown = 1.30, splash = 8.0, burn = 28, burnTime = 3.5, cost = 1000 },
		{ damage = 115, range = 21, cooldown = 1.20, splash = 9.0, burn = 38, burnTime = 4.0, cost = 1400 },
	},
},
```

`Units.list` order is the collection order: by element in wheel order (Fire, Wind, Earth, Water), then by rarity. `src/shared/Rarity.luau` holds `ORDER = { "Common", "Rare", "Epic", "Legendary" }`, pips, and the tables in sections 5 and 6 that are keyed by rarity. The key `levels` keeps its name in data even though the screen says Tier [R9 M4-12].

---

## 4. Looks

Shape: `Looks.Piece` and `Looks.Look` exactly as in `src/shared/Looks.luau` [R11]. A ninja's look is the base ninja for its element plus a **kit**: its own weapon, headgear and rarity trim. Catalog ids stay out [R9 A4]. If M3 has landed the `unless` and `sway` piece fields from `art-direction.md` 3.5 [R12], kits may use them. They are optional.

### 4.1 Rules

| Rule | Value |
|---|---|
| Base | `Looks.ninja(name, Looks.Element[element])` today, or `Looks.Sheet.Ninja(element)` once M3's sheet exists [R12] |
| Kit | `src/shared/UnitLooks.luau`: `[unitId] = { remove = { pieceName }, pieces = { Piece } }`. `UnitLooks.get(unitId)` returns a full `Look`: base, minus `remove`, plus rarity trim, plus kit pieces |
| Weapon | every kit removes the base weapon (`Sheath`, `Guard`, `Grip`) and adds its own. No two ninjas share a weapon silhouette |
| Outline | each kit has one piece that sticks out past the body by 0.8 stud or more [R12 rule 2] |
| Tones | dark base, mid trim, the element accent. Legendaries add gold (214, 170, 58). No Neon [R12 rules 3, 4] |
| Piece budget | kit and trim together add at most 6 pieces for Common and Rare, 9 for Epic, 12 for Legendary. `art-direction.md` allows 14 Parts on a normal unit [R12 rule 5]. Epics and Legendaries go over it. Their field limits (2 and 1) keep the total on screen low |
| The four Commons | unchanged. They keep the weapons M3 gives them [R12] |

Rarity trim, added by `Looks.rarityTrim(rarity, accent)`:

| Rarity | Trim pieces | Reads as |
|---|---|---|
| Common | none | plain cloth |
| Rare | `BracerL`, `BracerR`: steel forearm guards | a glint on the arms |
| Epic | bracers, plus `Mantle`: a short back cape in the accent darkened 35% | a second accent block from behind |
| Legendary | gold bracers, a long `Mantle`, `CrestL` and `CrestR` in gold on the brow, gold `Knot` | gold on head, arms and waist |

### 4.2 Silhouettes

The contract for each look is its silhouette line. A builder may move any offset to make the line true. Check: each ninja is named correctly from a black fill at 64 px tall [R12 acceptance style].

| Ninja | Weapon and headgear | One-line silhouette |
|---|---|---|
| Okibi | iron fire pot hanging from the right hand, torch on the back | round pot swinging low |
| Noroshi | tall pole with a banner on the back, flat war hat, short baton | banner above the head |
| Hinowa | great ring blade across the back, gold brow crest | a disc behind the shoulders |
| Oroshi | tall bow in the left hand, quiver | the tallest thin line, at the side |
| Tsumuji | giant four-point pinwheel blade on the back | an X behind the body |
| Nowaki | an open fan in each hand, very long headband streamers | two flat fans out wide |
| Tsubute | stone maul over the right shoulder | hammer head above the shoulder |
| Jinari | oversized stone gauntlets | huge fists |
| Ishizue | stone slab shield on the left arm, helmet crest | a wall on one side |
| Sazanami | water gourd on the back, ladle | two stacked balls on the back |
| Mizore | closed paper umbrella carried across the lower back | a long horizontal bar at the waist |
| Yunagi | tall ring-headed staff, long coat tails | a staff with a ring above the head |

### 4.3 Kit data

First pass. `at` positions are multiples of the parent's size, as the type says [R11]. Front is -Z. Offsets assume a scale 1 block R15 body (UpperTorso about 2 x 1.6 x 1, a hand about 1 x 0.3 x 1). The builder checks every kit in the Lookbook scene and nudges offsets. The silhouette table is the contract, not these numbers.

```lua
local C, V, A, rad = Color3.fromRGB, Vector3.new, CFrame.Angles, math.rad
local CLOTH, TRIM, INK = C(38, 40, 48), C(70, 74, 88), C(22, 22, 26)
local STEEL, IRON, GOLD = C(176, 182, 194), C(92, 94, 100), C(214, 170, 58)
local WOOD, STONE, PAPER, GOURD = C(96, 66, 44), C(124, 118, 108), C(244, 236, 220), C(170, 120, 64)
local NO_KATANA = { "Sheath", "Guard", "Grip" }

-- accent = Looks.Element[element]. dark = accent:Lerp(Color3.new(0, 0, 0), 0.35)
local function kits(accent: Color3, dark: Color3) return {

okibi = { remove = NO_KATANA, pieces = {
	{ name = "PotChain", on = "RightHand", size = V(0.06, 0.6, 0.06), at = CFrame.new(0, -1.2, 0), color = IRON, mat = "Metal" },
	{ name = "Pot", on = "RightHand", shape = "Ball", size = V(0.95, 0.95, 0.95), at = CFrame.new(0, -3.6, 0), color = IRON, mat = "Metal" },
	{ name = "PotRim", on = "Pot", shape = "Cylinder", size = V(0.12, 0.72, 0.72), at = CFrame.new(0, 0.44, 0) * A(0, 0, rad(90)), color = INK, mat = "Metal" },
	{ name = "Ember", on = "Pot", shape = "Ball", size = V(0.5, 0.5, 0.5), at = CFrame.new(0, 0.5, 0), color = accent },
	{ name = "Torch", on = "UpperTorso", size = V(0.14, 2.2, 0.14), at = CFrame.new(0.1, 0, 0.62) * A(0, 0, rad(-32)), color = WOOD, mat = "Wood" },
	{ name = "TorchHead", on = "Torch", size = V(0.32, 0.42, 0.32), at = CFrame.new(0, 0.55, 0), color = accent, mat = "Fabric" },
} },

noroshi = { remove = NO_KATANA, pieces = {
	{ name = "Pole", on = "UpperTorso", size = V(0.12, 4.8, 0.12), at = CFrame.new(-0.2, 0.9, 0.62), color = WOOD, mat = "Wood" },
	{ name = "Banner", on = "Pole", size = V(1.2, 1.9, 0.06), at = CFrame.new(5.4, 0.28, 0), color = accent, mat = "Fabric", sway = 6 },
	{ name = "BannerBar", on = "Pole", size = V(1.3, 0.1, 0.1), at = CFrame.new(5.4, 0.49, 0), color = INK, mat = "Wood" },
	{ name = "WarHat", on = "Head", shape = "Cylinder", size = V(0.22, 2.0, 2.0), at = CFrame.new(0, 0.6, 0) * A(0, 0, rad(90)), color = INK, mat = "Metal" },
	{ name = "WarHatRim", on = "WarHat", shape = "Cylinder", size = V(0.08, 2.1, 2.1), at = CFrame.new(-0.4, 0, 0), color = accent, mat = "Fabric" },
	{ name = "Baton", on = "RightHand", size = V(0.1, 1.2, 0.1), at = CFrame.new(0, 0, -0.5) * A(rad(70), 0, 0), color = INK, mat = "Wood" },
	{ name = "BatonTuft", on = "Baton", size = V(0.3, 0.4, 0.3), at = CFrame.new(0, 0.6, 0), color = PAPER, mat = "Fabric", sway = 8 },
} },

hinowa = { remove = NO_KATANA, pieces = {
	{ name = "Wheel", on = "UpperTorso", shape = "Cylinder", size = V(0.12, 3.0, 3.0), at = CFrame.new(0, 0.15, 0.7) * A(0, rad(90), 0), color = GOLD, mat = "Metal" },
	{ name = "WheelCore", on = "Wheel", shape = "Cylinder", size = V(0.14, 2.1, 2.1), at = CFrame.new(0, 0, 0), color = CLOTH, mat = "Metal" },
	{ name = "WheelGrip", on = "Wheel", size = V(0.16, 0.3, 2.1), at = CFrame.new(0, 0, 0), color = dark, mat = "Fabric" },
	{ name = "WheelEdge", on = "Wheel", shape = "Cylinder", size = V(0.06, 3.2, 3.2), at = CFrame.new(0, 0, 0), color = accent, mat = "Metal" },
} },

oroshi = { remove = NO_KATANA, pieces = {
	{ name = "BowUpper", on = "LeftHand", size = V(0.1, 2.5, 0.12), at = CFrame.new(0, 4.0, -0.5) * A(rad(-8), 0, 0), color = INK, mat = "Wood" },
	{ name = "BowLower", on = "LeftHand", size = V(0.1, 2.0, 0.12), at = CFrame.new(0, -3.2, -0.5) * A(rad(8), 0, 0), color = INK, mat = "Wood" },
	{ name = "BowGrip", on = "LeftHand", size = V(0.16, 0.5, 0.18), at = CFrame.new(0, 0.3, -0.5), color = accent, mat = "Fabric" },
	{ name = "Quiver", on = "UpperTorso", shape = "Cylinder", size = V(1.6, 0.4, 0.4), at = CFrame.new(0.15, 0.05, 0.66) * A(0, 0, rad(60)), color = TRIM, mat = "Fabric" },
	{ name = "Fletch", on = "Quiver", size = V(0.3, 0.3, 0.3), at = CFrame.new(0.6, 0, 0), color = accent, mat = "Fabric" },
} },

tsumuji = { remove = NO_KATANA, pieces = {
	{ name = "BladeA", on = "UpperTorso", size = V(0.34, 3.4, 0.08), at = CFrame.new(0, 0.1, 0.66) * A(0, 0, rad(45)), color = STEEL, mat = "Metal" },
	{ name = "BladeB", on = "UpperTorso", size = V(0.34, 3.4, 0.08), at = CFrame.new(0, 0.1, 0.7) * A(0, 0, rad(-45)), color = STEEL, mat = "Metal" },
	{ name = "Hub", on = "UpperTorso", shape = "Cylinder", size = V(0.16, 0.8, 0.8), at = CFrame.new(0, 0.1, 0.72) * A(0, rad(90), 0), color = accent, mat = "Metal" },
	{ name = "HubPin", on = "Hub", shape = "Cylinder", size = V(0.2, 0.3, 0.3), at = CFrame.new(0, 0, 0), color = INK, mat = "Metal" },
} },

nowaki = { remove = NO_KATANA, pieces = {
	{ name = "FanR", on = "RightHand", size = V(1.9, 1.2, 0.06), at = CFrame.new(0.9, 1.6, -0.3) * A(0, 0, rad(-20)), color = PAPER, mat = "Fabric" },
	{ name = "FanRimR", on = "FanR", size = V(1.0, 0.1, 1.4), at = CFrame.new(0, 0.5, 0), color = accent, mat = "Fabric" },
	{ name = "FanL", on = "LeftHand", size = V(1.9, 1.2, 0.06), at = CFrame.new(-0.9, 1.6, -0.3) * A(0, 0, rad(20)), color = PAPER, mat = "Fabric" },
	{ name = "FanRimL", on = "FanL", size = V(1.0, 0.1, 1.4), at = CFrame.new(0, 0.5, 0), color = accent, mat = "Fabric" },
	{ name = "StreamerL", on = "Head", size = V(0.14, 2.4, 0.06), at = CFrame.new(-0.12, -0.7, 0.66) * A(rad(-14), 0, rad(10)), color = accent, mat = "Fabric", sway = 10 },
	{ name = "StreamerR", on = "Head", size = V(0.14, 2.1, 0.06), at = CFrame.new(0.12, -0.6, 0.66) * A(rad(-14), 0, rad(-10)), color = accent, mat = "Fabric", sway = 10 },
} },

tsubute = { remove = NO_KATANA, pieces = {
	{ name = "MaulShaft", on = "UpperTorso", size = V(0.2, 3.6, 0.2), at = CFrame.new(0.3, 0.35, 0.62) * A(0, 0, rad(-24)), color = WOOD, mat = "Wood" },
	{ name = "MaulHead", on = "MaulShaft", size = V(1.2, 0.8, 0.8), at = CFrame.new(0, 0.42, 0), color = STONE, mat = "Slate" },
	{ name = "MaulBand", on = "MaulHead", size = V(0.2, 0.86, 0.86), at = CFrame.new(0, 0, 0), color = IRON, mat = "Metal" },
	{ name = "Cord", on = "UpperTorso", fit = true, size = V(0.14, 1.2, 1.06), at = CFrame.new(0, 0, 0) * A(0, 0, rad(-38)), color = accent, mat = "Fabric" },
} },

jinari = { remove = NO_KATANA, pieces = {
	{ name = "FistR", on = "RightHand", size = V(1.0, 1.0, 1.0), at = CFrame.new(0, -0.6, 0), color = STONE, mat = "Slate" },
	{ name = "FistL", on = "LeftHand", size = V(1.0, 1.0, 1.0), at = CFrame.new(0, -0.6, 0), color = STONE, mat = "Slate" },
	{ name = "KnuckleR", on = "FistR", size = V(1.06, 0.2, 1.06), at = CFrame.new(0, -0.2, 0), color = IRON, mat = "Metal" },
	{ name = "KnuckleL", on = "FistL", size = V(1.06, 0.2, 1.06), at = CFrame.new(0, -0.2, 0), color = IRON, mat = "Metal" },
	{ name = "CuffR", on = "RightLowerArm", fit = true, size = V(1.2, 0.4, 1.2), at = CFrame.new(0, -0.3, 0), color = accent, mat = "Fabric" },
	{ name = "CuffL", on = "LeftLowerArm", fit = true, size = V(1.2, 0.4, 1.2), at = CFrame.new(0, -0.3, 0), color = accent, mat = "Fabric" },
} },

ishizue = { remove = NO_KATANA, pieces = {
	{ name = "Slab", on = "LeftLowerArm", size = V(0.4, 3.0, 1.9), at = CFrame.new(-0.7, -0.2, -0.2), color = STONE, mat = "Slate" },
	{ name = "SlabBandTop", on = "Slab", size = V(0.46, 0.18, 1.96), at = CFrame.new(0, 0.3, 0), color = GOLD, mat = "Metal" },
	{ name = "SlabBandLow", on = "Slab", size = V(0.46, 0.18, 1.96), at = CFrame.new(0, -0.3, 0), color = GOLD, mat = "Metal" },
	{ name = "SlabSeal", on = "Slab", size = V(0.44, 0.7, 0.7), at = CFrame.new(-0.05, 0, 0) * A(rad(45), 0, 0), color = accent, mat = "Fabric" },
	{ name = "Helm", on = "Head", fit = true, size = V(1.14, 0.4, 1.14), at = CFrame.new(0, 0.42, 0), color = IRON, mat = "Metal" },
} },

sazanami = { remove = NO_KATANA, pieces = {
	{ name = "GourdLow", on = "UpperTorso", shape = "Ball", size = V(1.2, 1.2, 1.2), at = CFrame.new(0, -0.25, 0.95), color = GOURD },
	{ name = "GourdTop", on = "GourdLow", shape = "Ball", size = V(0.8, 0.8, 0.8), at = CFrame.new(0, 0.7, 0), color = GOURD },
	{ name = "GourdCord", on = "GourdLow", shape = "Cylinder", size = V(0.14, 0.7, 0.7), at = CFrame.new(0, 0.42, 0) * A(0, 0, rad(90)), color = accent, mat = "Fabric" },
	{ name = "Stopper", on = "GourdTop", size = V(0.2, 0.24, 0.2), at = CFrame.new(0, 0.6, 0), color = WOOD, mat = "Wood" },
	{ name = "Ladle", on = "RightHand", size = V(0.1, 1.5, 0.1), at = CFrame.new(0, 0, -0.5) * A(rad(60), 0, 0), color = WOOD, mat = "Wood" },
	{ name = "LadleCup", on = "Ladle", shape = "Cylinder", size = V(0.24, 0.34, 0.34), at = CFrame.new(0, 0.5, 0), color = WOOD, mat = "Wood" },
} },

mizore = { remove = NO_KATANA, pieces = {
	{ name = "Umbrella", on = "LowerTorso", shape = "Cylinder", size = V(3.8, 0.16, 0.16), at = CFrame.new(0, 0.3, 0.75), color = WOOD, mat = "Wood" },
	{ name = "Canopy", on = "Umbrella", shape = "Cylinder", size = V(2.2, 0.44, 0.44), at = CFrame.new(-0.1, 0, 0), color = accent, mat = "Fabric" },
	{ name = "CanopyRing", on = "Umbrella", shape = "Cylinder", size = V(0.24, 0.5, 0.5), at = CFrame.new(-0.1, 0, 0), color = PAPER, mat = "Fabric" },
	{ name = "Tip", on = "Umbrella", shape = "Cylinder", size = V(0.3, 0.1, 0.1), at = CFrame.new(-0.52, 0, 0), color = IRON, mat = "Metal" },
} },

yunagi = { remove = NO_KATANA, pieces = {
	{ name = "Staff", on = "RightHand", size = V(0.14, 5.4, 0.14), at = CFrame.new(0, 3.0, -0.5), color = INK, mat = "Wood" },
	{ name = "Ring", on = "Staff", shape = "Cylinder", size = V(0.08, 1.1, 1.1), at = CFrame.new(0, 0.56, 0) * A(0, rad(90), 0), color = GOLD, mat = "Metal" },
	{ name = "RingCore", on = "Ring", shape = "Cylinder", size = V(0.1, 0.7, 0.7), at = CFrame.new(0, 0, 0), color = accent, mat = "Metal" },
	{ name = "CoatL", on = "LowerTorso", size = V(0.8, 2.0, 0.08), at = CFrame.new(-0.24, -2.8, 0.56) * A(rad(6), 0, rad(4)), color = dark, mat = "Fabric", sway = 5 },
	{ name = "CoatR", on = "LowerTorso", size = V(0.8, 2.0, 0.08), at = CFrame.new(0.24, -2.8, 0.56) * A(rad(6), 0, rad(-4)), color = dark, mat = "Fabric", sway = 5 },
} },

} end
```

Hinowa, Nowaki, Ishizue and Yunagi also get the Legendary trim from 4.1. Portraits on cards come from `Ui.portrait` with `UnitLooks.get(unitId)` [R6].

---

## 5. Progress: Level and stars

Level is M4's, unchanged: 1 to 25, XP from matches, +2% damage per Level [R8 7.2]. M5 adds stars.

| Item | Value |
|---|---|
| Stars | 0 to 5 per ninja. Shown as 5 diamond pips under the name, lit in `GOLD` |
| Source | duplicate recruits only. A copy of a ninja you own goes into that ninja |
| Effect | +4% damage per star, added to the Level bonus. `power = 1 + 0.02 x (Level - 1) + 0.04 x stars` |
| Max power | Level 25 with 5 stars: x1.68 |
| Merge | automatic. When copies reach the next star's need, the star is added in the same step and the copies are spent |
| Past 5 stars | each further copy pays koban back (below) |

Copies needed for the next star:

| Rarity | Star 1 | Star 2 | Star 3 | Star 4 | Star 5 | Total | Koban for a copy past 5 stars |
|---|---|---|---|---|---|---|---|
| Common | 2 | 4 | 6 | 8 | 10 | 30 | 20 |
| Rare | 1 | 2 | 3 | 4 | 5 | 15 | 40 |
| Epic | 1 | 1 | 2 | 2 | 3 | 9 | 80 |
| Legendary | 1 | 1 | 1 | 2 | 2 | 7 | 200 |

Why this way:

- **One of each ninja, copies fold in.** Anime Vanguards keeps duplicates as separate units that the player must feed or sell one at a time, and guides warn about mistakes [R21]. Clash Royale folds copies into a meter on the card and needs more copies for common cards [R20]. Folding in is the touch-friendly choice: no inventory to manage, nothing to sell by accident, and "what did my duplicate do" has one answer.
- **Damage only**, as M4 chose for Level: range and cooldown changes would move where a ninja must stand [R8 7.2].
- **The refund is always below the price of a call** (at most 200 against 90), so koban cannot loop.
- **No sell or release in M5.** With one instance per ninja there is nothing to clear out. Aether's sell and broom tools are not needed [R4].

How this fits schema v1 [R8 6.8]. No version bump: rule 2 says a new field with a default needs none.

| Field | Use in M5 |
|---|---|
| `units.owned[uid]` | at most one instance per unit id. `src` is `"starter"` or `"recruit"` |
| `units.owned[uid].stars` | 0 to 5. Named in the M4 schema comment |
| `units.owned[uid].copies` | **new**, default 0. Copies banked toward the next star |
| `units.seen[unitId]` | set on first ownership. Drives the collection grid |
| `units.cap`, `locked` | not used in M5. Left as they are |
| `recruit.pulls` | total calls ever |
| `recruit.pity` | two keys: `oath` (calls since the last Epic or Legendary) and `legend` (calls since the last Legendary). The M4 comment keys this map by banner id. It is keyed by guarantee track instead, so a scroll change never wipes progress [R16] |
| `recruit.log` | **new**, default `{}`. Array of `{ t, id, r, k }` (time, unit id, rarity, kind `new`, `copy`, `star` or `koban`), newest last, cap 20 (rule 11) |
| `flags.firstCall` | set after the first call ever |
| `progress.stats.calls`, `stars` | counters |

Validate additions: `stars` is a whole number 0 to 5. `copies` is a whole number at or above 0 and below the next star's need. No two instances share a unit id. Every unit id exists in `Units`. A profile that fails gets the smallest fix (clamp, or fold two instances into one keeping the higher Level and summing copies) and a `warn`.

---

## 6. Recruit

### 6.1 Currency and price

| Item | Value | Grounding |
|---|---|---|
| Currency | koban. The only saved currency [R9 M4-8]. No second currency, no real-money path [R9 A2] | fewer things to learn. `wallet` can take a new id later [R8] |
| CALL 1 | 100 koban | Aether charges 100 coins [R1, R2] |
| CALL 5 | 450 koban (10% off) | Aether 900 for ten [R2], All Star 450 for ten [R17]. Batch of 5 is the `ui-system.md` layout [R6] |
| Start koban | 200 [R8] | a new player can call twice at once, as Aether's first quest asks [R1] |
| Income | Normal win 600, first clear +300, Nightfall win 1,350 [R8 7.1] | about 6 calls per Normal win |

### 6.2 Who can be recruited

All 16 ninjas are on every scroll. A Common result is always a copy, because every profile owns the four starters. So every call moves something: a new ninja, a star, or koban.

### 6.3 Calling Scrolls

Four scrolls, one per element. One is open at a time. They change every day at 00:00 UTC.

| Item | Value |
|---|---|
| Scroll ids | `scroll_fire`, `scroll_wind`, `scroll_earth`, `scroll_water` |
| Which one | `ORDER[(floor(now / 86400) mod 4) + 1]` with ORDER = Fire, Wind, Earth, Water. `now` comes from `Services.Clock` [R8 6.5] |
| Featured | the scroll's element's Legendary and Epic |
| Feature rule | when a call lands on Legendary, half the time it is the featured Legendary. The other three share the other half. Same for Epic. Common and Rare are even |
| Timer | header shows "changes in 02:14:09" [R6] |
| Guarantees | shared across all scrolls (6.5) |

Why daily and by element: a featured share is how the genre lets players aim [R15, R17]. A 4 day loop means any ninja is featured twice a week, so nobody waits long. All Star rotates every 5 to 7 days with a far larger pool [R17].

### 6.4 Odds

Rolled in two steps on the server: rarity first, then the ninja inside the rarity. Weights are whole numbers out of 10,000 in `src/shared/Recruit.luau`.

| Table | Common | Rare | Epic | Legendary | Used when |
|---|---|---|---|---|---|
| Standard | 6,000 | 2,800 | 900 | 300 | most calls |
| First call | 0 | 7,000 | 2,250 | 750 | the first call a profile ever makes (Standard with Common removed) |
| Oath sealed | 0 | 0 | 7,500 | 2,500 | the Oath Card is full (6.5) |
| Legend Oath | 0 | 0 | 0 | 10,000 | the Legend Oath is full (6.5) |

Inside a rarity: featured ninja weight 3, the other three weight 1 each, for Epic and Legendary. Weight 1 each for Common and Rare.

What the player sees for the Standard table (each row is one ninja):

| Ninja | Chance |
|---|---|
| each Common (4) | 15.00% |
| each Rare (4) | 7.00% |
| featured Epic | 4.50% |
| each other Epic (3) | 1.50% |
| featured Legendary | 1.50% |
| each other Legendary (3) | 0.50% |
| Total | 100.00% |

Top rarity at 3% matches All Star's 3% and sits between Anime Defenders' 2% and Anime Vanguards' 4% for Legendary [R15, R16, R17]. With 16 ninjas and no paid path there is no reason for a 0.5% tier.

### 6.5 Guarantees

| Guarantee | Counter | Rule | Resets |
|---|---|---|---|
| **Oath Card** | `pity.oath`, 0 to 9, shown as ten stamps | each call that is not Epic or Legendary adds a stamp. When 9 stamps are set, the next call uses the Oath sealed table | on any Epic or Legendary |
| **Legend Oath** | `pity.legend`, 0 to 49, shown as a bar "23 / 50" | each call that is not Legendary adds 1. At 49 the next call uses the Legend Oath table | on any Legendary |

Order for one call: first-call table if `flags.firstCall` is unset. Else Legend Oath if `legend >= 49`. Else Oath sealed if `oath >= 9`. Else Standard. Then both counters update.

- "10 calls seal an Epic or better" is the text on the card. `ui-system.md` 4.7 drafted "a RARE or better" [R6]. With Rare at 28% that guarantee would fire on 1 call in 170 and mean nothing. At Epic it fires on about 1 call in 20.
- Legendary at 50 is the number both big anime tower defense games use [R15, R16].
- Counters are shared by all four scrolls and never expire. Anime Defenders loses a limited banner's counter when it ends, and its guide tells players to beware [R16]. Ours cannot be lost.
- A CALL 5 is five calls in order. A guarantee can land in the middle of a batch.

What it means in practice (2,000,000 simulated calls with the rules above):

| Measure | Value |
|---|---|
| Real share of results | Common 56.7%, Rare 26.4%, Epic 12.3%, Legendary 4.6% |
| Calls that use the Oath sealed table | 5.0% |
| Calls that use the Legend Oath table | 0.5% |
| Calls to the first Legendary | median 16, mean 20.5, 9 in 10 players within 50 |
| Calls to own all 16 | median 163, mean 184, 9 in 10 within 305 |
| Koban to own all 16, at the CALL 5 price | about 16,600 on average. About 28 Normal wins, fewer with first clears and harder difficulties |
| Calls to 5 stars on everything | about 900. About 81,000 koban. A long goal, not a wall |

### 6.6 What a result does

| Result | Effect | Reveal tag |
|---|---|---|
| A ninja you do not own | new instance: Level 1, 0 XP, 0 stars, `src = "recruit"`, `got = now`. `seen` set | NEW seal |
| A ninja you own, under 5 stars | `copies + 1`. If copies reach the need: `stars + 1`, copies back to 0 | COPY +1, and a star stamp if it filled |
| A ninja you own at 5 stars | koban from the table in section 5 | the koban amount |

A new ninja does not join the squad by itself. The reveal's end card offers ADD TO SQUAD when a squad slot is empty (9.4).

### 6.7 First session

1. New profile: 200 koban, four starters in slots 1 to 4, slot 5 empty [R8].
2. The RECRUIT tile has a badge while `flags.firstCall` is unset and koban is 100 or more.
3. First call: Rare or better, so it is always a new ninja. The end card says ADD TO SQUAD.
4. Second call: Standard odds.
5. DEPLOY. The new ninja is card 5 on the hotbar.

This is the milestone's accept line in under a minute [R9].

### 6.8 Odds on screen, and policy readiness

M5 has no paid path. The policy on paid random items [R13] is about Robux and currency that can be bought with Robux. We meet its disclosure rules anyway. It is the honest design for a 13+ game, and if the owner later allows any paid path, nothing here needs to change.

| Policy rule [R13] | What M5 does |
|---|---|
| Every outcome with its numerical odds, as percentages | the ODDS sheet lists all 16 ninjas with a percentage each |
| Percentages total exactly 100% | weights are whole numbers out of 10,000. The sheet rounds to 2 places with largest-remainder rounding so the list sums to 100.00%, and says "rounded to 2 places" |
| Shown before the spend | ODDS is on the Recruit panel beside the CALL buttons, always enabled, free to open |
| A pop-up list needs a worded button | the button reads ODDS. Aether's reads DROP RATE [R2] |
| Modifiers (pity) explained before the spend | the Oath Card and Legend Oath rules are written on the panel and on the sheet |
| Odds update when they change for the user | the sheet's header says which table your **next** call uses, and the list shows that table: "Next call: standard", "Next call: Oath sealed, Epic or better", "Next call: Legend Oath", "First call: Rare or better" |
| Restricted users | `Core/Policy.luau` wraps `GetPolicyInfoForPlayerAsync` in `pcall` [R14] and caches `paidRandomRestricted` per player. M5 does not act on it, because nothing is paid. Any future paid path must check it first |
| No trading of results | there is no trading |

One rule protects all of this: **a call is only accepted for the scroll the player was shown** (`STALE_SCROLL`, section 11). The server never rolls on a table the client did not display.

The sheet and the roll read the same `Recruit.luau` tables. A data check proves the sheet's numbers equal the weights (test Q2).

---

## 7. Squad and the match hotbar

### 7.1 The squad

`loadout.slots` is 5 uids or `""` [R8]. Slot n is hotbar card n and key n, as in M1 [R11 `HOTBAR_SLOTS`]. Five slots is also the genre norm [R22, R4].

| Rule | Value |
|---|---|
| Slots | 5, all open from the start. M4 kept slot 5 empty for M5 [R7] |
| Empty slots | allowed anywhere. The hotbar shows an empty card there |
| Order | the player's order. Slot 1 is the leftmost card |
| Presets | not in M5 (ideas) |

### 7.2 Squad rules

A squad is valid when all of these hold:

| # | Rule | Why |
|---|---|---|
| Q1 | exactly 5 entries, each `""` or a uid the player owns | schema [R8] |
| Q2 | no uid twice, no two entries with the same unit id | one instance per ninja. Field limits are per unit id [R7] |
| Q3 | at least one ninja | the Mission screen needs a squad to show |
| Q4 | at least one ninja whose buy cost is `Config.START_COINS` (500) or less | a squad of only Epics and Legendaries could place nothing on wave 1. Solo, no kills means no coins, so the match would be lost with the player unable to act |

Q4 text for the player: "Your squad needs a ninja that costs 500 coins or less." Every Common and Rare qualifies.

### 7.3 Changing the squad

One remote, `LoadoutSet(slots)`, sends the whole array (section 11). The panel builds the new array from the tap rules in 8.3. Allowed only in the lobby, and not while the player's party is `Departing` or `Traveling`: the squad row on the Mission screen must not change under teammates after START [R8 5.4].

On success the server writes `loadout.slots`, marks the profile dirty for the next save, sends `ProfileSync`, and if the player is in a party sends a fresh `PartyState` so teammates see the new squad row [R8 5.5].

### 7.4 Into the match

M4's hand-off stays: the ticket carries choices only, and the match server reads the squad from the player's own profile [R8 7.6, 9.2]. M5 changes:

| Step | M5 detail |
|---|---|
| Arrival | after the profile loads, `Squad.read(profile)` re-runs Q1 to Q4. An entry that fails Q1 or Q2 becomes `""`. If Q3 or Q4 then fails, the squad falls back to the four starters. Each fix is logged with `warn`. A valid squad passes untouched |
| `Loadout` event | `{ { uid, unitId, level, stars } }` for 5 slots. `""` slots send `false` |
| Hotbar | 5 cards from the payload. Card anatomy from `ui-system.md` 2.4: element border, rarity pips, name, cost, "LV n", key cap 1 to 5 [R6]. An empty slot draws the empty card and takes no input. `Config.HOTBAR` is no longer read |
| `PlaceUnit` | accepts only unit ids in that player's squad (M4 rule [R8]). Field limit from the unit's `cap`. Total cap unchanged |
| Placed unit | stores `OwnerLevel` (M4) and `OwnerStars`. Both fixed at placement |
| Manage panel | damage row shows the value after the power factor. A second line names the trait: "BURN 12/s 3 s", "RALLY +10%". Compare rows show the next tier's trait numbers |
| During a match | the squad cannot change. There is no remote for it on a match server |
| AGAIN | same squad |
| Unit XP | M4's rule: squad ninjas placed at least once [R8 7.1] |

---

## 8. Ninjas panel

Layout, sizes and compact rules: `ui-system.md` 4.6 [R6]. Panel id stays `Ninjas`, so M4's belt tile and tests keep working [R8]. Category colour crimson. Size `Full`. This section fixes content and behaviour.

### 8.1 What differs from Aether, on purpose

| Aether [R4, R5] | Ours |
|---|---|
| Grid left, detail right | squad strip on top, detail left, grid right [R6] |
| Hotbar sits under the panel, half hidden | the squad is inside the panel and always in view |
| Capacity "3/100" with a plus | collection count "9 / 16". No capacity to buy |
| Search bar | none. 16 cards fit two screens. Element tabs do the job |
| Tool column: sort, lock, sell, broom | one sort button. Nothing to lock or sell (section 5) |
| EQUIP and UNEQUIP | ADD TO SQUAD and BENCH [R6] |
| Units you do not own are not shown | all 16 are shown. Unowned ones are locked cards |

### 8.2 Parts

| Part | Content |
|---|---|
| Header | title NINJAS. Count pill "9 / 16" (owned over total) |
| Squad strip | 5 slots. A filled slot is a Grid-variant card with its slot number seal. An empty slot is the empty card with a plus. COVERS: four element marks, lit when the squad has that element [R6]. Under COVERS one warning line in `RED` if Q4 fails |
| Filter tabs | ALL, Fire, Wind, Earth, Water (5 tabs, the limit [R6 2.11]) |
| Sort | cycles RANK (rarity high to low, then Level), COST (match price low to high), ELEMENT (wheel order), NEW (newest first). Default RANK |
| Grid | owned ninjas first in sort order, then unowned in collection order. 5 columns regular, 4 compact [R6] |
| Card, owned | Grid variant: element border, portrait, pips, name, match cost, "LV n". Stars as a row of 5 small diamonds over the portrait's lower edge. Seal with the slot number if in the squad. A `SEAL` dot if obtained this session and not yet tapped |
| Card, unowned | Locked state [R6 2.4]: portrait as an `INK` silhouette, Lock mark, name and pips still shown. Stamps earned in colour, unearned in grey, is the collection pattern `ui-system.md` took from AllTrails [R6 R36] |
| Detail | below |

Detail, top to bottom:

| Row | Owned | Unowned |
|---|---|---|
| Portrait 248 x 150 on the element gradient | full colour | silhouette |
| Name `D3`, element mark, pips, rarity word | yes | yes |
| Role line `B2`: "CHAIN. Each hit jumps to nearby oni." | yes | yes |
| Level and stars | "LEVEL 7" with XP bar "80 / 400". Stars row with "copies 1 / 3" | hidden |
| TIER stepper 1 to 4 (`Ui.tabs`, small) | yes | yes |
| Three stat chips for the chosen tier | damage after the power factor | base damage |
| Trait line `B3` for the chosen tier | "Burn 12 per second for 3 s" | same |
| Matchup line `B3` | "strong WIND . weak WATER" [R6] | same |
| Price line `B3` | "Place 350. Tier 2 for 250. Field limit 4" | same |
| Button, Large | ADD TO SQUAD `go`, BENCH `steel`, or SQUAD FULL `disabled` | RECRUIT `info`: opens the Recruit panel (panel to panel swap [R6]) |

Aether's detail shows only three chips and the limit [R5]. Ours adds the tier stepper, because a ninja's price ladder is half of the decision to bring it, and the trait line, because five new traits need words.

### 8.3 Taps (no drag, no long press [R9 M3-3])

| Tap | Result |
|---|---|
| a grid card | selects it. Detail shows it. On compact the detail sheet slides in [R6] |
| ADD TO SQUAD | puts the selected ninja in the first empty slot |
| BENCH | empties that ninja's slot. Refused with a shake and a toast if it would break Q3 or Q4 |
| a filled squad slot | selects that ninja |
| an empty squad slot, with an owned ninja selected that is not in the squad | fills that slot |
| a filled squad slot, with an owned ninja selected that is not in the squad and the squad full | swaps: the selected ninja takes that slot. The button reads SQUAD FULL with the help line "Tap a squad slot to swap" |
| a filled squad slot, with a squad ninja selected | the two trade places (reorders the hotbar) |

Every change is one `LoadoutSet`. The panel shows the result from the remote's reply (the new slots array), not from a guess. On refusal it shows the refusal text as a toast and redraws from the last known squad.

### 8.4 States

| State | Look |
|---|---|
| Profile not ready | panel body shows the enso spinner [R6]. No cards |
| Party `Departing` | squad strip dims to 0.5. Buttons `disabled` with "Squad is locked for departure" |
| Remote in flight | button `setBusy(true)`. Taps on slots ignored until the reply, at most 3 s, then a toast "No answer. Try again" |

---

## 9. Recruit panel and reveal

Layout and sizes: `ui-system.md` 4.7 [R6]. Category colour spirit cyan. Size `Full`. The belt's RECRUIT tile turns on (`Belt.TILES` flag [R8]).

### 9.1 What differs from Aether, on purpose

| Aether [R1, R2, R3] | Ours |
|---|---|
| Three 3D units on a stage | one paper Calling Scroll with the featured Legendary, and the whole pool as cards beside it |
| Pity as three text rows | an Oath Card with ten stamps you can count, plus one bar |
| Only the featured units are visible | every possible result is on the panel |
| DROP RATE opens a list | ODDS opens a list, and it shows the table for your next call (6.8) |
| 1x and 10x | CALL 1 and CALL 5 |
| 7.4 s cut scene, a SKIP toggle | 3.2 s in place, tap anywhere to skip, no toggle needed |
| Cut to a library with an NPC | no scene change. A paper strip unrolls over the dimmed panel |
| First open pops in for 2 s | built hidden at lobby load [R6 rule 7.4.7] |

### 9.2 Parts

| Part | Content |
|---|---|
| Header | title RECRUIT. Timer "changes in 02:14:09" `B2` `MUTE`. Koban pill [R6] |
| Calling Scroll | paper. Portrait of the featured Legendary. Name `D3`. Element mark, 4 pips, LEGENDARY in the rarity colour. One flavour line (9.6). A small line "Featured Epic: Tsumuji". If owned: a `PAPER` seal with stars "3 / 5" |
| ALSO ANSWERING | all 16 as Mini cards, 8 by 2, in collection order. The two featured cards carry a `SEAL` pip. Owned cards show their stars. Unowned cards are silhouettes. Tapping a card opens that ninja in the Ninjas panel |
| Oath Card | ten seal slots, stamped up to `pity.oath`. Count "5 / 10". Text "10 calls seal an EPIC or better". Under it a `Progress` bar 584 x 8 with "LEGEND OATH 23 / 50" |
| ODDS | Small `steel`, bottom left, always enabled |
| CALL 1 | Large `gold`, cost 100 |
| CALL 5 | Large `gold`, cost 450 |

Button states:

| State | Look |
|---|---|
| Not enough koban | `disabled`, cost in `RED`. `whyDisabled`: "Need 100 koban. Win missions to earn more." [R6 rule 7.4.4] |
| Call in flight or reveal playing | both `setBusy(true)` |
| First call available | CALL 1 has a `SEAL` tag "RARE OR BETTER" |
| Oath sealed or Legend Oath is next | the Oath Card pulses once and its text changes to "Next call: EPIC or better" or "Next call: LEGENDARY" |
| Scroll changed while open | the panel refreshes itself at the timer's zero. A call sent late gets `STALE_SCROLL`, a toast "The scroll has changed", and a refresh |

ODDS sheet: an Overlay sheet, `Narrow` width. Header line "Next call: standard odds" (or the other three from 6.8). Then the Oath rules in two lines. Then 16 rows grouped by rarity: element mark, name, percent `D5` right aligned. Footer "Rounded to 2 places. Total 100.00%". Close seal at the standard spot.

### 9.3 Call flow

1. Tap CALL. Buttons go busy.
2. Client invokes `RecruitCall(scrollId, count)`.
3. Server checks, rolls, writes the profile and queues a save, then replies (section 11). **The result is final before any animation starts.**
4. Client plays the reveal from the reply.
5. Koban pill counts down with the Spend easing [R6 2.14] at the moment the strip unrolls.
6. End card. Buttons return.

If the reply never comes (3 s), the client shows "No answer. Check your ninjas." and calls `RecruitGet`. Whatever the server did is already in the profile. A second tap cannot double spend, because each call is checked against the live koban.

### 9.4 Reveal

One call, 3.2 s, tap anywhere to skip to the end card [R6]. All on the Overlay layer over the dimmed panel. Aether's reveal ends on name and rarity with "Tap to close" [R3]. Ours ends the same way and gets there in under half the time.

| Time (s) | Beat | Motion |
|---|---|---|
| 0.00 | backdrop dims | 0.1 Linear |
| 0.10 | paper strip unrolls downward, 240 x 400, rods top and bottom | 0.25 Quad Out |
| 0.35 | the ninja shows as an `INK` silhouette on the paper | portrait tinted `INK` |
| 0.35 to 0.90 | hold. The silhouette already tells the weapon | none |
| 0.90 | a seal in the rarity colour slams onto the lower corner | 0.12 Back Out, scale 1.8 to 1, as the curtain seal [R6] |
| 1.02 | silhouette fades to full colour | 0.3 Quad Out |
| 1.32 | name `D3`, element mark, pips and the rarity word fade in | 0.15 |
| 1.60 | result tag lands: NEW seal, or "COPY +1" with the star diamonds, or the koban amount | 0.16 Quad Out, scale 0.94 to 1 [R6 "recruit result cards"] |
| 1.80 | if a star filled: one diamond stamps gold | 0.12 Back Out |
| 2.00 | one new stamp lands on the Oath Card behind, or the card clears if the result was Epic or Legendary | 0.12 |
| 2.20 to 3.20 | hold, then the end card buttons fade in | 0.15 |

By rarity:

| Rarity | Extra |
|---|---|
| Common | none |
| Rare | the seal is blue. One ink fleck burst at the slam |
| Epic | the paper gets an inner line (the Epic frame [R6 1.2]). Slam sound is deeper |
| Legendary | the strip unrolls slower (0.4 s). The hold before the slam is 0.4 s longer. An ink slash crosses the strip at the slam. The Legendary sheen runs once. Total 3.8 s |

The silhouette: tint the portrait `ViewportFrame` with `ImageColor3` set to `INK`, then tween it to white. Check in Studio that the tint gives a clean silhouette. Fallback: an `INK` frame over the portrait that fades out.

CALL 5: five strips in a row, 150 x 250, unrolling 0.12 s apart [R6]. Seals slam left to right 0.12 s apart from 0.9 s. A Legendary strip slams last and gets its slash. Tags land together at 2.0 s. Total 3.6 s. On compact the strips are 120 x 200.

End card: under the strips, one line of totals for a batch ("2 new. 3 copies. 1 star."). Buttons:

| Button | When | Does |
|---|---|---|
| RETURN `steel` | always | closes the reveal |
| ADD TO SQUAD `go` | exactly one new ninja and a squad slot is empty | `LoadoutSet` with the ninja in the first empty slot, then closes |
| NINJAS `info` | any new ninja, and ADD TO SQUAD is not shown | opens the Ninjas panel on that ninja |
| CALL AGAIN `gold` with cost | koban allows the same call | starts the same call |

Reduced motion [R6 section 3]: strips fade in 0.15 s in their final state, in full colour, with seals and tags already on. No slam, no slash, no sheen. The end card shows at 0.6 s.

Skip: a tap before the end card jumps every strip to its final state at once and shows the end card. Nothing is lost by skipping, by closing the panel, or by disconnecting. The NEW dots in the Ninjas grid still mark what arrived.

### 9.5 Marks and sounds added

| Mark (24 du grid, `ui-system.md` 1.7 family [R6]) | Build |
|---|---|
| Burn | Fire mark at 70% size over a base bar 16x3 at (4,19) |
| Chain | three dots 5 at (3,15), (10,7), (17,13) joined by two bars 3 thick |
| Stun | square 10x10 rotation 45 centred, with four bars 3x5 at the corners, rotation 45 |
| Soak | Water mark with two bars 8x2 under it |
| Rally | bar 3x18 at (6,3) (pole) with a flag bar 11x8 at (9,3) |
| Star | square 8x8 rotation 45, `GOLD` when lit, `STEEL_DK` when not |

Oni show Burn, Stun and Soak as small marks beside M2's slow mark. A rallied unit shows a thin ring in the Fire bright colour under it.

Sound cue ids for the M3 sound pass to fill (Creator Store only [R9]): `recruit.unroll`, `recruit.slam.common`, `.rare`, `.epic`, `.legendary`, `recruit.new`, `recruit.copy`, `recruit.star`, `squad.add`, `squad.bench`, `squad.refuse`.

### 9.6 Strings

All in `src/shared/Strings.luau` [R6 rule 7.4.5]. Flavour lines for the Calling Scroll, one per Legendary:

| Ninja | Line |
|---|---|
| Hinowa | "Where she stands, the pass burns in a ring." |
| Nowaki | "You hear the storm before you see him." |
| Ishizue | "The shrine was built on his word." |
| Yunagi | "The tide stops to listen." |

Role lines, one per role, come from the "One line" column in 3.1.

---

## 10. Balance against M2's four

### 10.1 Method

M2's method [R7 13]: compare damage per coin on paper, then check in the running game. The Ref column in 3.4 is the paper side. Section 13's U and B tests are the game side.

End-of-match squads at the same spend. M2's solo match pays 6,840 coins [R7 13.3].

| Build | Spend | Ref DPS on packs | Single target DPS | Against M2 reference |
|---|---|---|---|---|
| **M2 reference**: Kaen T4, T4, T3. Soyo T2, T1. Iwao T3, T1. Shizuku T2 [R7] | 6,840 | 513 | 418 | baseline |
| **Rare-led**: Tsubute T4 x2, Sazanami T4, Okibi T2, Shizuku T1 | 6,750 | 550 | 443 | +7% packs, +6% single |
| **Hinowa-led**: Hinowa T4, Tsubute T4, Kaen T2, Shizuku T1 | 6,750 | 640 | 343 | +25% packs, -18% single |
| **Nowaki-led**: Nowaki T4, Sazanami T4, Kaen T3, Kaen T1 | 6,800 | 645 | 376 | +26% packs, -10% single |
| **Support-led**, solo: Noroshi T4, Mizore T4, Kaen T3, Kaen T2 | 6,350 | about 270 | about 270 | far worse. Supports need a team |

Reading it:

- Rares are sidegrades. A new player with one Rare is not ahead of a friend with none.
- A Legendary-led squad clears packs about a quarter faster and is weaker on a lone boss. Homura on wave 12 is a lone boss with 3,600 HP [R7]. So a Legendary does not solve the final wave. Kaen, Tsubute and Oroshi still do.
- Supports lose solo and win in co-op. With three teammates' 900 DPS in range, Noroshi and Mizore at tier 4 add about 400 DPS for 5,100 coins. That is on par with buying damage, and it needs the team to stand together.

### 10.2 Power ladder

| Source | Factor | Where it comes from |
|---|---|---|
| Level 25 | x1.48 | playing (M4) |
| 5 stars | +0.20, for x1.68 with Level 25 | recruiting |
| A rarity-led squad | about x1.25 on packs | recruiting |
| Rally and Soak at tier 4, both on the target | x1.44 | squad choice, co-op |
| The wheel | x1.5 or x0.75 | squad choice |

Against M4's difficulties [R8]: Hard is oni HP x1.6. Nightfall is x2.4 and faster.

| Player | Power on packs | Lands at |
|---|---|---|
| New, four Commons, Level 1 | x1.0 | Normal, with about 20% to spare [R7] |
| Commons only, Level 25, 5 stars | x1.68 | Hard |
| Rarity-led squad, Level 13 | 1.25 x 1.24 = x1.55 | Hard, tight |
| Rarity-led squad, Level 25, 5 stars | 1.25 x 1.68 = x2.1 | Nightfall solo is hard. With Rally and Soak in co-op it opens up |

So recruiting matters, playing matters, and neither alone is enough for Nightfall. A player who never gets lucky can still clear Hard with the four starters.

### 10.3 Guard rails (tests in 13.6)

| Rule | Check |
|---|---|
| M2's numbers do not move | every M2 and M4 check still passes with the squad set to the four starters |
| No new unit beats Kaen on one target per coin by more than 10% | Tsubute is the edge at 11.9 against 12.8 (7%) |
| No single unit clears Normal waves 1 to 5 alone at tier 1 | B2 |
| A Legendary-led squad on Normal wins with the gates never broken, but not with zero gate damage | B3. If gates take none, raise Legendary buy prices by 100 |
| The M2 reference build on Normal still wins at 20% slower fire | M2's own result [R7 13.3], rerun as B1 |

### 10.4 Soft spots to watch

| Risk | Sign | First dial |
|---|---|---|
| Hinowa or Nowaki makes Iwao and Soyo pointless | nobody fields the Common once they own the Legendary | that is partly the point of a collection. If it reaches Kaen too, raise Legendary upgrade costs 10% |
| Rally and Soak stack too well in 4 player | Nightfall wins with gates untouched | lower tier 4 values from 20% to 16% |
| Stun lock at a gate with Jinari x2 and Ishizue | oni at a gate deal under half their damage | `STUN_IMMUNE` 3.0 to 4.0 |
| Burn kills make hits look wasted | many "0" overkill hits on burning oni | Okibi already prefers oni that are not burning. Raise its cooldown, not its burn |
| Oroshi out-ranges the map's safe ground | one spot covers both gates | range 32 to 30 at tier 4 |
| Tsubute wasted on grunts feels bad | players sell it early | tier 1 damage 62 to 54 with cooldown 1.7 to 1.5 (same DPS) |
| Squad rule Q4 confuses | refusals logged often | make the warning line show before the tap, which this spec already does |
| Koban piles up after the collection is full | wallets over 20,000 | M6 forge and M7 upgrades are the sinks. Not solved in M5 |

Tune only in `src/shared/`.

---

## 11. Server authority

The server owns the wallet, the roster, stars, the squad, the scroll clock, every roll and every guarantee counter. The client owns taps, panels and the reveal [R9]. Nothing the client sends contains a price, a result, an odds value, a unit id to grant, or a star count.

### 11.1 Requests

All through `Core/Guard` with M2's C1 and C2 (rate limit, argument types and sizes) and M4's C3 (profile loaded, `NO_PROFILE`) [R7, R8]. New first check C4L: the player's `Scene` is `Lobby` (`BAD_STATE`). On a Match build these remotes do not exist.

| Remote (function) | Arguments | Checks, in order | Codes |
|---|---|---|---|
| `RecruitGet` | none | C1 to C4L | none of its own |
| `RecruitCall` | `scrollId: string, count: number` | `count` is exactly 1 or 5. `scrollId` is one of the four ids. No other call by this player is in flight. Party is not `Departing` or `Traveling`. `scrollId` equals the scroll open now by `Services.Clock`. Koban covers the price. Only then: roll, write, reply | `BAD_ARGS`, `BAD_SCROLL`, `BUSY`, `BAD_STATE`, `STALE_SCROLL`, `NO_KOBAN` |
| `LoadoutSet` | `slots: { string }` | an array of exactly 5 strings, each under 16 characters, no other keys. Party is not `Departing` or `Traveling`. Q1, Q2, Q3, Q4 from 7.2 | `BAD_ARGS`, `BAD_STATE`, `NOT_OWNED`, `DUPLICATE`, `EMPTY_SQUAD`, `NO_STARTER` |

Replies. Functions return `ok, code, text, data` [R7].

| Remote | `data` on success |
|---|---|
| `RecruitGet` | `{ scrollId, element, endsAt, featured = { epic, legendary }, price = { [1] = 100, [5] = 450 }, pity = { oath, legend }, next = "standard" \| "first" \| "oath" \| "legend", odds = { { unitId, bp } } }`. `odds` is the per-ninja table for the next call in basis points. `endsAt` is server time |
| `RecruitCall` | `{ results = { { unitId, rarity, kind, stars, copies, need, koban } }, spent, wallet, state }` where `kind` is `new`, `copy`, `star` or `koban`, and `state` is the same shape as `RecruitGet` after the call |
| `LoadoutSet` | `{ slots }` as saved |

Normal and forged:

| Kind | Codes | Logged as |
|---|---|---|
| Normal play | `NO_KOBAN`, `STALE_SCROLL`, `BUSY`, `BAD_STATE`, `EMPTY_SQUAD`, `NO_STARTER` | `print`, level `info` |
| Forged | `RATE`, `BAD_ARGS`, `BAD_SCROLL`, `NOT_OWNED`, `DUPLICATE`, `NO_PROFILE` | `warn`, level `forged`, counts on the player's `Forged` attribute [R7 11.2] |

`NO_KOBAN` is normal, not forged: the pill can be up to a second stale [R8 6.7]. `DUPLICATE` and `NOT_OWNED` are forged, because the panel cannot build such an array.

### 11.2 One call, step by step

`Lobby/Recruit.luau`, after the checks pass. Steps 2 to 7 run in one frame with no yield, as M4's reward grant does [R8 7.5].

1. Set the player's in-flight flag.
2. For each of `count` calls: pick the table (6.5), roll rarity, roll the ninja, apply the result to a working copy of the counters.
3. Take the price from `wallet.koban`.
4. Apply each result to `units.owned` (6.6). Add refund koban to `wallet` and `lifetime`.
5. Write `recruit.pity`, `recruit.pulls`, `recruit.log` (drop the oldest past 20), `flags.firstCall`, `progress.stats`.
6. Run the profile validator on the changed parts. If it fails, restore the snapshot taken before step 3, reply `ok = false, "ERROR"`, and `warn`. Nothing is charged.
7. Queue a checkpoint save [R8 6.4]. Send `ProfileSync`.
8. Clear the in-flight flag. Reply.

| Rule | Detail |
|---|---|
| Random source | one `Random.new()` per server, seeded by the engine, held in `Lobby/Recruit.luau`. Never seeded or advanced by anything a client sends. The pure roll function takes the generator as an argument so tests can pass a seeded one |
| No refunds of a roll | there is no remote to undo, reroll or pick a result |
| Disconnect mid call | steps 2 to 7 do not yield, so a call is either fully applied or not started. `PlayerRemoving` then saves as usual [R8] |
| Save failure | the profile in memory is the truth for the session. M4's retry and `SaveState` rules apply [R8 6.4]. A call is not blocked by `SaveState = "failing"`. Open question 9 |
| Rate | `RecruitCall` also has its own floor: at most 1 per 0.5 s per player. Faster calls get `BUSY` |
| Client view | `ProfileSync` adds `recruit` (`pulls`, `pity`, `log`) to the view [R8 6.7] |

### 11.3 In the match

| Check | Detail |
|---|---|
| Squad source | the player's own profile on the match server. Never the ticket, never a client message [R8 9.2] |
| Squad repair | 7.4 arrival row |
| `PlaceUnit` | unit id must be in the squad: `UNKNOWN_UNIT`, forged [R8 R15]. Field limit by the unit's `cap`: `UNIT_CAP` [R7] |
| Power | `OwnerLevel` and `OwnerStars` are read from the profile at placement. No remote carries them |
| Traits | burn ticks, chain jumps, stun, soak and rally all run on the server. The client gets attributes and `Hits` only [R7 11.3] |
| `Hits` volume | burn ticks and chain jumps go in the same batches, still at most 10 sends per second [R7] |

---

## 12. Data and file layout

| File | Holds | New or changed |
|---|---|---|
| `src/shared/Units.luau` | 16 unit rows, new optional fields (3.5) | changed |
| `src/shared/Rarity.luau` | order, pips, copies per star, refund, piece budgets | new |
| `src/shared/Recruit.luau` | prices, scroll ids and order, weight tables, featured weights, guarantee sizes. Pure functions: `scrollAt(time)`, `tableFor(pity, flags)`, `roll(rng, pity, flags, scroll)`, `oddsList(tableId, scroll)`, `percentList(odds)` | new |
| `src/shared/Progress.luau` | adds `STAR_BONUS = 0.04`, `power(level, stars)` | changed |
| `src/shared/Squad.luau` | pure `validate(slots, owned)` returning ok or a code, and `repair` (7.4) | new |
| `src/shared/UnitLooks.luau` | kits (4.3), `get(unitId)` | new |
| `src/shared/Looks.luau` | adds `rarityTrim` | changed |
| `src/shared/Config.luau` | `CHAIN_RANGE = 8`, `STUN_IMMUNE = 3.0`, `BURN_TICK = 0.5`, `BOSS.stunFactor = 0.25`. `HOTBAR` removed | changed |
| `src/shared/Strings.luau` | section 9.6 and every toast and code text | changed |
| `src/server/Core/Collection.luau` | `grant(profile, unitId)` returning the result row, star logic, validator additions | new |
| `src/server/Core/Policy.luau` | policy info cache (6.8) | new |
| `src/server/Lobby/Recruit.luau` | `RecruitGet`, `RecruitCall` | new |
| `src/server/Lobby/Loadout.luau` | `LoadoutSet` | new |
| `src/server/Match/Towers.luau`, `Enemies.luau` | one `applyHit`, the five traits, `prefer`, default target, `OwnerStars` | changed |
| `src/server/Match/Roster.luau` or `Arrival.luau` | squad read and repair, 5 slot `Loadout` payload | changed |
| `src/ui/panels/Ninjas.luau` | replaces the body of M4's `NinjasLite.luau`, same panel id | changed |
| `src/ui/panels/Recruit.luau`, `RecruitReveal.luau`, `OddsSheet.luau` | section 9 | new |
| `src/ui/Marks.luau` | six marks (9.5) | changed |
| `src/ui/Belt.luau` | RECRUIT tile on | changed |
| `src/client/match/Deploy.client.luau`, `Oni.client.luau` | 5 cards, empty card, trait marks on oni, rally ring | changed |
| `src/server/Dev/Checks.luau` | hooks in 13.1 | changed |

Paths follow M4's layout [R8 3.2]. If M4 moved a file elsewhere, follow M4.

---

## 13. Acceptance tests

Run through the Studio MCP on the Dev build with the mock store, mock clock and mock travel [R8 6.5, R10]. Nothing here needs a published place.

### 13.1 Test hooks

Added to `ServerStorage.DevChecks`. Studio only, same gate as today [R10].

| Command | Does |
|---|---|
| `koban <n> [player]` | sets the wallet |
| `recruit state` | the `RecruitGet` data as JSON |
| `recruit call <1 or 5> [scrollId]` | runs the real `RecruitCall` handler for the local player. Without a scroll id it uses the open one |
| `recruit seed <n>` | replaces the server generator with `Random.new(n)` |
| `recruit force <unitId or rarity> [times]` | the next results are forced. Guarantee counters still update. Lets a test reach any state in a few calls |
| `recruit sim <n> [seed]` | runs the pure roll `n` times from a fresh state. Returns counts per ninja, per rarity and per table. Changes no profile |
| `recruit pity <oath> <legend>` | sets both counters |
| `own <unitId> [level] [stars] [copies]` | grants or edits a ninja through `Collection` |
| `squad` | the saved slots with unit ids |
| `squad set <a,b,c,d,e>` | runs the real `LoadoutSet` handler. Entries are unit ids or `-` for empty |
| `clock <seconds>` | M4's hook. Used to cross midnight |
| `dummy <typeId> <element> [hp] [x z]` | spawns one oni that stands still at a spot, for trait tests |
| `unitStats <towerId>` | damage dealt, hits, kills, burn damage, jumps, stuns, soaks for one placed unit |

M4's `profile`, `envelope`, `save`, `rejoin`, `scene`, `bot`, `party`, `endMatch` are used as they are [R8 12.1]. The `run` and `start` commands get the new check names below.

### 13.2 Data (pure checks, no Play needed beyond the bridge)

| Id | Test | Pass when |
|---|---|---|
| C1 | Roster shape | 16 units. Each element has exactly one unit of each rarity. Ids are unique. Every unit has 4 tiers. Tiers 2 to 4 have a cost |
| C2 | Stat tables | every value in 3.4 equals `Units.luau`. A script prints the 3.4 tables from data and they match |
| C3 | Cost shape | for every unit each upgrade costs more than the one before |
| C4 | Field limits | Legendary 1. Epic 2, Noroshi 1. Rare 3 or 4. M2's four unchanged |
| C5 | Looks | `UnitLooks.get` returns a `Look` for all 16. Every `on` names a body part or an earlier piece. Piece counts are inside 4.1's budget. No Neon |
| C6 | Strings | every unit, role, rarity, code and flavour key exists in `Strings` |

### 13.3 Recruit

| Id | Test | Pass when |
|---|---|---|
| Q1 | Weights | each table in 6.4 sums to 10,000 |
| Q2 | Sheet equals roll | `percentList(oddsList("standard", scroll))` sums to exactly 100.00 and each entry equals the weights to 2 places. Same for the other three tables and all four scrolls |
| Q3 | Rates | `recruit sim 200000 7`: with guarantees off, each rarity is within 0.3 points of 60, 28, 9, 3. With guarantees on, within 0.5 of 56.7, 26.4, 12.3, 4.6 |
| Q4 | Featured share | in Q3's run, the featured Legendary is 50% of Legendaries within 2 points. Same for Epic |
| Q5 | First call | new profile, `recruit call 1`: result is Rare or better and `kind = "new"`. `flags.firstCall` set. Koban 200 to 100. The second call can be Common |
| Q6 | Price | CALL 1 takes 100. CALL 5 takes 450 and returns 5 results |
| Q7 | Cannot afford | 99 koban, call 1: `NO_KOBAN`, nothing changes. 449 koban, call 5: `NO_KOBAN`. 450: works, 0 left |
| Q8 | Oath Card | `recruit pity 9 0`, force nothing: the next result is Epic or Legendary. Counter back to 0. With `recruit pity 8 0` and a forced Common: counter 9 |
| Q9 | Legend Oath | `recruit pity 0 49`: the next result is Legendary. Both counters 0 |
| Q10 | Order | `recruit pity 9 49`: Legendary (Legend Oath wins). First call beats both on a new profile |
| Q11 | Batch crosses a guarantee | `recruit pity 7 0`, `recruit force common 2`, then call 5: results 1 and 2 are Common (stamps 8 and 9), result 3 is Epic or better |
| Q12 | New ninja | force `tsumuji` on a profile without it: instance added, Level 1, 0 stars, `src = "recruit"`, `seen.tsumuji` true |
| Q13 | Copy and star | `own okibi`, then force `okibi`: `stars 1, copies 0` (Rare needs 1). Force again: `stars 1, copies 1`. Force again: `stars 2, copies 0` (star 2 needs 2) |
| Q14 | Common copies | force `kaen` twice: `stars 1`, `copies 0` (Common needs 2) |
| Q15 | Past 5 stars | `own hinowa 1 5 0`, force `hinowa`: +200 koban, stars stay 5, `kind = "koban"` |
| Q16 | Scroll clock | `recruit state` gives `scroll_fire` on a day where `day mod 4 == 0`. `clock 86400`: `scroll_wind`. Four steps return to fire. `endsAt` is the next midnight |
| Q17 | Stale scroll | read state, `clock` past midnight, call with the old id: `STALE_SCROLL`, nothing charged |
| Q18 | Shared counters | set `pity 5 20`, cross midnight: counters unchanged |
| Q19 | Log | after 25 calls `recruit.log` has 20 entries, newest last |
| Q20 | Next table | `recruit state.next` is `first`, `standard`, `oath` or `legend` in the four cases, and `odds` matches that table |
| Q21 | Saved | call, then `envelope`: the store already holds the new koban, ninja and counters before any other action (checkpoint). `rejoin`: all still there |
| Q22 | Store failing | `store fail 5`, call 1: the call still works in memory. When the store recovers, `envelope` matches |
| Q23 | Damage with stars | `own kaen 6 2`: a tier 1 Kaen deals `floor(20 x 1.18 + 0.5) = 24` to a neutral dummy, 35 to a Wind dummy. The manage panel shows 24 |

### 13.4 Squad and hotbar

| Id | Test | Pass when |
|---|---|---|
| N1 | Add to slot 5 | own `okibi`, `squad set kaen,soyo,iwao,shizuku,okibi`: ok. `squad` shows 5 |
| N2 | Reorder | `squad set okibi,kaen,soyo,iwao,shizuku`: ok, order saved |
| N3 | Gaps | `squad set kaen,-,-,-,okibi`: ok |
| N4 | Empty | all `-`: `EMPTY_SQUAD` |
| N5 | No starter | own all four Legendaries and Noroshi, set those five: `NO_STARTER`. Swap one for `kaen`: ok |
| N6 | Not owned | a uid that does not exist: `NOT_OWNED`, forged |
| N7 | Duplicate | the same uid twice: `DUPLICATE`, forged |
| N8 | Departing | bot party, START, then `squad set`: `BAD_STATE`. After the party returns to `Forming`: ok |
| N9 | Party view | in a party, change the squad: `party` JSON shows the new squad row |
| N10 | Hotbar | N1's squad, `scene Match`: the client's `Loadout` payload has 5 entries in order with `level` and `stars`. Five cards show. Key 5 picks Okibi's ghost |
| N11 | Deploy | place Okibi through the real `PlaceUnit` remote from the client: placed, 350 coins taken. **This is the milestone's accept line** [R9] |
| N12 | Empty card | N3's squad in a match: cards 2 to 4 are empty cards. Keys 2 to 4 do nothing. `PlaceUnit("soyo")` is refused `UNKNOWN_UNIT` |
| N13 | Field limit | own `hinowa`, place it twice: the second is `UNIT_CAP` |
| N14 | Squad repair | `store seed` a profile whose slots hold a missing uid and two copies of one uid, `rejoin`, `scene Match`: the bad entries are `""`, a `warn` is logged, the match starts |
| N15 | Squad repair, fallback | seed slots with only Legendaries: the match uses the four starters |
| N16 | XP | win with Okibi placed and Soyo never placed: Okibi gains unit XP, Soyo does not [R8] |
| N17 | Round trip | recruit, add to squad, `scene Match`, `endMatch won`, `scene Lobby`: squad unchanged, Ninjas panel shows the new Level |

### 13.5 Traits (in a match, with `dummy`)

| Id | Test | Pass when |
|---|---|---|
| U1 | Burn | Okibi tier 1 on one neutral dummy with 1,000 HP: after one hit the dummy loses 10, then 6 every 0.5 s for 3 s (36 in all). `Burning` is true for 3 s |
| U2 | Burn does not stack | two Okibi on one dummy: burn damage per second stays 12 |
| U3 | Burn and the wheel | Okibi on a Wind dummy: ticks are 9 (6 x 1.5). On a Water dummy: 5 (6 x 0.75, rounded half up) |
| U4 | Burn kill pays | a dummy with 20 HP dies from burn: the owner gets the kill coins and `Kills` goes up |
| U5 | Prefer | Okibi with two dummies in range hits each once before hitting either twice |
| U6 | Chain | Tsumuji tier 1, three dummies 6 studs apart, one in range: damage 22, 15, 11 (22 x 0.7 and x 0.49, rounded half up). A fourth dummy 9 studs away takes nothing |
| U7 | Chain never repeats | two dummies: the shot hits each once |
| U8 | Stun | Jinari tier 1 on a walking Gaki: it stops for 0.6 s. A second hit inside 3.0 s after the stun ends does not stop it. `Stunned` matches |
| U9 | Stun at a gate | a stunned oni at a gate deals no gate damage while stunned |
| U10 | Boss stun | the boss stops for 0.15 s |
| U11 | Soak | Mizore tier 1 on a dummy, then a Kaen tier 1 hit: 22. After 4 s: 20. Burn ticks on a soaked dummy are x1.10 |
| U12 | Rally | Kaen 8 studs from a Noroshi tier 1: Kaen deals 22. At 11 studs: 20. `Rallied` matches. Sell Noroshi: back to 20. Noroshi does not rally itself |
| U13 | Rally does not stack | two players' Noroshi (bot) near one Kaen: x1.10, not x1.21 |
| U14 | Area slow | Yunagi tier 1 with three dummies inside 7 studs of the target: all three are slowed 40% |
| U15 | Quake | Ishizue tier 1: every oni in the splash is stunned 0.5 s and takes 44 |
| U16 | Inferno | Hinowa tier 1: every oni in the splash takes 40 and burns at 14 per second |
| U17 | Default target | Oroshi and Tsubute start on Strongest. TARGET still cycles |
| U18 | Formula order | Kaen Level 6 with 2 stars, rallied 10%, on a soaked 10% Wind dummy: `floor(20 x 1.18 x 1.10 x 1.10 x 1.5 + 0.5) = 43` |
| U19 | Hits budget | Nowaki tier 4 on a pack with two Okibi burning it: `Hits` is still sent at most 10 times per second |

### 13.6 Balance

| Id | Test | Pass when |
|---|---|---|
| B1 | M2 unchanged | squad of the four starters, Level 1: every M2 and M4 match check passes as before [R7, R8 T15] |
| B2 | No solo carry | each new unit alone at tier 1, placed at wave 1's best spot with its buy price granted: none clears waves 1 to 5 of Normal without a leak |
| B3 | Legendary-led | scripted Hinowa-led build from 10.1 on Normal, solo: Won. A gate took damage in at least one wave. No gate broke before wave 12 |
| B4 | Rare-led | scripted Rare-led build on Normal: Won, shrine at 15 or more |
| B5 | Final boss | Hinowa-led build: Homura still reaches the Outer Gate. Kaen-led reference kills him sooner |
| B6 | Hard | Commons at Level 25 with 5 stars, reference build order, on Hard: Won |
| B7 | Print | a check prints 3.4's Ref and Coins per Ref from data, for the balance log in `docs/testing.md` |

### 13.7 Forged requests (from the real client, `datamodel_type = "Client"` [R10])

| Id | Request | Pass when |
|---|---|---|
| F1 | `RecruitCall("scroll_fire", 3)` | `BAD_ARGS`, forged |
| F2 | `RecruitCall("scroll_fire", 1.5)`, `(..., 0/0)`, `(..., "5")`, `(..., -5)`, `(..., 1e9)` | `BAD_ARGS` each |
| F3 | `RecruitCall("scroll_gold", 1)`, a 200 character id, a table as id | `BAD_SCROLL` or `BAD_ARGS` |
| F4 | 30 `RecruitCall` in one frame with 1,000 koban | at most the rate allows succeed. Koban spent equals 100 x successes. Never below 0. The rest are `BUSY` or `RATE` |
| F5 | `RecruitCall` with extra arguments (a unit id, a price of 0) | extras ignored or `BAD_ARGS`. Price and result unchanged |
| F6 | `LoadoutSet` with 6 entries, 4 entries, a number inside, a nested table, a string key | `BAD_ARGS` |
| F7 | `LoadoutSet` with another player's uid (bot) | `NOT_OWNED` |
| F8 | `RecruitCall` and `LoadoutSet` while `Scene` is `Match` | `BAD_STATE`, or the remote does not exist |
| F9 | `RecruitCall` before `ProfileReady` | `NO_PROFILE` |
| F10 | fire `ProfileSync`, `Loadout` or `PartyState` from the client toward the server | no effect. They are server to client events |
| F11 | grep | no remote name contains Grant, Give, AddUnit, SetStars or SetKoban. `Recruit.roll` is only called from `Lobby/Recruit.luau` and `Dev/` |
| F12 | Guard log | every refusal above has one line in the M2 format with the right level [R7] |

### 13.8 Screens (captures at 1920x1080 and 667x375 [R6 rule 7.4.8])

| Id | Capture | Check |
|---|---|---|
| V1 | Lookbook: all 16 ninjas in a row, front and back | each matches its silhouette line. A black-fill version at 64 px is readable |
| V2 | Ninjas panel, new profile | 4 owned, 12 locked silhouettes, slot 5 empty, COVERS all lit, count "4 / 16" |
| V3 | Ninjas panel, mixed collection, a Legendary selected | stars, copies, tier stepper, trait line, button state |
| V4 | Ninjas panel, unowned selected | silhouette, RECRUIT button |
| V5 | Recruit panel, new profile | RARE OR BETTER tag, 0 stamps, CALL 5 disabled in red at 200 koban |
| V6 | Recruit panel, 9 stamps | "Next call: EPIC or better" |
| V7 | ODDS sheet, standard and oath | 16 rows, total 100.00% |
| V8 | Reveal, one call, at 0.6 s, 1.0 s, 1.7 s | silhouette, seal, colour and tag |
| V9 | Reveal, Legendary | slash and sheen |
| V10 | Reveal, CALL 5 end card | five strips, totals line, buttons |
| V11 | Reveal with reduced motion on | final state by 0.6 s, no motion |
| V12 | Match hotbar with 5 cards, and with gaps | pips, costs, key caps, empty cards |
| V13 | Oni with Burn, Stun, Soak marks. A rallied unit | marks readable at match distance |
| V14 | Touch size | nothing under 44 px, nothing in the thumb reserves, no clipped text |

---

## 14. Build slices

Each slice is half a day or less. One builder, in order. Every slice ends with: all three `rojo build` commands pass [R8], Play starts with no new Output errors, the listed checks pass, one local commit [R9].

| # | Slice | Files | Verify | Helper at the same time |
|---|---|---|---|---|
| S1 | **Unit data.** 12 unit rows with the new fields. `Rarity.luau`. `Config` keys. Print check for 3.4 | `src/shared/Units.luau`, `Rarity.luau`, `Config.luau`, `Dev/Checks.luau` | C1 to C4, B7. Old checks still pass (new units are not on any hotbar yet) | `Strings.luau` keys for units, roles, rarities, codes (C6) |
| S2 | **One hit path, burn, chain.** Refactor `Towers` so the main, splash and chain targets all go through `applyHit`. Burn ticks in `Enemies`. `prefer` and default `target`. `dummy` and `unitStats` hooks | `src/server/Match/Towers.luau`, `Enemies.luau`, `Dev/Checks.luau` | U1 to U7, U16, U17. M2 checks A4 to A8 still pass | `UnitLooks.luau` kits for the Fire and Wind ninjas |
| S3 | **Stun, soak, rally.** Stun with immunity and gate pause. Soak multiplier. Rally recompute on place, upgrade, sell. Attributes | `src/server/Match/Towers.luau`, `Enemies.luau`, gate attack code | U8 to U15, U18, U19 | `UnitLooks.luau` kits for the Earth and Water ninjas, `Looks.rarityTrim` |
| S4 | **Looks in the game.** `UnitLooks.get` used by `Towers` in place of its four-row table. Lookbook shows all 16. Trait marks on oni, rally ring | `src/shared/UnitLooks.luau`, `Looks.luau`, `src/server/Match/Towers.luau` (look lookup only), `src/server/Dev/Lookbook`, `src/ui/Marks.luau`, `src/client/match/Oni.client.luau` | C5, V1, V13 | none |
| S5 | **Collection core.** `stars`, `copies`, validator additions, `Collection.grant`, `Progress.power`, `OwnerStars` in damage. `own` hook | `src/server/Core/Collection.luau`, `Core/Profile/Schema.luau`, `Template.luau`, `src/shared/Progress.luau`, `src/server/Match/Towers.luau` (power only), `Dev/Checks.luau` | Q12 to Q15 through `own` and `Collection.grant`, Q23, M4's P and R checks still pass | `src/shared/Recruit.luau` pure tables and functions with Q1 to Q4 |
| S6 | **Squad server.** `Squad.validate` and `repair`, `LoadoutSet`, party refresh, arrival read, 5 slot `Loadout` payload, `PlaceUnit` against the squad, empty hotbar cards | `src/shared/Squad.luau`, `src/server/Lobby/Loadout.luau`, `src/server/Match/Roster.luau` or `Arrival.luau`, `src/client/match/Deploy.client.luau`, `Dev/Checks.luau` (`squad`) | N1 to N16, V12, F6, F7 | none |
| S7 | **Recruit server.** `RecruitGet`, `RecruitCall`, the step list in 11.2, log, checkpoint, `Policy.luau`, hooks | `src/server/Lobby/Recruit.luau`, `src/server/Core/Policy.luau`, `Dev/Checks.luau` (`recruit`, `koban`), `ProfileView` adds `recruit` | Q5 to Q11, Q16 to Q22, F1 to F5, F8 to F12 | none |
| S8 | **Ninjas panel.** Section 8 at both sizes: strip, tabs, sort, grid with locked cards, detail with stepper, tap rules, states | `src/ui/panels/Ninjas.luau`, kit additions if `Ui.unitCard` lacks stars or the silhouette state | V2 to V4, V14. N1, N2, N5 by tapping the real buttons | none |
| S9 | **Recruit panel.** Section 9.2 at both sizes: scroll, pool cards, Oath Card with bar, timer, buttons and states, ODDS sheet, belt tile and badge. A call shows results as plain cards for now | `src/ui/panels/Recruit.luau`, `OddsSheet.luau`, `src/ui/Belt.luau`, `src/client/lobby/LobbyHud.client.luau` (badge) | V5 to V7, V14. Q2 against the sheet's own text | sound cue ids wired to silent placeholders |
| S10 | **Reveal.** Section 9.4: one strip, five strips, rarity extras, skip, end card buttons, reduced motion, built hidden at lobby load | `src/ui/panels/RecruitReveal.luau`, `src/ui/Motion.luau` rows if missing | V8 to V11. Skip at every beat leaves the right end state | none |
| S11 | **Balance pass.** Scripted builds for B2 to B6. Tune inside `Units.luau` only, within 10.4's dials. Record the tables | `src/server/Dev/Checks.luau`, `src/shared/Units.luau`, `docs/testing.md` | B1 to B7 | none |
| S12 | **Acceptance.** Run every test in section 13. Record in `docs/testing.md` with the new hooks. N17 end to end by taps: recruit, add to squad, deploy, place | `docs/testing.md` | full list | none |

Notes for the builder:

- S2 is the risky one. `applyHit` must leave M2's splash and slow results bit for bit the same. Run M2's unit checks before and after.
- `Towers.luau` is touched in S2, S3, S4, S5. Keep each touch to the lines named.
- S5's helper and S7 share `Recruit.luau`: the helper writes the pure module, S7 only calls it.
- If M3's look sheet or M4's file layout is not in the tree yet when M5 starts, build against what exists and note the gap. This spec does not depend on catalog items.
- New ideas go to `docs/ideas.md`, not into a slice [R9].

---

## 15. Decisions made in this spec

For the orchestrator to copy into `decisions.md` as **Auto**.

| Id | Decision | Reason |
|---|---|---|
| M5-1 | 16 ninjas: one per element per rarity (Common, Rare, Epic, Legendary) | readable 4 by 4 collection. Every element has a job at every rarity [R18, R19] |
| M5-2 | Five new traits: burn, chain, stun, soak, rally. Effects apply to every oni a hit touches | jobs M2's four cannot do. One code path [R7] |
| M5-3 | Rarer means narrower and denser, not flatly stronger. Field limits Legendary 1, Epic 2 (Rally 1), Rare 3 to 4 | co-op fairness, Commons stay useful [R18, R19, R8] |
| M5-4 | Recruit costs koban only: 100 for one, 450 for five. No second currency, no paid path | [R9 A2], Aether's prices [R1] |
| M5-5 | Odds 60 / 28 / 9 / 3. Always shown per ninja as percentages that total 100%, before spending | genre range [R15 to R17]. Policy shape [R13] |
| M5-6 | Four Calling Scrolls rotate daily by element. The featured Epic and Legendary take half of their rarity | lets players aim [R15, R17] |
| M5-7 | Oath Card: Epic or better within 10 calls. Legend Oath: Legendary within 50. Counters are shared across scrolls and never expire | [R15, R16]. Changes `ui-system.md` 4.7's draft "RARE or better" |
| M5-8 | The first call ever is Rare or better | the first session ends with a new ninja on the hotbar [R9 accept line] |
| M5-9 | One instance per ninja. Duplicates fold in as copies, then stars (0 to 5, +4% damage each). Copies past 5 stars pay koban | no inventory work on touch [R20, R21]. Uses `stars` from schema v1, adds `copies` and `recruit.log` with no version bump [R8] |
| M5-10 | No selling, releasing, locking or trading of ninjas | nothing to clear with one instance each. Trading has policy weight [R13] |
| M5-11 | Squad slot 5 is open to everyone | the accept line needs it. A lock can come with clan perks in M7 |
| M5-12 | A squad needs one ninja that costs 500 coins or less | a squad that cannot act on wave 1 loses solo |
| M5-13 | `LoadoutSet` sends the whole array. No changes during departure or in a match | simple to validate. Teammates see a stable squad [R8] |
| M5-14 | The match server re-checks and repairs the squad from the profile | never trust saved data blindly [R8 9.3] |
| M5-15 | The reveal is 3.2 s, in place, skippable by a tap, and plays after the server has saved the result | Aether's is 7.4 s [R1]. Nothing can be lost by skipping |
| M5-16 | The Ninjas panel shows all 16, unowned as locked silhouettes with full stats | collection pattern [R6]. Players can plan |
| M5-17 | Each ninja has its own weapon and headgear as Part pieces. Epic and Legendary may exceed the 14 Part rule | readable silhouettes [R12]. Field limits keep counts low. No catalog ids [R9 A4] |
| M5-18 | `PolicyService` is read and cached but not acted on | nothing is paid. The hook is ready for the owner's call [R13, R14] |
| M5-19 | Squad presets are not built | scope. The schema field stays empty [R8] |
| M5-20 | `recruit.pity` is keyed by guarantee track (`oath`, `legend`), not by scroll | progress cannot be lost at rotation [R16] |

---

## 16. Open questions

Work does not wait. Each has a default that is already in this spec.

| # | Question for the owner | Default in this spec |
|---|---|---|
| 1 | Is a random recruit with earned koban acceptable, with odds shown and guarantees? The alternative is a plain shop that sells each ninja at a fixed koban price | random recruit. A shop is a small change: the same `Collection.grant`, no roll |
| 2 | Should there ever be a paid path (Robux for koban or for calls)? | no. Nothing in M5 sells anything. If yes later: odds are already compliant in shape, and `Policy.luau` must gate it [R13] |
| 3 | Names: the 12 ninja names, Calling Scroll, Oath Card, Legend Oath | used as written |
| 4 | Are stars (+4% damage each, from duplicates) wanted, or should duplicates only pay koban? | stars |
| 5 | Should slot 5 unlock at a Clan Level instead of being open? | open |
| 6 | Should Legendaries be limited to one per player on the field? | yes |
| 7 | Daily scroll change at 00:00 UTC. Would a local-time reset be better? | UTC, one clock for everyone |
| 8 | Odds: 3% Legendary and a first Legendary in about 16 calls (3 Normal wins). Too generous? | kept. There are only four, and stars are the long goal |
| 9 | Should recruiting be blocked while saving is failing? | no. The session copy is the truth. M4's retry rules apply |
| 10 | Should the ODDS sheet also show the real long-run rates with guarantees (56.7 / 26.4 / 12.3 / 4.6)? | no. It shows the table for the next call and the rules. Two sets of numbers would confuse |
| 11 | May Epic and Legendary looks use more than 14 Parts? | yes, up to 9 and 12 extra |
| 12 | Should a new ninja go into an empty squad slot by itself? | no. The end card offers one tap |
| 13 | Is the squad rule "one ninja at 500 coins or less" acceptable, or should start coins rise for costly squads? | the rule |
| 14 | Should support traits (rally, soak) work across players? | yes. That is what makes them co-op units |

---

## 17. Ideas for later

Out of M5 scope. For the orchestrator to move to `docs/ideas.md`.

| Idea | Why it might be worth it |
|---|---|
| Squad presets (the schema field exists, cap 5) with a name each | one tap between a solo squad and a co-op support squad |
| A wish: pick one Legendary, and the Legend Oath always gives that one | ends bad luck on a single ninja without touching the odds |
| Koban shop for copies of ninjas you already own, at a high fixed price | a sure path to stars for players who dislike chance. Also the policy's "direct path" if a paid route ever exists [R13] |
| Recruit milestones: a fixed gift at 10, 50, 100 calls (`recruit.pulls` is saved) | every call moves a second bar |
| First clear of Hard and Nightfall on each map grants a fixed Epic copy | ties collection to skill, not only to calls |
| Element duo bonus: two ninjas of one element in a squad give +5% to both | a reason to break "one of each" |
| Squad power number on the Mission screen, with a soft suggestion per difficulty | answers "am I ready for Hard" before a lost match |
| Party cover line: "Your team has no Water" on the Mission screen | co-op squads plan together. Pairs with M4's gate banner idea |
| Tier 5 for Legendaries only, a late coin sink | gives the last waves of long modes something to buy |
| A sixth trait: pierce (a shot that passes through a line of oni) | rewards placing along straights. Needs line tests on the server |
| Gate support ninja: slows the damage a nearby gate takes | gates are our own feature. No reference game has one |
| Training dummy in the lobby that shows a ninja's traits live | teaches burn, chain and soak before a match. Pairs with M4's dummy idea |
| Ninja mastery: cosmetic trim earned at Level 25 with 5 stars | a long goal with no more power |
| Collection log rewards: koban for owning all of an element or all of a rarity | small goals inside the big one |
| Reveal history sheet from `recruit.log` | transparency. The data is already saved |
| Limited event scrolls with their own ninja | only with the shared counters kept, so nothing expires [R16] |
| Balance script in `scripts/` that prints 3.4 and 10.1 from the data files | retune in seconds. Same idea as M2's [R7] |
