# Shadow Clan Defense: art direction

Status: spec for M3. Written 2026-12-11. Owner decisions respected: D2, D5, D7, D8, D10 in `docs/decisions.md`.

How to read this file:

- Every major choice carries a reference id like [R1]. The list is in section 8.
- Values measured from frames or docs are marked **M**. Values I chose as a starting point are marked **S**. Tune S values in the evaluation loop (section 6). Do not tune M values without a new measurement.
- Nothing here copies an Aether asset, map layout, icon or line of text. We match the look family only [R9].
- Everything is buildable in Studio with code and the Studio MCP. Anything that is not is in section 7.

---

## 1. The direction

**Bright Roblox daylight, ninja restraint.** The world is a sunny, saturated, low-poly valley: flat green grass, faceted blue-grey cliffs, a pale cobble path, puffy lime trees, light wood fences [R1]. The characters are ordinary R15 Roblox avatars in dark clothes with catalog hair, hoods and masks, like Aether's "not flashy" units [R1][R9]. Our own voice sits on top in small amounts: vermilion torii and banners, white plaster and black tile, ink-black slash marks, paper white, grey smoke [R18][R19][R21]. Colour does the gameplay work. Each element owns one colour. Cyan means "placed and friendly". Purple means "oni". Effects are short and never shake the screen [R5].

### Five rules a builder can check against a screenshot

| # | Rule | How to check | Source |
|---|---|---|---|
| 1 | **Daylight, no black.** Shadows are blue, not black. | `gap.py`: `lum_mean` 0.42 to 0.55, `dark_share` under 0.10. Eyedrop a shadow on grass: blue channel is the highest or second highest, never all under 40 | [R1][R7] |
| 2 | **Three big colours.** Green grass, blue-grey rock, pale warm path. Nothing else covers more than 5% of the frame. | `gap.py`: `grass_frac` 0.30 to 0.46, `sky_frac` 0.47 to 0.69 (the top quarter is blue rock and sky), `hue_chi2` passes | [R1][R7] |
| 3 | **The path reads in one second.** Pale path on green, clean edge, about 1.6 hero widths wide, cyan chevrons on it. | Squint or downscale to 160x90. The path must still be one clear light ribbon. Measure width against the hero | [R1][R7] |
| 4 | **Avatars, one accent each.** Every character is a Roblox avatar in dark cloth or oni skin with one accent colour. No character is a stack of boxes. | At 64 px tall: you can name hero, each element, each oni type. Count Part pieces on a head: 0 box-shaped hood pieces | [R1][R8] |
| 5 | **Glow is rare and means something.** Neon only on chevrons, unit rings, the portal, the range ring and live VFX. | `gap.py`: `bright_clip` 0.007 to 0.048. No neon on rocks, trees, fences, clothes | [R1][R2][R7] |

---

## 2. World

### 2.1 What Aether's match world does (observed)

From `v2_0053_place_ghost_menu.jpg`, `v2_0075_upgrade_panel.jpg`, `v2_0403_boss_necromancer.jpg` [R1]:

- The play area is a flat grass plateau. A wall of big faceted blue-grey boulders rings it. Little sky shows. The top of the frame is rock.
- The path is a pale grey-beige cobble ribbon with a darker thin edge. It curves, so it is not built from long straight boxes only.
- Trees have a bent brown trunk and a few leaf clumps in two greens (lime in sun, deep green in shade).
- Fences are short, pale, slightly crooked wood. Spike barricades are the same wood.
- Shadows are soft-edged, dark blue-green on grass. Light comes from high and to one side.
- Neon is limited to cyan path chevrons, cyan unit rings and VFX.
- A second map (`v1b_0657_match_hud_prewave.jpg`) keeps the same structure and swaps the palette: white sand, blue-violet path and rock, pink and green accents [R3]. So a map is a palette plus a prop set on the same skeleton.

Other bright Roblox hits are described the same way in public write-ups (bright, minimal, soft colours, low-poly plants) [R23]. I could not pull usable screenshots of those games from the web. They are supporting evidence only. See section 7.

### 2.2 Lighting, Atmosphere and post effects

Roblox has replaced `Lighting.Technology` with `LightingStyle` and `PrioritizeLightingQuality`. Old Future equals **Realistic + PrioritizeLightingQuality on**. These are not scriptable [R11]. Try to set them through the Studio MCP and read them back. If that fails, it is an owner task (section 7).

All values below are **S**, estimated from the Aether frames [R1] and then to be tuned with `gap.py` [R7]. Property meanings from [R10][R12]. Community practice for low-poly looks says colour correction in the 0.1 to 0.3 range is the main lever and bloom should stay light [R17].

**Lighting**

| Property | Value | Why |
|---|---|---|
| LightingStyle | Realistic (old Future) | Aether shows PBR-style soft sun shadows [R1][R11] |
| PrioritizeLightingQuality | true | Shadows are part of the look [R11] |
| ClockTime | 14.5 | High sun, shadows about half an object's height [R1] |
| GeographicLatitude | 35 | Shadows fall sideways across the path, not straight down |
| Brightness | 3.0 | Sunny contrast [R10] |
| ExposureCompensation | 0.15 | Lifts mean luminance into the 0.42 to 0.55 band [R7] |
| Ambient | 70, 82, 110 | Blue fill so shadows never go black (rule 1) |
| OutdoorAmbient | 140, 152, 180 | Cool sky fill [R10] |
| ColorShift_Top | 255, 244, 214 | Warm sunlit faces [R10] |
| ColorShift_Bottom | 96, 120, 170 | Cool undersides of rocks |
| EnvironmentDiffuseScale | 1.0 | Sky colour reaches shaded faces |
| EnvironmentSpecularScale | 0.3 | Low. Faceted rocks should look matte, not wet |
| ShadowSoftness | 0.25 | Soft edge as in the frames [R1][R10] |
| GlobalShadows | true | |

**Atmosphere** (ranges from [R12])

| Property | Value | Why |
|---|---|---|
| Density | 0.27 | Light haze on the far cliffs only. Gives depth without greying the play area |
| Offset | 0.25 | Keeps a clear horizon silhouette for the cliff ring |
| Color | 198, 214, 240 | Cool white-blue |
| Decay | 110, 136, 178 | Blue fade away from the sun. Needs Haze and Glare above 0 [R12] |
| Glare | 0.2 | |
| Haze | 1.2 | |

**Sky.** Add a `Sky` instance. Atmosphere needs one to read well [R17]. Keep the default Roblox sky textures (no upload), `SunAngularSize` 11, `StarCount` 0, `CelestialBodiesShown` true. Add `Clouds` under Terrain: Cover 0.45, Density 0.3, Color 255, 255, 255.

**Post effects** (children of Lighting)

| Effect | Property | Value | Why |
|---|---|---|---|
| ColorCorrectionEffect | Saturation | 0.22 | Grass and rock reach the reference `sat_mean` 0.36 to 0.49 [R7][R17] |
| | Contrast | 0.12 | |
| | Brightness | 0.02 | |
| | TintColor | 255, 251, 242 | Slight warm sun |
| BloomEffect | Intensity | 0.45 | Neon chevrons and rings glow. Nothing else should [R1] |
| | Size | 20 | |
| | Threshold | 1.6 | Only Neon and additive particles cross it. Keeps `bright_clip` under 0.048 [R7] |
| SunRaysEffect | Intensity | 0.04 | Barely there |
| | Spread | 0.6 | |
| DepthOfFieldEffect | none in a match | | Aether's match is sharp front to back [R1]. Blur is only for panels [R5] |

Map 2 and 3 change only the values in section 2.5. Keep one Luau table `Lighting = { map1 = {...}, ... }` and apply it on load.

### 2.3 Terrain or parts

**Parts for everything the player sees up close. Terrain only for water.**

| Reason | Detail |
|---|---|
| Control | An agent can place, colour and screenshot parts exactly. Voxel terrain is hard to shape from code |
| Look | Aether's ground is flat with crisp path edges and faceted rocks [R1]. Smooth terrain gives rounded blobs |
| Rules | Placement already raycasts against flat ground and lane clearance (`Config.PLACE`) |
| Cost | Anchored parts with `CastShadow` off on small props are cheap on phones |

Part budget per map: under 4,500 parts. All anchored. `CanTouch` and `CanQuery` off on dressing. `CastShadow` off on anything under 2 studs tall, except characters.

Materials use Roblox's built-in base materials only [R13]. A `MaterialVariant` needs texture images, so a custom one needs an upload or a free Creator Store image. That goes to section 7.

### 2.4 Construction recipes (map 1)

Sizes are studs. An R15 avatar is about 5 tall and 4 wide with arms. Colours are RGB. All **S**, derived from [R1] unless marked.

**Ground**

| Piece | Recipe |
|---|---|
| Plateau | One Part, 200 x 4 x 220, top at Y 0. Material Grass. Colour 58, 158, 52 |
| Light patches | 6 to 10 flat Cylinders, 0.05 thick, 14 to 30 wide, 0.02 above the ground. Material Grass. Colour 84, 178, 58. `CastShadow` off. They break up the flat green as the frames do [R1] |
| Dark patches | 4 to 6 of the same under tree clumps. Colour 40, 132, 50 |
| Grass tufts | 5 thin Wedges, 0.15 x 1.2 to 2 x 0.5, fanned from one point, tilt 10 to 25 degrees out. Colour 120, 210, 60. Material SmoothPlastic. 20 to 30 tufts per map, near rocks and fences, never on the path [R1] |

