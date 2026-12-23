# RPS 01R-11 · Additional pass only

Use only this instruction and 01R-11-input.zip in a fresh folder outside the repository. Check archive SHA-256 0c741b950bc8802e4e547f8593e63538885cebd8a438c298c02f2fa32413cd95. Leave all prior jobs and files intact. No previous ratings, project files, other archives or browsing.

Run three fresh independent Claude Sonnet 5.5 contexts, one per packet. Give each only the included RUBRIC.md, TASK.md and its single input JSON inline, with the instruction "Use only the inline material. Return JSON only." Prefer tools disabled. If necessary, limit file operations to those three inputs and that packet's output. Do not generate, alter or repair judgments with code.

Save raw JSON arrays under results/01R-11/claude/. Check H01.json (4 IDs, 17 paths), H02.json (4 IDs, 14 paths), H03.json (3 IDs, 12 paths), total 11 unique IDs and 43 paths. Validate exact order and fields, no duplicate keys, score and confidence per rubric, note 1–24 English words. Unknown answers count. Retry only invalid packets in a clean context with original materials and keep invalid attempts separately.

Return claude-rps-v2.1-01R-11.zip containing only these three files with the directory structure above. Report settings, retries, usage and deviations separately. Stop. No comparisons or edits to catalog or app.
