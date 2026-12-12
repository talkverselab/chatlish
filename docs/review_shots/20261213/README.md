# Chatlish 화면 — 리뷰용 (2026-12-13, 빌드 1.0.2+68 코드 기준)

화면 언어 한국어 · 학습 언어 영어. 기기마다 같은 흐름 19장(JPEG, 긴 변 1600px 로 줄임).

| 폴더 | 기기 |
|---|---|
| `iphone/` | 아이폰 (iPhone 18 Pro Max 시뮬레이터) |
| `ipad/` | 아이패드 (iPad Pro 13 시뮬레이터, 두 화면) |
| `android_phone/` | 안드로이드 폰 (Pixel 9 에뮬레이터) |
| `android_tablet/` | 안드로이드 태블릿 (Pixel Tablet 에뮬레이터, 두 화면) |
| `android_fold/` | 접는 안드로이드 폰, 펼친 화면 (Pixel 9 Pro Fold 에뮬레이터, 두 화면) |
| `iphone_fold/` | 접는 아이폰 (iPhone Duo 시뮬레이터, iOS 27.1) — **접힌 상태의 바깥 화면**만, 17장 |

접는 아이폰의 펼친 화면은 없다(명령줄에 펼치는 명령이 없고 이 맥에 시뮬레이터 앱이 없음). 바깥 화면에서는 오른쪽 위 시계·상태 표시가 앱 머리 줄과 겹친다(`iphone_fold/06_ai_suggestion.jpg`) — 고쳐야 할 것.

파일: `01_welcome` 시작 화면 · `02_learn` 학습 탭 · `03`~`05` AI 친구 프로필·대화·번역 · `06_ai_suggestion` 추천 문장(핵심 기능) · `07_coach_lesson` 코치 수업 · `08_subscription` 구독 · `09_profile` 프로필 · `x0`~`x3` 튜토리얼·온보딩 · `x4`·`x7` 추천 문장 만드는 중·다시 열기 · `x6` 코치 프로필 · `xa` 리포트 · `xb` 복습 카드 · `xc` 대화 탭.
찍는 법: iOS `tools/store_shots.sh`, 안드로이드 `tools/store_shots_android.sh`.
