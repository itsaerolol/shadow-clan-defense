# Aether TD audio analysis (AetherReference-4.mp4)

Source: `ref/AetherReference-4.mp4`, 6:18 (377.7 s), AAC 48 kHz stereo. First recording with real audio. This is a spec for our own original sounds. No audio was exported or saved. Spectrogram images: `docs/aether/audio/v4-spec-01..07-*.png`.

Labels: **O** observed (measured), **E** estimated, **I** inferred. Levels are dBFS, 5 ms RMS peak of the mono mix unless stated. File mean is -33.4 dB, sample peak -1.5 dB (L 0.81, R 0.58) (O).

## 0. Read this first (what the recording can and cannot tell us)

- The owner turned **music to 0% at 16.5 s** (Settings, Music Volume slider) and set **SFX to 100%** (O, frames 16 to 20 s). Music stays at 0% until **about 289.8 s**, where it is set to **15 to 16%** (O, frames 288 to 292 s). So full-volume music was only heard for about 8 s (8.0 to 16.5 s, lobby, slider value unknown).
- Everything between 17 s and 289 s is SFX only. Many stretches are **digital silence (-180 dB)**: the game has **no ambient loop, no footsteps, no loading-screen music** (O).
- The recording ends with Return to Lobby (match not finished). **Not captured:** victory, defeat, base damage, boss, wave clear, quest claim, purchase, sell, level up, error toast, cash gain, shop. Those go in the unclear list (section 7).
- Timing method: audio onset from 2 to 5 ms RMS frames versus exact `ffmpeg -ss` frames (30 fps, so plus or minus 33 ms). Positive latency means the sound comes after the first visible change.

## 1. Timeline

| Time (s) | On screen | Music | SFX |
|---|---|---|---|
| 0 to 4 | Roblox game page, launch splash | none | silent (O) |
| 4.9 | Aether loading (OBS window covers screen) | none | Loading logo sting, tonal pad 1.2 s (O) |
| 8.0 to 16.5 | Lobby (Trading portal area) | **Lobby theme starts hard at 7.93, no fade-in** (O) | none |
| 13.3 | Settings opens | lobby | panel open thunk (masked by music) (E) |
| 16.5 to 17 | Music slider dragged to 0% | drops to silence over about 0.6 s (slider, not a designed fade) (O) | slider ticks 3.2 kHz at 17.1, 17.9, 19.0, 20.9 (O) |
| 21 to 26 | Settings tabs (Visuals, Audio, UI, Auto Sell) | none | hover and click ticks (O) |
| 27.4 | Inventory opens | none | panel open thunk (O) |
| 28 to 34 | Inventory tabs, item select | none | ticks |
| 34.7 | Towers opens | none | panel open thunk (O) |
| 36.9 | Towers closed | none | panel close blip (O) |
| 37 to 47 | Walk lobby to Summon hall | none | **silent: no footsteps** (O) |
| 48.5 | Summon panel opens | none | panel open thunk (O) |
| 50.7 to 51.1 | Hover and click Summon | none | hover tick, click tick (O) |
| 51.3 | Cut to library, NPC raises book | none | rising noise swell from 51.48, loud by 51.67 (O) |
| 52.77 | Book slam, white flash | none | **Summon impact**, loudest sound in file, wide stereo (O) |
| 53.4 | Blue sky, unit lowered | none | tail boom, 0.7 s (O) |
| 56.0 to 66.8 | Unit reveals (Fighter, Fuze, Pirate Epic...) about every 1.05 s | none | one low thump per reveal (O) |
| 63.4, 65.3 | Epic reveals (purple burst) | none | **longer boom than Common** (O) |
| 70.5 to 72.1 | Second summon sequence | none | same slam sequence (O) |
| 76 to 93 | Walk to Story zone | none | silent |
| 93.8 | Party screen opens | none | panel open thunk (O) |
| 94 to 103 | Party config, invite panel, hovers | none | ticks (about 4 per second at peak) |
| 102 to 110 | Loading logo screens, Roblox teleport | none | **silent** except 104.83 low blip (O) |
| 110 to 133 | Match "Goblin Cave" style map, Settings, placement ghost at 124 | none | open 113.84, close 117.47, open 120.4, nothing for placement ghost (O) |
| 133.35 | Return to lobby confirm | none | click tick |
| 134 to 137 | Grey screen, Roblox teleport card | none | silent |
| 138.6, 141.0 | Aether loading with ring | none | logo sting (same sample as 4.9), second blip at 141.0 (O) |
| 143.6 to 176 | Lobby, Inventory then Towers, card selects | none | open thunks, select blips at 147.5 and 150.4 (O), close at 175.4 |
| 184.2 | Loading screen begins | none | thunk (same as panel open) (O) |
| 186 to 194 | Loading | none | silent |
| 194 to 200 | Match loads (Atlantis style map) | none | silent |
| 200.3 | First unit placed | none | **Place chime** 0.9 s (O) |
| 202.85 | Vote Start clicked | none | click tick only. **No wave start sound** (O) |
| 208 to 288 | Waves 1 to 8, units fight | none | **Explosion thump** about every 1.3 s median, plus upgrade chimes (O) |
| 226.4, 233.5, 244.8 | Unit upgrades (panel open on unit) | none | Upgrade thump plus chime (226), chime only (233, 244) (E) |
| 288 to 290 | Settings, Music slider to 16% | rises with slider | ticks |
| 290 to 364.5 | Match continues, Pirate selected, big explosion at 305.6 | **Match theme steady at 15%** | 45 explosion thumps (O) |
| 364.9 | Return to lobby dialog confirmed | **hard cut to digital silence in under 50 ms** (O) | none |
| 366 to 368.8 | Roblox teleport, black | none | silent |
| 369.2 | Loading logo | none | logo sting (same sample) (O) |
| 371.6 to 378 | Lobby | **Lobby theme returns, about 16 dB quieter than match theme at same 15% slider** (O) | none |

