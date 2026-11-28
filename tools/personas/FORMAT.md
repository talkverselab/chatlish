# 언어별 AI 친구 원본 (tools/personas/<코드>.txt) — build_personas.py 가 읽는다

한 언어(로케일) = 파일 하나, UTF-8, 33줄(기존 4개국 kr·jp·cn·tw 는 17줄).

```
opener|<그 언어로 쓴 첫 인사 틀: {name} {city} {h1} 를 꼭 포함>
INTJ|M|이름|나이|도시|직업|취미1|취미2
INTJ|F|이름|나이|도시|직업|취미1|취미2
INTP|M|...
... (MBTI 순서: INTJ INTP ENTJ ENTP INFJ INFP ENFJ ENFP ISTJ ISFJ ESTJ ESFJ ISTP ISFP ESTP ESFP, 각 M 다음 F)
```

규칙
1. 전부 그 언어의 고유 문자·그 지역 말투로 쓴다(아랍어 이집트/사우디, 프랑스어 프랑스/퀘벡, 포르투갈어 브라질/포르투갈, 스페인어 멕시코, 스와힐리어 케냐/탄자니아는 그 지역답게). 영어를 섞지 않는다(그 나라에서 실제로 외래어로 쓰는 말은 가능).
2. 이름: 그 나라 20~30대에게 흔한 이름(성 없이 이름만), 파일 안에서 중복 없음, 유명인·실존 인물을 떠올리게 하는 조합 금지.
3. 나이 22~35(전원 성인). 도시: 그 나라의 실제 도시·동네, 한 파일에 10곳 이상 골고루.
4. 직업·취미는 그 MBTI 성격에 어울리고 그 나라에서 현실적인 것. 같은 MBTI 의 남녀는 직업·취미가 서로 달라야 한다. 한 파일 안에서 직업 중복 없음, 취미는 2번까지.
5. 취미1 은 opener 의 {h1} 자리에 문법적으로 맞게 들어가는 형태(명사·동명사 꼴, 그 언어의 격·관사까지 맞춰서). opener 는 친구에게 처음 보내는 가벼운 문자 말투: 인사 + 사는 곳 + 요즘 {h1} 에 빠져 있음 + 상대에게 묻는 질문 하나. {name} 이 문장에 들어갈 때 성별에 따라 문법이 달라지는 언어는 성별과 무관한 문장으로 쓴다.
6. `|` 문자·줄바꿈·따옴표 장식 금지. 연애 상대·미성년·정치·종교 선전 요소 금지.
7. 다 쓰면 `python3 tools/personas/check.py <코드>` 로 검사(통과해야 끝).

참고 예(영어, 기존): `Ethan|M|29|Seattle|software architect|chess|sci-fi novels`, opener `Hey! I'm {name} from {city}. I've been really into {h1} lately. What do you do for fun?`