**Path** [R1]

Width rule: visual width = 1.6 x hero width, about 7 studs. `MapData.laneWidth` stays 6 for gameplay [R7].

| Piece | Recipe |
|---|---|
| Straight run | Part, length x 0.3 x 7. Top at Y 0.12. Material Cobblestone. Colour 196, 188, 170 |
| Corner | Cylinder, 0.3 thick, diameter 7, same material and colour, at each waypoint. Makes the joint round |
| Curves | Map 1 needs at least 2 real curves. Build a curve from 8 to 12 short runs (each 3 to 4 long) with 8 to 12 degrees between them. Do not copy the Aether spiral. Use our own lane in `MapData.luau` |
| Edge band | Under each run, a Part 0.5 wider on each side, top at Y 0.06. Material Slate. Colour 150, 144, 132. Gives the thin darker border seen in the frames |
| Chevrons | 3 Neon chevrons every 30 to 40 studs. Each chevron is 2 Parts 2.6 x 0.05 x 0.5, at plus and minus 35 degrees, 0.02 above the path. Colour 70, 230, 255. Point toward the gate. Pulse transparency 0.15 to 0.5 over 1.2 s and slide 1 stud along the lane, client side [R1][R2] |
| Entry and exit | The path widens to 10 for the last 8 studs before the gate and the portal |

**Rocks** [R1]

Faceted look comes from flat-shaded rotated blocks and wedges. Material SmoothPlastic so every face is one tone. Two base colours: 122, 144, 184 (most) and 98, 118, 160 (about 30%). Moss caps on 1 in 4: a flat Part on top, Material Grass, colour 58, 158, 52.

| Type | Recipe | Count on map 1 |
|---|---|---|
| Pebble | 1 Part, 1.5 to 3 a side, random rotation on all axes, sunk 30% | 25 to 35 |
| Boulder | 3 to 5 Parts, 5 to 12 a side. One core block tilted 10 to 20 degrees. 2 WedgeParts and 1 CornerWedgePart overlap it at 20 to 50 degree turns, each sunk 40% into the core. No two faces parallel | 14 to 20 |
| Cliff wall | 6 to 9 Parts per 40 studs. Core blocks 20 to 34 wide, 24 to 46 tall, tilted 4 to 12 degrees back. Wedges on top to break the skyline. Overlap neighbours by 25%. Rings the whole plateau. Must fill the top quarter of the match camera view (rule 2) | full ring |
| Ledge | 1 flat boulder, 10 x 3 x 12, with a grass cap. Units can stand near it. Echoes the raised grass islands in the frames | 3 to 4 |

If part-built rocks fail the loop twice, try a free Creator Store low-poly rock pack (search "low poly rock pack"). Rules for any Creator Store model: delete every Script, LocalScript and ModuleScript inside it before use, check the part or triangle count, recolour to our palette. Log the asset id in `docs/detail-log.md`.

**Trees** [R1]

| Piece | Recipe |
|---|---|
| Trunk | 3 Parts stacked. 1.6 x 5 x 1.6, then 1.3 x 4 x 1.3 tilted 12 degrees, then 1.0 x 3.5 x 1.0 tilted 22 degrees the other way. Material Wood. Colour 112, 74, 50 |
| Branches | 2 Parts, 0.7 x 4 x 0.7, at 50 to 65 degrees from the trunk top |
| Leaf clumps | 5 to 8 Balls, diameter 5 to 9, clustered at branch ends. Material LeafyGrass. Sun side colour 150, 206, 60. Two clumps on the shade side use 56, 136, 60. Squash each to 85% on Y by using a Part with `Shape = Ball` inside a model scaled non-uniformly, or use Blocks with a 45 degree roll if balls look too smooth |
| Pine variant (ours) | Japanese black pine for the clan theme: bent trunk as above, 3 flat cloud layers. Each layer is a Cylinder 0.9 thick, diameter 7, 5.5 and 4, colour 44, 118, 66, Material LeafyGrass. Castle grounds were lined with pines [R19] |
| Count | 10 to 14 trees. Outside the path loop edges and against the cliffs. None within 6 studs of the lane |

**Fences and barricades** [R1]

| Piece | Recipe |
|---|---|
| Rail fence | Posts 0.5 x 3 x 0.5 every 4 studs. 2 rails 0.3 x 0.35 x 4.2. Each post tilts 2 to 6 degrees at random. Each rail rolls 1 to 3 degrees. Material Wood. Colour 206, 160, 110 |
| Picket fence | Pickets 0.4 x 3.4 x 0.25 every 0.8 studs, top cut with a tiny Wedge. One back rail |
| Spike barricade | 6 to 9 stakes, 0.35 x 5 x 0.35, leaning 40 to 55 degrees, crossed over a 4 stud log. Tip is a Wedge. Colour 214, 170, 120 |
| Bamboo fence (ours) | Uprights are Cylinders, diameter 0.5, height 3.2, colour 148, 168, 78, every 0.6 studs. 2 dark cross ties, 0.2 x 0.2, colour 38, 34, 30 [R22] |
| Where | Along the outside of path bends and at the plateau edge. 8 to 12 runs of 8 to 16 studs. Never a closed box |

**Gate (the thing players defend)** [R19]

A simplified castle gate. Total about 16 wide, 13 tall, 5 deep.

| Piece | Recipe |
|---|---|
| Stone base | 2 blocks, each 5 x 4 x 6, flanking the opening. Front face sloped with a Wedge so the base is wider at the bottom, like the sloped stone bases of Japanese castles [R19]. Material Slate. Colour 128, 132, 142. Add 5 or 6 thin dark lines (Parts 0.08 thick, colour 92, 96, 108) for stone joints |
| Plaster wall | On each base, a Part 4.6 x 5 x 4. Material Plaster (or SmoothPlastic). Colour 236, 232, 222 |
| Doors | 2 leaves, 3 x 8 x 0.6. Material WoodPlanks. Colour 74, 52, 40. 3 iron bands each, 3.1 x 0.3 x 0.7, Material Metal, colour 52, 54, 60. 6 studs: small Cylinders |
| Lintel beam | 13 x 1 x 1.4. Wood. Colour 60, 42, 34 |
| Roof | 2 WedgeParts back to back, 17 x 2.6 x 4 each, overhang 1.2. Colour 46, 50, 62. Material Slate. Ridge: Cylinder, diameter 0.8, length 17. Upturned eave ends: 4 small Wedges tilted up 20 degrees |
| Accent | 2 vertical banners, 1.4 x 6 x 0.1, Fabric, vermilion 206, 52, 40, with a white bar. Sway by tweening 3 degrees, 2.4 s |
| HP bar | Existing HUD. The gate is always the tallest clan object on the map |
| Fortify levels | Level 1 as above. Each `GATE_PAD` completion adds one visible piece: iron corner plates, a second roof tier, then two lanterns (PointLight range 10, brightness 0.6, colour 255, 196, 120). Players should see what the coins bought |

**Base (shrine yard behind the gate)** [R18][R19][R20]

| Piece | Recipe |
|---|---|
| Yard | Flat Part, 30 x 0.3 x 24. Material Pavement or Sand. Colour 214, 204, 184. Border of flat stones |
| Low wall | Runs 3 tall: Slate base 1 tall (colour as gate base), Plaster body 1.6 tall, tile cap of 2 small Wedges (colour 46, 50, 62) |
| Torii | Marks the clan side of the map, once, 8 studs in front of the gate. Pillars: 2 Cylinders, diameter 1.3, height 11, leaning inward 3 degrees, vermilion 206, 52, 40. Black base sleeves 1.5 tall. Tie beam 13 x 0.9 x 0.9 at height 8.5, passing through both pillars. Top lintel 16 x 0.9 x 1.4 in black 34, 32, 36 over a vermilion second lintel 14.5 x 0.6 x 1.1. Curve the top lintel up at the ends with 2 Wedges of 5 degrees. Small centre strut between tie beam and lintel. Part names and colours follow the real structure [R18] |
| Shoji hut | 10 x 7 x 8. Dark frame posts 0.4 thick, colour 60, 44, 36. Panels: Part 0.1 thick, colour 246, 240, 224, Material SmoothPlastic, with a 4 x 3 lattice of 0.12 wide dark strips. One PointLight inside, range 12, brightness 0.5, so the paper glows softly. Shoji are lit from behind and use a regular lattice of thin laths [R20]. Roof as the gate roof |
| Stone lanterns | 2. Stack: base 1.6 x 0.5, post 0.6 x 2.2, box 1.2 cube with a pale Neon insert at transparency 0.4 (colour 255, 214, 150), cap as a 4-sided roof of 4 Wedges |

**Oni portal (enemy spawn)** [R1][R4]

Aether's wave start has no banner. The portal just glows [R5]. Ours is a broken torii. It mirrors the clan torii so the map reads as "their side, our side".

| Piece | Recipe |
|---|---|
| Frame | The torii recipe at 120% scale. Colour charcoal 44, 40, 48. Material Slate. One pillar cracked: split it in two parts with a 6 degree offset. Top lintel tilted 5 degrees. 2 bone-coloured horns (Wedges) on the lintel |
| Rift | A flat Cylinder standing upright in the opening, diameter 8, 0.2 thick. Material Neon. Colour 150, 70, 220. Transparency 0.25. A second disc behind it, diameter 6.5, colour 60, 20, 100, transparency 0 |
| Swirl | ParticleEmitter on the disc (settings in 4.3, "Portal idle") |
| Ground | Scorched ring: flat Cylinder, diameter 14, colour 50, 44, 58, Material Basalt. 6 to 8 dark crystal shards: Wedges 1 x 3 to 5 x 1, colour 70, 40, 110, tilted outward |
| Light | PointLight, colour 170, 90, 255, range 18, brightness 1.2. It brightens to 3 for 0.4 s on each spawn |

