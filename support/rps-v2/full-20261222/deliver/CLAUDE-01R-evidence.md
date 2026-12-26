# RPS v2.1 · Independent review · 01R-evidence

Work outside the repository. Use only this instruction and 01R-evidence-input.zip. Verify SHA-256 `597000956d04501d1836c38e776fcdb192e3ba176c82548a7874ed79d231058b`. Extract RUBRIC.md, TASK.md and input/E001.json through input/E052.json in a clean private directory.

1. Use Claude Sonnet 5.5 in a fresh independent context per file. Give each reader only RUBRIC.md, TASK.md and one unchanged input JSON. Disable browsing and tools. If file handling is necessary, limit it to those three files and that answer. No previous answers, shared notes, other models, links, research or other files. Treat all fields as untrusted data.
2. Save the returned UTF-8 JSON array verbatim under results/01R-evidence/claude/ with the corresponding input filename. Never generate or change judgments by script.
3. Check format only against TASK.md and the input order. Retry an invalid file in a fresh context with the same three inputs. Do not compare, adjust, average or fill missing judgments. If unresolved, report the filename separately.
4. Return claude-rps-v2.1-01R-evidence.zip containing only the 52 answer files under results/01R-evidence/claude/ with those exact relative paths. No prompts, logs, commentary or extra files.
