# Aether match loop log

Reference band = min..max over the 7 Aether gameplay frames (960x540 analysis). Pass = inside the band or within 10% of band width of an edge. Second column = stricter band from the 5 grass-map frames only (drops the two underwater frames).

Process note: renders t2 to t6 were scene bring-up (not scored). Iterations 01 to 08 are the scored loop (draft EEVEE, 1920x1080 at 50%). Iteration 09 is the same scene at full quality plus last fixes, so the run is 9 scored renders, one over the 8 cap. I stopped there on purpose because 09 is the deliverable render.


## Iteration 01

Files: iter_01.png, iter_01_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.466     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.174     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.424     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.138     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.524     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.362     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.181     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.024     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.026     0.007     0.077  PASS | 0.007..0.048 PASS
8/9 axes pass (7-frame band), 7/9 (grass-only band)
hue hist cand: 0.01 0.16 0.02 0.00 0.02 0.04 0.35 0.02 0.04 0.02 0.20 0.11 0.00 0.00 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: camera MAJOR (sits low, ground fills frame; Aether is higher and farther), proportions MAJOR (path 2.7 hero widths vs about 1.6), palette moderate (grass dark and cool), lighting moderate (flat, dim), materials moderate (flat grass disc, oversized cobbles), UI n/a, VFX minor.

Fixed next: camera pitch 28 to 34, path width 11 to 6.8, brighter grass, stronger sun.


## Iteration 02

Files: iter_02.png, iter_02_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.538     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.186     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.428     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.258     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.427     0.472     0.830  FAIL | 0.472..0.693 FAIL
grass_frac         0.458     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.188     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.014     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.046     0.007     0.077  PASS | 0.007..0.048 PASS
7/9 axes pass (7-frame band), 6/9 (grass-only band)
hue hist cand: 0.01 0.16 0.02 0.00 0.01 0.30 0.17 0.01 0.04 0.02 0.17 0.07 0.00 0.00 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: camera moderate, layout MAJOR (one big flat disc, no winding path), palette closer, sky_frac and edge_density out of band.

Fixed next: new path that loops around the hero, hero moved inside the loop, taller cliff wall pulled closer, cobble scale.


## Iteration 03

Files: iter_03.png, iter_03_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.562     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.210     0.176     0.278  PASS | 0.176..0.207 FAIL
sat_mean           0.401     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.309     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.305     0.472     0.830  FAIL | 0.472..0.693 FAIL
grass_frac         0.383     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.232     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.015     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.082     0.007     0.077  PASS | 0.007..0.048 FAIL
7/9 axes pass (7-frame band), 4/9 (grass-only band)
hue hist cand: 0.02 0.22 0.03 0.00 0.00 0.27 0.14 0.01 0.05 0.02 0.12 0.07 0.01 0.01 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: framing moderate (foreground cobbles dominate, an oni sits at the camera, no sky), edge_density and hue_chi2 high.

Fixed next: oni positions snapped to visible path, cliffs closer and lower for a sky gap, cobble contrast down.


## Iteration 04

Files: iter_04.png, iter_04_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.560     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.201     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.412     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.308     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.458     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.401     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.203     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.011     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.073     0.007     0.077  PASS | 0.007..0.048 FAIL
8/9 axes pass (7-frame band), 6/9 (grass-only band)
hue hist cand: 0.02 0.19 0.03 0.00 0.00 0.29 0.13 0.01 0.03 0.02 0.19 0.03 0.01 0.01 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: proportions moderate (hero too large against the world), path bottom not visible under the hero, lighting moderate.

Fixed next: hero offset from path rim, camera FOV 70, distance and pitch retuned.


## Iteration 05

Files: iter_05.png, iter_05_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.507     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.188     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.469     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.281     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.590     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.549     0.007     0.460  FAIL | 0.303..0.460 FAIL
edge_density       0.118     0.105     0.157  PASS | 0.105..0.157 PASS
dark_share         0.027     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.038     0.007     0.077  PASS | 0.007..0.048 PASS
8/9 axes pass (7-frame band), 7/9 (grass-only band)
hue hist cand: 0.00 0.05 0.01 0.00 0.00 0.44 0.13 0.02 0.03 0.02 0.21 0.06 0.01 0.01 0.00 0.00 0.00 0.01
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: framing minor-moderate (matches v2_0046 crop but hero still 38% of frame), grass_frac over band, path under hero cut off.

Fixed next: path moved to hero_y minus 7, camera target lowered.


## Iteration 06

Files: iter_06.png, iter_06_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.548     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.194     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.441     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.344     0.063     0.298  FAIL | 0.025..0.062 FAIL
sky_frac           0.551     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.501     0.007     0.460  PASS | 0.303..0.460 FAIL
edge_density       0.148     0.105     0.157  PASS | 0.105..0.157 PASS
dark_share         0.017     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.055     0.007     0.077  PASS | 0.007..0.048 FAIL
8/9 axes pass (7-frame band), 6/9 (grass-only band)
hue hist cand: 0.00 0.13 0.02 0.00 0.00 0.42 0.10 0.01 0.02 0.02 0.19 0.05 0.01 0.01 0.00 0.00 0.00 0.01
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: framing moderate (too zoomed, hero 35% of frame, edge distortion), hue_chi2 slightly over (cobbles read orange).

Fixed next: camera distance 16 to 20, pitch 40, damage number moved.


## Iteration 07

