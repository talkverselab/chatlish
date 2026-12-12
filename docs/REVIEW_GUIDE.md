# Chatlish 리뷰 가이드 (2026-12-13)

리뷰하는 사람·에이전트가 이 문서 하나로 시작할 수 있게 쓴 안내입니다.

## 주소

| 무엇 | 주소 |
|---|---|
| 앱 코드 | https://github.com/talkverselab/chatlish |
| 화면 사진 폴더 | https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213 |
| App Store | https://apps.apple.com/app/id6840123062 |
| 홈페이지 | https://chatlish.talkverse.uk |

화면 사진은 빌드 1.0.2+68 코드 기준, 화면 언어 한국어 · 학습 언어 영어입니다. 아래 "화면 사진 주소"의 링크는 그림 파일로 바로 열립니다.

## 앱이 하는 일

- AI 친구·코치와 글·음성으로 대화하며 외국어를 익히는 앱(Flutter, 아이폰·아이패드·안드로이드).
- **핵심 기능은 ✦ 추천 문장**: 대화하다 막히면 ✦ 를 눌러 다음에 할 말을 A2 · B1 · B2 세 단계로 받는다(무료 A2·B1, 구독 B2). 앱을 설명하는 모든 곳에서 이것이 맨 앞에 온다.
- 그 밖: 번역 버튼, 음성 메시지와 발음 표시, 코치 수업(준비된 단원 문제), 학습 리포트, 복습 카드, 발음 연습, 화면 언어 21개.
- 사람끼리 언어 교환 기능은 코드에 있지만 서버 스위치로 꺼져 있다(리뷰 대상에서 빼도 된다).

## 봐 주면 좋은 것

1. 처음 쓰는 사람이 ✦ 추천 문장을 바로 찾고 이해하는가(튜토리얼 → 대화방 → 추천 칸).
2. 여섯 기기에서 배치가 어색하거나 잘리는 곳. 태블릿·접는 폰은 왼쪽 탭 화면 + 오른쪽 상세의 두 화면이다.
3. 온보딩 6단계의 길이와 순서.
4. 구독 화면과 무료·유료 구분이 분명한가.
5. 코드: 구조, 눈에 띄는 버그, 위험한 부분.

## 이미 알고 있는 문제

- 접는 아이폰의 바깥 화면에서 오른쪽 위 시계·상태 표시가 대화방 머리 줄과 겹친다(`iphone_fold/06_ai_suggestion.jpg`).
- 접는 아이폰 묶음에는 코치 수업·구독 화면이 없다(찍는 스크립트가 구독 단추를 못 찾음, 원인 미확인). 펼친 화면도 못 찍었다.
- 프로필 탭에 "나" 가 두 번 나온다. 추천 문장이 길면 말줄임 된다.
- 번역·화면 문구는 원어민 검수를 거치지 않았다.
- 발음 점수는 받아쓰기 확신도로 낸 어림값이고 소리 단위 채점이 아니다.

## 코드에서 먼저 볼 곳

| 경로 | 내용 |
|---|---|
| `lib/screens/chat/chat_room.dart` | 대화방, 추천 문장 부르기, 10초 안내 말풍선 |
| `lib/widgets/suggestion_panel.dart` | 추천 문장 칸 |
| `lib/widgets/two_pane.dart` | 태블릿·접는 폰 두 화면 |
| `lib/screens/learn/learn_screen.dart` | 학습 탭 |
| `lib/screens/tutorial/tutorial_screen.dart` | 튜토리얼 |
| `lib/screens/pron/pron_screen.dart` | 발음 연습 |
| `lib/services/` | 서버 호출·계정·결제·리포트·기억 |
| `lib/l10n/tr.dart` | 화면 문구(`tr()`), 21개 언어 |
| `server/llm_gateway.py` | 모델 게이트웨이(대화·추천·리포트·받아쓰기) |
| `integration_test/store_shots_test.dart` | 화면 사진을 찍는 흐름 |

## 화면 사진 주소


### 아이폰 — `iphone/` (19장, iPhone 18 Pro Max 시뮬레이터)

폴더: https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213/iphone

