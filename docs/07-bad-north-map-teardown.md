# Bad North teardown: the island map and the pre-battle screen

2026-12-13. Third reference, after Kingshot (`01-teardown.md`) and Aether (`04-aether-teardown.md`).
Source: `ref/map_progression_dynamic_ref_StartAt1m30s.mp4` (116 s, 1080p30) plus the owner's 5 screenshots.
Frames: `docs/ref-sheets/badnorth/` (`bn_*` from the clip, `owner_*` from the owner).

Labels, as in the earlier teardowns:
- **observed**: seen in the clip or a screenshot.
- **sourced**: from the developer or a public source (list at the end).
- **inferred**: my reading of what I saw, not confirmed.
- **invented**: a proposal for Shadow Clan Defense, not in Bad North.

Times are clip times (mm:ss). The clip's map section starts at 1:30, as the file name says.

---

## 1. What Bad North is, in one paragraph

A minimalist real-time tactics game (Plausible Concept, 2018). You defend small islands from Viking boats with up to 4 squads, each led by a named commander. Between battles you sit on one campaign map: a procedurally generated sea of islands, a front line that pushes you east each turn, and a roster of commanders who are tired after fighting. Commanders die for good. The map is the whole meta game: level select, upgrades, recruiting and the run's clock live on one screen. **sourced**

## 2. The clip, beat by beat

| Time | What happens | Label |
|---|---|---|
| 0:00 to 1:12 | Tutorial battle on Varoya, the home island. Boats land, two squads hold the beach | observed |
| 1:13 | Last Viking falls. The whole world drains to grey. Only coins keep colour | observed |
| 1:14 | One coin pops above each house that survived, one at a time, with a small ink burst (3 over the big house, 1 over the small) | observed |
| 1:16 | The coins gather into a medallion showing **4** | observed |
| 1:18 to 1:20 | A **Victory** plaque under the medallion, and below it the head of the enemy type you beat | observed |
| 1:22 | Colour returns. The coins stay floating over their houses as a recap. **Restart Level** and **Continue** fade in, bottom right. Camera stays free | observed |
| 1:30.5 | Continue | observed |
| 1:31 | Black for about half a second. No travel, no boat, no zoom | observed |
| 1:31.5 | The map, already framed on Varoya ("This is your home"). Both commander portraits are grey with a rest mark: they fought this turn. Gold reads 0 | observed |
| 1:32.5 | Varoya's node glows gold: "you just won here" | observed |
| 1:33.5 | An arrow draws from Varoya toward Stack. Varoya flips to its visited look (paper white, red mark). The camera slides right to the front | observed |
| 1:34.5 | Gold counts up 0 to 4 on the **Upgrade** button. **Next Turn** turns yellow | observed |
| 1:35.5 | Hover on an island: its glyph grows into a white diamond plate | observed |
| 1:36.5 | As the camera moves, more islands come into view (Skraggle, Skerry) with their tags | observed |
| 1:41 to 1:45 | **Upgrade** sheet slides up from the bottom bar. One tab per commander. A coloured column with an **Item** slot and a **Class** node that branches into 3 classes (6 gold each). Right side: name banner, **Fatigued** tag, home island, troops x kills | observed |
| 1:46.5 | **Next Turn**. The dashed frontier line moves right. The sea behind it darkens, with a faint pattern of weapons and skulls | observed |
| 1:47 to 1:50 | Portraits regain colour: the commanders rested | observed |
| 1:50 to 1:51 | Hover Sandoy (purple tag), Skraggle (no tag) | observed |
| 1:52 | Click **Stack**. A loading card cross-fades over the map: "Preparing Island 'Stack'", progress diamonds, a tip line. About half a second | observed |
| 1:53 | Pre-battle screen. The real 3D island on a slow turntable in fog. "Stack" at the top with the enemy head under it. Left: **Selected Commanders**, a portrait and a banner each, then 2 **Available Slot** boxes (4 in all). Bottom right: **Exit to Map**, **Deploy** | observed |
| 1:54.5 | **Deploy** | observed |
| 1:55 | Every panel fades. The island keeps turning | observed |
| 1:55.5 | The squads are simply standing on the island top. No boat, no walk-in. The battle has started | observed |

Last kill to next battle took 43 s here, mostly the player looking around. The required path is **Continue, pick island, Deploy**: 3 taps, two half-second loads. Next Turn and Upgrade are optional stops on the way. **observed**

![victory](ref-sheets/badnorth/bn_02_victory_coins.jpg)
![cut to map](ref-sheets/badnorth/bn_03_cut_to_map.jpg)
![load and pre-deploy](ref-sheets/badnorth/bn_09_load_and_predeploy.jpg)
![deploy](ref-sheets/badnorth/bn_10_deploy_drop.jpg)

