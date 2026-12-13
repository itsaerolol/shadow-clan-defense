# Flowcharts

Shadow Clan Defense as built, read from the code on `main` at `a6000c8`. Numbers live in `src/shared`; if one changes there, change it here.

## A. Core gameplay loop

```mermaid
flowchart TD
    L["Clan Hold lobby"] --> P["Make a party: DEPLOY button or stand in a gate ring"]
    P --> M["Leader picks map and difficulty, team readies, START"]
    M --> V["Match opens on a ready vote"]
    V --> W["Waves: place and upgrade ninjas, hold the gates"]
    W --> R["Results: koban, XP, materials"]
    R -->|"replay vote"| V
    R -->|"RETURN, or 90 s with no action"| L
    L --> S["Spend: recruit, forge, train, set squad"]
    S --> P
```

A match is 1 to 4 players holding one road (or several) against waves of oni. Ninjas are placed beside the road and attack on their own. The squad is five saved ninjas. What a match pays is spent in the lobby to make the next one easier.

## B. Single wave state machine

```mermaid
stateDiagram-v2
    direction LR
    [*] --> Vote : new match
    Vote --> Wave : vote passes or 30 s end
    Wave --> Break : all oni spawned and gone
    Break --> Wave : 8 s end or call vote
    Wave --> Wave : wave timer ends or call vote
    Wave --> Won : last wave cleared
    Wave --> Lost : shrine HP is 0
    Won --> Vote : replay vote
    Lost --> Vote : replay vote
    Won --> [*] : return to lobby
    Lost --> [*] : return to lobby
```

The server runs this (`Match/Waves`). A wave's bonus is paid once, when the wave ends or the next one starts over it; the last wave pays none. Calling the next wave early opens 10 s into a wave once every oni has spawned and no boss is alive, and pays 1 coin per second left, up to 40. A vote needs 1, 2, 2 or 3 players for teams of 1 to 4. When too many oni are alive, spawning waits.

## C. Player input to feedback

### C1. A request: placing a ninja

```mermaid
flowchart TD
    I["Tap a ninja card, then the ground"] --> G["Client: ghost turns green or red"]
    G --> C["PLACE: client checks limit, spot, coins"]
    C -->|"problem"| T["Toast with the reason"]
    C -->|"ok"| Q["PlaceUnit remote"]
    Q --> S["Server Guard: rate, argument types, in match, match state"]
    S -->|"refused"| T
    S --> H["Server: ninja is yours, spot is clear, under 30, coins spent"]
    H -->|"refused"| T
    H --> E["Ninja added to the world"]
    E --> F["Client: place flash, unit ring, coin counter drops"]
```

The client check is only for quick feedback; the server does it all again and is the one that decides. Upgrade, sell, targeting, gate actions and votes follow the same shape. A request the game's own buttons could never send is counted and logged as forged.

### C2. What the server says back

```mermaid
flowchart LR
    A["Ninja throws"] -->|"Shot"| A2["Shuriken flies, ninja poses"]
    B["Oni is hurt"] -->|"Hits"| B2["Damage numbers, element burst"]
    C["Gate changes"] -->|"Gate events"| C2["Gate hit, break, fortify, rebuild"]
    D["Oni reaches shrine"] -->|"BaseHit"| D2["Shrine hit effect"]
    E["Ninja Level or Sold"] -->|"attribute"| E2["Upgrade ring, or smoke and refund"]
    F["Boss is coming"] -->|"BossWarn"| F2["Warning banner and boss preview"]
```

All effects and sounds are made on each client. The server only says what happened, and batches the busy events (at most 10 hit batches and 20 shot batches a second).

## D. Economy and progression

### D1. Coins inside a match

```mermaid
flowchart TD
    S["Start: 650 coins, more with War Chest"] --> B["Coin bank, one per player"]
    K["Oni kills"] --> B
    W["Wave bonus, boss reward, early call"] --> B
    B --> P["Place and upgrade ninjas"]
    B --> G["Fortify, repair or rebuild gates"]
    P --> SL["Sell: half back, all of it before wave 1"]
    SL --> B
```

Coins exist only inside one match. Kills and bonuses are split by team size: each player gets 100, 50, 34 or 26 percent of a kill and 100, 80, 75 or 70 percent of a bonus. A player who leaves and rejoins gets their bank back.

### D2. What a match pays, and where it goes

```mermaid
flowchart LR
    R["Match result"] --> K["Koban"]
    R --> M["Iron, map material, boss horns"]
    R --> UX["Ninja XP"]
    R --> CX["Clan XP"]
    CX --> CV["Clan level, see D3"]
    K --> RC["Recruit: 100, or 450 for five"]
    RC --> N["New ninja, or a copy toward a star"]
    K --> TR["Training ranks"]
    K --> LK["Looks"]
    K --> FG["Forge: craft and temper gear"]
    M --> FG
    UX --> LV["Ninja level, up to 25"]
```

Nothing is paid for zero cleared waves. Koban is 10 per wave plus 480 for a win, times the difficulty and map factors, plus up to 30 percent for friends in the team and 300 once for a first clear. Ninja XP goes to the saved ninjas that were placed. Damage grows 2 percent per ninja level, 4 percent per star, plus the worn weapon. Recruit odds are shown before the call; an Epic or better is guaranteed by call 10 and a Legendary by call 50.

