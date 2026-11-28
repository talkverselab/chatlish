"""챗리쉬 자체 커리큘럼(2026-11-27). 코치가 문제를 낼 때 쓰는 학습 항목 목록이다.

여기 적힌 것은 우리가 직접 쓴 항목 이름(무엇을 연습하는가)뿐이고, 어떤 책이나 실제 시험 문항에서 옮긴 문장은 없다.
문제 문장은 대화할 때 모델이 그때그때 새로 만든다. 줄 형식 = "수준: 연습 항목".
"""

# 모든 언어의 코스 튜터가 같이 쓰는 기능 중심 항목(언어에 상관없는 말하기 기능 → 그 언어의 문장은 모델이 만든다).
COMMON = """
A1: greet someone and say goodbye at different times of day
A1: say your name and ask for someone's name
A1: say where you are from and ask where someone is from
A1: numbers 0-20 in prices, ages and phone numbers
A1: numbers 20-1000 and asking how much something costs
A1: days of the week and saying what you do on which day
A1: telling the time and saying when something starts
A1: family members and saying who is in your family
A1: describe a person with simple adjectives (tall, kind, young)
A1: colours and describing everyday objects
A1: food and drink words and saying what you like and dislike
A1: order a drink or a simple meal politely
A1: name rooms and furniture and say where things are
A1: basic place words (in, on, under, next to, between)
A1: say what you do every day with simple present actions
A1: ask yes/no questions and answer them shortly
A1: ask questions with who, what, where, when
A1: say what you have and do not have
A1: say what you can and cannot do
A1: say what you want and ask what someone wants
A1: weather words and saying what the weather is like today
A1: clothes and saying what someone is wearing
A1: jobs and saying what someone does
A1: make a simple negative sentence
A1: plural forms or counting things correctly
A1: this/that/these/those with nearby and far objects
A1: say please, thank you, sorry and excuse me in the right situation
A1: ask someone to repeat or speak slowly
A1: months, dates and saying your birthday
A1: buy something in a shop (ask for it, ask the price, pay)
A2: talk about what you did yesterday using past forms
A2: talk about last weekend and ask someone about theirs
A2: say what you are doing right now versus what you usually do
A2: talk about plans for tomorrow or next week
A2: make, accept and refuse an invitation politely
A2: ask for and give directions in a town
A2: use public transport (buy a ticket, ask which line or stop)
A2: compare two things (bigger, cheaper, more interesting)
A2: say which is the best or the most among several things
A2: describe your home town and what people can do there
A2: talk about hobbies and how often you do them
A2: frequency words (always, often, sometimes, never) in the right position
A2: order in a restaurant, ask about a dish, ask for the bill
A2: describe a health problem to a doctor or pharmacist
A2: check in at a hotel and ask about breakfast or Wi-Fi
A2: make a phone call and leave a simple message
A2: say what you have to do and what you do not need to do
A2: give simple advice (you should, why don't you)
A2: ask for permission and make polite requests
A2: describe what someone looks like and their personality
A2: talk about quantities (some, any, a lot, a few, too much)
A2: tell a short story in order (first, then, after that, finally)
A2: give a reason with because and a result with so
A2: talk about experiences you have had (have you ever)
A2: describe a past trip (where, how long, what you saw)
A2: say what you were doing when something happened
A2: describe your daily routine at work or school in detail
A2: write a short message to arrange a meeting time and place
A2: say what you like more and explain why
A2: describe a problem with something you bought and ask for a solution
B1: give your opinion and support it with two reasons
B1: agree and disagree politely in a discussion
B1: talk about a real possibility (if it rains, I will)
B1: talk about an imagined situation (if I had, I would)
B1: report what someone said
B1: describe how things used to be compared with now
B1: explain a process step by step
B1: describe something when you do not know the word for it
B1: talk about advantages and disadvantages of a choice
B1: use connectors of contrast (although, however, even though)
B1: use relative clauses to add information about people and things
B1: use the passive when the doer is not important
B1: tell an anecdote with background, event and ending
B1: make a complaint firmly but politely
B1: make and respond to suggestions in a group plan
B1: express certainty and doubt (must be, might be, can't be)
B1: describe feelings and what caused them
B1: summarise a film, book or news story in a few sentences
B1: talk about goals and what you are doing to reach them
B1: write a short formal email with a request
B1: explain a rule or custom from your country
B1: ask follow-up questions to keep a conversation going
B1: talk about duration (for, since, how long)
B1: describe a job you would like and why you would be good at it
B2: discuss a social issue and weigh both sides before concluding
B2: speculate about the past (should have, could have, must have)
B2: soften criticism and give diplomatic feedback
B2: use common idiomatic expressions naturally in context
B2: emphasise a point (what I really mean is, the thing is)
B2: negotiate a compromise between two positions
B2: explain a cause-and-effect chain in a complex situation
B2: paraphrase a difficult idea in simpler words
B2: change register between casual and formal for the same message
B2: tell a story with vivid detail and varied tenses
B2: express regret and wishes about the present and past
B2: present a short structured argument with an introduction and conclusion
"""

