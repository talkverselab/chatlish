# Chatlish 스토어 심사 준비 (2026-12-08 개정 — AI 만으로 첫 출시, 빌드 +55)

2026-11-28 사용자 결정: **첫 출시는 AI 대화·코치만.** 사람 언어 교환·지도는 서버 스위치(`PEOPLE_ENABLED="0"`)로 꺼 둔다.
심사 예정 = 12-11 쯤. 아래 1~3 이 지금 기준이고, 맨 끝 "부록"은 언어 교환을 켤 때 다시 쓸 옛 글(11-27)이다.

## 1. 심사 요건 ↔ 앱에 있는 것 (AI 만)

| 요건 | 앱에 있는 것 |
|---|---|
| AI 생성 콘텐츠 표시·신고 (Google) | 모든 AI 사진·이름 옆 "AI" 표시, 말풍선 아래 깃발·길게 누르기 → 신고(`/api/ai-report`) |
| AI 안전 | 연애·성적 대화 거절, 위험한 안내 금지, 연락처·사진 요구 금지(Worker SAFETY 문단) |
| 계정 삭제 (양쪽) | 프로필 → 계정 삭제, 웹 안내 `talkverse.uk/chatlish/delete/` |
| 약관·개인정보 | 첫 화면 동의 문구, 프로필의 약관 링크, `talkverse.uk/chatlish/{privacy,terms}/` |
| 구독 (Apple 3.1.2) | 구독 화면에 가격·기간·자동 갱신·약관/방침 링크·구매 복원 — **제출 전 화면에서 다시 확인** |
| 최소 연령 | 만 14세(첫 화면 문구) |
| 아이패드·태블릿 | 너비 640dp 이상에서 두 화면(왼쪽 탭·오른쪽 대화방), 접는 폰은 접힘 선에서 나눔(+55) |
| 로그인 | 없음(익명 기기 계정) → 시연 계정 불필요 |

## 2. 알고 제출하는 것

- **꺼 둔 기능이 앱 안에 있다.** 언어 교환·지도·사진인증 코드와 위치·카메라·사진 권한 선언이 들어 있고 서버 스위치로 숨긴다. 숨겨 둔 기능을 심사 없이 켜면 애플 2.3.1(숨은 기능)에 걸릴 수 있으므로, 심사 메모에 꺼 둔 사실을 적고 **켜기 전에 업데이트 심사를 받는다.** 권한 설명 문구(위치·카메라)를 심사자가 물으면 "지금은 쓰지 않는다"고 답한다. 마이크·음성 인식 권한은 음성 메시지가 쓴다.
- 대화 글은 품질 개선에 쓰고(계정 번호 분리, 최대 1년), 번역·복습 카드·리포트·넘치는 대화는 Anthropic 에 위탁한다 — 데이터 안전 양식·영양 성분표를 방침과 같게.
- 발음 표시(엄지 네 단계)는 받아쓰기 모델의 인식 확신도로 어림한 것이다. 설명 글에 "정밀 발음 평가"라고 쓰지 않는다.
- 55개 언어의 AI 친구·코치 문장과 화면 번역(영·일·중)은 원어민 검수가 없다.
- 푸시 알림 없음. 리포트는 앱 안에서만 알린다.

## 3. 심사 메모 (App Review Notes / 구글 "앱 액세스" 칸에 붙여 넣기)

```
Chatlish is a language-learning app (category: Education). No login is required: the app creates an anonymous account on first launch, so there are no demo credentials.

Features: conversation practice with AI friends, lessons with AI coaches (the coach gives exercises and corrects answers), voice messages with a simple pronunciation indicator, translation, review cards, and learning reports. Every AI character is labelled "AI". Any AI reply can be reported with the flag icon under the message or by long-pressing it.

How to test: complete the short onboarding (native language, target language, level) > pick an AI friend or coach > send a text or voice message. Reports need 10 sentences written by the user (Profile > Learning report).

Subscription: "chatlish+" (monthly / yearly, auto-renewing) unlocks harder suggested sentences and unlimited reports. Chatting, translation, voice messages and coaches are free. Restore purchases is on the subscription screen.

Not active in this version: a user-to-user language-exchange feature exists in the code but is disabled on our server and is not visible in the app. The location, camera and photo permissions belong to that feature and are never requested in this version. We will submit an update for review before enabling it.

Microphone / speech recognition: used only for voice messages and dictation. Audio is transcribed and not stored.

iPad and Android tablets: on wide screens the app shows two panes (list on the left, chat on the right).

Account deletion: Profile tab > scroll to bottom > Delete account. Web: https://talkverse.uk/chatlish/delete/
Privacy: https://talkverse.uk/chatlish/privacy/  Terms: https://talkverse.uk/chatlish/terms/
Contact: talkverse.lab@gmail.com
```