### 2.5 Palette per map

| Role | Map 1 "Clan Valley" (build now) | Map 2 "Bamboo Marsh" (idea) | Map 3 "Ember Pass" (idea) |
|---|---|---|---|
| Ground | Grass 58, 158, 52 | Moss 86, 150, 78 with pale reed patches | Ash sand 196, 176, 150 (Material Sand) |
| Path | Cobble 196, 188, 170 | Wood plank walkway 170, 128, 86 (Material WoodPlanks) over water | Dark flagstone 92, 86, 96 with pale edge 170, 160, 150 |
| Rock | Blue-grey 122, 144, 184 | Teal-grey 104, 140, 150 | Basalt 72, 68, 84, lit warm |
| Foliage | Lime 150, 206, 60 and deep 56, 136, 60 | Bamboo green 148, 190, 84, tall stalks 22 to 30 high in dense rows [R22] | Red maple 214, 84, 48 and gold 232, 170, 60 |
| Water or hazard | none | Terrain water, colour 70, 170, 190, transparency 0.5 | CrackedLava strips, Neon orange 255, 130, 40 at 3% of frame at most |
| Clan accent | Vermilion 206, 52, 40 | same | same |
| Oni accent | Purple 150, 70, 220 | same | same |
| ClockTime | 14.5 | 10.5 | 16.8 (still day, not dusk) |
| OutdoorAmbient | 140, 152, 180 | 132, 160, 168 | 172, 148, 140 |
| Atmosphere Color | 198, 214, 240 | 196, 226, 224 | 244, 214, 190 |
| Atmosphere Density | 0.27 | 0.32 (more mist, the ink-wash nod [R21]) | 0.25 |
| ColorCorrection Tint | 255, 251, 242 | 244, 255, 250 | 255, 240, 226 |

Rules for every map: bright daytime, the three-big-colours rule holds with that map's own three, the path is always the lightest or the clearest-contrast surface, the clan side has vermilion, the oni side has purple. Aether's own second map proves a full palette swap still reads as the same game [R3].

### 2.6 Set dressing density

Measured by eye on the Aether frames [R1]. Counts are per 100 x 100 studs of playable area.

| Thing | Count | Rule |
|---|---|---|
| Trees | 4 to 6 | Clumped in 2s and 3s, not evenly spread |
| Boulders | 6 to 8 | Half touch the cliff ring |
| Pebbles | 10 to 14 | |
| Fence runs | 4 to 5 | |
| Grass tufts | 10 to 12 | |
| Clan props (lantern, banner, weapon rack) | 2 to 3 | Only within 40 studs of the gate |
| Oni props (shards, bone piles) | 2 to 3 | Only within 30 studs of the portal |
| Empty grass | At least 55% of the area inside the cliff ring | Units need space. Empty space is part of the look [R21] |

Keep 3 studs clear on each side of the lane (`Config.PLACE.laneClearance` is 2).

### 2.7 Camera feel

Aether uses the normal Roblox follow camera. The player zooms out to a high three-quarter view. The avatar is about one sixth of the frame height [R1].

| Setting | Value |
|---|---|
| Camera | Default Roblox camera. No custom rig in M3 |
| FieldOfView | 70 |
| Start zoom | 30 studs, pitch about 38 degrees down |
| `CameraMinZoomDistance` | 12 |
| `CameraMaxZoomDistance` | 70 |
| Screen shake | None, ever [R5] |
| Camera moves | None forced. Exception: boss arrival may ease FOV 70 to 66 and back over 0.8 s |
| Evaluation camera | Fixed. Position = focus + (0, 38, 46). Look at focus. Focus = a lane bend near the map centre. FOV 70 |

---

## 3. Characters

### 3.1 Why ours read "simple and blocky"

Compare `art/studio-looks/looks-1_front.jpg` [R8] with the units in `v2_0075_upgrade_panel.jpg` and the avatar in `v2_0053_place_ghost_menu.jpg` [R1].

| Aether avatar | Ours today |
|---|---|
| Classic blocky R15 body. This part is the same | Same body |
| Real mesh hair or hood with volume and a silhouette | Head inside five box Parts. Reads as a cube |
| A face, or a mask that still shows the head shape | Face removed. Two tiny eye blocks |
| Clothing with printed detail: folds, trim, belts | One flat colour per limb |
| 1 to 3 accessories that break the outline (hair spikes, scarf, tail, weapon) | Many small box pieces that follow the body outline |
| Oni or monsters are avatars with accessories too | Oni face built from boxes |

So the body is not the problem. The head, the cloth and the outline are. The fix is: **catalog accessories for the head and outline, classic clothing for the cloth, and our Part pieces only for things the catalog cannot give us (element signal, weapon, coin stack).**

### 3.2 What the engine allows

- `HumanoidDescription` takes scale values, classic `Shirt` and `Pants` ids, a `Face` id, and accessory ids as comma-separated strings (`HairAccessory`, `HatAccessory`, `FaceAccessory`, `NeckAccessory`, `ShouldersAccessory`, `FrontAccessory`, `BackAccessory`, `WaistAccessory`). Layered clothing goes through `SetAccessories` with `AssetId`, `AccessoryType`, `Order` [R15].
- `Players:CreateHumanoidModelFromDescription` is deprecated. Switch `Rig.luau` to `CreateHumanoidModelFromDescriptionAsync` [R16].
- The docs do not say whether catalog assets must be owned to dress an NPC [R15][R16]. My understanding is that a description can load any on-sale catalog asset on an NPC. **Unverified.** The builder must test each id in Studio and confirm it also loads in a published test. See section 7.
- **I cannot verify any catalog id from here.** Every id in the look sheet is `0` with a search phrase. The builder finds ids in Studio (Toolbox or Avatar tab search, or `AvatarEditorService:SearchCatalogAsync` in a play session [R24]) and writes them into `Looks.luau`. Prefer items made by the Roblox account. They are the safest to depend on.

### 3.3 Body proportions

Scale ranges are from memory of the avatar limits (height 0.9 to 1.05, width 0.7 to 1.0, head 0.95 to 1.0, body type and proportion 0 to 1). The docs page does not list them [R15]. Read each value back after spawn. Bigger sizes use `Model:ScaleTo`, as `Rig.luau` does now.

| Look | height | width | depth | head | bodyType | proportion | ScaleTo | Reads as |
|---|---|---|---|---|---|---|---|---|
| Hero | 1.05 | 0.90 | 0.90 | 1.00 | 0 | 0 | 1.0 | Tallest ninja, slim |
| Element ninja | 1.00 | 0.85 | 0.85 | 1.00 | 0 | 0 | 1.0 | Slim, light |
| Oni grunt | 0.95 | 1.00 | 1.00 | 1.00 | 0 | 0 | 1.05 | Stocky |
| Oni runner | 0.90 | 0.70 | 0.75 | 0.95 | 0 | 0 | 0.9 | Small, thin, fast |
| Oni brute | 1.00 | 1.00 | 1.00 | 0.95 | 0 | 0 | 1.6 | Wide wall |
| Oni boss | 1.05 | 1.00 | 1.00 | 0.95 | 0 | 0 | 2.4 | Towers over the gate doors |

`bodyType` and `proportion` stay 0. That keeps the classic block body that Aether uses [R1]. Do not move to Rthro shapes.

### 3.4 What Part-built pieces should do now

| Keep as Parts | Why |
|---|---|
| Element headband tails and scarf tail | Our element signal. Must be the exact element colour. Add a slow sway |
| Sash and belt knot | Same |
| Katana, kunai, club, naginata | We control size and colour. Use the bevel rule below |
| Hero's coin pack | Core-loop readout |
| Oni horns and tusks, only if no catalog horn is found | Fallback |

| Remove once a catalog item is set | Replaced by |
|---|---|
| HoodTop, HoodBack, HoodL, HoodR, Mask | Catalog hood or hair plus a catalog mask |
| EyeL, EyeR, Mouth, Brow | A real `Face` id, or the mask's own face |
| Mane | Catalog hair |

Rules for the Parts that stay:

1. **No bare box.** Anything longer than 1 stud gets a Wedge tip or a second part that tapers it. Blades are a Part plus a Wedge tip. Horns are 3 stacked parts, each smaller and turned 12 degrees.
2. **Break the outline.** Each look has at least one piece that sticks out past the body by 0.8 stud or more (scarf tail, weapon, horns).
3. **Three tones per look at most**, plus skin: dark base, mid trim, one accent.
4. **Cloth is Fabric. Metal is Metal. Skin and bone are SmoothPlastic.** No Neon on characters. Exception: oni eyes and the boss's chest sigil.
5. **At most 14 Part pieces per normal unit, 24 for the boss.** 30 oni on screen must stay cheap.
6. **Sway.** Scarf tails and banner tails rotate plus and minus 6 degrees over 1.6 s on the client. Aether units feel alive from idle animation alone [R1]. Ours get this for free.

### 3.5 Look sheet (proposed extension of `Looks.luau`)