TOEIC = """
B1: Part 5 word form — choose noun, verb, adjective or adverb for the blank
B1: Part 5 verb tense — choose the tense that fits the time expression
B1: Part 5 subject-verb agreement with a long subject
B1: Part 5 active versus passive voice in a business sentence
B1: Part 5 prepositions of time (by, until, within, during)
B1: Part 5 prepositions of place and direction in an office context
B1: Part 5 conjunction versus preposition (although/despite, because/because of)
B1: Part 5 relative pronouns (who, which, whose, that)
B1: Part 5 gerund versus to-infinitive after common verbs
B1: Part 5 comparatives and superlatives
B1: Part 5 pronoun case and reflexive pronouns
B1: Part 5 quantifiers with countable and uncountable nouns
B1: Part 5 participles as adjectives (interested/interesting type)
B1: Part 5 conditional sentences in business situations
B1: Part 5 vocabulary — verbs for meetings and scheduling
B1: Part 5 vocabulary — hiring, applications and interviews
B1: Part 5 vocabulary — orders, shipping and delivery
B1: Part 5 vocabulary — finance, budgets and invoices
B1: Part 5 vocabulary — marketing and customer service
B1: Part 5 vocabulary — contracts and company policy
B1: Part 5 vocabulary — travel, hotels and transport for business trips
B1: Part 5 vocabulary — office equipment and maintenance
B1: Part 5 collocations (make/do/take/give + noun) in business use
B1: Part 5 adverbs of degree and frequency in the right position
B1: Part 5 paired conjunctions (both-and, either-or, not only-but also)
B2: Part 6 style — choose the sentence that best fits a gap in a short memo
B2: Part 6 style — choose a linking word between two sentences of an email
B2: Part 7 style — read a short notice (3-4 sentences) and answer a detail question
B2: Part 7 style — read a short email and say what the writer wants
B2: Part 7 style — infer something not directly stated in a short advertisement
B2: Part 7 style — find the meaning of a word from its context
B1: Part 2 style — pick the best reply to a short workplace question
B1: Part 2 style — reply to an indirect question or a suggestion
B1: Part 3 style — read a 3-line office dialogue and say what the speakers will do next
B1: Part 4 style — read a short announcement and say who it is for
B1: business word pairs that are easily confused (affect/effect, raise/rise)
B1: polite request forms in emails (would you mind, could you please)
B1: numbers, dates and amounts in schedules and invoices
"""

TOEIC_SPEAKING = """
B1: read a short announcement aloud — where to pause and which words to stress (give the text, ask the learner to mark stress)
B1: describe a picture — say the place and the main people first
B1: describe a picture — describe actions with present continuous
B1: describe a picture — describe positions (in the foreground, on the left)
B1: describe a picture — add a guess about the situation or mood
B1: answer a short personal question in 15 seconds about daily habits
B1: answer a short personal question about shopping preferences
B1: answer a short personal question about using technology
B1: answer a 30-second question giving one reason and one example
B1: answer questions using a schedule you are given (invent a small schedule in words)
B1: answer questions using a menu, price list or itinerary given in words
B1: correct a caller's wrong information politely using the given table
B1: opinion task — state your position clearly in the first sentence
B1: opinion task — give two reasons with a signpost for each
B1: opinion task — add a personal example to support a reason
B1: opinion task — finish with a one-sentence conclusion
B2: opinion task — agree or disagree with a statement about work life
B2: opinion task — choose between two options for a company decision
B2: opinion task — advantages and disadvantages of a study or training method
B2: opinion task — a statement about technology in daily life
B2: opinion task — a statement about education or raising children
B2: opinion task — a statement about travel, leisure or the community
B1: time fillers and recovery phrases when you lose your words
B1: connectors for adding, contrasting and giving results in a spoken answer
"""