## 2. Music

Only two themes were heard. Boss, results, victory, defeat and loading music were not captured. Loading screens are silent, so there is no loading music (O).

| Theme | Where | Tempo | Key and harmony | Instruments | Level | Stereo | Transitions |
|---|---|---|---|---|---|---|---|
| Lobby | 8.0 to 16.5, 371.6 to 378 | **about 96 BPM** (16th grid 0.157 s, beat 0.626 s) (E from onset spacing) | **B major**, notes B1, B2, F#3, A#3, C#4, D#4, F#4 so a Bmaj9 colour, relative G# minor (E, tuned to A=440, notes within 5 cents) | Sub bass on B1 (62 Hz), bright pluck or mallet arpeggio in 16ths, partials 100 to 1500 Hz, almost nothing above 2 kHz (O) | -31 dB RMS at unknown slider (8 s). At 15% slider: about -50 dB RMS (O) | Fairly wide, L/R correlation 0.85 (O) | Starts on a bass hit at full level with no fade-in. Stops by slider or by hard cut. Resumes with a cold start after loading (O) |
| Match | 289.8 to 364.9 | **about 88 BPM** (16th grid 0.1705 s, beat 0.682 s, half-bar pulse 1.36 s) (E) | Tonal centre D or Bb area, strongest notes D, C, A, F, G (chroma 0.20, 0.18, 0.12, 0.10, 0.10). Drone on A#1 (58 Hz) with A#2, F3, A#3 (E) | Heavy sub drone with 32 Hz-spaced low harmonics (43, 75, 108, 140, 215, 258, 291 Hz), 16th-note tonal pulse grid above, little sparkle. Dark, low, steady (O) | **-34 dB RMS at the 15% slider**, so about -17.5 dB at 100% if linear (E) | Near mono, correlation 0.95 (O) | Hard cut at match exit. Start is slider-driven, real start behaviour unknown |

Loudness: match theme sits about 10 to 20 dB under explosion thumps and 25 dB under the summon impact at a 15% slider. At 100% it would be about as loud as the thumps (E).

## 3. SFX spec table

Latency: audio minus first visible frame. Pitch values are the strongest spectral peaks in the first 250 ms (O). "Fixed" means the same peaks appeared at every instance, so no pitch randomisation (O).

