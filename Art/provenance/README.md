# Roampass artwork provenance archive

This archive preserves locally available evidence for the artwork commissioned for Roampass. It is project documentation and archival material. The app's artwork optimizer reads `Art/places`, `Art/generic` and `Art/tips`; it does not read this directory.

## Contents

- `assets.jsonl` — inventory of project artwork masters, including SHA-256, byte size, PNG dimensions, presence of a C2PA chunk and an OpenAI marker, exact generation-output matches and links to recovered records.
- `originals.jsonl` — inventory of available original generated PNGs and identifiable intermediate sources, with their SHA-256, original path and a durable project path for the preserved bytes.
- `originals/` — original image bytes for distinct source hashes that do not already exist byte-for-byte in a project master. These include resized inputs, alternate and rejected generations. They are archival evidence and do not indicate approval for use in the app.
- `records/` — unmodified snapshots of the project artwork briefs and plans, available temporary generation logs, manifests, source mappings, and art-specific scripts. Original paths and record hashes are listed in `record-files.jsonl`.
- `generation-records.jsonl` — searchable index of the available structured records, with the recorded prompt, revision instructions, source paths and hashes when available, JSON pointer in the archived record, and links to project masters.
- `recovered-sources.json` — exact reproduction of masters whose original source mapping was recovered through image comparison and a verified one-pixel resize.
- `recorded-source-replays.json` — attempts to reproduce recorded source-to-master transformations; unsuccessful attempts are explicitly retained.
- `missing-prompt-records.jsonl` — place/generic masters for which an exact prompt record was not recovered; their source evidence is retained.
- `summary.json` — coverage counts and the current set of place/generic masters for which source records were not recovered.

- `records/analyze-2026-12-21/generation.jsonl` — generation records for the worldwide editorial audit artwork queue, with exact prompts, source paths, SHA-256 for source/master, and transformations. See `support/analyze/art-production.json` and `art-progress.csv` for the production queue.

## Reading the evidence

The SHA-256 in `assets.jsonl` is calculated from the actual project file. `identical_generation_outputs` identifies original generation files with exactly the same SHA-256. In a `generation-records.jsonl` entry, `hash_matches_record` and `byte_identical_source` indicate verification of a corresponding file hash; `asset_name_only` indicates a historical record associated by name or ID. A prompt in an art plan may be an intended prompt. The raw record provides its actual context, including generation, QC, revision or rejection status where recorded.

A C2PA chunk and OpenAI marker found in the PNG are evidence that provenance metadata is present. This inventory does not itself validate the signature or establish the commissioning account, and it does not detect SynthID. Validate an original with [OpenAI Verify](https://openai.com/verify) if external proof is needed. The archive contains recovered records, not a claim that every historical tool invocation or prompt is available. A missing record is left as missing. A matching SHA-256 establishes byte identity; a changed master retains its own separate hash.

For future artwork, retain the exact prompt and tool output path, the source and master SHA-256, and any transformation or revision details in a project-local generation record. Preserve the source PNG bytes before changing dimensions or encoding. Archive unused source variants separately from app assets. Keep the archive under version control or another durable backup together with the original PNG masters. Do not modify or remove provenance metadata intentionally; the app's generated HEIC copies may lose metadata through conversion, so the print masters and source archive remain the evidence.

Artwork rights and licensing are documented in `docs/art-style.md`. Provenance establishes the recorded origins and processing history of artwork. Rights in depicted third-party objects and the terms applicable to the generated work are separate questions.
