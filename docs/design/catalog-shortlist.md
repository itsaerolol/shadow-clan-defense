# Catalog shortlist (M3 S12)

The repo still uses id 0 everywhere (decision A4). The owner picks; then each pick is one edit of a `wear` id in `src/shared/Looks.luau`. When a wear id is set, the Part piece that covers the same slot (`unless = "<slot>"`) drops out on its own.

How these were found (2026-12-12): `AvatarEditorService:SearchCatalogAsync` in a Play session, free and on sale only (`MaxPrice` 0). Items made by Roblox were ranked first; almost none fit the look, so most picks are UGC. Brand items, pets, plushies, glowing neon pieces and items with text were dropped. The catalog rate limit (HTTP 429) cut the second search round short.

Try-on: built in Studio with `Rig.spawn`, the same call the game uses, through an override table that was not committed. Each look is one row of four columns: **0 Part-only** (what ships now), then **set 1**, **set 2** and **set 3**. Set n puts candidate n into every slot of that look. Three images per look (front, back, a high match-style angle) are in `art/catalog-shortlist/`; one image holds all four columns. This replaces the spec's one image per candidate (A73).

**Top image:** `art/catalog-shortlist/all_sets_overview.jpg` shows all six looks, with the Part-only column on the left.

## What is missing

These slots have no free on-theme item, so they keep the Part piece or the stock body:

- Hero hat (straw kasa).
- The shirts and pants for every look. The only free Roblox clothing is starter jeans and tees.
- Faces. There are no free classic faces.
- Brute and Boss shoulders: only one usable candidate, Black Shoulder Thorns.
- Hero neck: no free red scarf (only black ones).

Paid items were not searched.

## Hero

Images: `hero_front.jpg`, `hero_back.jpg`, `hero_match.jpg`.

| Slot | Set | Candidate | Asset id | Creator | Price | Note |
|---|---|---|---|---|---|---|
| Hat | all | none found | | | | Part kasa stays |
| Face | 1 | White Ninja Mask | 117321575646712 | THINK DIFFERENT. | free | reads well; white, not black |
| Face | 2 | Black Cat Face Mask | 136617237526101 | THINK DIFFERENT. | free | cat face, too cute for the hero |
| Face | 3 | Stealthy Fox Ninja Mask (dark gold) | 18726178111 | Exclusible | free | gold fox, off palette |
| Hair | 1 | Short and Sleek - Black | 9243992729 | Roblox | free | clean under the hat |
| Hair | 2 | Black Messy Boy Hair | 87162439108054 | Catalog Avatar Creator | free | closest to "messy anime" |
| Hair | 3 | Side Part - Black | 9244021842 | Roblox | free | plain |
| Neck | 1 | Black Scarf | 97083965716247 | THINK DIFFERENT. | free | black, the sheet wants red |
| Neck | 2 | Gothic Emo Long Scarf | 121064628213304 | Maple's Tree | free | long, dark |
| Back | 1 | Unyielding Blade: Noir Katana | 89806286726317 | Dapper Design | free | **best of the set**, reads from the back |
| Back | 2 | Red Katana | 115300401229343 | Toebuu | free | red blade, loud but on palette |
| Back | 3 | Blossom Katana | 107295634656489 | Habit Games! | free | pink, off palette |

## Ninja (units)

Images: `ninja_front.jpg`, `ninja_back.jpg`, `ninja_match.jpg`.

| Slot | Set | Candidate | Asset id | Creator | Price | Note |
|---|---|---|---|---|---|---|
| Hat | 1 | Medieval Hood of Mystery | 617605556 | Roblox | free | green; the Part hood reads better |
| Hat | 2 | Classic Ninja Hood of Ruby Nights | 18403108181 | Broken Ice | free | **has red lettering: fails "no text"** |
| Hat | 3 | Pixel-1 Shadow Hood | 104549544584425 | Shadow's Events | free | spiky, busy at match distance |
| Face | 1 | Black Cat Face Mask | 136617237526101 | THINK DIFFERENT. | free | cat face |
| Face | 2 | White Ninja Mask | 117321575646712 | THINK DIFFERENT. | free | white |
| Face | 3 | Stealthy Fox Ninja Mask | 18726178111 | Exclusible | free | gold |

Note: the Part hood and mask read better than every free candidate. The element colour also stays clearer with the Part look.

## Grunt (gaki)

Images: `grunt_front.jpg`, `grunt_back.jpg`, `grunt_match.jpg`.