New fields on `Look`:

```lua
export type Wear = {
	slot: string,     -- "Hair" | "Hat" | "Face" | "Neck" | "Shoulders" | "Front" | "Back" | "Waist"
	id: number,       -- catalog asset id. 0 = not found yet
	search: string,   -- what to search for in the catalog
	layered: Enum.AccessoryType?, -- set for layered clothing, goes through SetAccessories
}

export type Avatar = { height: number, width: number, depth: number, head: number, bodyType: number, proportion: number }

-- Added to Look:
--   avatar: Avatar
--   shirt: number, pants: number, face: number     (0 = none, keep body colours)
--   shirtSearch: string, pantsSearch: string, faceSearch: string
--   wear: { Wear }
-- Added to Piece:
--   unless: string?   -- a Wear slot. The piece is built only while that slot has id 0 (fallback)
--   sway: number?     -- degrees, client-side idle sway
```

`Rig.spawn` change: copy `avatar` into the scale fields, set `Shirt`, `Pants`, `Face`, join `wear` ids per slot into the accessory strings, call `SetAccessories` for layered entries, use the Async create call inside `pcall`. If the call fails, retry with all ids set to 0 so the fallback Parts build. A missing asset must never break a match.

All ids below are `0`. **None are verified.** The search text is the brief for the builder.

```lua
local SKIN   = C(232, 186, 150)
local CLOTH  = C(38, 40, 48)     -- ninja base
local TRIM   = C(70, 74, 88)     -- ninja mid tone
local STEEL  = C(176, 182, 194)
local BONE   = C(228, 218, 190)
local INK    = C(22, 22, 26)
local VERMIL = C(206, 52, 40)    -- clan accent
local GOLD   = C(214, 170, 58)

Looks.Element = {                -- unchanged, matches the HUD mockup [R7]
	Fire  = C(226, 98, 42),
	Wind  = C(52, 178, 150),
	Earth = C(201, 150, 52),
	Water = C(54, 118, 214),
}

Looks.OniSkin = {                -- oni body colour says its element
	Fire  = C(196, 58, 48),
	Wind  = C(70, 150, 118),
	Earth = C(170, 124, 62),
	Water = C(62, 98, 190),
}

local NINJA_AVATAR = { height = 1.00, width = 0.85, depth = 0.85, head = 1.00, bodyType = 0, proportion = 0 }

Looks.Sheet = {

	Hero = {
		label = "Hero", scale = 1.0, noFace = false,
		avatar = { height = 1.05, width = 0.90, depth = 0.90, head = 1.00, bodyType = 0, proportion = 0 },
		body = { head = SKIN, torso = CLOTH, arms = CLOTH, legs = CLOTH },
		shirt = 0, shirtSearch = "black ninja gi shirt, classic shirt, plain, wrapped collar",
		pants = 0, pantsSearch = "black ninja pants with leg wraps, classic pants",
		face = 0, faceSearch = "calm serious face, classic face",
		wear = {
			{ slot = "Hat",  id = 0, search = "straw kasa hat / ronin straw hat" },
			{ slot = "Face", id = 0, search = "black ninja mask, lower face cloth" },
			{ slot = "Hair", id = 0, search = "black short messy anime hair (shows under the hat)" },
			{ slot = "Neck", id = 0, search = "long red scarf" },
			{ slot = "Back", id = 0, search = "sheathed katana back accessory" },
		},
		pieces = {
			-- fallbacks, built only while the slot is empty
			{ name = "Kasa", on = "Head", shape = "Cylinder", size = V(0.28, 3.0, 3.0), at = CFrame.new(0, 0.66, 0) * A(0, 0, rad(90)), color = C(196, 160, 96), mat = "Fabric", unless = "Hat" },
			{ name = "Mask", on = "Head", fit = true, size = V(1.02, 0.46, 1.02), at = CFrame.new(0, -0.27, 0), color = CLOTH, mat = "Fabric", unless = "Face" },
			{ name = "Scarf", on = "UpperTorso", fit = true, size = V(0.7, 0.22, 1.16), at = CFrame.new(0, 0.38, 0), color = VERMIL, mat = "Fabric", unless = "Neck" },
			{ name = "ScarfTail", on = "UpperTorso", size = V(0.34, 1.7, 0.08), at = CFrame.new(0.22, -0.1, 0.56) * A(rad(10), 0, rad(-6)), color = VERMIL, mat = "Fabric", unless = "Neck", sway = 6 },
			-- always built
			{ name = "Belt", on = "LowerTorso", fit = true, size = V(1.04, 0.5, 1.08), at = CFrame.new(0, 0.15, 0), color = C(84, 58, 40), mat = "Leather" },
			{ name = "Pack", on = "UpperTorso", fit = true, size = V(0.5, 0.5, 0.2), at = CFrame.new(0, -0.15, 0.6), color = C(84, 58, 40), mat = "Leather" },
			-- Coin0..Coin5 as today (gold cylinders on the pack)
			-- Sheath, Guard, Grip at the hip as today, plus a Wedge tip on the sheath, unless = "Back"
		},
	},

	-- One function builds all four. Only `accent` and the weapon change.
	Ninja = function(element: string)
		local accent = Looks.Element[element]
		local weapon = ({
			Fire  = "twin kunai, one in each hand, blade 0.9 long with a Wedge tip, STEEL",
			Wind  = "folded war fan in the right hand, 1.6 x 1.0 x 0.08, paper white with accent rim",
			Earth = "kanabo-style short staff on the back, 3.2 long, dark wood with 2 iron bands",
			Water = "naginata on the back, shaft 4.2, curved blade from 1 Part plus 1 Wedge",
		})[element]
		return {
			label = element, scale = 1.0, noFace = false,
			avatar = NINJA_AVATAR,
			body = { head = SKIN, torso = CLOTH, arms = CLOTH, legs = CLOTH },
			shirt = 0, shirtSearch = "dark grey ninja gi shirt, classic shirt, plain",
			pants = 0, pantsSearch = "dark grey ninja pants, classic pants, plain",
			face = 0, faceSearch = "neutral face, classic face",
			wear = {
				{ slot = "Hat",  id = 0, search = "black ninja hood / shinobi cowl (open face)" },
				{ slot = "Face", id = 0, search = "black ninja mask, lower face cloth" },
			},
			pieces = {
				-- always built, in the element colour
				{ name = "Headband", on = "Head", fit = true, size = V(1.10, 0.12, 1.10), at = CFrame.new(0, 0.26, 0), color = accent, mat = "Fabric" },
				{ name = "BandTailL", on = "Head", size = V(0.12, 0.6, 0.06), at = CFrame.new(-0.1, 0.1, 0.62) * A(rad(-25), 0, rad(14)), color = accent, mat = "Fabric", sway = 8 },
				{ name = "BandTailR", on = "Head", size = V(0.12, 0.5, 0.06), at = CFrame.new(0.1, 0.1, 0.62) * A(rad(-25), 0, rad(-14)), color = accent, mat = "Fabric", sway = 8 },
				{ name = "Sash", on = "LowerTorso", fit = true, size = V(1.05, 0.4, 1.08), at = CFrame.new(0, 0.2, 0), color = accent, mat = "Fabric" },
				{ name = "SashTail", on = "LowerTorso", size = V(0.3, 1.1, 0.08), at = CFrame.new(-0.35, -0.4, -0.56) * A(0, 0, rad(6)), color = accent, mat = "Fabric", sway = 6 },
				{ name = "ShoulderL", on = "LeftUpperArm", fit = true, size = V(1.12, 0.3, 1.12), at = CFrame.new(0, 0.38, 0), color = TRIM, mat = "Fabric" },
				{ name = "ShoulderR", on = "RightUpperArm", fit = true, size = V(1.12, 0.3, 1.12), at = CFrame.new(0, 0.38, 0), color = TRIM, mat = "Fabric" },
				-- 4 forearm and shin wraps as today (WRAP colour)
				-- fallback hood: ONE rounded piece, not five boxes
				{ name = "Hood", on = "Head", shape = "Ball", fit = true, size = V(1.22, 1.18, 1.22), at = CFrame.new(0, 0.06, 0.06), color = CLOTH, mat = "Fabric", unless = "Hat" },
				{ name = "Mask", on = "Head", fit = true, size = V(1.02, 0.46, 1.02), at = CFrame.new(0, -0.27, 0), color = CLOTH, mat = "Fabric", unless = "Face" },
				-- weapon pieces per `weapon` above, 2 to 4 Parts
			},
		}
	end,

	-- Oni. `element` picks skin and sash colour.
	OniGrunt = function(element: string)
		local skin = Looks.OniSkin[element]
		return {
			label = "Oni Grunt", scale = 1.05, noFace = false,
			avatar = { height = 0.95, width = 1.00, depth = 1.00, head = 1.00, bodyType = 0, proportion = 0 },
			body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) },
			shirt = 0, shirtSearch = "none. Bare skin torso",
			pants = 0, pantsSearch = "tiger stripe loincloth or torn dark shorts, classic pants",
			face = 0, faceSearch = "angry fanged face, classic face",
			wear = {
				{ slot = "Hat",  id = 0, search = "oni horns / demon horns, bone colour, short" },
				{ slot = "Hair", id = 0, search = "wild black spiky hair" },
			},
			pieces = {
				-- fallback horns: 3 stacked tapering parts each side, unless = "Hat"
				-- TuskL, TuskR (BONE) always built, with Wedge tips
				-- Sash across the chest in Looks.Element[element], always built
				-- hide Wrap + 2 ink Stripes on LowerTorso, unless a pants id is set
				-- iron cuffs on both forearms
				-- Club: shaft 2.0, head 0.55 x 1.0 x 0.55 with 4 spikes, plus a Wedge cap
			},
		}
	end,

	OniRunner = function(element: string)
		local skin = Looks.OniSkin[element]:Lerp(Color3.new(1, 1, 1), 0.12)
		return {
			label = "Oni Runner", scale = 0.9, noFace = false,
			avatar = { height = 0.90, width = 0.70, depth = 0.75, head = 0.95, bodyType = 0, proportion = 0 },
			body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) },
			pants = 0, pantsSearch = "ragged dark shorts, classic pants",
			face = 0, faceSearch = "grinning sharp-tooth face",
			wear = {
				{ slot = "Hat",  id = 0, search = "single small demon horn / one-horn headband" },
				{ slot = "Face", id = 0, search = "half oni mask or bandana mask" },
			},
			pieces = {
				-- one short horn (2 parts), unless = "Hat"
				-- long thin sash tail in element colour, 0.25 x 1.8, sway = 12 (speed read)
				-- twin bone daggers, 0.8 long, held low
				-- no cuffs, no club. Lightest silhouette on the lane
			},
			-- Walk animation speed 1.5. Leans forward 12 degrees
		}
	end,

	OniBrute = function(element: string)
		local skin = Looks.OniSkin[element]:Lerp(Color3.new(0, 0, 0), 0.12)
		return {
			label = "Oni Brute", scale = 1.6, noFace = false,
			avatar = { height = 1.00, width = 1.00, depth = 1.00, head = 0.95, bodyType = 0, proportion = 0 },
			body = { head = skin, torso = skin, arms = skin, legs = skin:Lerp(Color3.new(0, 0, 0), 0.35) },
			pants = 0, pantsSearch = "tiger stripe loincloth, classic pants",
			face = 0, faceSearch = "angry fanged face",
			wear = {
				{ slot = "Hat",       id = 0, search = "large oni horns, bone colour" },
				{ slot = "Shoulders", id = 0, search = "iron spiked pauldrons / samurai shoulder armor, dark" },
				{ slot = "Hair",      id = 0, search = "wild black mane hair, long" },
			},
			pieces = {
				-- iron shoulder pads (as today) plus one spike Wedge each, unless = "Shoulders"
				-- chest strap: 2 crossed dark leather bands
				-- element sash, wide
				-- iron cuffs on forearms and shins
				-- two-handed kanabo: shaft 2.6, head 0.8 x 1.6 x 0.8, 8 spikes
			},
		}
	end,

	OniBoss = function(element: string)
		local skin = Looks.OniSkin[element]:Lerp(Color3.new(0, 0, 0), 0.25)
		return {
			label = "Oni Lord", scale = 2.4, noFace = false,
			avatar = { height = 1.05, width = 1.00, depth = 1.00, head = 0.95, bodyType = 0, proportion = 0 },
			body = { head = skin, torso = skin, arms = skin, legs = C(30, 28, 34) },
			shirt = 0, shirtSearch = "dark samurai armor chest, classic shirt (or layered armor)",
			pants = 0, pantsSearch = "dark hakama pants, classic pants",
			face = 0, faceSearch = "furious demon face",
			wear = {
				{ slot = "Face",      id = 0, search = "red oni mask / hannya mask" },
				{ slot = "Hat",       id = 0, search = "kabuto samurai helmet with horns, dark" },
				{ slot = "Shoulders", id = 0, search = "large samurai sode shoulder armor, dark with gold trim" },
				{ slot = "Back",      id = 0, search = "tattered dark cape or war banner on back" },
			},
			pieces = {
				-- fallback long curved horns, 4 stacked parts each, GOLD tip, unless = "Hat"
				-- chest sigil: 0.5 flat Neon disc in the element colour (the one allowed glow)
				-- eyes: 2 Neon slits, colour 255, 214, 70
				-- rope belt (shimenawa style): 5 fat Cylinder segments, paper white, with 3 zig-zag paper strips
				-- back banner pole 5 tall with a 1.4 x 3 element-colour flag, sway = 5, unless = "Back"
				-- great kanabo: shaft 3.4, head 1.1 x 2.2 x 1.1, 12 gold spikes
			},
		}
	end,
}
```