| Event | Timing vs visual | Duration | Character | Pitch (Hz) | Variation | Loudness (5 ms RMS) |
|---|---|---|---|---|---|---|
| UI hover | about 0 ms (onset 24.54, cursor enters button 24.57) (O) | about 100 to 200 ms audible tick, tail to 220 ms at -30 dB (O) | tiny bright tick, very quiet, near-uncorrelated stereo | 7.6 kHz tone, centroid 6.2 kHz (O) | fixed (O) | **-46 to -48 dB** |
| UI click | **+65 ms** after press frame (press 24.97, onset 25.03) (O) | about 220 ms | soft glassy click, two parts | 1.17 kHz plus 4.0 to 4.1 kHz, centroid 5.3 kHz (O) | fixed (O) | **-41 to -42 dB** |
| Settings tab, inventory tab clicks | same as click | | same sample as click | | fixed | -41 |
| Slider drag tick | during drag | short | noise tick | centroid 3.2 kHz | single sample | -45 |
| Panel open (Settings, Inventory, Towers, Summon, Party, loading start) | **+120 to +150 ms** after panel's first slide frame (O at 27.25 to 27.39) | 270 to 325 ms | soft low-mid thunk (a "whomp") followed 100 ms later by a bright airy tick | 508, 544, 608 Hz body, 48 to 52 Hz sub, 3.4 to 5 kHz tick (O) | **fixed, one sample reused everywhere** (O) | **-28 dB** |
| Panel swap (Inventory to Towers) | plays the open sound again (143.57 and 144.66) (O) | | same as open | | fixed | -28 |
| Panel close | roughly with the 1-frame close (E) | about 200 ms | quiet short blip, plus 10 kHz sparkle | 1.26 and 1.34 kHz (O) | fixed | **-38 dB** (10 dB under open) |
| Card select in Towers | +0 to 50 ms (E) | 215 ms | glassy blip | 1.56 kHz, 8.3 kHz (O) | fixed | -28 |
| Loading logo sting | at logo fade-in (E, logo hidden by OBS at 4.9) | **1.2 s** decay | soft tonal pad swell, no noise | 172, 260, 440, 524 Hz (O) | fixed, identical at 4.9, 138.6, 369.2 (O) | -33 |
| Loading ring blip | at 141.0 (E) | 255 ms | soft tone | 164, 328, 392, 492 Hz | | -32 |
| Teleport (Roblox) | | | **silent** (O) | | | |
| Roblox grey screen blip | 104.83 | 120 ms | low sine bonk | 220, 152 Hz (O) | | -23 |
| Summon: swell | starts +150 ms after cut to library (51.33 to 51.48), loud at 51.67 (O) | 0.2 s loud part, noise build | filtered noise riser with sub | 48, 88, 124, 168 Hz, 58% under 250 Hz (O) | | -10 |
| **Summon: slam impact** | **about 0 ms** with white flash (flash 52.77, onset 52.765) (O) | **0.98 s** to -30 dB | big deep boom with wide noise | 44, 80, 116, 152 Hz (partials of about 38 Hz) (O) | fixed (second summon at 71.39 has the same peaks) (O) | **-9 dB, loudest in file**. Stereo wide: L/R correlation 0.26 (O) |
| Summon: tail boom | 0.7 s after slam | 0.7 s | second lower boom | 60, 104, 172 | | -13 |
| Summon: reveal thump, Common | at each burst, +30 to 100 ms (E) | **250 ms** | low thump, almost pure sub | 48, 116, 172, 736 Hz, 58% under 250 Hz (O) | fixed | -24 |
| Summon: reveal, Epic | same | **590 ms** | longer, lower boom | 56, 116, 168 Hz, 72% under 250 Hz (O) | fixed | **-22** |
| Reveal cadence | one per unit, **every 1.05 s** (O) | | | | | |
| Unit place | **+130 ms** after place beam start (200.20 to 200.335) (O) | **0.9 s** | glassy shimmer chime, tonal, no thump | 780, 2216, 2792, 3576 Hz (O) | one instance only (E fixed) | **-22** |
| Vote Start / Ready | click tick only (O) | | | | | -41 |
| Wave start | **none**: no sound at 207.9 when Wave 1/20 begins (O) | | | | | |
| Upgrade | 226.2 flash, **audio 226.41** (+200 ms, E) | 370 ms | thump with a sparkle chime on top | 52, 104 plus 2216, 2792 Hz (O) | | **-8.6** |
| Upgrade or level chime (other units) | 233.3 blue swirl, audio 233.485 (+150 ms); 244.6 spark, audio 244.79 (+150 ms) (E) | 535 to 620 ms | bright tonal sparkle, noise in the 3 to 5 kHz band | 2792, 3728, 4184 Hz (O) | **fixed** (identical peaks in both) (O) | -22.5 to -23 |
| Explosion hit thump (assumed Pirate cannon, E) | audio is **+60 ms after the first damage numbers**, 20 to 190 ms before fireball peak frame (O at 208.05, 211.05, 227.35, 235.45) | **325 to 445 ms** | round low thump with soft noise top, no crack | 60, 124, 164 Hz (sample A), 48, 92, 140 (sample B for big hits) (O) | **pitch fixed**, two samples. Level swings -10 to -22 dB (O) | **-10 to -17 dB**, small hits -21 |
| Big explosion | 305.6 | 470 ms | deeper, 80% under 250 Hz | 48, 104, 140, 212 | | -13.7 |
| Enemy hit, enemy death, unit melee and other unit attacks | **not audible**: nothing above -56 dB between thumps (O) | | | | | |
| Footsteps, ambience, wave HUD | **none** (silence is -180 dB) (O) | | | | | |
| Toasts, errors | none seen | | | | | |

