# Design brief: tip jar illustrations (4 small pictures)

For the design agent, in its own session. Follow `docs/art-style.md` (painterly travel-postcard grammar of the named collection, original work, no logos, no readable text, no borders, no real photographs, nothing copied from an existing illustration or brand).

## What and where

The "Support Roampass" screen (Settings > Support Roampass) shows four tip cards, full width like the place cards (same look as the place postcards). The card is the picture itself; the tier name and the price are overlaid as text on the RIGHT part of the picture. One scene per tier.

**Format change (owner, round 2): WIDE pictures, 1672 x 941 (16:9), like the place postcards.** Compose the subject on the LEFT and centre-left (about the left 55 to 60 percent of the frame); keep the RIGHT 40 percent calm and uncluttered, with recognizable natural painted background details in subdued, low-contrast tones (foliage, sky, a wall or distant scenery), with no important detail there, because white text and a price capsule are laid over it. The right part must stay mid-dark or mid-tone enough for white text to read (no pure white sky behind the text). Avoid artificial blur, smudging or a vignette; maintain the same painterly detail throughout the scene, simply without sharp contrasts on the right. The card in the app is a low wide strip (about 2.5 : 1, like the collapsed place cards), so the picture is cropped top and bottom: keep the subject in the vertical middle 60 percent of the frame and keep sky/ground filler at the top and bottom edges. Do not draw any text. The earlier 1024 x 1024 square files are replaced by the wide versions (same file names `tip_1.png` .. `tip_4.png`). The tiers are user-visible names that the owner may rename at any time, so keep the pictures about the idea, not about the exact wording.

| File | Tier (current name) | Price | Scene |
|---|---|---|---|
| `Art/tips/tip_1.png` | Trail snack | $0.99 | An apple and a handful of nuts on a broad flat grey rock along a mountain lake trail, a few acorns nearby, soft forest light. |
| `Art/tips/tip_2.png` | Coffee on the road | $2.99 | A normal-sized ceramic cup of smooth black coffee on a saucer at an open-air sidewalk café in an old city, with a compact unbranded vintage film camera beside it, morning light. No brand marks. |
| `Art/tips/tip_3.png` | A treat for Neeka | $4.99 | Neeka the dog (see below) sitting happily next to a bone-shaped biscuit and a small bowl on a sunny porch or a trail side, looking at the treat hopefully. The main picture of the set. |
| `Art/tips/tip_4.png` | A book for the journey | $9.99 | An open travel book with a ribbon bookmark and a vintage compass resting on it, on a wooden outdoor table beside an alpine lake, soft natural light. No readable text on the pages (blurred lines or abstract drawings only). |

## Neeka, the dog (owner request)

The owner has a dog called Neeka, and the third tip is "a treat for Neeka". Make Neeka a small recurring character: the hero of `tip_3.png` (friendly and cute, not a caricature) and optionally a tiny cameo in the other three (a nose or tail in a corner of 2, asleep under a tree in 1, curled up on the seat in 4). Keep it the same dog in all pictures. The owner will tell the design agent the breed, fur colour and any marks (or give a description or reference photo); until then use a generic friendly mixed-breed dog with a warm tan coat. Do not use a real breed standard logo or a famous cartoon dog. No name or text in the image.

## Technical

- 1672 x 941 PNG masters in `Art/tips/` (same names as before), subject left, calm low-contrast painted details on the right as described above; keep a safe margin of about 5 percent at the edges.
- Keep the style and palette consistent across the four pictures (same light, same brush).
- No text, no numbers, no price, no currency symbols in the image.
- After delivery run `Scripts/optimize_art.py` (the developer extends it to include `Art/tips/`, since it currently handles `Art/places/` and `Art/generic/` only) and tell me which files are done. The developer then wires the pictures into the tip screen; until then the screen uses SF Symbols.
- Provenance: original illustrations generated for this project, same note as the rest of the collection in `docs/art-style.md`.

## Order and limit

If the daily limit is tight: do `tip_3` (Neeka) first, then `tip_1`, `tip_2`, `tip_4`. Stop when the limit is reached and report what is done.

---

## ROUND 3 (latest, replaces the format above): 2.5 : 1 strips, 2000 x 800

The tip cards in the app are LOW strips, about 2.5 : 1 (full phone width, about 130 pt tall; on small phones even lower). The 16:9 pictures were cropped top and bottom (ears, tops of objects cut off). Please REDRAW all four as **2000 x 800 px (2.5 : 1)** PNG, same names `Art/tips/tip_1.png` .. `tip_4.png`, same four scenes and the same dog (Neeka, the papillon-like dog from the current tip_3), same painterly style and lighting as the current set.

Composition rules:
- Subject on the LEFT, inside the middle ~50 percent of the height and the left ~55 percent of the width (apple + nuts on the flat rock; coffee cup beside a film camera; Neeka sitting with bone and bowl; open book with compass). Maintain believable everyday object sizes relative to the supporting rock or table; do not enlarge the apple, mug, book, compass or nuts to oversized still-life proportions. Nothing important touches the top or bottom edge; the whole subject (Neeka's ears and paws, the top of the apple, the mug handle, the book corners) must be fully inside the frame with a margin of at least 8 percent of the height.
- BOTTOM-RIGHT corner (right 35 percent, bottom 45 percent) calm and mid-dark: out-of-focus foliage, wood, shadow, soft cloth; no detail, no bright highlights, no white sky or white paper there, because the price and the tier name (white text) are laid over it. The right side may still carry scenery (trees, mountains, cabin wall) but keep it quiet and low-contrast.
- Top and bottom bands are plain atmosphere (sky, canopy, floor boards) so a further crop of up to 10 percent from top and bottom changes nothing.
- No text, no frames.

Neeka (tip_3): keep exactly the current look (papillon-like, white blaze and chest, red-brown ears with long fringe, fluffy tail), sitting on the left, full body in frame, the bone biscuit and the paw-print bowl to her right.