## 3. Anatomy of the map screen

From the clip and the owner's screenshots (`owner_1` to `owner_5`).

| Element | What it shows | Label |
|---|---|---|
| Island glyph | A top-down silhouette of that island's real shape. The map is "a top-down 2D image of the islands" | observed, sourced |
| Yellow squares on the glyph | Lit windows. Most likely one per house, so the glyph tells you how much gold the island can pay | inferred |
| Island name | Small serif label above the glyph. The name is the level name | observed |
| Heads above the glyph | The enemy types on that island. Since 2.00 the count of types scales with the enemy count | observed, sourced |
| Tag under the glyph | Coloured banner: a commander whose home this is (win it to recruit them, and you may bring only 3 of your own). White **?**: an item | observed, sourced |
| Faint lines between islands | The graph of legal moves. An arrow shows where you came from | observed |
| Dashed vertical line | The Viking frontier. Islands behind it are gone for the run | observed, sourced |
| Small numbers on the sea | The turn the frontier reaches that spot. A red line shows where it lands next turn (owner's notes on `owner_1`) | observed |
| Visited island | Paper white with red marks | observed |
| Bottom bar, left | Every commander's portrait and name. Grey with a rest mark means fatigued | observed |
| Bottom bar, right | **Upgrade** with the gold total, **Next Turn**. Later in a run Next Turn carries "4/4 Commanders Available" | observed (`owner_2`) |
| Hover | The glyph grows into a white diamond plate | observed |
| Final island | Large gold diamond with a pink ring, enemy heads all around it, labelled "Your Last Stand". The last fight has every enemy you have met, in big waves | observed (`owner_5`), sourced |

Two screens hang off the map:

- **Upgrade sheet** (`bn_06`, `owner_3`). Tabs of portraits. Per commander: an item slot, a class choice that unlocks a short tree (class, then an ability such as a volley), prices on each node. The right side is the commander's record: home island, troop size, kills per enemy type. Since 2.00 gold sits in one shared bank. **observed, sourced**
- **Pre-battle screen** (`bn_09`, `owner_4`). Each commander's banner carries their build as icons: item, class, ability, and their trait as a big faded animal at the banner's tail (turtle, hare). A half-built commander has a short banner. You read the whole army in one column. **observed**

## 4. The rules under the map

All **sourced** unless marked.

- **One deploy per commander per turn.** A commander who fought is Fatigued. Next Turn sets everyone back to Available. Fleeing still leaves them fatigued; replenishing troops does not clear it. An item (Jabena) allows two islands per turn.
- **The frontier.** Each turn the front pushes forward and the islands behind it close. You cannot go back. The front moves faster on harder difficulties (2.00). If you trap yourself, the game ends the run (2.00).
- **Gold** comes from houses that survive. A house that burns pays nothing. Rare islands pay a lot of gold with a matching threat (2.00).
- **Permadeath.** A commander whose squad is wiped is lost for the run. An item (Holy Grail) brings one back.
- **Iron man by default.** One autosave per run, written only on the map. Since 2.00 you can opt into replayable levels and there are checkpoint islands.
- **Procedural.** A new map every run.
- **Pre-battle:** pick up to 4 of your available commanders, look at the 3D island, back out to the map at no cost (the clip shows no penalty). **observed**

## 5. Why it feels seamless

This is the part worth stealing. Eight reasons, strongest first.

### 5.1 The load hides behind a decision
Picking an island loads the island **into the pre-battle screen**, not into the battle. While you choose commanders and study the terrain, the level is already in memory. Deploy costs nothing: the panels fade and the squads are there. The only visible loads are two half-second cards, and each sits right after a tap, so they read as the game's answer, not a wait. **observed (timings), inferred (why)**

### 5.2 The icon is the level
The glyph on the map is the island's own footprint. The yellow squares are its houses. The heads over it are the same heads shown on the pre-battle screen and on the Victory plaque. When the 3D island appears, you recognise it: it feels like you zoomed into the icon, so no travel animation is needed. One set of symbols spans all three screens. **observed, inferred**

### 5.3 The map is the hub
There is no menu tree. Level select, roster, upgrades, recruiting and the run's clock all live on one screen, with one sheet (Upgrade) that slides up and down over it. Every battle starts and ends there. **observed**

### 5.4 Victory hands off to the map in one motion
Coins pop over the houses you saved, merge into the total, and the same number counts up on the map's Upgrade button. The node you won glows, an arrow draws to the next islands, and Next Turn lights up. You never wonder what to do next: one button is yellow. **observed**

### 5.5 Every node answers "should I go here?" without a click
Name, enemy types, reward tag, house count, and when the front swallows it. Hover adds a bigger plate, nothing more. The decision is made on the map, not in a dialog. **observed**

### 5.6 The front makes every choice cost something
Islands close behind you, fatigue spreads fights across commanders, and one Next Turn can cost an island you wanted. That pressure is what makes a calm, quiet screen feel monumental: each tap is a trade. **sourced, inferred**

### 5.7 Your army is always on screen
Portraits sit on the map's bottom bar, the pre-battle column, and the upgrade tabs. Commanders have names, faces, home islands, kill records and permadeath. The levels are the setting; the commanders are the story. **observed, sourced**

### 5.8 One art language at every scale
Same teal sea, paper colours, ink line art and serif type on the map, the loading card and the island fog. Nothing changes style between screens, so nothing feels like a cut. **observed**

## 6. What our game has today

| Step | Today | Where |
|---|---|---|
| Hub | Walkable courtyard with 3 Mission Gate rings | `m4-spec.md` 4.2 to 4.3 |
| Level select | Walk into a ring (0.6 s), Mission screen: WHERE (map list), HOW HARD (3 difficulties, oni marks, spoils), WHO (4 flags), squad row, START | `ui-system.md` 4.13, `src/ui/panels/Mission.luau` |
| Levels | 3 missions in a straight unlock chain: Crow Pine Pass, Bamboo Marsh, Ember Pass. Each has `types` (oni) and `marks` (elements) | `src/shared/Maps.luau` |
| Squad | 5 units, set in the lobby | `src/shared/Squad.luau` |
| Travel | Ink curtain, teleport to a reserved match server. About 4.5 s with the Roblox teleport card | `m4-spec.md` R4 |
| Pre-battle | 30 s start vote before wave 1. Players can place and sell at full refund | `Config.START_VOTE_SECONDS`, `SELL_REFUND_PREWAVE` |
| After | Results, teleport back to the courtyard | `m4-spec.md` |

The pieces are there. What is missing is the Bad North glue: a map that is the hub, icons that are the levels, a victory that flows into the map, and a pre-battle screen that hides the load.

## 7. How it could map onto Shadow Clan Defense

All **invented**. Our game is real time, 1 to 4 players, persistent (not a run), and every match is a Roblox teleport. So some parts carry over as is, some need a twist, and one (the turn clock) probably should not come over for the main mode.

### 7.1 Take as is

| Bad North | Ours |
|---|---|
| Full-screen map as level select | A **Clan Map**: an ink-wash province on paper. Each mission is a node. Replaces the WHERE column; HOW HARD and WHO become a side strip that opens when a node is picked |
| Glyph is the island's footprint | Each node is drawn from the mission's own **road polyline** (we have it in the map data), so the node shows the real path the oni walk. Same trick, generated, no hand art |
| Info on the node | Oni heads from `types`, element marks from `marks`, a reward tag (first-clear koban, a ninja to recruit, a forge material), best result as difficulty seals |
| Victory flows into the map | Results already count koban. Land the player back **on the Clan Map**, not the courtyard. The node they cleared gets the clan stamp, a brush stroke draws to the next node, fog lifts off it, koban drops into the counter, START glows |
| Pre-battle screen in the level | Use the existing 30 s vote: on arrival the camera orbits the map slowly, the name and oni heads sit at the top, our squad sits on the left as banners (unit, element, gear, rank) with empty slots, READY bottom right. Ninjas drop in at the shrine when the vote ends |
| Portraits always on screen | The squad strip on the Clan Map's bottom bar, the same strip on the pre-battle screen |
| Last Stand node | The province ends on a big boss node with every oni type. Ember Pass already has all 4 elements and the widest oni list |

### 7.2 Take with a twist

- **Hiding the load.** We cannot get Bad North's half second: a teleport is about 4.5 s. Make the curtain carry the node: its road glyph and name ("Preparing Crow Pine Pass") over the ink, kept on through the teleport with `SetTeleportGui`. Then arrival opens the pre-battle orbit on a map that is already built (Arrival already waits for every member). The wait reads as "zooming into the node."
- **Squad changes in the level.** Bad North lets you change who comes along at the last moment. Ours: during the vote, a member may swap units in their 5 slots from their owned roster. This needs a match-side squad call (today the squad is fixed in the lobby).
- **Exit to Map.** Free in Bad North. For us it means a teleport back. Allow it during the vote only, solo or by party vote, and say it costs a reload.
- **Party.** The map belongs to the leader (unlocks already read the leader's profile). Members see the leader's pick highlighted and their own flags in the side strip.
- **Recruit nodes.** A node with a ninja's banner: win it to recruit that ninja, maybe with one squad slot locked, like Bad North's "only 3 of your own."

### 7.3 Probably leave out (for the main mode)

- **The frontier and fatigue.** They exist to make a one-off run tense. Our progression is permanent and multiplayer, so a clock that closes missions would just punish. Keep both for a later **run mode** (a "Night Raid" province: random map, the oni tide moves each round, ninjas tire after a fight, wipe loses the ninja for the run). That mode is where the "monumental" pressure would come back.

### 7.4 The content problem
Three missions on a full-screen map look empty. Options: more maps; one node per map and difficulty; or side nodes that reuse a map with an **omen** set (we already have omens per difficulty) and their own reward. Side nodes are the cheapest way to fill a province.

```mermaid
flowchart LR
  A[Courtyard] -->|Mission Gate| B[Clan Map]
  B -->|pick node| C[Side strip: difficulty, party]
  C -->|START| D[Curtain with node glyph]
  D -->|teleport| E[Pre-battle orbit: squad swap, READY]
  E -->|vote ends| F[Waves]
  F --> G[Results]
  G -->|teleport| H[Clan Map: stamp, path, fog lifts, koban]
  H --> B
```

## 8. Questions for the owner

1. Does the Clan Map replace only the WHERE column, or the whole Mission screen?
2. Keep the walkable courtyard as the hub, or make the map the main menu after the first visit?
3. Frontier and fatigue: leave out, or plan a run mode for them?
4. Squad swaps inside the match: during the vote only, or also between waves?
5. After a match: land on the Clan Map, or in the courtyard?
6. How to fill the map: more maps, map x difficulty nodes, or omen side nodes?

## 9. Sources

- Bad North on X, fatigue rule and the Jabena item: https://x.com/badnorthgame/status/1261671082098077697
- Patch 2.00, Jotunn Edition (enemy types before a level, frontier speed by difficulty, gold bank, checkpoints, replayable levels, traits, codex): https://www.badnorth.com/news/patch/2-00-jotunn-edition
- Steam discussion, fatigue: https://steamcommunity.com/app/688420/discussions/0/1639793203759733969/
- TrueAchievements walkthrough (recruit on home islands, final fight, autosave on the map): https://www.trueachievements.com/game/Bad-North/walkthrough/3
- PC Gamer review (procedural map per run, upgrades between missions): https://www.pcgamer.com/bad-north-review
- Destructoid review (map closes after every battle): https://www.destructoid.com/review-bad-north/
- God is a Geek review (question-mark islands): https://www.godisageek.com/reviews/bad-north-review
- GameSpot user review (map is a top-down 2D image of each island): https://www.gamespot.com/bad-north/user-reviews/2200-12793002/
- Nintendo UK interview (design grew out of the tech): https://www.nintendo.co.uk/News/2018/April/Interview-Taking-on-hordes-of-invading-Vikings-in-Bad-North-1368315.html

Not found: any developer talk on why there is no travel animation. Section 5 is my reading of the footage, labelled as such.

## 10. Owner's answers (grill, 2026-12-13)

These win over sections 7 and 8.

| Topic | Decision |
|---|---|
| Map scope | The full-screen Clan Map replaces the whole Mission screen. Picking a node slides in a side strip (difficulty, party, spoils, START) |
| Hub | Keep the courtyard. Mission Gates open the Clan Map |
| Frontier and fatigue | Not in the main mode. Saved for a later run mode |
| After a match | Land on the Clan Map. The party stays together on the leader's map |
| Squad swaps | Before wave 1 only |
| Map panels | Ninjas and Forge open as sheets over the map |
| Node art | Hand art per map |
| Backdrop | Flat code-drawn paper, dark mode, dots and diamonds pattern, drifting slowly and linearly on a diagonal. Stops with Reduce Motion (v1-grill Q8) |
| Art upload | Owner signs off a contact sheet, then Claude uploads |
| Pre-battle | Its own phase before the start vote: orbit, name, oni heads, squad swaps, READY |
| Filling the map | Omen side nodes. Revealed after winning the parent on Normal. One fixed difficulty. One-time first-clear prize, replays pay normal rates |

Defaults, not answered by the owner (change if wrong):
- Pre-battle ends when all are READY or after 20 s.
- The start vote stays 30 s.
- Exit to Map is solo only. In a party, LEAVE drops just that player.

Still open: which omens and prizes each side node gets, and how the map behaves on a phone.
