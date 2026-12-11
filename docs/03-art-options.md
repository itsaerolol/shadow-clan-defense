# Art direction options A to G

## Aether Tower Defense art style (observed from the recordings)

| Layer | What it does |
|---|---|
| Characters | Classic Roblox blocky avatars (square head, blocky torso) with detailed mesh accessories: spiky anime hair, hoods, capes, armor, weapons. Units are avatars, so skins and cosmetics are cheap to add. |
| Environment | Faceted low-poly blue-grey rocks, smooth saturated grass, puffy cartoon trees, grey cobblestone paths, wooden fences. Lobby is fantasy-city with glowing neon trims. |
| Lighting | Roblox Future-style PBR, strong bloom, neon parts (cyan, purple), god rays, saturated sky. |
| UI panels | Black panels with thin coloured borders. Each panel has a slanted gradient header banner with halftone dots, speed lines and an icon (manga look). |
| UI buttons | Big saturated rounded buttons (green EQUIP or BUY, pink SELL). Square sidebar icon tiles with coloured borders (purple, orange, yellow, green, blue). Stat chips colour coded: red damage, yellow range, blue cooldown. |
| Type | Chunky rounded display face with a dark stroke for headers, Roblox's default sans for body. |
| VFX | Neon sparkles, cyan ring under every unit, white dashed range circle, red damage numbers with dark outline, stacked red HP bars with name plates. |
| Loading | Black-purple starfield, logo with glow, swirling cloud spinner. |

## Building blocks

| Axis | Choices |
|---|---|
| Model | Chibi low-poly (A), anime proportion (B), Roblox blocky avatar plus mesh accessories (Aether), taller stylized low-poly, high-def smooth |
| Shader | Flat shaded, 3-band cel plus ink outline, Roblox PBR plus bloom and neon, soft PBR hand-painted |
| Environment | Faceted low-poly, smooth stylized, sumi-e touches |
| Font (all in Roblox's font library, confirm in Studio) | Luckiest Guy, Bangers, Fredoka One, Permanent Marker, Sarpanch, Michroma, Oswald, Builder Sans |
| UI | Manga slanted banners (Aether), ink-and-paper scroll, black lacquer with gold trim, frosted glass minimal |
| VFX | Neon sparkles and bloom, electric starburst (reference ad), ink splash and brush slash, element particle wisps |

## The seven options

| | Model | Shader | UI | Display font / body | VFX | Feel |
|---|---|---|---|---|---|---|
| **A** Chibi low-poly | Chibi low-poly | Flat, AgX, AO | Undecided | Undecided | Electric starburst | Readable, cute |
| **B** Cel anime | Anime 1:6 | Cel plus outline | Undecided | Undecided | Electric starburst | Serious, premium |
| **C** Roblox Native Neon | Blocky avatar plus ninja accessories | Roblox PBR, bloom, neon | Manga slanted banners, black panels | Luckiest Guy / Builder Sans | Neon sparkles, cyan rings | Closest to Aether, brightest |
| **D** Ink and Steel | Blocky avatar | Cel plus outline, desaturated, one vermilion accent | Ink-and-paper scroll, red seal stamps | Permanent Marker / Builder Sans | Ink splash, brush slash | Most serious |
| **E** Chibi Neon | Chibi low-poly | Flat plus bloom and neon | Manga slanted banners | Bangers / Builder Sans | Electric starburst plus neon | Most readable, energetic |
| **F** High-def stylized | Smooth anime 1:6 | Soft PBR, hand-painted gradients, haze | Frosted glass minimal | Michroma / Builder Sans | Soft glows, light trails | Premium, heaviest |
| **G** Lacquer hybrid | Taller low-poly, head 1/4 | Flat plus character-only outline, rim light | Black lacquer, gold trim, slanted banner | Sarpanch / Builder Sans | Element wisps, ink slash | Readable and serious |

## Production cost (estimated)

| | Per-unit art cost | Runtime cost on phones | Skin and cosmetics fit |
|---|---|---|---|
| A | Low | Low | Medium |
| B | High | Medium (outline hull doubles draws) | Low |
| C | Lowest (avatar rig, accessories only) | Low | Highest (any avatar item) |
| D | Low to medium (baked toon textures) | Medium (outline hull) | High |
| E | Low | Low to medium (neon and bloom) | Medium |
| F | Highest | Highest | Low |
| G | Low to medium | Medium (outlines on characters only) | Medium |

Renders: `art/style-ab/` (C to G in progress).
