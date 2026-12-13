# Trailstamp art style ("ranger-station print")

Everything visual is **ours**: drawn in code (SwiftUI `Canvas` / `Shape`) or as our own vector/PNG assets. Never trace, recolor or imitate a specific copyrighted illustration: not National Park Passport stickers, NPS arrowhead or park logos, WPA poster originals, UNESCO emblem, or any park authority's branding. We use generic visual grammar (mountain, pine, wave, dome) in our own shapes.

## Mood
Bright travel-sticker: clean, saturated and playful. Flat shapes, no gradients inside artwork, white die-cut borders, a calm cool canvas. No browns, tans or beige anywhere. (The only gradient allowed is the Dashboard hero card, ocean to violet.)

## Palette (tokens in `Theme.swift`; never hard-code hex elsewhere)
| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `canvas` | #F4F7FB | #0E1726 | app background |
| `surface` | #FFFFFF | #17233A | cards, rows |
| `ink` | #14213D | #EAF0FA | text, outlines |
| `slate` | #52627A | #A9B7CC | secondary text (>= 4.5:1 on canvas and surface) |
| `forest` | #12A672 | #2BD18F | National, trees |
| `ocean` | #1E90F0 | #4BA8FF | Nature & Protected, water, sky, app tint |
| `violet` | #7C5CFF | #9B82FF | Regional |
| `coral` | #FF5D73 | #FF7A8C | Landmarks |
| `sun` | #FFC22E | #FFD04D | highlights |
| `mint` | #5FE0B7 | #5FE0B7 | sky/ground accent |
| `navy` | #1B2B55 | #9DB4F0 | deep shapes, stamp ink |
| `fog` | #9FB3D1 | #6F86AD | distant shapes in stickers |
| `coralText` | #CC2F49 | #FF8A9A | small coral text (>= 4.5:1) |
| `snow`, `dieCut` | #FFFFFF | #FFFFFF | snow caps, highlights and the die-cut border; fixed in dark mode |
| `heroStart`/`heroEnd` | #1B7FDD / #6A4BF0 | same | Dashboard hero gradient (white text on top; fixed) |
| `onBright` | #14213D | #14213D | text on bright cards (fixed) |

Group colors: National = forest, Regional = violet, Nature & Protected = ocean, Landmarks = coral. A sticker uses **at most 5** palette colors plus `snow` and the white die-cut border.

Stamp inks: Core `StampInk` cases keep their legacy names (`rust`, `pine`, `plum`, `sky`, `ink`) and map to `coral`, `forest`, `violet`, `ocean`, `navy` in `Theme`.

## Cards
`PlaceCard` (grid) and the Place detail hero are the same object at two sizes (`PlaceArtwork`): a wide scene (biome kit, ~4:3 on cards, edge to edge ~280 pt on detail), the real stamp on the artwork bottom-right for visited places, and a dashed group-colored outline plus a "Not yet" tag otherwise. Dashboard, Search and group screens all use `PlaceGrid`.

## Stickers
- Die-cut look: shape silhouette + 3 pt white border + soft shadow (y 1, blur 2, 15% ink). Shapes: circle, rounded square, shield, arch-top, arrowhead-free "pennant". (No NPS arrowhead.)
- Scene in 3-5 flat layers: sky band, far ridge, mid shapes, foreground, one accent (sun/moon/bird). Biome kits: `mountain`, `forest`, `desert`, `canyon`, `coast`, `lake`, `glacier`, `volcano`, `wetland`, `plains`, `cave`, `historic`, `city`, `monument`. Variation comes from the place ID seed (layer offsets, accent position, palette pairing from the group colors), so one kit yields many distinct but related stickers.
- No text inside stickers. Outline: none on shapes except the border; contrast comes from value steps.
- Not collected (silhouette): same shape filled with the group color at 12% opacity, a dashed outline in the group color and the biome glyph in the group color.
- Iconic places later get hand-authored stickers in the same grammar (same border, same layer count, same palette), registered by place ID.

## Stamps
- Ink-stamp look: one ink color per stamp (legacy names `rust`, `pine`, `plum`, `sky`, `ink`), opacity 0.85, rotation within +/-6 degrees chosen by `stampSeed`, a grain mask that knocks out ~6% of the ink, edges slightly irregular.
- Templates (shape): double-ring circle, rounded rectangle with notched corners, oval, octagon, scalloped postal cancel, ticket (rectangle with side notches). The template is chosen by `stampSeed`.
- Content: place name (arc text on round templates, two lines max on others), small biome glyph, date (or "visited" when the date is unknown), country code, and the user's optional inscription as a short hand-lettered line (script-like font, <= 24 chars).
- Typography: stamp text uses the system serif (New York) bold caps with wide tracking; UI uses SF Rounded. Dynamic Type applies to UI, not to the stamp artwork (the stamp scales as an image).

## Icon and empty states
App icon: a coral double-ring stamp on white with an ocean sky, a forest pine, a sun and a mint ground line, drawn by `Scripts/generate_project.py`. Empty states use one large unfilled sticker silhouette and one line of copy.

## Accessibility
Every sticker and stamp has an accessibility label ("Yosemite National Park, visited June 2024"). Do not rely on color alone for visited state (check mark + filled vs outlined). Contrast of `ink` on `canvas` >= 7:1.