## 4. 제출 전 체크리스트 (12-08 기준)

끝난 것
- [x] 제출 빌드는 `TEST_UPGRADE` 없이: 안드로이드 AAB 1.0.0+55(업로드 키 서명), 아이폰·아이패드 1.0.0 (55)
- [x] Workers Paid(11-30 확인), 약관·방침·삭제·안전 페이지, 홈페이지
- [x] 로컬 모델이 없거나 밀릴 때 Haiku 예비(대화·코치 단원·추천·기억) — 12-08
- [x] 얼굴 사진 1,866장, 스토어 문구 5개 언어(`STORE_LISTING.md`)

사용자가 해야 하는 것 (조직 계정이 있어야 함)
- [ ] D-U-N-S → 애플 조직 계정 전환·구글 플레이 조직 계정
- [ ] 구독 상품 2개: `chatlish_pro_monthly`($5.99 / 7,900원), `chatlish_pro_yearly`($44.99 / 59,000원, 3일 무료 체험) — 양쪽 스토어
- [ ] 플레이: 서비스 계정 JSON → Doppler → `tools/set_chatlish_secrets.sh` (`PLAY_SA_JSON`)
- [ ] 플레이 콘솔: 앱 등록, 데이터 안전 양식, 계정 삭제 주소, 타겟 연령, 콘텐츠 등급 설문, AAB 올리기(비공개 테스트 요건 확인)
- [ ] App Store Connect: 개인정보 영양 성분표, 연령 등급, 심사 메모(위 3번), 빌드 선택
- [ ] 약관의 통신판매업 신고번호
- [ ] 운영자 화면(`/chatlish-admin/`)의 AI 답변 신고를 하루 한 번 보기

세션이 할 것 (GB10 이 돌아오는 12-09 저녁 뒤)
- [ ] GB10 대화·리포트 모델, 받아쓰기, 얼굴 검사 다시 켜기 → 실서버 한 바퀴(대화·코치·음성·엄지 표시·추천·리포트)
- [ ] 스토어 스크린샷: 아이폰 6.9", 아이패드 13", 안드로이드 폰·태블릿 (5개 언어 중 한국어·영어 먼저)
- [ ] 구독 상품이 생기면: 구독 화면 가격 표시·시험 결제·`IAP_ENFORCE="1"`
- [ ] 홈페이지 스토어 링크

---

## 부록: 언어 교환을 켤 때 (2026-11-27 판)

### A. 심사 요건 ↔ 앱에 있는 것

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

### B. 아직 약한 곳 (알고 제출하는 것)

- **나이가 자기 신고**다(본인확인 업체 미정). 심사에서 바로 걸리는 항목은 아니지만 사고가 나면 가장 큰 책임 지점. 업체가 정해지면 붙인다.
- **연령 등급**: 사람끼리 자유 채팅이 있으면 스토어 설문 결과가 높은 등급(애플 16+/18+, 구글 Teen 이상)으로 나올 수 있다. 등급이 18+ 로 나오면 14~17세 구역은 스토어에서 받을 수 없게 되니, 그때는 청소년 구역을 끄는 쪽이 맞다.
- 사진 검사는 "얼굴이 있는가"까지만 본다(노출 여부는 못 가린다) → 신고·운영자 검토로 막는다. 출시 때 `PEOPLE_VERIFY_REQUIRED=1`(사진인증 통과한 성인만 보임)로 켜면 위험이 크게 준다.
- 걸러내는 낱말 목록은 영어·한국어·일본어·중국어와 유럽어 몇 개뿐.
- 신고 알림이 운영자에게 자동으로 가지 않는다(화면을 열어 봐야 한다).

### C. 심사 메모 (App Review Notes / 구글 "앱 액세스" 칸에 붙여 넣기)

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

### D. 제출 전 체크리스트

- [ ] 스토어 제출 빌드는 `TEST_UPGRADE` 없이, 릴리스 서명 키로
- [ ] `PEOPLE_VERIFY_REQUIRED` = "1" (wrangler.jsonc) → 배포
- [ ] Workers Paid 켜기(사용자)
- [ ] 플레이 콘솔: 데이터 안전 양식(개인정보처리방침 표와 같게), 아동 안전 표준 주소, 계정 삭제 주소, 타겟 연령(만 13세 미만 제외)
- [ ] 카테고리 = 교육. 스크린샷·설명에 "매칭"·"만남"·하트 그림을 쓰지 않는다
- [ ] 약관의 통신판매업 신고번호 채우기
- [ ] PC 2060 Ollama 켜기, Worker 의 Anthropic 키 정리(예비 경로)
