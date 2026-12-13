You are taking over character art for my Roblox game. You know nothing about it, so read this whole prompt first.

Project folder: `C:\Users\keaton\Documents\developer\games\scd-codex` (your own copy, branch `codex/characters`)
Then read `CLAUDE.md` in that folder, `art/characters/`, `src/shared/CharacterArt.luau` and `docs/decisions.md` (newest rows win).

## 1. The standard I hold you to

Work in a loop. Never show me unfinished work.

1. Build it.
2. Look at it yourself: screenshots from front, side, back and three quarter, at the in-match camera distance, and while walking and attacking.
3. Put it side by side with the reference.
4. Write down every flaw you see.
5. Fix them, then go back to step 2.

Show me only when you would not be embarrassed by any of it. The last assistant saw two flaws and showed me anyway. Don't do that. If something truly cannot be fixed, say exactly what and why.

A character passes only if all of these are true:
- Nothing floats, clips, gaps or pokes through, in any pose.
- Every item reads as what it is at match camera distance (a club looks like a club).
- Masks and hoods sit flush on the head.
- Each character has its own silhouette, and its element reads from colour.
- It looks finished next to the Aether reference, not like stacked blocks.

## 2. The game

**Shadow Clan Defense.** An original Roblox co-op tower defense, ages 13+, cool and serious. Elemental ninjas against oni (demons). 1 to 4 players, phones first. You place ninjas and gates to stop oni on winding roads. Between matches you recruit ninjas and gates, upgrade them and pick levels on a map.

It is modelled on the feel of **Aether Tower Defense** (another Roblox game). Copy its quality and feel, never its art, characters or names. Everything must be original.

## 3. Your task now: the characters

My words: "All character models we have right now are not it." "The characters we have right now are not being used in the final product at all. Those are placeholders because those are not good at all. So do whatever you can... You can browse online to find what other people do to make better models. If you need something from me, you can ask."

Do this order:
1. Fix the two proof characters, **Kaen** (fire ninja) and **Gaki** (basic oni), until they pass section 1.
2. Show me both, and wait for my yes.
3. Only then do the rest.

**What is wrong with the proof now** (see `art/characters/captures/`):
- Kaen's mask floats in front of the face.
- Kaen has rough brown slabs on the shoulders and a loose brown strip hanging in front. His kunai can barely be seen.
- Gaki's club looks like a spiked ball, not a long studded war club (kanabo).
- At match camera distance both are tiny and their details are lost. Silhouette and colour have to carry them.
- Treat this list as a start. Find the rest yourself. You may throw this attempt away if a better method exists.

**Full roster for later**
- 16 ninjas (4 per element, Common to Legendary). Fire: Kaen, Okibi, Noroshi, Hinowa. Wind: Soyo, Oroshi, Tsumuji, Nowaki. Earth: Iwao, Tsubute, Jinari, Ishizue. Water: Shizuku, Sazanami, Mizore, Yunagi. Stats and roles are in `src/shared/Units.luau`.
- 5 oni: Gaki, Kakeri (fast), Dozan (huge), Tobi (leaper), Kanabo (gate breaker). Each appears in different element colours. `src/shared/Oni.luau`.
- 4 bosses: Gan (earth), Homura (fire), Arashi (wind), Uzu (water).
- Ninjas also change look as they upgrade. Players keep their own Roblox avatar as the hero.

**Look and taste**
- References: `docs/aether/frames/` (start with `v1a_0144_summon_reveal.jpg` and `v2_0053_place_ghost_menu.jpg`), and the Aether videos in `ref/`. Watch them.
- About Aether's models I said "not flashy at all". About our block models I said they are "very simple and blocky".
- I turned down Blender models and the seven art style mockups in `art/style-ab/`. Don't bring them back without asking me.
- The last research suggested: keep the blocky Roblox R15 body and animations, paint original shirt, pants and face, and add generated meshes for hoods, hair, horns and weapons. It is a suggestion. Research further if it isn't good enough.

## 4. How characters are built in code

- `src/shared/Looks.luau` and `UnitLooks.luau`: each look as a list of Part pieces.
- `src/server/Core/Rig.luau`: builds the rig. `UnitTemplates.luau` beside it prepares the ninja models.
- `src/shared/CharacterArt.luau`: image and mesh ids that replace pieces. An id of 0 keeps the old Part pieces, so keep that fallback.
- `src/shared/CharacterSkins.model.json`: tints for textured meshes.
- `src/shared/FarBuild.luau`: simpler build for far-away units. It reads piece names.
- `art/characters/paint.py`: paints the clothing and face images.
- `src/server/Dev/Lookbook.server.luau`: a place to view looks side by side.
- The current proof ids are in `CharacterArt.luau`. An older unused set also sits on my account. Ignore it.

**Speed limits:** up to 80 ninjas and 60 oni on screen, at most 900 draw calls and 500k triangles, with little room left. Aim for about 1,000 triangles of added mesh per character and reuse meshes and textures.

**Studio tool notes:** `upload_image` does not accept a local file path (serving the file from 127.0.0.1 worked). Generated meshes can come out lying along the wrong axis, too small or too large. A colour setting will not darken a textured mesh.

## 5. Working in the project safely

- **Another Claude session may be editing the main folder right now** (the level map, branch `v1-map-fog`, with uncommitted changes). Do not work in `..\the-loop-test` and do not change anything there. Your own copy is already made: work only in `scd-codex`. The reference videos are not in your copy. Read them from `..\the-loop-test\ref`.
- `rojo serve` is already running on port 34872 for the main folder. Use another port for yours: `rojo serve default.project.json --port 34880`.
- Your Studio place is ready: `build/codex.rbxlx`. Open it yourself. Don't touch windows you did not open (`m7i.rbxlx` is not yours).
- `rojo build` does not check Luau syntax. `CLAUDE.md` has the commands and a syntax check.
- Commit your work locally. Do not push unless I ask. A private backup repo exists (`itsaerolol/shadow-clan-defense`).
- You may upload this game's images and models to my Roblox account without asking. I said: "From now on, you never have to ask to upload."
- Never publish the game, spend Robux, create products or passes, or set prices.
- I paused gameplay playtests and stress tests. Looking closely at your own art is not a playtest, and it is required.

## 6. Where the rest of the project stands

Context only. Don't change it unless I ask.
- Built and merged, syntax-checked, mostly never played: lobby, parties, saving, matches, 3 maps, ninja recruit and upgrades, forge, clan and daily rewards, shop, collectible gates you place on the road, a full-screen level map, a tutorial, sounds and menus.
- Elements are opposite pairs: Fire and Water, Wind and Earth. More pairs may come.
- Still mine to do: publish the places and give their ids, set prices, test.
- Not checked: balance with the new gates and element pairs.
- `docs/raid-concept.html` is only an idea. Don't build it.

## 7. How to talk to me

- Few words. Short sentences. Plain language. No em dashes.
- Show pictures, not descriptions.
- When you need a decision, ask it as multiple choice with your recommendation.
- Keep working without me, and be straight about what is not done or not checked.

Start by reading the files, looking at the references and the current captures, and telling me your plan in a few lines. Then work the loop.