| Slot | Set | Candidate | Asset id | Creator | Price | Note |
|---|---|---|---|---|---|---|
| Hat | 1 | Black Horns of Death | 14156091121 | Maxxell | free | strong silhouette; black, the sheet wants bone |
| Hat | 2 | Ghostwick Horns | 97969228551243 | Blob | free | white wisp, reads as bone |
| Hat | 3 | Forest Mercury Horns | 15515371211 | Queens | free | green, off palette |
| Hair | 1 | Messy Black and Blue Anime Boy Hair | 96268528338080 | ItsRobloxVN | free | blue streaks |
| Hair | 2 | Blue & Black Anime Fluffy Hair | 104696987032198 | The UGC Game | free | mostly blue |
| Hair | 3 | Black Messy Boy Hair | 87162439108054 | Catalog Avatar Creator | free | black, fits |

## Runner (kakeri)

Images: `runner_front.jpg`, `runner_back.jpg`, `runner_match.jpg`.

| Slot | Set | Candidate | Asset id | Creator | Price | Note |
|---|---|---|---|---|---|---|
| Hat | 1 | PAVI Bloodveil Horn | 130356903358237 | PAVILION KL | free | red spiked crown, not one horn |
| Hat | 2 | Ghostwick Horns | 97969228551243 | Blob | free | two horns |
| Hat | 3 | none | | | | Part horn stays |
| Face | 1 | Mask of the Ice God | 84778698713269 | USTA | free | ice blue, covers the eyes |
| Face | 2 | Hui's Porcelain Snake Mask | 109976903483760 | flakies | free | pale, hides the Neon eyes |
| Face | 3 | Tribal Blue Fox Mask (black) | 18608542232 | Exclusible | free | **best**: black with red, keeps a demon read |

## Brute (dozan)

Images: `brute_front.jpg`, `brute_back.jpg`, `brute_match.jpg`.

| Slot | Set | Candidate | Asset id | Creator | Price | Note |
|---|---|---|---|---|---|---|
| Hat | 1 | Evilbound Horns Of Royal Crimson | 96232428096104 | Exclusive UGC Designs | free | tall red-gold horns |
| Hat | 2 | Black Horns of Death | 14156091121 | Maxxell | free | **best silhouette at match distance** |
| Hat | 3 | PAVI Bloodveil Horn | 130356903358237 | PAVILION KL | free | spiked, busy |
| Shoulders | 1 | Black Shoulder Thorns | 124512868843668 | THINK DIFFERENT. | free | small; the Part pads read bigger |
| Shoulders | 2, 3 | none found | | | | |
| Hair | 1 | Pony Tail - Black | 7193442167 | Roblox | free | mostly hidden by the horns |
| Hair | 2 | Straight Bangs - Black | 6993754725 | Roblox | free | |
| Hair | 3 | Wavy Middle Part - Black | 9244111257 | Roblox | free | |

## Boss

Images: `boss_front.jpg`, `boss_back.jpg`, `all_sets_overview.jpg` (the match angle).

| Slot | Set | Candidate | Asset id | Creator | Price | Note |
|---|---|---|---|---|---|---|
| Face | 1 | Silver Mask of the Knight | 14637784794 | Valkaro | free | hidden under the set 1 helmet |
| Face | 2 | Mask of the Ice God | 84778698713269 | USTA | free | ice blue, wrong for the Earth boss |
| Face | 3 | Hui's Porcelain Snake Mask | 109976903483760 | flakies | free | |
| Hat | 1 | Crimson Hunter Helmet | 109459840803902 | Toebuu | free | **best**: red demon helmet, reads as hannya at match distance |
| Hat | 2 | Mark of the Ochre Samurai | 95533735856322 | The Eyeball's Atrocities | free | gold crest |
| Hat | 3 | Hunter Helmet | 118027218576315 | Toebuu | free | grey |
| Shoulders | 1 | Black Shoulder Thorns | 124512868843668 | THINK DIFFERENT. | free | small next to the Part pads |
| Back | 1 | Onyx Emperor Cape | 103330559746838 | Toebuu | free | **best**: black, heavy |
| Back | 2 | Midnight Cape | 15495472290 | Habit Games! | free | blue |
| Back | 3 | Cape of Nights | 84649081015373 | Simple Square Studios | free | black and white, ragged |

## My picks, if the owner wants catalog items at all

- Hero: Noir Katana and Short and Sleek - Black hair.
- Runner: Tribal Blue Fox Mask (black).
- Brute: Black Horns of Death.
- Boss: Crimson Hunter Helmet and Onyx Emperor Cape.

Everything else reads as well or better as the Part pieces.

## Output check

Every id above loaded on a rig in a Studio Play session (every rig shows its accessories). Output had no asset errors, only the known 203785492 line. **Untested:** loading in a published place, and whether these UGC items stay free and on sale.