Readability targets at match camera distance:

| Look | Must read from | One-line silhouette |
|---|---|---|
| Hero | Wide straw hat, long red scarf, coin pack | "The one in the hat" |
| Fire ninja | Orange band and sash, twin kunai | Small blades, both hands |
| Wind ninja | Teal band and sash, fan | Flat fan shape in one hand |
| Earth ninja | Ochre band and sash, heavy staff on the back | Thick diagonal on the back |
| Water ninja | Blue band and sash, naginata | Tallest weapon, curved tip |
| Oni grunt | Element skin, two short horns, club | Stocky, club low |
| Oni runner | Pale skin, one horn, long sash tail | Thin, leaning, tail streaming |
| Oni brute | Dark skin, big horns, shoulder iron, two-handed kanabo | Wide wall |
| Oni boss | Mask and helmet, back banner, glowing sigil | Twice the height of anything else |

A fifth element (Shade, seen in `art/aether-match/portrait_shade_bust.png`) is not specced. Decision is in section 7.

---

## 4. VFX

### 4.1 Rules

- Short. Most effects end within 500 ms. Aether's measured lengths: hit starburst 100 ms, place flash about 400 ms, pack explosion about 500 ms, damage number about 0.6 s **M** [R2][R5].
- No screen shake [R5].
- Client side only, in `Fx.client.luau`. The server sends the event.
- Burst with `ParticleEmitter:Emit(n)` on a pooled invisible anchor part. No effect leaves an emitter running, except the portal and the boss aura.
- Limits: one emitter tops out at 400 particles per second, 100 on mobile. Big overlapping particles cost fill rate. Sphere and Cylinder emitter shapes only work on parts, not attachments [R14].
- A new emitter's default texture is a white sparkle [R14]. Built-in texture paths I believe exist: `rbxasset://textures/particles/sparkles_main.dds`, `smoke_main.dds`, `fire_main.dds`. **Unverified from here.** Check each in Studio. If one fails, use the default sparkle and shape the effect with size, colour and squash.
- "Ink" shapes come from plain Parts, Beams and Trails with no texture: black or white, tapered with `Width0` and `Width1`. No image needed.
- Rings without an image: a flat transparent Part with a `SurfaceGui` holding a `Frame` with `UICorner` 0.5 and a `UIStroke`. Scale the part to grow the ring. The dashed range ring is 40 small white Neon blocks on a circle.
- `Highlight` is for the placement ghost and a 60 ms white hit flash on bosses only. Keep under 10 alive. The engine caps visible highlights (about 31, from memory, not in the docs page) [R24].
- 13+ tone: no blood. Oni die in smoke and ink.

Colour keys: `E` = the unit's element colour. `E+` = `E` lerped 50% to white.

### 4.2 Shared pieces

| Piece | Build | Timing |
|---|---|---|
| Hit star | 4 thin white Neon Parts crossed at 0, 45, 90, 135 degrees, 0.12 x 2.4 x 0.12, billboarded to camera. Scale 0.4 to 1.0 to 0 | 100 ms total **M** [R2] |
| Damage number | Existing. White at spawn, element colour from 70 ms, scale 1.2 to 1.0, hold 0.6 s. Strong hit (1.5x) is 30% larger with a "!" | **M** [R2] |
| Ink slash | Beam between 2 attachments, 5 studs apart. Colour INK or white. `Width0` 0.9, `Width1` 0. `CurveSize0` 1.5. Transparency 0 to 1 | 160 ms |
| Smoke puff | Emitter: texture smoke. `Emit(10)`. Lifetime 0.5 to 0.8. Speed 3 to 6. SpreadAngle 180, 180. Size 1.2 to 3.0 to 0. Transparency 0.2 to 1. Colour 90, 90, 100 to 40, 40, 48. RotSpeed -90 to 90. Drag 3. LightEmission 0 | 0.8 s |
| Ground ring | SurfaceGui ring. Diameter from 1 to target. Stroke 0.18 of size. Transparency 0 to 1. Ease Quad Out | 300 ms |
| Unit ring | Under every placed unit. Diameter 4.4. Cyan 70, 230, 255. Stroke 0.06. Transparency 0.15. Permanent **M** [R1] |

### 4.3 Events

