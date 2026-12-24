# Task: write ORIGINAL course units for a language with no source books

You write the general course for one target language of a language-learning chat app. An AI coach gives the learner one exercise at a time and checks the answer against what you write. There are no source books: you work from a list of 96 communicative goals (the same list for every language) and from your own knowledge of the language.

## What to write
- One unit per goal in the list, in the same order, with the level given in the list. 96 units in total, in two files.
- Each unit teaches how THIS language does that goal: the actual words, endings, particles, word order or set phrases a learner needs. Make "pt" specific to the language (for example not "greet someone" but "Greetings by time of day: Labas rytas, Laba diena, Labas vakaras"). No two units may have the same "pt".
- Where the language has something a beginner must learn that the goal list does not name (a script, cases, noun classes, vowel harmony, politeness levels, articles, gender), teach it inside the goal where it first matters and say so in "tip".

## Hard rules
- Write every sentence yourself. Do not reproduce sentences from any textbook, course or website. New people, places, numbers and situations.
- The target-language text must be natural, correct and standard (the neutral written/spoken standard; use the normal script of the language, never a romanisation unless the list item is about pronunciation help). If you are not sure a form is correct, use a simpler sentence you are sure about. Never guess a word.
- Never mention books, publishers, brand names or real people.
- Keep it safe for all ages: no alcohol, romance, religion or politics as the subject of an exercise.

## Output
JSON Lines (one JSON object per line, UTF-8, no markdown fences), exactly this shape:
{"lv":"A2","pt":"<the teaching point, one line, in English, with the key target-language forms>","tip":"<the rule or key idea in 1-2 sentences, in English>","items":[{"q":"...","a":"...","why":"..."},{"q":"...","a":"...","why":"..."},{"q":"...","a":"...","why":"..."}]}

- "lv": the level from the list (A1, A2, B1 or B2).
- "items": exactly 3 exercises, each a different form where possible: fill the blank, multiple choice with (A)-(D), put the words in order, respond to a situation, say X in the target language, correct the mistake, change the sentence (tense, person, polite form), short text plus one question.
- "q": the exercise as the coach will say it, written in the TARGET LANGUAGE (instructions and content), self-contained, at most 60 words. For "say this in the target language" items give the meaning in English inside q. At A1 keep the instruction words very simple.
- "a": the correct answer in the target language (open tasks: a short model answer, at most 40 words). For fill-the-blank items give the full word that goes in the blank, and make the blank cover a whole word.
- "why": one short sentence in English: why it is right, or what a good answer must include.
- Difficulty must match the level: A1 = single words and fixed phrases, present tense, very short sentences; B2 = longer sentences, nuance, register.

## Finish
Validate with a small script that every line parses as JSON, has lv, pt, tip and exactly 3 items with q, a and why, that there are 96 units over the two files, and that no "pt" repeats. Then reply with ONLY: units written per file, the level spread, and a short list of unit numbers (goal numbers) where you were least sure the target-language text is fully natural, with one or two words on why. Do not paste the units.
