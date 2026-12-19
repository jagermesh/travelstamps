# Traveler rank artwork

Three original illustrated sets accompany the Classic SwiftUI rank emblems. The style IDs match the badge art kits in `Art/badges/`, allowing the same appearance preference to select a consistent material for both awards and ranks.

| Settings ID | English label | Artwork source |
| --- | --- | --- |
| classic | Classic | Existing native `RankEmblem` |
| enamel | Enamel | `Art/ranks/enamel/rank_<NN>.png` |
| postcard | Postcard | `Art/ranks/postcard/rank_<NN>.png` |
| fieldpatch | Field Patch | `Art/ranks/fieldpatch/rank_<NN>.png` |

Each illustrated set contains seven square 540 × 540 pixel RGBA PNGs with transparent corners, fixed colors, and a softly rounded pointy-top hexagonal silhouette. Ranks retain their distinct trail-marker shape, compared with the round award badges. The motifs and rim progression are built into the artwork. Gold accents are reserved for Legend.

| Level | English name | File | Motif |
| --- | --- | --- | --- |
| 1 | Beginner | `rank_01.png` | One footprint |
| 2 | Wanderer | `rank_02.png` | Two footprints |
| 3 | Explorer | `rank_03.png` | Compass needle and ring |
| 4 | Traveler | `rank_04.png` | Compass rose |
| 5 | Pathfinder | `rank_05.png` | Waypoint pin and laurels |
| 6 | Globetrotter | `rank_06.png` | Globe with tilted orbit |
| 7 | Legend | `rank_07.png` | Globe with tilted orbit and three gold stars |

`styles.json` records the exact paths and hashes. `rank-preview.png` shows the actual assets by level and style. Original generation prompts and outputs are archived under `Art/provenance/`.

## Integration

Bundle the artwork locally, for example under `RankArt/<style>/rank_<NN>.png`, or extend the existing alpha-preserving badge HEIC optimization pipeline for rank assets. Reuse the existing Classic/Enamel/Postcard/Field Patch Settings preference and `EnvironmentValues.badgeStyle` from `Roampass/UI/BadgeStyleArt.swift`, defaulting to Classic. The same selection should apply to every rendering of the rank. Select the image by `TravelerLevel.index`, or the clamped integer level already accepted by `RankEmblem`. A missing image falls back to the existing native emblem.

The artwork includes each motif and finished rim, ready to display directly. Keep the original square aspect ratio and alpha channel, without template tinting. Render it with the same frame as the existing hexagon. The rank name, points and current-level marker remain separate UI text. Use the current rank calculation and thresholds unmodified.

All consumers already use the shared `RankEmblem` view in `Roampass/UI/RankEmblemArt.swift`:

- `DashboardView` uses a compact emblem (28 pt).
- `RankLevelsSheet` uses 56 pt and retains the current-level highlight and points descriptions.
- `MarkMoment` displays the new rank emblem in the notice at 40 pt scaled with Dynamic Type.
- `ShareCardRankView` in `ShareCardArt.swift` uses 400 px on feed cards or 500 px in stories. The share renderer uses scale 1; the 540 px source is sufficient for these layouts. The share renderer already receives `.environment(\.badgeStyle, badgeStyle)` in `ShareScreen.swift`; the updated `RankEmblem` should read this environment as well.

Preserve the caller-provided accessibility label and the existing hidden/decorative behavior. The fixed artwork palette works on both light and dark backgrounds. Verify readability at 28 and 56 pt alongside the larger share formats.

This is an art hand-off. The programmer can extend the existing badge Settings selector and shared rank renderer to use these assets. All four styles are currently intended to be available to everyone.
