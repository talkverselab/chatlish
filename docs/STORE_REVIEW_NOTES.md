# Chatlish 스토어 심사 준비 (2026-11-27)

사용자 결정: **첫 제출에 사람 언어 교환·지도 탭을 넣는다.** 아래는 그 상태로 심사에 걸리지 않게 맞춘 것과, 제출 때 그대로 붙여 넣을 글이다.

## 1. 심사 요건 ↔ 앱에 있는 것

| 요건 | 앱에 있는 것 |
|---|---|
| 이용자 제작 콘텐츠: 올리기 전 걸러내기 (Apple 1.2, Google UGC) | 노골적 성적 표현·혐오 욕설은 메시지·프로필에서 서버가 거절(`people.js` `BAD_RE`), 처음 3일 연락처 가림, 프로필 사진은 얼굴이 검출돼야 올라감(GB10 `chatlish-face` `/detect`) |
| 신고 | 프로필·대화방 메뉴 → 신고(사유 7종, 문제 메시지 첨부). AI 답변은 말풍선 깃발 |
| 차단 | 프로필·대화방 메뉴 → 차단(즉시, 상대에게 알리지 않음), 안전 센터에서 목록·해제 |
| 24시간 안 조치 | 운영자 화면 `talkverse.uk/chatlish-admin/`, 신고 3건이면 자동 숨김. **운영자가 하루 한 번 이상 확인해야 한다** |
| 연락처 공개 | 약관·가이드·아동 안전 기준 페이지의 이메일·사업자 정보 |
| 약관 동의(무관용 조항) | 첫 화면 동의 문구 + 언어 교환 프로필 만들 때 이용 규칙 동의 체크 |
| 아동 안전 기준 공개 (Google) | `talkverse.uk/chatlish/safety/` — 플레이 콘솔 "아동 안전 표준" 칸에 이 주소 |
| 계정 삭제 (양쪽) | 프로필 → 계정 삭제, 웹 안내 `talkverse.uk/chatlish/delete/` — 플레이 콘솔 데이터 삭제 칸에 이 주소 |
| AI 생성 콘텐츠 신고 (Google) | AI 말풍선 깃발·길게 누르기 |
| 위치 권한 | 대략적 위치만(`ACCESS_COARSE_LOCATION`), 앱을 쓰는 동안만, 약 1km 칸 번호만 전송, 미성년 구역은 위치 없음 |
| 데이팅 앱으로 보이지 않기 | 넘기는 카드·가까운 사람·우선 노출 없음(+33), 목록·"인사"·언어 기준 필터, 약관·가이드에 연애 목적 금지, AI 는 연애·성적 대화 거절 |
| 미성년자 | 만 14세 미만 가입 불가, 14~17세는 성인과 분리·아바타만·나라까지만 |

## 2. 아직 약한 곳 (알고 제출하는 것)

- **나이가 자기 신고**다(본인확인 업체 미정). 심사에서 바로 걸리는 항목은 아니지만 사고가 나면 가장 큰 책임 지점. 업체가 정해지면 붙인다.
- **연령 등급**: 사람끼리 자유 채팅이 있으면 스토어 설문 결과가 높은 등급(애플 16+/18+, 구글 Teen 이상)으로 나올 수 있다. 등급이 18+ 로 나오면 14~17세 구역은 스토어에서 받을 수 없게 되니, 그때는 청소년 구역을 끄는 쪽이 맞다.
- 사진 검사는 "얼굴이 있는가"까지만 본다(노출 여부는 못 가린다) → 신고·운영자 검토로 막는다. 출시 때 `PEOPLE_VERIFY_REQUIRED=1`(사진인증 통과한 성인만 보임)로 켜면 위험이 크게 준다.
- 걸러내는 낱말 목록은 영어·한국어·일본어·중국어와 유럽어 몇 개뿐.
- 신고 알림이 운영자에게 자동으로 가지 않는다(화면을 열어 봐야 한다).

## 3. 심사 메모 (App Review Notes / 구글 "앱 액세스" 칸에 붙여 넣기)

```
Chatlish is a language-learning app (category: Education). No login is required: the app creates an anonymous account on first launch, so there are no demo credentials.

Main features (tabs "학습" and "대화"): lessons with AI coaches, AI conversation practice, review cards and learning reports. All AI characters are labelled as AI. Users can report any AI reply with the flag icon under the message.

Optional feature (tab "언어 교환"): language exchange between users. It is not a dating feature: there is no swiping, no "nearby people" list and no paid boosting; users browse a list filtered by language and say hello. Dating use is prohibited by our Terms and Community Guidelines.

User-generated content safeguards:
- Users must accept the rules (zero tolerance for objectionable content and abusive users) before creating a language-exchange profile.
- Explicit sexual language and hate speech are rejected by a server-side filter before posting; contact details are masked for the first 3 days; profile photos must contain a detected face.
- Report: open a profile or chat > menu (top right) > 신고 (Report). Block: same menu > 차단 (Block). Blocking is immediate.
- We review reports within 24 hours and remove content / suspend or ban users. Profiles with several open reports are hidden automatically.
- Minimum age 14. Users aged 14-17 are placed in a separate zone that adults cannot see or message; they cannot upload photos or share location.

To test language exchange: tab "언어 교환" > create a profile (any name, birth year/month, languages) > agree to the rules. The list may be empty in review because it only shows real users.

Location: optional, approximate only, used while the app is in use to show the number of language partners per ~1 km area on the map. Exact coordinates never leave the device.

Account deletion: tab "프로필" > scroll to bottom > 계정 삭제. Web: https://talkverse.uk/chatlish/delete/
Privacy: https://talkverse.uk/chatlish/privacy/  Terms: https://talkverse.uk/chatlish/terms/
Community guidelines: https://talkverse.uk/chatlish/guidelines/  Child safety standards: https://talkverse.uk/chatlish/safety/
Contact: talkverse.lab@gmail.com
```

## 4. 제출 전 체크리스트

- [ ] 스토어 제출 빌드는 `TEST_UPGRADE` 없이, 릴리스 서명 키로
- [ ] `PEOPLE_VERIFY_REQUIRED` = "1" (wrangler.jsonc) → 배포
- [ ] Workers Paid 켜기(사용자)
- [ ] 플레이 콘솔: 데이터 안전 양식(개인정보처리방침 표와 같게), 아동 안전 표준 주소, 계정 삭제 주소, 타겟 연령(만 13세 미만 제외)
- [ ] 카테고리 = 교육. 스크린샷·설명에 "매칭"·"만남"·하트 그림을 쓰지 않는다
- [ ] 약관의 통신판매업 신고번호 채우기
- [ ] PC 2060 Ollama 켜기, Worker 의 Anthropic 키 정리(예비 경로)
