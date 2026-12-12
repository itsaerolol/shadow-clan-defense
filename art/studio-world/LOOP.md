# Studio world loop, map 1 (m3-spec S5/S6, art-direction 6.2)

Evaluation camera: focus (5, 0, -30), position focus + (0, 38, 46), FOV 70. Play mode, HUD on, Desk-HD.
Score: `python art/aether-match/gap.py <capture>`. Stop rule: art-direction 6.5.

| Pass | Change | 7-frame band | Grass band | Fails |
|---|---|---|---|---|
| 1 | art-direction 2.2 values as written | 7/9 | 5/9 | lum 0.606, sat 0.515 |
| 2 | ExposureCompensation -0.05, Saturation 0.08 | 9/9 | 5/9 | grass: lum 0.566, hue, sky 0.737, grass 0.484 |
| 3 | Exposure -0.12, cliffs 110, 120, 146 | 8/9 | 6/9 | sat 0.501; grass: hue, grass |
| 4 | Saturation 0 | 9/9 | 6/9 | grass: hue, sky 0.731, grass 0.487 |
| 5 | cliffs 122, 126, 140 (live, busy frame) | not scored | | |
| 6 | pass 5 baked in, clean frame | 8/9 | 6/9 | sky 0.415 (too grey) |
| 7 | cliffs 112, 122, 148 | 9/9 | 6/9 | grass: hue, sky 0.732, grass |
| 8 | cliffs alternate 112, 122, 148 and 122, 126, 140 | **9/9** | **7/9** | grass: hue 0.101, grass 0.486 |

Stopped at pass 8 (cap). Left: grass covers 48.6% (band to 46%), and the hue mix lacks the reference's yellow-green to teal spread. Both point at the same gap the eye sees: Aether's cliffs carry grass caps and their foliage is darker. Final capture: `docs/testing/m3/v1-eval-pass8.jpg`, side by side `final_compare.jpg`.
