# Waiting on you

Things only the owner can do. Work continues around them. Newest at the bottom.

| Added | Item | Needed for | How |
|---|---|---|---|
| 2026-12-11 | Create the private GitHub repo and add it as `origin` (or say the word and give `gh` access) | backups, D6 | `gh repo create shadow-clan-defense --private --source . --push` |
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