| 화면 | 주소 |
|---|---|
| 시작 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/01_welcome.jpg |
| 학습 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/02_learn.jpg |
| AI 친구 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/03_friend_profile.jpg |
| AI 친구 대화 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/04_friend_chat.jpg |
| 대화 + 번역 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/05_friend_chat_translation.jpg |
| ✦ 추천 문장(핵심) | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/06_ai_suggestion.jpg |
| 코치 수업 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/07_coach_lesson.jpg |
| 구독 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/08_subscription.jpg |
| 프로필 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/09_profile.jpg |
| 튜토리얼 첫 장 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x0_tutorial_ladder.jpg |
| 온보딩: 언어 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x1_onboarding_lang.jpg |
| 온보딩: MBTI | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x2_onboarding_mbti.jpg |
| 온보딩: 상대 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x3_onboarding_partner.jpg |
| 추천 문장 만드는 중 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x4_suggestion_loading.jpg |
| 코치 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x6_coach_profile.jpg |
| 추천 문장 다시 열기 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/x7_ai_suggestion_again.jpg |
| 학습 리포트 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/xa_report.jpg |
| 복습 카드 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/xb_cards.jpg |
| 대화 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone/xc_chats.jpg |

### 아이패드 — `ipad/` (19장, iPad Pro 13 시뮬레이터 · 두 화면)

폴더: https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213/ipad

| 화면 | 주소 |
|---|---|
| 시작 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/01_welcome.jpg |
| 학습 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/02_learn.jpg |
| AI 친구 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/03_friend_profile.jpg |
| AI 친구 대화 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/04_friend_chat.jpg |
| 대화 + 번역 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/05_friend_chat_translation.jpg |
| ✦ 추천 문장(핵심) | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/06_ai_suggestion.jpg |
| 코치 수업 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/07_coach_lesson.jpg |
| 구독 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/08_subscription.jpg |
| 프로필 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/09_profile.jpg |
| 튜토리얼 첫 장 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x0_tutorial_ladder.jpg |
| 온보딩: 언어 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x1_onboarding_lang.jpg |
| 온보딩: MBTI | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x2_onboarding_mbti.jpg |
| 온보딩: 상대 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x3_onboarding_partner.jpg |
| 추천 문장 만드는 중 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x4_suggestion_loading.jpg |
| 코치 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x6_coach_profile.jpg |
| 추천 문장 다시 열기 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/x7_ai_suggestion_again.jpg |
| 학습 리포트 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/xa_report.jpg |
| 복습 카드 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/xb_cards.jpg |
| 대화 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/ipad/xc_chats.jpg |

### 안드로이드 폰 — `android_phone/` (19장, Pixel 9 에뮬레이터)

폴더: https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213/android_phone

| 화면 | 주소 |
|---|---|
| 시작 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/01_welcome.jpg |
| 학습 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/02_learn.jpg |
| AI 친구 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/03_friend_profile.jpg |
| AI 친구 대화 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/04_friend_chat.jpg |
| 대화 + 번역 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/05_friend_chat_translation.jpg |
| ✦ 추천 문장(핵심) | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/06_ai_suggestion.jpg |
| 코치 수업 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/07_coach_lesson.jpg |
| 구독 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/08_subscription.jpg |
| 프로필 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/09_profile.jpg |
| 튜토리얼 첫 장 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x0_tutorial_ladder.jpg |
| 온보딩: 언어 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x1_onboarding_lang.jpg |
| 온보딩: MBTI | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x2_onboarding_mbti.jpg |
| 온보딩: 상대 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x3_onboarding_partner.jpg |
| 추천 문장 만드는 중 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x4_suggestion_loading.jpg |
| 코치 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x6_coach_profile.jpg |
| 추천 문장 다시 열기 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/x7_ai_suggestion_again.jpg |
| 학습 리포트 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/xa_report.jpg |
| 복습 카드 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/xb_cards.jpg |
| 대화 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_phone/xc_chats.jpg |

### 안드로이드 태블릿 — `android_tablet/` (19장, Pixel Tablet 에뮬레이터 · 두 화면)

폴더: https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213/android_tablet

