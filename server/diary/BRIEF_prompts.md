# Task: write a bank of writing prompts for a foreign-language diary app

Learners write a short piece every day in the language they are learning (any of 50+ languages), and the app corrects it. You write the PROMPTS. They are language-neutral: written in plain English, later translated into the learner's own language, and usable for any target language. So never refer to a specific target language, its grammar terms, its country or its culture.

## Output
Four JSON Lines files, one per level, in /Users/talkverse/chatlish-data/diary/ : prompts_A1.jsonl, prompts_A2.jsonl, prompts_B1.jsonl, prompts_B2.jsonl. 85 prompts per file (340 in total). One JSON object per line, no markdown fences:
{"lv":"A2","tp":"food","kind":"diary","title":"<3-6 words>","prompt":"<what to write about, one or two sentences, addressed to the learner as 'you'>","ask":["<guiding question>","<guiding question>","<guiding question>"],"fn":["narrate"],"wk":["tense","connectors"],"len":[40,70],"vis":0}

- "lv": the file's level.
- "tp": exactly one topic code from: daily, family, people, home, work, school, shopping, transport, time, weather, feelings, services, sports, outdoor, travel, food, music, movies, books, art, photo, games, anime, tech, science, business, education, health, fashion, animals, dance, history, social, cars. Within each file use EVERY topic at least twice and no topic more than four times.
- "kind": one of diary (about today / this week), memory (a past event), plan (future), describe (a person, place, thing), opinion (what you think and why), message (a short message or email to someone, say to whom), story (made-up or retold), howto (explain how to do something), compare (two things), review (something you watched, read, ate, used), letter (longer, to a named kind of person; B1-B2 only). Mix the kinds: at least 6 different kinds per file, and no kind more than 30% of a file. A1 uses mostly diary, describe, message, plan.
- "prompt": concrete and personal, something anyone anywhere can answer from their own life. Not exam-like. Never needs special knowledge.
- "ask": exactly 3 short guiding questions that give the learner something to say, from easy to harder.
- "fn": 1-2 language functions the piece naturally needs, from: greet, introduce, ask_info, request, offer_invite, opinion, agree_disagree, describe, narrate, plan, compare, explain, apologize_complain, thank_praise, instruct, transact, hypothesize, present.
- "wk": 1-3 grammar/vocabulary areas the piece naturally exercises, from: tense, aspect, agreement, articles, case_particles, prepositions, word_order, conjugation, negation, questions, pronouns, numbers_counters, comparison, conditionals, modality, passive_causative, connectors, clauses, reported_speech, register, vocab_choice, collocation, idiom, spelling_script, pronunciation. Choose what writing this piece really forces (a memory forces tense; a comparison forces comparison; a message to a boss forces register).
- "len": recommended length in words [min, max]. A1 15-40, A2 30-70, B1 60-120, B2 100-180 (stay inside the band; vary).
- "vis": 1 if the prompt would be easier with a photo the learner picks (describe a photo, a meal, a place), else 0.

## Rules
- Level fit: A1 = very simple facts about me, my day, my things, in the present; A2 = past and future events, likes, simple reasons; B1 = experiences, opinions with reasons, problems and advice, hopes; B2 = arguments, hypotheticals, nuance, abstract topics made personal.
- All ages, all cultures: no alcohol, romance or dating, religion, politics, money problems, illness of family members, death, body image. Nothing that pushes the learner to reveal private data (address, employer name, health conditions).
- Every title must be different across all four files. No two prompts may ask the same thing with different words. The same topic at different levels should go deeper, not repeat.
- Write them yourself; do not reproduce prompt lists from books or sites.

## Finish
Validate with a small script kept in /Users/talkverse/chatlish-data/diary/_work/ : every line parses, all keys present, codes are from the lists, 85 lines per file, topic and kind counts follow the rules, titles unique, len inside the band. Reply with ONLY: prompts per file, the kind spread per file, and anything worth knowing in one or two lines.
