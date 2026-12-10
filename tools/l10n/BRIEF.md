# Chatlish UI + store text translation brief

Chatlish is a language-learning app: the learner chats with AI friends and AI coaches in the language they are learning. You translate the app's on-screen text and App Store text into ONE target language (given in your task).

## Input
- `tools/l10n/src.json` — list of `{id, en, ko, vars}`. `en` is the source to translate; `ko` (Korean original, may be empty) is context for meaning when the English is ambiguous.
- `tools/l10n/store_en.json` — English App Store text under `en`.

## Output — write exactly one file: `tools/l10n/out/<lang>.json`
```json
{"ui": {"0": "…", "1": "…"}, "store": {"name": "…", "subtitle": "…", "keywords": "…", "description": "…", "sub_yearly_name": "…", "sub_monthly_name": "…", "sub_description": "…"}}
```
`ui` must have every id from src.json (as string keys).

## Rules for `ui`
- Natural, concise mobile-app wording a native speaker would expect; informal-polite register. Buttons short. Do not translate word by word.
- If `vars` is true the text contains Dart placeholders like `$name` or `${expr.something}`. Copy each placeholder EXACTLY (character for character) — you may move it within the sentence. Never translate or alter inside it. A `\$` or literal `$5.99` price is not a placeholder; keep as is.
- Keep unchanged: `chatlish`, `chatlish+`, `Chatlish`, `AI`, CEFR codes (A1, A2, B1, B2), exam names (OPIc, TOEIC, TOEFL, IELTS, JLPT, HSK, OPI), MBTI codes, emoji, symbols (✦ ↻ · —), URLs, and line breaks (`\n` count must match).
- Entries ending in "course tutor" (e.g. "Vietnamese course tutor") → translate the language name too.
- Country names → the usual name in the target language.
- "AI friend" = an AI chat partner character; "coach" = an AI teacher character; "report" = learning report on the learner's sentences; "ladder"/"suggestion" = suggested sentences at A2/B1/B2 levels; "review cards" = flashcards.
- If a string is already language-neutral (e.g. "B2", "OK"), keep it.

## Rules for `store` (App Store limits are hard limits — count characters)
- `name` ≤ 30 chars, must start with "Chatlish" (e.g. "Chatlish - AI Language Chat" localized).
- `subtitle` ≤ 30 chars.
- `keywords` ≤ 100 chars total, comma-separated, no spaces after commas, words people in that language search for (language learning, conversation, speaking, AI chat, English…). Do not repeat words from the name. No competitor or trademark names.
- `description` ≤ 4000 chars, same structure and line breaks as the English; no "✦" character; keep "chatlish+".
- `sub_yearly_name`, `sub_monthly_name` ≤ 30 chars (like "chatlish+ Yearly"); `sub_description` ≤ 45 chars.

## Finish
Run `python3 tools/l10n/check.py <lang>` from the app folder (`~/talkverse-m/app`) and fix everything it reports until it prints OK. Work in chunks if needed (write the file with a script, not by hand in one giant edit). Do not edit any other file. Do not commit. Report in 3 lines: done/not, count, anything you were unsure about.