| 화면 | 주소 |
|---|---|
| 시작 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/01_welcome.jpg |
| 학습 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/02_learn.jpg |
| AI 친구 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/03_friend_profile.jpg |
| AI 친구 대화 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/04_friend_chat.jpg |
| 대화 + 번역 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/05_friend_chat_translation.jpg |
| ✦ 추천 문장(핵심) | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/06_ai_suggestion.jpg |
| 코치 수업 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/07_coach_lesson.jpg |
| 구독 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/08_subscription.jpg |
| 프로필 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/09_profile.jpg |
| 튜토리얼 첫 장 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x0_tutorial_ladder.jpg |
| 온보딩: 언어 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x1_onboarding_lang.jpg |
| 온보딩: MBTI | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x2_onboarding_mbti.jpg |
| 온보딩: 상대 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x3_onboarding_partner.jpg |
| 추천 문장 만드는 중 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x4_suggestion_loading.jpg |
| 코치 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x6_coach_profile.jpg |
| 추천 문장 다시 열기 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/x7_ai_suggestion_again.jpg |
| 학습 리포트 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/xa_report.jpg |
| 복습 카드 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/xb_cards.jpg |
| 대화 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_tablet/xc_chats.jpg |

### 접는 갤럭시(펼친 화면) — `android_fold/` (19장, Pixel 9 Pro Fold 에뮬레이터 · 두 화면)

폴더: https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213/android_fold

| 화면 | 주소 |
|---|---|
| 시작 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/01_welcome.jpg |
| 학습 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/02_learn.jpg |
| AI 친구 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/03_friend_profile.jpg |
| AI 친구 대화 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/04_friend_chat.jpg |
| 대화 + 번역 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/05_friend_chat_translation.jpg |
| ✦ 추천 문장(핵심) | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/06_ai_suggestion.jpg |
| 코치 수업 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/07_coach_lesson.jpg |
| 구독 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/08_subscription.jpg |
| 프로필 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/09_profile.jpg |
| 튜토리얼 첫 장 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x0_tutorial_ladder.jpg |
| 온보딩: 언어 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x1_onboarding_lang.jpg |
| 온보딩: MBTI | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x2_onboarding_mbti.jpg |
| 온보딩: 상대 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x3_onboarding_partner.jpg |
| 추천 문장 만드는 중 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x4_suggestion_loading.jpg |
| 코치 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x6_coach_profile.jpg |
| 추천 문장 다시 열기 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/x7_ai_suggestion_again.jpg |
| 학습 리포트 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/xa_report.jpg |
| 복습 카드 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/xb_cards.jpg |
| 대화 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/android_fold/xc_chats.jpg |

### 접는 아이폰(접힌 바깥 화면) — `iphone_fold/` (17장, iPhone Duo 시뮬레이터 · 펼친 화면은 없음)

폴더: https://github.com/talkverselab/chatlish/tree/main/docs/review_shots/20261213/iphone_fold

| 화면 | 주소 |
|---|---|
| 시작 화면 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/01_welcome.jpg |
| 학습 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/02_learn.jpg |
| AI 친구 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/03_friend_profile.jpg |
| AI 친구 대화 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/04_friend_chat.jpg |
| 대화 + 번역 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/05_friend_chat_translation.jpg |
| ✦ 추천 문장(핵심) | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/06_ai_suggestion.jpg |
| 프로필 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/09_profile.jpg |
| 튜토리얼 첫 장 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x0_tutorial_ladder.jpg |
| 온보딩: 언어 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x1_onboarding_lang.jpg |
| 온보딩: MBTI | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x2_onboarding_mbti.jpg |
| 온보딩: 상대 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x3_onboarding_partner.jpg |
| 추천 문장 만드는 중 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x4_suggestion_loading.jpg |
| 코치 프로필 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x6_coach_profile.jpg |
| 추천 문장 다시 열기 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/x7_ai_suggestion_again.jpg |
| 학습 리포트 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/xa_report.jpg |
| 복습 카드 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/xb_cards.jpg |
| 대화 탭 | https://raw.githubusercontent.com/talkverselab/chatlish/main/docs/review_shots/20261213/iphone_fold/xc_chats.jpg |