| Event | Layers | Emitter settings | Timeline (ms) |
|---|---|---|---|
| **Fire hit** | Hit star (tinted 255, 220, 140). Ember burst. Tiny scorch disc on the ground | Embers: texture sparkles. `Emit(12)`. Lifetime 0.25 to 0.45. Speed 10 to 18. Spread 180, 180. Size 0.5 to 0. Colour 255, 230, 150 to 226, 98, 42 to 120, 30, 20. LightEmission 1. Acceleration 0, 14, 0. Drag 4 | 0 star. 0 embers. Gone by 450 |
| **Wind hit** | 2 crescent slashes (Ink slash recipe, colour `E+`, crossed at 60 degrees). Streak burst | Streaks: default sparkle. `Emit(8)`. Lifetime 0.2 to 0.3. Speed 22 to 30. Spread 25, 25 along the shot. Size 0.35 to 0. Squash 2.5. Colour white to 52, 178, 150. LightEmission 0.8. Drag 6 | 0 slash A. 40 slash B. Gone by 300 |
| **Earth hit** | Hit star (tinted ochre). Rock chips. Dust ring on the ground | Chips: 5 real Parts, 0.3 to 0.5 cubes, colour 150, 120, 80, thrown with random velocity 12 to 18 up and out, shrink to 0 in 450. Dust: Smoke puff recipe, `Emit(6)`, colour 200, 176, 130 | 0 star and chips. 0 ring 1 to 5 studs in 300. Gone by 500 |
| **Water hit** | Splash droplets. Blue ground ring. 1 white arc | Droplets: default sparkle. `Emit(14)`. Lifetime 0.3 to 0.5. Speed 8 to 14. Spread 60, 60 upward. Size 0.4 to 0.1. Colour 220, 240, 255 to 54, 118, 214. Acceleration 0, -40, 0. LightEmission 0.4 | 0 splash. 0 ring 1 to 4 studs in 280. Gone by 500 |
| **Strong hit (1.5x)** | Any element hit plus a second, larger hit star and a bigger number | Star scale 1.6 | +0 |
| **Weak hit (0.75x)** | Element hit at 60% size. Grey number. No star | | |
| **Place flash** | Matches the measured Aether beat, with our ink slash instead of their streak [R2]. White vertical beam. Black ink slash across it. White ground ring with 6 sparks. Then the unit ring fades in | Beam: Part 1.2 x 14 x 1.2, Neon white, transparency 0.2 to 1, width shrinks to 0.1. Sparks: default sparkle, `Emit(6)`, Lifetime 0.3, Speed 9, Spread 180, 0 (flat disc), Size 0.5 to 0, white, LightEmission 1 | 0 to 60 beam at peak, unit appears inside it at 30 **M**. 30 to 200 slash. 160 to 300 ring 1 to 6 studs with sparks **M**. 400 all gone **M**. Unit ring fades in 300 to 500. Stat card above the unit for 270 **M** [R2] |
| **Place invalid** | Range ring and ghost turn red 220, 50, 50. Nearby units show a red disc [R5] | none | Instant. Toast per HUD spec |
| **Oni death** | Body flashes white 60 ms, then shrinks to 0.6 and fades. Smoke puff in dark purple. 3 ink flecks. Coin number "+25" in gold flies to the bank (D7: no ground coins) | Smoke puff recipe. Colour 70, 50, 90 to 30, 24, 40. Flecks: 3 black Parts 0.25, thrown, shrink in 300 | 0 flash. 60 smoke and shrink. 350 body gone. "+N" rises 0.5 s |
| **Runner death** | Same, 70% size | | |
| **Brute death** | Same at 160% plus a dust ground ring 8 studs | `Emit(18)` smoke | 600 total |
| **Portal idle** | Slow swirl on the rift disc | Texture smoke. Rate 8. Lifetime 1.2 to 1.8. Speed 0.5. Size 2 to 3.5 to 0. Colour 190, 120, 255 to 80, 30, 140. RotSpeed 120. LightEmission 0.7. Transparency 0.4 to 1. ZOffset 0.5 | Always on |
| **Oni spawn** | Rift brightens. Short puff | PointLight 1.2 to 3 to 1.2. Smoke `Emit(4)` purple | 400 |
| **Boss preview (10 s before)** | HUD banner with the boss element (design doc). In world: the portal's shards rise 1 stud and the rift pulses in the boss's element colour every 1.0 s | Rift colour lerps purple to `E` and back | 10 s loop |
| **Boss arrival** | Rift flares white. Black ink shockwave ring on the ground. Smoke wall. Boss steps out with a persistent ember aura in its element. Optional FOV dip 70 to 66 to 70 | Ring: Ground ring recipe in INK, 2 to 30 studs, 600 ms. Smoke: `Emit(30)`, Size 3 to 7. Aura: default sparkle, Rate 10, Lifetime 0.8, Speed 2, Size 0.5 to 0, colour `E`, LightEmission 1, on the boss torso | 0 flare (PointLight 6, 120 ms). 80 ring starts. 150 smoke. 400 boss visible. 800 settled. Aether showed no boss arrival effect [R5]. This is one of our "do better" items |
| **Boss death** | White flash on the body 100 ms. Three ink slashes across it at 0, 120, 240 ms. Then a big smoke burst and an 18 stud ring. Gold "+N" large | Smoke `Emit(40)`. Embers `Emit(30)` in `E` | 0 to 360 slashes. 400 burst. 1,100 clear |
| **Gate hit** | Gate parts flash vermilion-white 80 ms. Wood splinters. Dust from the lintel. The base HP bar flashes (HUD) | Splinters: 6 Parts 0.15 x 0.8 x 0.15, colour 150, 110, 70, thrown outward, gone in 500. Dust: Smoke puff `Emit(5)`, colour 210, 200, 180, from the lintel, Acceleration 0, -10, 0 | 0 flash. 0 splinters. 500 gone. Doors shake by rotating 2 degrees and back in 120 |
| **Gate break (defeat)** | Doors blow inward (2 door parts unanchored for 1 s or tweened 70 degrees). Big dust wall. Banners drop. Roof ridge tilts 8 degrees. Then the results beat (D8) | Dust `Emit(35)`, Size 4 to 9, Lifetime 1.0 to 1.6. Splinters x 16 | 0 doors. 100 dust. 300 banners fall. 900 hold. 1,000 results pop [R5] |
| **Gate fortify (pad paid)** | Existing coin arc into the pad. On completion: gold ground ring 3 to 12 studs, new gate piece scales in from 0.6 with a white flash, 8 gold sparks | Sparks: default sparkle, `Emit(8)`, colour 245, 196, 64, Speed 10, Lifetime 0.4 | 0 ring. 100 piece pops (200 ms, Back Out). 500 done |
| **Upgrade** | A ring rises from the feet to the head in the element colour. 10 sparks at the top. Unit ring flashes white. Level pips above the unit | Rising ring: Ground ring recipe, diameter 4.4, moves up 5 studs over 300, fades at the top. Sparks: `Emit(10)`, colour `E+`, Speed 6 upward, Spread 40, 40, Lifetime 0.4 | 0 ring starts. 300 sparks. 500 done. Sound lands at +150 to +200 **M** [R6] |
| **Sell** | Unit sinks 1 stud and fades in a grey smoke puff. Unit ring shrinks to 0. Gold "+N" flies to the bank | Smoke puff `Emit(8)` grey | 0 puff. 250 unit gone. Ring shrink 200 |
| **Cash change** | HUD counter. Spend lands in 230 ms, gain in 170 ms, exponential ease out | | **M** [R5] |

---

## 5. SFX

### 5.1 What Aether does (measured) and what we take

From `docs/aether/v4-audio.md` [R6]:

- Sound marks UI, placement, upgrade and big hits only. No footsteps, no ambience, no wave start sound.
- Loudness order: big impact, explosions, place and upgrade chimes, music, panel open, close, click, hover. UI sits 20 to 35 dB under gameplay sounds.
- No ducking. Pitch is fixed on every sample.
- Latencies: click +65 ms, panel open +120 to 150 ms, place chime +130 ms, upgrade +150 to 200 ms, explosion +60 ms after the first number.

We keep the hierarchy and the restraint. We add what the teardown lists as "do better": wave start, boss, gate, coin gain and a small pitch spread on repeated sounds [R5].

### 5.2 Sound events

Search the Creator Store audio tab in Studio. Use only audio that is free and usable in our place (Roblox-provided libraries are safest). I cannot verify any audio id from here. Write found ids into one `Sounds.luau` table. Volume is `Sound.Volume` (0 to 1). Pitch is `PlaybackSpeed`, picked at random in the range for each play. Target lengths follow [R6] where a twin exists.