Density (O):
- Hover/click ticks: about 4 per second at peak (241 to 242 s, 100 to 102 s), 149 tick onsets in the whole file. Each tick is a full copy of the same sample, so fast hovering stacks.
- Explosion thumps: 42 in 195 to 290 s (median gap about 1.3 s), 45 in 295 to 365 s. Minimum gap 0.22 s. There is no hit spam texture because only the thump plays.
- Reveals: fixed 1.05 s grid.

## 4. Mixing observations

- **No ducking** (O): music floor is -34.5 dB before a thump and -32 dB 0.8 s after. No dip, no sidechain.
- **No visible limiting** (O): summon impact has a peak near -1.8 dB with 5 ms RMS -9 dB, crest about 7.5 dB. Thumps have mono stereo (correlation 1.0), shorter peaks.
- **Hierarchy at 100% SFX, 15% music** (O): summon slam (-9) > explosions (-10 to -17) > upgrade and place chimes (-22 to -25) > match music (-34) > panel open (-28) > loading sting (-33) > close (-38) > click (-41) > hover (-47). The UI layer is 20 to 35 dB under gameplay sounds.
- **Stereo** (O): UI sounds are narrow or near-uncorrelated noise at low level. Thumps are mono. Summon slam is wide (correlation 0.26). Music is lightly wide (lobby 0.85, match 0.95).
- **Slider design** (O): separate Music and SFX volume sliders (0 to 100%) in Settings, Audio tab. Music cut seen was the user dragging the slider (about 0.6 s ramp), not a designed fade.
- **Silence is used** (O): loading screens, teleport, placement ghost, walking, wave start, enemy walking are all silent. Sound only marks UI, summon, placement, upgrade and big hits.

## 5. Patterns worth copying (I)

- One panel-open sample reused everywhere is cheap and consistent. Our version must be less muffled and add a distinct close.
- Rarity scaled by reveal length (250 ms Common, 590 ms Epic) is a clean rule.
- Aether leaves the whole combat bed empty. We can fill it without clashing: hit layers, kill, cash, wave and base alerts are all open space.

## 6. For our game: original sound briefs (ninja and elemental theme)

All sounds must be made from scratch. Use the targets below as ranges, not copies. Render as short mono or narrow stereo files, 48 kHz, normalised to the level notes.

UI layer (keep under -30 dB relative to gameplay):

1. **UI hover** (ninja): a tiny kunai tap, 60 to 100 ms, bright, pitch 6 to 8 kHz, level -47. Make 3 variants and rotate them so fast hovering does not machine-gun.
2. **UI click**: a short paper or bamboo "tok" with a soft metallic ring, 150 to 220 ms, ring around 1 to 4 kHz, level -41. 2 variants, plus a lower-pitched "confirm" variant.
3. **Panel open**: soft fabric or scroll unroll whoosh with a low wooden thunk, 250 to 300 ms, body 400 to 700 Hz, level -28, align so thunk lands about 100 ms into the slide.
4. **Panel close**: shorter, quieter paper flick, 150 ms, about 10 dB under open.
5. **Tab switch**: lighter click, 80 ms. **Toggle on/off**: small up and down pitch tick.
6. **Error or denied**: short dull wood knock plus low 150 Hz buzz, 200 ms, distinct from click. Not in Aether, we need it for "can't place" and "not enough cash".
7. **Purchase**: coin drop on wood plus a bell ping, 400 ms.
8. **Quest claim and reward**: rising 3-note bell, 600 ms, then coin sparkle tail. Aether has none.
9. **Slider drag tick**: very short 3 kHz tick.

Menu and flow:

10. **Loading sting**: 1.2 s soft pad swell, 170 to 520 Hz, with a faint shakuhachi or bamboo flute breath, plus shimmer at the logo glint. Add a clean end.
11. **Party join, player ready**: short 2-note rising pluck, 300 ms. **Match found or start**: low taiko hit plus swell, 1 s.
12. **Teleport**: air whoosh and ember burst, 700 ms, because Aether's teleport is silent and a gap is the likely weak point.

Summon (ritual scroll or elemental portal):