OPIC = """
A2: introduce yourself with work or study, home and one hobby
A2: describe your home and your favourite room
A2: describe your neighbourhood and nearby places
A2: describe your daily routine on a weekday
B1: describe a hobby — how you started and how often you do it
B1: describe the music you like and how you listen to it
B1: describe a park, cafe or place you often visit
B1: describe a typical weekend and who you spend it with
B1: tell about a memorable trip using past narration
B1: tell about a time something went wrong and what you did
B1: tell about the first time you tried a hobby
B1: compare your home now with a home you lived in before
B1: compare how people spent free time in the past and today
B1: describe changes in technology you use compared with five years ago
B1: role-play — ask three or four questions to get information (gym, hotel, class)
B1: role-play — explain a problem and offer two alternatives (wrong order, cancelled plan)
B1: role-play — tell a friend about a similar problem you once had
B2: explain an issue people talk about related to your hobby or industry
B2: describe a news story you heard recently and your reaction
B2: describe in detail how you prepare for and carry out an activity
B1: add details with who, where, when, why and feelings in every answer
B1: use past, present and future in one answer about the same topic
B1: fillers and natural openers to start an answer smoothly
B1: describe a person you know — looks, personality and a shared memory
B1: talk about a holiday or celebration in your country
B1: talk about food you cook or order and a memorable meal
"""

IELTS = """
B1: Part 1 — work or studies: short direct answers plus one extra detail
B1: Part 1 — home town and accommodation
B1: Part 1 — daily routine, mornings and weekends
B1: Part 1 — food, cooking and eating out
B1: Part 1 — reading, films or music habits
B1: Part 1 — weather, seasons and outdoor activities
B1: Part 2 — describe a person who influenced you (one-minute plan, then speak)
B1: Part 2 — describe a place you would like to visit
B1: Part 2 — describe an object that is important to you
B1: Part 2 — describe an event you remember well
B1: Part 2 — describe a skill you learned
B2: Part 2 — organise a long turn with opening, three points and a close
B2: Part 3 — give an opinion and extend it with a reason and an example
B2: Part 3 — compare past and present in society
B2: Part 3 — speculate about the future of work, cities or education
B2: Part 3 — discuss causes of a problem and suggest solutions
B2: Part 3 — evaluate both sides before giving your view
B2: vocabulary range — replace a basic word with a more precise one
B2: grammar range — use a conditional or a relative clause in the answer
B2: fluency — link ideas with discourse markers instead of pauses
B2: paraphrase the question at the start of the answer
B1: ask the examiner politely to repeat or clarify
"""

TOEFL = """
B1: independent task — state a preference and give two reasons in 45 seconds
B1: independent task — agree or disagree with a statement about studying
B1: independent task — choose between two ways to spend free time and explain
B1: independent task — a statement about technology and learning
B2: independent task — develop one reason with a specific personal example
B2: independent task — use a clear template (position, reason one, reason two, wrap-up)
B2: campus situation — read a short notice (invent it) and summarise a student's opinion about it
B2: campus situation — explain a student's problem and which solution you recommend
B2: academic summary — read a 3-sentence definition of a concept and explain it with an example
B2: academic summary — summarise two points from a short lecture-style text
B2: transition phrases for integrated answers (according to, the professor explains)
B2: paraphrase source ideas instead of repeating the wording
B1: pacing — fit an answer into the time limit by cutting detail
B1: note-taking — reduce a short text to key words, then speak from the notes
"""