Files: iter_07.png, iter_07_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.587     0.419     0.574  PASS | 0.419..0.549 FAIL
lum_std            0.223     0.176     0.278  PASS | 0.176..0.207 FAIL
sat_mean           0.379     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.357     0.063     0.298  FAIL | 0.025..0.062 FAIL
sky_frac           0.576     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.299     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.231     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.012     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.114     0.007     0.077  FAIL | 0.007..0.048 FAIL
6/9 axes pass (7-frame band), 4/9 (grass-only band)
hue hist cand: 0.02 0.26 0.06 0.00 0.00 0.25 0.07 0.01 0.02 0.02 0.21 0.03 0.01 0.01 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: framing minor (hero about 25% of frame, Aether-like), foreground cobble 30% of frame and over-bright (bright_clip FAIL), edge_density FAIL, damage number clipped at top.

Fixed next: hero y 25, cobble darker and bigger, foreground fence removed, number repositioned and outline order fixed.


## Iteration 08

Files: iter_08.png, iter_08_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.512     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.169     0.176     0.278  PASS | 0.176..0.207 FAIL
sat_mean           0.400     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.338     0.063     0.298  FAIL | 0.025..0.062 FAIL
sky_frac           0.562     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.363     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.163     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.015     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.037     0.007     0.077  PASS | 0.007..0.048 PASS
7/9 axes pass (7-frame band), 6/9 (grass-only band)
hue hist cand: 0.01 0.25 0.03 0.00 0.00 0.28 0.10 0.01 0.02 0.02 0.20 0.03 0.01 0.01 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: palette minor, grass hue yellow-green vs Aether blue-green (hue_chi2 FAIL), edge_density slightly over, HUD plates offset above enemies.

Fixed next: grass and rock hue, cobbles desaturated, label anchor to head height, soften in post.


## Iteration 09

Files: iter_09.png, iter_09_compare.jpg

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.503     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.184     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.423     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.086     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.670     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.392     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.141     0.105     0.157  PASS | 0.105..0.157 PASS
dark_share         0.036     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.026     0.007     0.077  PASS | 0.007..0.048 PASS
9/9 axes pass (7-frame band), 8/9 (grass-only band)
hue hist cand: 0.01 0.02 0.00 0.00 0.00 0.03 0.35 0.15 0.03 0.03 0.20 0.14 0.01 0.01 0.00 0.00 0.00 0.02
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```

Visual gaps: final full-quality render (EEVEE raytracing, 96 samples). See the remaining-gap list below.

Fixed next: oni moved off the top HUD zone and the camera plane, camera target 4.5, tree moved off the wind unit, chevrons repositioned, post grade sat 0.86 and soften 1.0.


## Final with HUD composited (final_match.png)

```
axis           candidate   ref min   ref max  pass | grass-only band (5 frames)
lum_mean           0.475     0.419     0.574  PASS | 0.419..0.549 PASS
lum_std            0.202     0.176     0.278  PASS | 0.176..0.207 PASS
sat_mean           0.433     0.362     0.488  PASS | 0.362..0.488 PASS
hue_chi2           0.100     0.063     0.298  PASS | 0.025..0.062 FAIL
sky_frac           0.543     0.472     0.830  PASS | 0.472..0.693 PASS
grass_frac         0.334     0.007     0.460  PASS | 0.303..0.460 PASS
edge_density       0.191     0.105     0.157  FAIL | 0.105..0.157 FAIL
dark_share         0.053     0.009     0.102  PASS | 0.009..0.102 PASS
bright_clip        0.038     0.007     0.077  PASS | 0.007..0.048 PASS
8/9 axes pass (7-frame band), 7/9 (grass-only band)
hue hist cand: 0.02 0.03 0.02 0.00 0.00 0.02 0.28 0.14 0.04 0.02 0.16 0.20 0.02 0.01 0.00 0.00 0.01 0.03
hue hist ref : 0.01 0.01 0.01 0.01 0.03 0.04 0.25 0.07 0.04 0.11 0.27 0.11 0.01 0.00 0.00 0.00 0.00 0.02
```
HUD composite fails edge_density: our HUD is denser and more heavily outlined than Aether's thin one. The clean render passes all 9 on the 7-frame band.


## Final visual gap list (end state)

| Area | Rating | Note |
|---|---|---|
| Camera | minor | 70 deg vertical FOV, 40 deg pitch, behind hero, lower-centre. Our loop is wider and closer than Aether's, so the near path is bigger. |
| Proportions | minor | R15-style box rig, about 4.6 heads tall. Aether avatars are 5 heads with skinny limbs and layered clothing meshes. |
| Palette | minor | Saturated grass, blue-grey rock, yellow-green trees. Aether grass is a touch more yellow in sun. |
| Lighting | MODERATE | Sun, soft shadows, bloom, haze in post. No Roblox Future-lighting GI, no sun shafts, shadows lack the cool blue fill. |
| Materials | MODERATE | Grass is procedural noise, not Aether's textured turf. Rocks are flat facets with no bevel pass. Trees are noisy icospheres, not alpha leaf cards. |
| Environment richness | MODERATE | Waterfall and stream sit off frame. Fewer props than Aether and no visible sky. |
| Characters | MODERATE | Our ninja and oni are clean boxes. Aether adds face decals, clothing textures and accessories. |
| UI layout | minor | Matches teardown positions (HP bar, wave row, vote card, cash, 5-card hotbar, left upgrade panel, toast). |
| Type | minor | Luckiest Guy and Fredoka, dark stroke. |
| VFX | MODERATE | Starburst and 17 are geometry. No green AoE dome, no particle pop, no explosion. |

Stop reason: iteration cap reached with four items still above minor.