### D3. Clan level and unlocks

```mermaid
flowchart TD
    CX["Clan XP"] --> LV["Clan level"]
    LV --> U["Koban stipend and new features"]
    LV -->|"level 20 or more"| O["Renew the Oath"]
    O -->|"level back to 1, Training reset"| LV
    O --> A["Oath Marks buy Oath Arts"]
    N["Win on Normal"] --> H["Hard on that map, and the next map"]
    H -->|"win on Hard"| NF["Nightfall on that map"]
```

Features open by clan level: Daily Orders at 2, Training at 3, weekly Orders at 4, Ranks at 5. Unlocks are never taken back. Renewing the Oath trades level and Training ranks for Marks and a small koban bonus; some ranks can be kept with an Oath Art.

## E. Roblox architecture

### E1. Client and server

```mermaid
flowchart TD
    subgraph CL["Client"]
        UI["HUD and panels"]
        FX["Effects, sound, camera"]
    end
    subgraph SV["Server"]
        GD["Guard: checks every request"]
        LB["Lobby: party, recruit, forge, clan, orders, ranks"]
        MT["Match: waves, oni, ninjas, gates, votes"]
        CO["Core: save, travel, rewards, market"]
    end
    UI -->|"requests"| GD
    GD --> LB
    GD --> MT
    GD --> CO
    LB --> CO
    MT --> CO
    SV -->|"events, attributes, models"| CL
```

The server owns coins, oni, ninjas, gates, votes, rolls and rewards. Core never requires Lobby or Match, so each place can ship without the other. Tunables are in `src/shared`, which both sides read.

| Where | Client asks | Server tells |
|---|---|---|
| Match | PlaceUnit, UpgradeUnit, SellUnit, TargetUnit, GateAction, Vote, LoadoutGet, ReturnToLobby | Hits, Shot, Placed, BaseHit, GateHit, GateBroken, GateRebuilt, Fortified, BossWarn, Loadout, MatchResult |
| Lobby | Party\* remotes, LoadoutSet, RecruitGet, RecruitCall, ForgeGet, ForgeCraft, ForgeTemper, GearEquip, ClanGet, ClanNameSet, TrainBuy, ArtBuy, OathRenew, Orders, gift and inbox claims, RanksGet, LooksBuy, LooksEquip, MarketGet, ShopIntent | PartyState, PartyInvited |
| Every place | SettingsSet, CurtainEscape, BoostLight, FeedThanks | ProfileSync, Toast, Curtain, TeamFeed, ShopGranted |

### E2. Places

```mermaid
flowchart TD
    L["Lobby place"] -->|"teleport with a ticket"| M["Match place, reserved server"]
    M -->|"teleport back with a party hint"| L
```

Three builds come from one source tree: lobby, match, and a dev build that holds both on one server. The ticket carries choices only (map, difficulty, members); the match reads squads and unlocks from each player's own save. Both place ids are still 0, so a published START is refused until they are set.

### E3. Data stores

```mermaid
flowchart TD
    GS["Game server"] -->|"session lock"| P[("Profiles_v1: one save per player")]
    GS --> MA[("Mail_v1: things waiting for a player")]
    GS --> RK[("Ordered boards: Honor, Renown, Night Watch")]
    GS <-->|"ProfileRelease message"| OS["Other servers"]
```

The profile is the truth and the boards are a copy of it. Only one server can write a profile at a time; another asks it to let go. Honor has a new board each week. Studio uses in-memory stand-ins unless real saves are switched on, and then uses separate `_studio` stores.

## F. Monetization and retention

### F1. A purchase

```mermaid
flowchart TD
    A["Market panel: MarketGet"] --> B{"Row has a live id?"}
    B -->|"no"| C["Not shown"]
    B -->|"yes"| D["ShopIntent, then Roblox purchase dialog"]
    D -->|"game pass"| H["Ownership asked from Roblox"]
    D -->|"product"| E["Receipt handler: grant, record id, save"]
    E -->|"saved"| F["PurchaseGranted"]
    E -->|"save failed"| G["NotProcessedYet, Roblox calls again"]
```

**Every pass, product and badge id is 0, so nothing is for sale today.** Ready to switch on: Clan Patron (team XP bonus, extra Order reroll, looks), Ink Master Looks, and War Drum (XP) and Forge Wind (materials) boosts, each 50 percent more for the whole team for 30 minutes. Koban packs and the koban boost are off (`Shop.PAID_KOBAN = false`). Nothing sold changes anything inside a match.

### F2. Reasons to come back

```mermaid
flowchart LR
    P["Player returns"] --> D["Daily: gift, three Orders, new recruit scroll"]
    P --> W["Weekly: three Orders, Honor board"]
    P --> G["Goals: Clan Path, levels, maps, stars, Oath"]
    P --> F["Friends: koban bonus, party, invite rewards"]
    P --> A["Away 7 days: koban and a boost"]
```

The daily gift has seven stamps and a missed day does not reset them. Unclaimed Order rewards move to the inbox instead of being lost. A new player who joins by invite gets 200 koban, and the inviter gets 300 after that player's first win, up to five times.