INTERVIEW = """
B1: tell me about yourself — present, past, future in under a minute
B1: why do you want this job — connect your skills to the role
B1: what are your strengths — one strength with a short proof
B1: what is a weakness — a real one plus what you are doing about it
B1: describe a challenge you solved using situation, action, result
B1: describe a time you worked in a team and your role
B1: describe a time you disagreed with a colleague and how it ended
B1: describe a mistake and what you learned
B1: where do you see yourself in five years
B1: why are you leaving your current job — positive framing
B1: explain a gap or change in your career
B1: talk about your biggest achievement with a number or result
B2: answer a salary expectation question diplomatically
B2: handle a question you cannot answer — buy time and structure a reply
B2: describe how you handle pressure and deadlines with an example
B2: explain how you prioritise when everything is urgent
B2: describe your leadership or mentoring style
B2: ask the interviewer two good questions at the end
B1: stronger action verbs for describing your work (led, built, improved)
B1: polite openers and closers for a video interview
B1: describe your current role and daily responsibilities clearly
B1: talk about a skill you are learning now
"""

BUSINESS = """
B1: small talk with a colleague on Monday morning
B1: introduce yourself and your role to a new client
B1: give a short status update in a meeting
B1: interrupt politely and ask for clarification in a meeting
B1: disagree politely with a proposal and offer an alternative
B1: summarise decisions and action items at the end of a meeting
B1: schedule a meeting by phone or message and suggest times
B1: reschedule or cancel an appointment with an apology
B1: open and close a phone call professionally
B1: leave a clear voicemail with your name, reason and callback details
B1: write the first lines of an email requesting information
B1: write a polite reminder about something overdue
B1: write a short email declining a request
B1: apologise to a customer and explain the next step
B1: describe a chart or number trend (rise, fall, remain stable)
B1: explain a delay and give a new deadline
B2: negotiate a price or deadline and propose a compromise
B2: give constructive feedback to a team member
B2: present a product in three key points
B2: handle a difficult question after a presentation
B2: delegate a task clearly with deadline and expected result
B2: make a formal request to a manager for resources or time off
B2: write a concise summary of a long discussion for people who were absent
B2: soften bad news in a message to a client
B1: workplace idioms used in everyday office talk
B1: formal versus casual versions of the same request
"""

TRAVEL = """
A2: check in at the airport and answer questions about luggage
A2: go through immigration — purpose and length of stay
A2: ask for help finding your gate or a connecting flight
A2: report lost luggage and describe your bag
A2: take a taxi — give the address and ask the fare
A2: buy a train or bus ticket and ask about the platform
A2: check in at a hotel with a reservation
A2: ask the front desk for something (towels, late check-out, wake-up call)
A2: report a problem in your room and ask to change rooms
A2: order food and ask what a dish contains
A2: explain a food allergy or dietary need
A2: ask for the bill and whether a tip is included
A2: ask for directions and understand left, right, straight on
A2: buy a souvenir, ask about size or colour, and ask for a discount
A2: exchange money and ask about the rate
A2: rent a car or scooter and ask about insurance
A2: book a tour and ask what is included
A2: ask someone to take your photo and make small talk with another traveller
A2: describe symptoms at a pharmacy
A2: report a lost passport or wallet to the police or front desk
A2: change or cancel a booking and ask about a refund
A2: ask about opening hours and ticket prices at an attraction
"""

JLPT = """
A1: N5 particles は・が・を・に・で — choose the right one for the blank
A1: N5 polite verb forms ます／ません／ました
A1: N5 adjectives い/な — negative and past forms
A1: N5 counters for things, people and time
A1: N5 existence あります／います and location words
A1: N5 て-form for requests and linking actions
A1: N5 vocabulary — family, food, places, time words (four choices)
A2: N4 potential form and ことができる
A2: N4 giving and receiving あげる・くれる・もらう
A2: N4 conditionals たら・ば・と・なら
A2: N4 volitional form and つもり／予定
A2: N4 passive and causative basics
A2: N4 ようだ・そうだ・らしい for hearsay and appearance
A2: N4 vocabulary — verbs and adverbs in daily life (four choices)
B1: N3 grammar — ように／ために for purpose
B1: N3 grammar — わけ／はず／べき
B1: N3 grammar — ば〜ほど, につれて, にとって, に対して
B1: N3 keigo basics — respectful and humble verbs
B1: N3 kanji reading — choose the correct reading of an underlined word
B1: N3 vocabulary — choose the closest meaning in context
B1: N3 sentence ordering — put four pieces in the right order (star question style)
B1: N3 short reading — read 3-4 sentences and answer one question
B2: N2 grammar — formal written patterns (にもかかわらず, に際して, をめぐって)
B2: N2 grammar — ものの／ながらも／つつ for contrast
B2: N2 vocabulary — word usage, choose the sentence that uses the word correctly
B2: N2 short reading — find the author's opinion in a short passage
B2: N1 grammar — literary patterns (ずにはおかない, ともなると, を余儀なくされる)
B2: N1 vocabulary — nuance between near-synonyms
"""