13. **Summon build**: 1 to 1.3 s noise and wind riser with a low taiko roll, rising toward the hit.
14. **Summon slam**: a huge low drum-and-gong hit with a sub boom, 1 s, partials 40 to 160 Hz, wide stereo, level -9, 70 ms of silence before it for impact.
15. **Reveal stings by rarity**: Common 250 ms low thump, Rare 400 ms with a chime, Epic 600 ms thump with a bright blade ring, Legendary and Mythic add a choir or full gong, length 1 to 2 s. One per unit, 1.05 s grid.

Match:

16. **Place unit**: ninja smoke-bomb puff plus a shimmer chime (2.2 to 3.6 kHz), 0.9 s, level -22. Variant per element for towers.
17. **Upgrade**: low thump plus bright sparkle chime, 500 to 700 ms, rising pitch per level, level -10 to -22.
18. **Sell**: coin spill and a short whoosh, 350 ms.
19. **Wave start**: war horn or taiko roll, 1 s, level -15, a clear audible start (Aether has none, our design plans a banner).
20. **Wave clear and cash gain**: coin ticks 60 ms each with random pitch plus or minus 4 semitones, spam-safe.
21. **Unit attacks, one per element, 150 to 300 ms**: fire (whoomph and crackle), water (soft splash and drip), wind (whip crack), earth (low stone thud), lightning (zap crack), shadow (dull blade slice). Each at -22 to -28 with 3 variants at plus or minus 2 semitones. Aether has no per-unit attack sounds, so this is where we stand out.
22. **Enemy hit**: very short tick layered under attacks, -35. **Enemy death**: small poof, 250 ms. **Pack kill**: bigger poof, 500 ms.
23. **Explosion thump**: round low thump, 300 to 450 ms, centre 60 Hz, soft top, level -10 to -17, 2 samples to alternate.
24. **Base damage**: low gong crack plus red-flash whoosh, 400 ms. **Low health**: slow heartbeat loop at 60 Hz when under 25%.
25. **Boss arrival**: deep gong plus rising drone 2 s, level -8.
26. **Victory**: bright bell and taiko flourish, 2.5 s. **Defeat**: slow falling drone and low gong, 2.5 s. **Results stripe wipe**: two blade swishes, 300 ms, ties to the stripe visual. **Level up**: fast rising chime, 700 ms.

Music (original, loopable):

27. **Lobby theme**: about 96 BPM, major key with a bright mallet or koto 16th-note arpeggio over a sub bass, calm, 2 to 3 minute loop. Keep above -31 dB relative.
28. **Match theme**: about 88 BPM, minor, low drone plus steady 16th pulse (taiko rim or shamisen), dark and low, near mono. Add layers per wave tier.
29. **Boss theme**: 120 BPM plus, heavy taiko, brass or erhu stabs.
30. **Results**: short win and loss stings (6 to 8 s) that sit over a lowered music bed.

Mix rules to adopt:
- Separate Music and SFX sliders (match Aether). Default SFX 100%, music about 40 to 50%.
- Add sidechain ducking of music by 3 to 6 dB under summon, boss and results. Aether does none, so it is open for us.
- Cap simultaneous thumps (about 6) and rate-limit hover to 1 per 60 ms.
- Randomise pitch for repeated sounds: plus or minus 3 to 5% for hits, plus or minus 4 semitones for coins. Aether uses fixed samples, which is audible in spam.

## 7. Unclear

- Real default slider values: the music level at 8 to 16.5 s is at an unknown slider position. All music-level numbers are relative.
- Loading logo sting could be tied to the logo glint, not the fade-in. Logo was hidden by OBS at 4.9 s. (E)
- Which unit makes the explosion thumps: assumed Pirate (selected unit at 296 to 358 s, Epic). Not verified per unit.
- Whether upgrades make the 226 thump or whether it is a hit coinciding with the upgrade. 233 and 244 blue sparkles are tentatively upgrades or ability procs.
- Green AoE dome pulse at 316 to 356 s: no sound separable from the music bed.
- Whether other units truly have no attack sound or are masked at -56 dB or lower. Nothing detected above -56 dB.
- Wave start, boss, victory, defeat, base damage, error toast, quest claim, purchase, sell, level up, cash gain: not captured.
- Whether music crossfades on map change. This file only shows hard cut and cold start.
- Music loop length and structure: only 8 s of lobby and 75 s of match at low level. No loop point found.
- Hover versus click assignment rests on one cursor-verified pair (24.54 hover, 25.03 click) plus consistent peak frequencies (7.6 kHz versus 1.17 and 4.0 kHz) elsewhere.
- Match theme key: tonal centre is ambiguous (D minor or F major or Bb colour).
