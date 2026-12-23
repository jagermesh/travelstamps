# Artwork from the world catalog review

Original production run, before the subsequent rights review: **749 original illustrations** (669 existing catalog places and 80 recommended new places), all at 1672 × 941 PNG. On 2026-12-22, 28 of the original draft illustrations were linked to confirmed catalog IDs and relocated byte-identically. The rating ≥ 7.5 artwork round linked two additional confirmed candidates: Copper Canyon (wd:Q674485) and Samburu National Reserve (wd:Q1817380). Now 699 named illustrations from this production round are stored in `Art/places`, and 28 proposed-place illustrations remain staged under `new-place-art/` awaiting confirmed IDs. On 2026-12-22, 22 unassigned drafts with external context links (21 in production records and Chapelco in review notes) moved unchanged into [rights review](../../Art/rights-review/blocked-drafts-20261222/). Their status is `blocked_rights_review`. Do not use or promote them. The prior visual checks do not establish reuse rights. See the [move log](../../Art/provenance/license-audit-20261222/blocked-moves.jsonl).

Four of the relocated candidate masters received new, text-only illustrations during the 2026-12-22 rights review. See the [replacement records](../../Art/provenance/records/license-2026-12-22/generation.jsonl) and the current queue for review status. The original verification results below apply to the original hashes only. The [current audit](../../Art/provenance/license-audit-20261222/README.md) accounts for moves and replacements.

| Original result and draft disposition | Count |
|---|---:|
| Finished existing places | 669 |
| Finished new-place drafts | 80 |
| Drafts linked to confirmed catalog IDs | 30 |
| Staged drafts awaiting confirmed catalog IDs | 28 |
| Blocked drafts outside staging | 22 |
| Independently reviewed final assets | 749 |
| Unique validated PNG hashes | 749 |
| Recorded installed generation/revision events | 792 |
| Revision events | 43 |
| Final verification errors | 0 |

- [art-progress.csv](art-progress.csv) — final statuses, filename, review and SHA-256 for every place.
- [art-production.json](art-production.json) — exact final prompts, source, destination and state.
- [new-place-art/manifest.csv](new-place-art/manifest.csv) — the 80 original draft records, including assigned stable IDs and current locations.
- [Relocation records](../../Art/provenance/records/analyze-2026-12-21/relocations.jsonl) — unchanged master hashes, old and new paths, confirmed catalog identities.
- [Generation records](../../Art/provenance/records/analyze-2026-12-21/generation.jsonl) and [visual-review records](../../Art/provenance/records/analyze-2026-12-21/visual-review.jsonl) — original source and master hashes, provenance and review evidence. Revisions and unselected source images are preserved in the archive.
- [Technical verification summary](../../Art/provenance/records/analyze-2026-12-21/summary.json).

At the original production check, all 749 original sources contain an OpenAI provenance marker. The original final PNGs decode, have correct dimensions and unique hashes and match the recorded prompt and source/master evidence. The total master size is 2.16 GB on disk before app compression. The existing catalog has not been edited for the illustration task.

## Historical application bundle verification

The previous HEIC packaging gap has been resolved for all 669 original named illustrations. The 28 newly linked PNG masters passed the same provenance verification as the remaining 721 images, with zero errors. Their HEIC copies are pending. On 2026-12-22, a conversion with the existing `Scripts/optimize_art.py` codec and parameters (1280 px, quality 75) again returned `sips` error 13. The developer can regenerate those 28 copies with the normal art optimizer once the encoder is available.

Owner decision 2026-12-22: HEIC conversion for these 28 linked masters is left to the developer.

The two additional linked masters were relocated byte-identically on 2026-12-22. HEIC conversion for them also remains with the developer.