HSK = """
A1: HSK1 basic sentence order with 是 and 有
A1: HSK1 questions with 吗, 什么, 谁, 哪儿
A1: HSK1 numbers, dates, time and measure word 个
A1: HSK1 negation with 不 and 没
A1: HSK1 vocabulary — family, food, places (choose the meaning)
A1: HSK2 measure words (本, 张, 件, 杯, 只)
A1: HSK2 了 for completed action and change of state
A1: HSK2 comparison with 比 and 没有
A1: HSK2 在 / 正在 for ongoing action, 过 for experience
A2: HSK3 把 sentences
A2: HSK3 被 passive sentences
A2: HSK3 complements of result and direction (完, 到, 上来, 下去)
A2: HSK3 complement of degree with 得
A2: HSK3 connectors 因为…所以, 虽然…但是, 如果…就
A2: HSK3 choose the right word for the blank in a short dialogue
A2: HSK3 put words in the right order to make a sentence
B1: HSK4 connectors 不仅…而且, 即使…也, 无论…都, 既然…就
B1: HSK4 near-synonyms in context (以为/认为, 突然/忽然, 经验/经历)
B1: HSK4 sentence ordering — arrange three sentences into a paragraph
B1: HSK4 short reading — read 2-3 sentences and choose the main idea
B1: HSK4 four-character expressions and common fixed phrases
B2: HSK5 formal vocabulary and written connectors (从而, 以及, 此外)
B2: HSK5 find the sentence with a grammar error among four
B2: HSK5 short reading with an inference question
B2: HSK5 write a short paragraph using five given words
B2: HSK6 idioms (成语) in context
"""

JA_BUSINESS = """
B1: 自己紹介と名刺交換のあいさつ
B1: 尊敬語と謙譲語の基本動詞（いらっしゃる／参る／申す）
B1: 電話を受ける・取り次ぐ・不在を伝える
B1: 電話で伝言を残す・折り返しをお願いする
B1: メールの書き出しと結びの定型表現
B1: 依頼の表現（〜していただけますでしょうか）
B1: 断りとお詫びの表現（クッション言葉）
B1: 会議で意見を述べる・確認する
B1: 報告・連絡・相談を簡潔に伝える
B1: 日程調整とアポイントの変更
B2: 取引先への提案と価格交渉
B2: クレーム対応と再発防止の説明
B2: 上司への報告で結論から話す
B2: 訪問・来客時の応対とお見送り
B2: 社内と社外で言い方を変える（ウチとソト）
"""

def _rows(text, levels=None):
    out = []
    for line in text.strip().split("\n"):
        lv, _, pt = line.partition(": ")
        if pt and (levels is None or lv in levels):
            out.append({"lv": lv, "pt": pt.strip()})
    return out

FIXED = {
    "coach-toeic": _rows(TOEIC), "coach-toeic-speaking": _rows(TOEIC_SPEAKING), "coach-opic": _rows(OPIC),
    "coach-ielts": _rows(IELTS), "coach-toefl": _rows(TOEFL), "coach-interview": _rows(INTERVIEW),
    "coach-business": _rows(BUSINESS), "coach-travel": _rows(TRAVEL),
    "coach-ja-jlpt": _rows(JLPT), "coach-zh-hsk": _rows(HSK), "coach-ja-business": _rows(JA_BUSINESS),
    "level-a1": _rows(COMMON, {"A1"}), "level-a2": _rows(COMMON, {"A2"}),
    "level-b1": _rows(COMMON, {"B1"}), "level-b2": _rows(COMMON, {"B2"}),
}
_COMMON = _rows(COMMON)


def units(coach):
    """코치 id → 학습 항목 목록. 언어별 코스 튜터(coach-<언어>-book)는 공통 항목을 쓴다. 코치가 아니면 []."""
    c = str(coach or "")
    if c in FIXED:
        return FIXED[c]
    if c.startswith("coach-") and c.endswith("-book"):
        return _COMMON
    return []