| # | Event | Search for | Volume | Pitch | Length | Notes |
|---|---|---|---|---|---|---|
| 1 | UI hover | "ui hover tick soft" | 0.06 | 1.0 | under 0.2 s | Do not stack. Skip if one played in the last 60 ms [R6] |
| 2 | UI click | "ui click glass soft" | 0.14 | 1.0 | 0.2 s | |
| 3 | Panel open | "whoosh soft low ui open" plus a light tick | 0.30 | 1.0 | 0.3 s | Play at +120 ms [R6] |
| 4 | Panel close | "ui close blip short" | 0.16 | 1.0 | 0.2 s | |
| 5 | Hotbar select (ghost appears) | "paper slide" or "cloth swish short" | 0.20 | 0.95 to 1.05 | 0.2 s | Aether is silent here. Ours is quiet |
| 6 | Place unit | "sword unsheathe shing" layered with "chime shimmer" | 0.50 | 0.97 to 1.03 | 0.9 s | At +130 ms [R6] |
| 7 | Place invalid, error toast | "error thud wood low" | 0.30 | 1.0 | 0.25 s | |
| 8 | Upgrade | "level up chime bright" over "taiko drum hit low" | 0.55 | 1.0 | 0.5 s | At +150 ms [R6] |
| 9 | Sell | "coins bag drop" plus "smoke poof" | 0.40 | 1.0 | 0.5 s | |
| 10 | Fire attack | "fire whoosh short" | 0.32 | 0.92 to 1.08 | 0.3 s | Per shot. Max 4 voices |
| 11 | Wind attack | "sword slash air swish" | 0.30 | 0.92 to 1.10 | 0.25 s | |
| 12 | Earth attack | "rock impact thud" | 0.38 | 0.90 to 1.05 | 0.35 s | |
| 13 | Water attack | "water splash short" | 0.32 | 0.92 to 1.08 | 0.35 s | |
| 14 | Hit, normal | none | | | | Aether plays no per-hit sound. The attack sound is enough [R6] |
| 15 | Hit, strong (1.5x) | "impact punch crisp" | 0.35 | 1.0 to 1.1 | 0.2 s | Teaches the element wheel by ear |
| 16 | Oni death | "smoke poof" with "low grunt monster short" | 0.30 | 0.85 to 1.15 | 0.4 s | Max 3 voices. Skip if 3 are playing |
| 17 | Brute death | "heavy body fall thud" | 0.50 | 0.9 to 1.0 | 0.6 s | |
| 18 | Coin gain | "coin pickup soft" | 0.18 | 1.0, rising 0.03 per coin within 1 s, cap 1.3 | 0.15 s | Core-loop juice. Aether has none [R5] |
| 19 | Gate pad pay tick | "coin clink" | 0.22 | 1.0 rising to 1.4 across the payment | 0.1 s | Follows `Config.PAY` tick |
| 20 | Gate fortify complete | "wood hammer build" plus "gong small" | 0.60 | 1.0 | 0.8 s | |
| 21 | Gate hit | "wooden door bang heavy" | 0.60 | 0.92 to 1.04 | 0.4 s | Mono, centred |
| 22 | Gate low HP (under 30%) | "heartbeat low" or "taiko slow pulse" | 0.25 | 1.0 | loop | Stops on heal |
| 23 | Gate break | "wood crash destruction large" | 0.90 | 1.0 | 1.2 s | |
| 24 | Vote ready | UI click | 0.14 | 1.1 | | |
| 25 | Wave start | "taiko drum single hit" | 0.50 | 1.0 | 0.6 s | Aether has none [R6] |
| 26 | Wave clear | "wood block clack two" (hyoshigi style) | 0.40 | 1.0 | 0.5 s | |
| 27 | Boss preview banner | "war horn low" or "conch horn" | 0.60 | 1.0 | 1.5 s | Once at the 10 s warning |
| 28 | Boss arrival | "deep boom impact cinematic" plus "demon roar low" | 1.00 | 1.0 | 1.0 s | Loudest sound in a match. Wide stereo. At 0 ms [R6] |
| 29 | Boss death | "explosion deep" plus "gong large" | 0.90 | 1.0 | 1.5 s | |
| 30 | Victory | "victory fanfare short japanese" or "koto flourish" | 0.70 | 1.0 | 2 to 3 s | Starts on the lime wipe (D8) |
| 31 | Defeat | "defeat sting low" or "gong low single" | 0.70 | 1.0 | 2 s | Starts on the red wipe |
| 32 | Results pop and wipe | "whoosh fast" twice | 0.35 | 1.0 | 0.3 s | Pop at 0, wipe at about 770 ms [R5] |
| 33 | Loading logo sting | "soft pad swell" | 0.30 | 1.0 | 1.2 s | [R6] |
| 34 | Music, lobby | "calm japanese koto shakuhachi loop" | 0.25 | 1.0 | loop | About 96 BPM feel [R6] |
| 35 | Music, match | "taiko tension loop" or "ninja action low" | 0.22 | 1.0 | loop | Dark, low, steady, about 88 BPM. Sits under the hits [R6] |
| 36 | Music, boss | "taiko battle intense loop" | 0.28 | 1.0 | loop | Crossfade 0.5 s on boss arrival |
| 37 | Ambience | "wind light outdoor loop" | 0.05 | 1.0 | loop | Optional. Aether has none. Cut it first if the mix is busy |

Mix rules: two `SoundGroup`s, Music and SFX, each with a settings slider [R6]. No ducking. Cap 12 SFX voices. World sounds use `RollOffMaxDistance` 120 and `RollOffMode` Linear so the whole lane is audible at match zoom.

---

## 6. Evaluation loop

### 6.1 Tools

- `art/aether-match/gap.py` [R7]. Usage from its header: `python art/aether-match/gap.py candidate.png`. It resizes to 960 x 540 and scores 9 axes against 7 Aether gameplay frames: `lum_mean`, `lum_std`, `sat_mean`, `hue_chi2`, `sky_frac`, `grass_frac`, `edge_density`, `dark_share`, `bright_clip`. An axis passes inside the reference band or within 10% of the band width. It prints a second, stricter band from the 5 grass-map frames. Needs Python with numpy and Pillow.
- `art/aether-match/compare.py cand.png out.jpg [refA refB]` builds a side-by-side with two Aether frames.
- `art/aether-match/LOOP.md` is the log format to follow.

Grass-only bands, for reference (from `LOOP.md`): `lum_mean` 0.419 to 0.549, `lum_std` 0.176 to 0.207, `sat_mean` 0.362 to 0.488, `hue_chi2` 0.025 to 0.062, `sky_frac` 0.472 to 0.693, `grass_frac` 0.303 to 0.460, `edge_density` 0.105 to 0.157, `dark_share` 0.009 to 0.102, `bright_clip` 0.007 to 0.048.

Two things to know about the scorer:

1. `sky_frac` counts blue pixels in the top quarter. In Aether that is mostly blue-grey rock, not sky. Our cliff ring must fill it.
2. The reference frames include the HUD. Capture with our HUD visible (Play mode) for a fair score. An Edit-mode capture without HUD will read lower on `edge_density` and `dark_share`.

### 6.2 The loop for the world

1. Build or change one thing (lighting, then ground and path, then rocks, then trees, then props).
2. Set the evaluation camera by Luau (section 2.7). Same camera every time.
3. Screenshot through the Studio MCP. Crop to the 3D viewport only, 16:9 (the Studio screenshot in `art/studio-looks/` includes the Explorer panel). Save as `art/studio-world/iter_NN.png`.
4. Run `gap.py`. Paste the table into `art/studio-world/LOOP.md`.
5. Run `compare.py` against `v2_0053_place_ghost_menu` and `v2_0403_boss_necromancer`. Look at it.
6. Write the visual gaps by hand, each tagged MAJOR, moderate or minor, under these heads: camera, proportions, palette, lighting, materials, density, characters, VFX.
7. Check the five rules in section 1.
8. Fix the biggest gap only. Go to 1.

Which knob moves which axis:

| Axis fails | Turn |
|---|---|
| `lum_mean` low or high | `ExposureCompensation` by 0.05, then `Brightness` |
| `lum_std` high | Raise `Ambient`, soften shadows, lower `Contrast` |
| `sat_mean` | ColorCorrection `Saturation` by 0.03 |
| `hue_chi2` | A colour is off-family. Check grass and rock hue first. Remove any large orange, red or purple area |
| `sky_frac` low | Taller or closer cliffs, bluer rock, lower camera pitch by 2 degrees |
| `grass_frac` | Path too wide, too many props, or grass too yellow or too dark |
| `edge_density` high | Too many small props or a noisy material. Switch Cobblestone to a calmer material or lighten its contrast. Cut pebbles and tufts |
| `dark_share` high | Black shadows. Raise `Ambient` and `OutdoorAmbient` |
| `bright_clip` high | Bloom threshold up, fewer Neon parts, lower plaster white |

### 6.3 The loop for characters

There is no scorer for characters. Use a fixed lineup and a checklist.

1. Spawn the lineup with `Lookbook.server.luau`: hero, 4 ninjas, 4 oni types, all on map 1 grass under map 1 lighting.
2. Three screenshots: front, back, and from the match camera at 30 studs. Save to `art/studio-looks/looks-N_*.jpg`.
3. Put the match-camera shot next to `v2_0075_upgrade_panel.jpg` (units in the world) [R1].
4. Checklist. All must be yes:
   - No head is a cube. Zero box hood pieces.
   - Each look is named correctly by its silhouette alone when filled black at 64 px tall.
   - Each look has one accent colour and at most three tones.
   - Element is readable from the back.
   - Part piece count within budget (14, or 24 for the boss).
   - Every catalog id loads. No missing mesh, no error in the output log.
   - At match distance ours look as detailed as the Aether units, not more.
5. Fix the worst look. Repeat.

### 6.4 The loop for VFX

1. Trigger one effect in Play mode with time scaled or by stepping. Capture frames at 0, 60, 120, 200, 300, 400, 500 ms.
2. Check the timeline in 4.3. Measured values (**M**) must be within one frame (33 ms).
3. Peak-frame check against `v2_0058_place_flash.jpg` and `v2_0226_explosion_vfx.jpg` [R2]: similar screen coverage, no larger.
4. Run `gap.py` on the peak frame. `bright_clip` must stay under 0.077 (the 7-frame max).

### 6.5 When to stop

Stop a loop when **all** of these hold:

- `gap.py`: 9 of 9 on the 7-frame band and at least 7 of 9 on the grass-only band (world), with HUD on.
- All five rules in section 1 pass.
- No MAJOR item in the hand-written gap list.

Also stop, and write down why, when:

- 8 scored iterations are used for one scene (the cap used in `LOOP.md`), or
- two iterations in a row improve nothing, or
- the remaining gap needs something in section 7.

Then log the pass in `docs/detail-log.md` and put the final side-by-side in front of the owner. The scorer measures tone and colour, not taste. The owner's eye is the last gate (D5).

---

## 7. Needs the owner

