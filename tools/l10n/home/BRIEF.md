# Chatlish homepage translation

Chatlish is a language-learning app (chat with AI friends and AI coaches in the language you are learning). Translate the marketing homepage.

Input: `tools/l10n/home/en.json` = `{"title", "description", "blocks": [119 strings]}`. Each block is a small HTML fragment (may contain tags like `<br>`, `<i>`, `<b>`, `<a href=…>`, entities like `&amp;`).

For EACH target language in your task, write `tools/l10n/home/<code>.json` with the same shape: `title`, `description`, and `blocks` — an array of exactly 119 strings in the same order.

Rules
- Natural marketing copy a native speaker would write; concise; not word-for-word. Headlines should read well.
- Keep every HTML tag and attribute exactly; translate only the text between tags. Keep entities valid.
- Keep unchanged: Chatlish, chatlish+, AI, A1–B2, exam names (OPIc, TOEIC, TOEFL, IELTS, JLPT, HSK), numbers (55+, 1,800+, 41), iOS, Android, URLs.
- "AI friend" = AI chat partner character, "coach" = AI teacher character.
- Then verify: `python3 tools/l10n/home/check.py <code>` (run from `~/talkverse-m/app`) must print OK for each language. Write files with a script. Touch no other files. Report in 2 lines.
