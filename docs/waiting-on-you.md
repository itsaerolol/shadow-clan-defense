# Waiting on you

Things only the owner can do. Work continues around them. Newest at the bottom.

| Added | Item | Needed for | How |
|---|---|---|---|
| 2026-12-13 | DONE: private GitHub repo `shadow-clan-defense` created and pushed | backups | nothing |
| 2026-12-11 | Test on a real phone | M3 acceptance | Roblox app, once the place is published |
| 2026-12-11 | Upload clothing images or create an Open Cloud key, if custom 2D clothing is wanted | M3 art | Asset Manager in Studio |
| 2026-12-11 | Monetization: which passes, boosts and cosmetics, and their Robux prices | M7 | decide from the M7 spec |
| 2026-12-11 | OK to dress NPC units and oni in free catalog accessories, clothing and faces (licensing unclear); the builder will shortlist 2 or 3 per slot with screenshots for you to pick | M3 art (`design/art-direction.md` §7 items 1, 2, 10) | say yes, then pick from the shortlist |
| 2026-12-11 | Set Lighting `LightingStyle` = Realistic and `PrioritizeLightingQuality` on, if the builder can't script it | M3 art | two clicks in Studio, Lighting properties |
| 2026-12-11 | Optional: 3 to 5 screenshots of other bright Roblox games (TDS, Anime Defenders, Bee Swarm, Grow a Garden) for art references | M3 art refs | drop them in `docs/ref-sheets/roblox/`, or say Aether is enough |
| 2026-12-11 | Fifth element "Shade": in or out | roster | default is out (A3) |
| 2026-12-11 | M4 publishing, 7 steps: publish lobby and match places (can stay private), send the two place ids, enable Studio API access, set place access to secure-within-universe, server sizes 20/4, then a real two-account test | real saves and teleports (M4 works in Studio with mocks until then) | `design/m4-spec.md` §11.2 |
| 2026-12-11 | Keep the Studio window restored (not minimized) while builders test, then a quick visual pass of M2: vote card, wave banner, boss banner (+1 s and docked +5 s), boss bar, toasts, oni bars with marks, gate bars, hotbar with 4 cards, manage panel, broken gate | M2 A11, A12, A19, A24 screenshots; also a short 2-player feel check with real latency (the 2-client state checks now run through StudioTestService) | with the window minimized, Studio MCP `screen_capture` and mouse input time out |
| 2026-12-11 | M7 monetization and publishing: set prices and create product/pass ids for the candidates in `design/m7-spec.md` (Market section), answer the age questionnaire, and confirm on the live Roblox publishing page what reaching players under 16 needs (the spec read: verified account, 2FA, and a subscription or refundable 1,000 Robux fee) | Ship | see `design/m7-spec.md` owner-only section |
| 2026-12-11 | Set the match place's Max Players to 4 (Game Settings > Places), once it is published. `places/dev.rbxlx` now says 4 (m3 review L6), but the published place keeps its own setting | match full guard: the server already turns away a 5th player, this stops them joining at all | Studio: Game Settings, Places, Max Players |
| 2026-12-11 | Custom audio, optional: a small gong (fortify, boss death), a low demon roar (boss arrival), a loading sting and a light wind ambience. The free store had no clean fit; the game ships without these layers | M3 SFX polish | upload your own or name store ids; `src/shared/Sounds.luau` takes the id |
| 2026-12-11 | Listen to the mix once: sound levels, the music under the hits, the boss arrival | M3 SFX | play a match with sound on; say which are too loud or quiet |
| 2026-12-12 | Pick from the catalog shortlist, or say "Part pieces only" | M3 art, swap is one id edit each in `src/shared/Looks.luau` | `docs/design/catalog-shortlist.md`; images in `art/catalog-shortlist/` |
| 2026-12-12 | Restore the Studio window once more so the builder can finish T19 and T20 by real taps (the game flow already passes) and the P4, P5 touch probes | M3 touch acceptance | leave Studio open, not minimized, while a builder runs |
| 2026-12-12 | M4 owner tests once the 7 publishing steps are done: P20 (with Studio API access, set `Config.DEV.realStore = true`, Play, earn koban, Stop, Play: it is still there), T16 (two accounts party at a gate, travel together, see our curtain instead of the grey card, finish, return, rejoin later), T17 (join a friend who is in a match from the app: you land in the lobby). Also R12 of the M4 review: with `realStore` on `Profiles_studio`, run P1 to P3, then two Studio test clients leave at once (P16 on the real store, the only run that proves the shutdown fix against the platform). Send the two place ids so the builder can fill `Config.PLACES` | M4 accept line (roadmap) | `design/m4-spec.md` 11.2 and 12; `testing.md` "M4 acceptance" |
| 2026-12-12 | Restore the Studio window for the M4 captures: the hold from spawn, lobby HUD, zone prompt, Mission screen (solo and 4 flags), invite card, NINJAS lite, curtain, results win and loss, at 1920 x 1080 and 667 x 375. The M3 H1 draw-call count, X1, T2 and the T19/T20 taps are still owed for the same reason | M4 L16, T14, R16; M3 H1 (A84) | leave Studio open, not minimized, while a builder runs |
| 2026-12-13 | DONE: the 49 UI images are uploaded and their ids are in `src/shared/UiAssets.luau` | UI v2 slice UI5 (U2-2) | nothing, unless one is rejected by moderation or you want one redrawn |
| 2026-12-13 | DONE: oni rim cap kept (GT-2) | readability | nothing |
| 2026-12-13 | DONE: base expansion dropped (CM-4) | v1 scope | nothing |
| 2026-12-13 | DONE: you chose a new gate system instead (GT-1); current gates stay until it is built | map 1 balance | nothing |
| 2026-12-13 | DONE: Ember Pass Uzu set to 2,000 (you said fix everything, A373). V-B7 was 3 of 5 at 2,400 with the fixed bot, re-run owed | map 3 balance | nothing, unless you want 2,400 back |
| 2026-12-13 | DONE: you capped ninjas at 80 (PF-1) | frame rate | nothing |
| 2026-12-13 | Optional: turn on Asset Privacy, so others cannot use your uploaded art. Uploads no longer wait for it | art | create.roblox.com, Settings, Advanced |
| 2026-12-13 | Create the three koban pack products (Pouch 1,000, Sack 3,500, Chest 8,000) and set their prices and ids in `src/shared/Products.luau` (ids are 0, so nothing is for sale) | koban packs | your prices |
| 2026-12-13 | Before publishing with packs: answer the maturity and compliance questionnaire again, saying the game has paid random items | publishing | yes, when you publish |
| 2026-12-13 | Fortune Bell: koban packs are on but the Bell is still not sold (A289), because a teammate's bought Bell would hand bought koban to a restricted player | one more product | "keep unsold" or "sell it" |
| 2026-12-13 | Restricted players still call ninjas with earned koban (refused only once they hold bought koban). Roblox's page does not say earned koban counts as paid; the stricter choice refuses every koban call for them | compliance risk | "keep" or "refuse all" |
| 2026-12-13 | Turn on Asset Privacy, so others cannot use the uploaded character art. The proof upload waits for this | character proof | create.roblox.com, Settings, Advanced |
| 2026-12-13 | Create the three game passes (Luck, 2x Koban, 2x Speed), set their prices, and put the ids in `src/shared/Products.luau` (0 today, so none is for sale) | the passes | your prices |
| 2026-12-13 | Luck is set to Epic x1.25 and Legendary x1.5 (Legendary 3% to 4.5% on a standard call). Change `Recruit.LUCK` if you want another strength | Luck pass | "keep" or your numbers |
| 2026-12-13 | A restricted player could still buy 2x Koban or Luck from the Roblox web page. Luck then does nothing for them; 2x Koban pays and blocks their koban calls. Keep, or hide the passes from the web page too | restricted players | "keep" or tell me |
| 2026-12-13 | Turn on Mesh / Image APIs for the experience, so the Clan Map fog draws its crisp edge line and drifting texture. Until it is on, live servers show a plain soft-edged fog instead | Clan Map fog | Studio, Game Settings, Security, Allow Mesh / Image APIs |
