# Task: write ORIGINAL course units for a language-learning app coach

You are given a sample file of excerpts ("chunks") from study books we own. Your job is to turn what those excerpts TEACH into our own, freshly written course units. The output is used by an AI coach in a chat app: the coach gives the learner one exercise at a time and checks the answer.

## Hard rules (copyright)
- Use the excerpts only to learn WHAT is taught: grammar points, vocabulary sets, sentence patterns, exam question types, typical mistakes, useful situations.
- Write every sentence yourself. Do NOT copy, translate, or closely paraphrase any sentence, dialogue, example, question, answer choice set, or explanation from the excerpts. New people, new places, new numbers, new situations. If an excerpt has a problem "A ___ B", do not write the same problem with words swapped; write a different problem that tests the same point.
- Single words and short fixed expressions of the language itself (e.g. a greeting, a grammar particle, a common collocation) are fine to teach; they belong to the language.
- Never mention book titles, publishers, authors, brand names, page numbers, or "the book".
- Ignore excerpts that are tables of contents, garbled OCR, ads, or in a different target language than yours.

## Output
Write a JSON Lines file (one JSON object per line, UTF-8, no markdown fences) with exactly this shape per line:
{"lv":"A2","pt":"<the teaching point, one line, in English>","tip":"<the rule or key idea in 1-2 sentences, in English, your own words>","items":[{"q":"...","a":"...","why":"..."},{"q":"...","a":"...","why":"..."},{"q":"...","a":"...","why":"..."}]}

- "lv": CEFR level A1, A2, B1 or B2 that fits the point.
- "items": exactly 3 exercises per unit, each different in form where possible (fill the blank, multiple choice with (A)-(D), put words in order, respond to a situation, say X in the target language, correct the mistake, short text + one question). 
- "q": the exercise as the coach will say it, written in the TARGET LANGUAGE (instructions and content both), self-contained, at most 60 words. For "say this in the target language" items you may give the meaning in English inside q.
- "a": the correct answer (for open speaking tasks: a short model answer, at most 40 words), in the target language.
- "why": one short sentence in English explaining why, or what a good answer must include.
- The target-language text must be natural and correct. Use the normal script of the language. If you are not sure a form is correct, choose a point you are sure about instead.
- Cover the breadth of the sample: aim for the number of units given below, on DIFFERENT points, ordered from easier to harder. Do not write two units on the same point.
- For exam coaches, the exercises should look like that exam's task types (but be entirely new).

## Finish
Validate that every line parses as JSON and has 3 items. Then reply with ONLY: the number of units written, the level spread, and any excerpts-related problem worth knowing (one or two lines). Do not paste the units in your reply.