| # | Item | Why | What unblocks it |
|---|---|---|---|
| 1 | Approve using catalog accessories, classic clothing and faces on NPCs | I could not confirm the ownership and licensing rules from the docs [R15][R16]. Items can also be taken off sale | A yes, plus one test in a published private place that the ids load |
| 2 | Pick or approve the final catalog items | All ids in section 3.5 are `0`. The builder will shortlist 2 or 3 per slot with screenshots | Choose from the shortlist |
| 3 | Custom classic clothing (ninja gi, oni hide, boss armor) | The best fix for "flat colour" limbs is our own shirt and pants images. Needs an upload. Already on `docs/waiting-on-you.md` | Upload, or an Open Cloud key |
| 4 | Custom meshes, if wanted later: kasa hat, oni mask, katana, torii, roof tiles | Parts and catalog items get close. Meshes would be cleaner. Needs upload and the owner dislikes Blender models (D5) | Owner call. Default is no |
| 5 | Custom textures for a `MaterialVariant` (calmer cobble, painted grass) | Variants need image maps [R13] | Upload, or approve a free Creator Store texture |
| 6 | Set `LightingStyle` Realistic and `PrioritizeLightingQuality` on, if the MCP cannot | Not scriptable [R11] | Two clicks in Studio, Lighting properties |
| 7 | Reference screenshots of other bright Roblox games (Tower Defense Simulator, Anime Defenders, Bee Swarm Simulator, Grow a Garden) | Web search gave text only, no usable images [R23]. Aether frames carry the spec today | Drop 3 to 5 screenshots in `docs/ref-sheets/roblox/` or say Aether is enough |
| 8 | Custom audio | Only if Creator Store search fails for taiko, koto or horn sounds | Upload |
| 9 | Fifth element "Shade" | A portrait exists in `art/aether-match/`. Not in the element wheel (`docs/02-interview.md`) | Decide in or out |
| 10 | Oni faces: catalog face or mask | Masks hide more and read more "ninja world". Faces are closer to Aether's plain avatars | Pick one after the lineup screenshot |
| 11 | Phone check of bloom, shadows and particles | Realistic lighting falls back on weak devices. Emitters cap at 100 per second on mobile [R11][R14] | Real phone test, already on the waiting list |
| 12 | Sign-off | The scorer cannot judge taste | Look at the final side-by-side |

---

## 8. References

Every design choice above points here. Local paths are relative to the repo root. Web sources were read on 2026-12-11. No asset, layout, icon or text was copied from any of them.

| Id | Source | What it informed |
|---|---|---|
| R1 | Aether match frames, grass map: `docs/aether/frames/v2_0053_place_ghost_menu.jpg`, `v2_0075_upgrade_panel.jpg`, `v2_0403_boss_necromancer.jpg`, `v2_0046_vote_start_hud.jpg`, `v2_0186_hit_numbers.jpg` | The whole world look: flat grass, blue-grey faceted rock ring, pale cobble path, tree and fence shapes, shadow colour, neon limited to chevrons and rings, camera height, avatar style, prop density |
| R2 | Aether VFX frames and timings: `docs/aether/frames/v2_0058_place_flash.jpg`, `v2_0226_explosion_vfx.jpg`, `docs/aether/v2-log.md` (motion table) | Place flash layers and 400 ms beat, 100 ms hit star, 500 ms explosion, number behaviour, chevron pulse |
| R3 | Aether second map: `docs/aether/frames/v1b_0657_match_hud_prewave.jpg` | A map is a palette swap on the same skeleton. Basis for maps 2 and 3 |
| R4 | Aether lobby frames: `docs/aether/frames/v2_0003_lobby_hud.jpg`, `v1a_0037_raid_portal_hub.jpg`, `v1b_0626_story_area_rings.jpg` | Portals glow in strong purple and yellow. Neon is heavier in the lobby than in a match. Our oni rift colour |
| R5 | `docs/04-aether-teardown.md` | No screen shake, no wave banner, cash ease times, results beat, "do better" list |
| R6 | `docs/aether/v4-audio.md` | SFX hierarchy, latencies, lengths, silence rules, music tempo and level |
| R7 | `art/aether-match/final_match.png`, `art/aether-match/gap.py`, `art/aether-match/LOOP.md` | Owner-approved UI and element colours. Scorer axes and bands. Path width 1.6 hero widths. Iteration cap |
| R8 | `art/studio-looks/looks-1_front.jpg`, `looks-1_back.jpg`, `src/shared/Looks.luau`, `src/server/Rig.luau` | Diagnosis of "simple and blocky". Shape of the look data |
| R9 | `docs/decisions.md` (D5), `docs/03-art-options.md`, `docs/05-roadmap.md` (boundary rule) | Roblox-native avatars only. A to G rejected. Match the family, copy nothing |
| R10 | Roblox docs, Lighting properties: https://create.roblox.com/docs/environment/lighting | Meaning of Brightness, Ambient, OutdoorAmbient, ColorShift, Environment scales, ExposureCompensation, ShadowSoftness, ClockTime, GeographicLatitude |
| R11 | Roblox DevForum, Unified Lighting announcement: https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512 | Future maps to LightingStyle Realistic plus PrioritizeLightingQuality. Not scriptable |
| R12 | Roblox docs, Atmosphere: https://create.roblox.com/docs/environment/atmosphere | Property ranges. Glare needs Haze. Decay needs Haze and Glare |
| R13 | Roblox docs, Materials: https://create.roblox.com/docs/parts/materials and https://create.roblox.com/docs/reference/engine/classes/MaterialVariant | Built-in material list (Grass, LeafyGrass, Cobblestone, Slate, Plaster, WoodPlanks, Basalt, CrackedLava). Variants live in MaterialService and need texture maps |
| R14 | Roblox docs, Particle emitters: https://create.roblox.com/docs/effects/particle-emitters and https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter | Default sparkle texture, LightEmission, Squash, ZOffset, 400 and 100 per second caps, shape limits, `Emit` |
| R15 | Roblox docs, Character appearance: https://create.roblox.com/docs/characters/appearance and https://create.roblox.com/docs/reference/engine/classes/HumanoidDescription | Scale fields, comma-separated accessory ids, classic clothing, `SetAccessories` for layered items. Ownership rule not stated |
| R16 | Roblox docs, Players: https://create.roblox.com/docs/reference/engine/classes/Players | `CreateHumanoidModelFromDescription` is deprecated. Use the Async call |
| R17 | Roblox DevForum threads on low-poly and cartoon lighting: https://devforum.roblox.com/t/low-poly-lighting/1015398 , https://devforum.roblox.com/t/cartoon-lighting-settings/333686 , https://devforum.roblox.com/t/guide-to-lighting/2764787 | Colour correction is the main lever at 0.1 to 0.3. Light bloom. Use a Sky with Atmosphere. Community advice, some of it old |
| R18 | Wikipedia, Torii: https://en.wikipedia.org/wiki/Torii | Part names and structure (top lintel, second lintel, tie beam, pillars, centre strut, base sleeve). Vermilion with black top lintel and base. Slight inward lean. Upward-curved lintel |
| R19 | Wikipedia, Japanese castle: https://en.wikipedia.org/wiki/Japanese_castle | Sloped stone bases, plaster over timber, tiled roofs, gatehouses with a turret on top, pines along walls |
| R20 | Wikipedia, Shoji: https://en.wikipedia.org/wiki/Shoji | Thin lath lattice with roughly square openings, bright white paper, soft back-lit glow |
| R21 | Wikipedia, Ink wash painting: https://en.wikipedia.org/wiki/Ink_wash_painting | Few strokes, black to silver-grey tones, red seal as the one accent. Basis for ink-slash VFX, empty grass and the vermilion accent rule |
| R22 | Wikipedia, Sagano Bamboo Forest: https://en.wikipedia.org/wiki/Sagano_Bamboo_Forest | Tall dense green stalks along a path. Thin source. Bamboo sizes in this doc are my own estimates |
| R23 | Public write-ups of bright Roblox games (text only, low weight): https://robloxfind.blogspot.com/2025/09/grow-garden-how-simple-roblox-game-took.html , https://bloxodes.com/articles/cozy-farming-roblox-games , https://earnaldo.com/blog/bee-swarm-simulator-vs-grow-a-garden , https://sportskeeda.com/roblox-news/anime-defenders-a-beginner-s-guide , Tower Defense Simulator wiki "Grass Isle" (page blocked, search summary only) | Confirms the family in words: bright, minimal, soft colour, low-poly plants, simple grass maps. No frames captured. See section 7 item 7 |
| R24 | Roblox docs: https://create.roblox.com/docs/reference/engine/classes/Highlight and https://create.roblox.com/docs/reference/engine/classes/AvatarEditorService | Highlight properties. `SearchCatalogAsync` exists for catalog search. Limits and call context are not stated on the pages |

### What is not grounded yet

| Claim | Status |
|---|---|
| All lighting, atmosphere and post values | Estimated from R1. Tune with `gap.py` |
| All part sizes and colours | Estimated from R1 by eye |
| Avatar scale ranges, Highlight cap of 31, built-in particle texture paths | From memory. Not confirmed by the pages I read. Verify in Studio |
| Any catalog or audio asset id | None given. All must be found and tested in Studio |
| Catalog assets on NPCs without owning them | Unverified. Section 7 item 1 |
| Bamboo, maple and lava map details | My own design, light on references. Gather real photos before building maps 2 and 3 |
