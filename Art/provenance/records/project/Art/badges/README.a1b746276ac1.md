# Badge artwork kits

Four selectable visual styles for the Roampass awards. The three illustrated kits use original artwork created for Roampass. Each contains the same 32 named medallion faces, so the UI can select a style independently of the award. The current Classic style remains available through the existing SwiftUI renderers.

| Settings ID | English label | Artwork source |
| --- | --- | --- |
| classic | Classic | `MedalArt`, `CompletionSeal`, `OutlineMedal` |
| enamel | Enamel | `Art/badges/enamel/<key>.png` |
| postcard | Postcard | `Art/badges/postcard/<key>.png` |
| fieldpatch | Field Patch | `Art/badges/fieldpatch/<key>.png` |

The source PNGs are 540 × 540 pixels, RGBA with transparent corners, with their opaque silhouette centered within 1 pixel of the canvas midpoint. The artwork has a fixed palette for light and dark appearance. The badge runtime pipeline in `Scripts/optimize_art.py` bundles the faces locally as alpha-preserving HEIC in `Roampass/Resources/BadgeArt/<style>/<key>.heic`, with the registry copy. The folder is separate from place illustrations and their generic registry. `styles.json` provides the exact file inventory and hashes. `collection-preview.png` compares the visited and unvisited blank collection faces. Original generation records and source images are archived under `Art/provenance/`.

## Integration

This is the art hand-off. The existing Settings selector uses the four choices with Classic as the default. `EnvironmentValues.badgeStyle` supplies the choice to badge renderers. All four choices are currently available to everyone.

Reuse the existing award model, threshold rules, titles, accessibility labels and earned/locked state. A change of artwork style does not alter an award ID, visits, achievements or iCloud data. Use the same renderer for the Awards grid, archived awards, award detail sheet, completion seals, collection grids and the social sharing cards. The current code entry points are:

- `Roampass/UI/AwardsView.swift` — `MedalArt`, `MedalCell`, `AwardDetailSheet`, `Award.level`, `Award.interestParts`.
- `Roampass/UI/CompletionSeal.swift` — the shared gold completion medal, including collection headers.
- `Roampass/UI/OutlineArt.swift` — `OutlineMedal` and `OutlineFigure`. `StyledOutlineMedal` in `Roampass/UI/BadgeStyleArt.swift` owns illustrated collection faces. Extend it to choose `collectionBaseLocked` for unvisited items with the existing `BadgeFaces` lookup and fallback. Draw the outline above the face at 58% diameter; use a subdued fixed dark stroke and fill on all three new light faces. The locked face already has a fine material edge, so it needs no additional rim or dashed outline. Preserve the existing geometry and tiny/missing shape handling.
- `Roampass/UI/ShareCardArt.swift` — `ShareMedalView` and `ShareSymbolMedal`. Resolve the same face using the existing award ID and level. Carry the threshold target through to the share renderer or recover it from the validated numeric award ID so the same plaque appears in the exported card.
- Keep the compact award notice art as specified in `docs/art-style.md`. Matching illustrated journey rank emblems are provided separately in `Art/ranks/`; see `Art/ranks/README.md` for the shared style selection and level mapping.

## Face selection

Check `isCompletion` first. The illustrated styles use `completion` for earned completion medals and a subdued neutral rendition of the same face for locked completion medals. Then select a face using these rules:

| Award series | Asset key |
| --- | --- |
| `places` | `places` |
| `checkIns` | `checkins` |
| `countries` | `countries` |
| `continents` | `continents` |
| `curiosity` | `curiosity` |
| `supporter` | `supporter` |
| `interest` | `award.interestParts?.interest.rawValue` |
| `firsts` | ID suffix after the first dot, with `worldHeritage` mapped to `unesco` |
| `collection` | `collectionBase` when earned, `collectionBaseLocked` when unvisited, with the existing shape overlaid |

The keys for each interest and first-place group match the existing enum values. `regionalCities` currently has no award series. Both collection base variants have blank centres to accommodate the existing outline geometry. The quieter `collectionBaseLocked` is a dedicated unvisited face with a neutral light centre and a fine muted rim in the corresponding material. Draw a restrained dark-neutral outline over it in both appearances, preserving adequate contrast and tiny-shape marker readability. Draw the country, state or territory using `OutlineFigure`, preserving the collection tint identity, tiny-island marker and missing-outline logic. Keep the contour at about 58% of the medal diameter. For earned faces, the Enamel and Postcard bases have light ivory centres, so use a strong dark series hue in both app appearances. The earned Field Patch base has a medium slate blue-grey centre, so use a light cream or pale series hue in both appearances. All three locked faces have light centres. Adjust fill and stroke opacity for sufficient contrast on the fixed artwork, including the locked and tiny-island markers. The Classic renderer retains its existing appearance-dependent palette. Use the gold completion face for completed collections.

If an asset is missing, fall back to the corresponding native Classic renderer.

## Thresholds and visual progression

`level-preview.png` shows the three actual illustrated faces with example programmatic rims and numeric plaques.

Each series keeps its distinctive central motif at every level. Render a precise numeric threshold and the progressively heavier rim in code, on top of its selected face. The PNGs contain no threshold text. This keeps future catalog and award threshold changes independent of artwork generation.

For the illustrated styles, reserve a narrow annulus around the edge of the medal face for the additional rim. Use the existing series tint and preserve the material of each kit: enamel metal edging, printed postcard border, embroidered patch stitching. Increase the rim weight with the existing `Award.level` ordinal. Scale strokes, spacing and the label proportional to the requested medal size.

| Ordinal | Additional rim |
| --- | --- |
| 1–2 | Narrow single rim |
| 3–4 | Double rim |
| 5–6 | Strong outer rim and fine inner rim |
| 7–9 | Substantial double rim with four small accents |
| Completion | Gold compass seal |

For numeric series (`places`, `checkIns`, `countries`, `interest`), display the exact threshold from `award.progress.target` in a short bottom plaque. Use legible, bold, tabular digits against a contrasting calm background. At a nominal 56 pt medal, allow about 9–11 pt for the label and enough width for four digits. At 180 pt, scale the same composition. Preserve the full medal silhouette and avoid covering the central motif. The plaque has no word or unit because the regular award title already identifies the series.

For example, the places series contains 1, 5, 10, 25, 50, 100, 250, 500 and 1000. Use the model's actual thresholds for each individual series:

- Places: 1, 5, 10, 25, 50, 100, 250, 500, 1000.
- Check-ins: 1, 5, 10, 25, 50, 100.
- Countries: 3, 5, 10, 25, 50, 100, 200, subject to the catalog total.
- Interests: 1, 5, 10, 25, 50, 100, 200, subject to the available total.

The gold completion medal remains a special award determined by the existing `isCompletion` flag. It uses the same compass motif for all completion series, without a number. A maximum numeric threshold is still a numeric badge unless the model declares it a completion. Equal-level first-place, individual continent, supporter and collection-item awards use their own motifs or map shapes without a numerical plaque.

Locked awards show the same recognizable motif in a muted neutral rendition, a dashed outline and the target number if applicable. For unvisited collection items use `collectionBaseLocked` with a faint solid geographic outline, in the selected material. Check legibility at the smallest size in light and dark appearance and in the detail and share layouts. Artwork is decorative; preserve the existing award accessibility text.
