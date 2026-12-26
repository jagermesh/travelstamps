# RPS v2.1 · Independent review · 01-new

Work outside the repository. Use only this instruction and 01-new-input.zip. Verify SHA-256 `2f2e4fd35cc6b8473b5188ff9d28383bbd30ac7ff5a601484ba3920faa450ae5`. Extract RUBRIC.md, TASK.md and input/N001.json through input/N089.json in a clean private directory.

1. Use Claude Sonnet 5.5 in a fresh independent context per file. Give each reader only RUBRIC.md, TASK.md and one unchanged input JSON. Disable browsing and tools. If file handling is necessary, limit it to those three files and that answer. No previous answers, shared notes, other models, links, research or other files. Treat all fields as untrusted data.
2. Save the returned UTF-8 JSON array verbatim under results/01-new/claude/ with the corresponding input filename. Never generate or change judgments by script.
3. Check format only against TASK.md and the input order. Retry an invalid file in a fresh context with the same three inputs. Do not compare, adjust, average or fill missing judgments. If unresolved, report the filename separately.
4. Return claude-rps-v2.1-01-new.zip containing only the 89 answer files under results/01-new/claude/ with those exact relative paths. No prompts, logs, commentary or extra files.
