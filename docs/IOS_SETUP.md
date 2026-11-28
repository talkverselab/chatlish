# talkverse-m iOS 빌드 → TestFlight 준비 상태

> 원본 안내서: `C:\Users\Johnjeon\talkverse\th\docs\ios-build-and-testflight.md` (talkverse-th 구현 기준).
> 이 문서는 **이 리포(talkverselab/talkverse-m)에 맞춘 값과 남은 단계**만 적는다.

## 이 리포의 값

| 항목 | 값 |
|---|---|
| 번들 ID | `com.talkverse.chatlish` |
| 앱 이름(홈 화면) | TalkVerse (`Info.plist` CFBundleDisplayName) |
| 기본 브랜치 | `main` (th 는 master — 워크플로에 반영됨) |
| 리포 공개 여부 | **PRIVATE** — macOS 러너가 분당 10배 과금. Free 플랜 월 2,000분 = macOS 실사용 약 200분(빌드 6~10분 ≈ 60~100분 차감). 무료 한도로 쓰려면 리포를 PUBLIC 으로 전환 |

## 기계 쪽 (완료)

- [x] `.github/workflows/ios-build.yml` — 무서명 빌드 (main 푸시·수동 실행)
- [x] `.github/workflows/ios-testflight.yml` — 서명+업로드 (`IOS_TESTFLIGHT_ENABLED` 변수 없으면 skip)
- [x] `tools/ios/make_ios_cert.py` — 번들 ID 등록·배포 인증서 발급 (Windows)
- [x] `Info.plist` 표시명 TalkVerse. 마이크/음성인식 문구는 **불필요** (speech 플러그인 없음 — 나중에 speech_to_text 붙이면 `NSMicrophoneUsageDescription`·`NSSpeechRecognitionUsageDescription` 필수)
- [x] iOS 앱 아이콘 (flutter_launcher_icons 생성분, `Assets.xcassets/AppIcon`)
- [x] 안드로이드 워크플로 없음 → paths-ignore 조치 불필요
- [x] 듀얼폰 UI: iOS 쿠퍼티노 페이지 전환(엣지 스와이프 백)·statusBarBrightness·키보드 drag-dismiss·시트 홈 인디케이터 패딩

## 사용자(애플 계정) 쪽 — 남은 단계

th 앱과 **같은 계정·같은 인증서**를 쓴다. 배포 인증서는 팀 공용 1개만 만들 것.

1. Apple Developer Program($99/년) 활성화 확인 — developer.apple.com/account → Membership
2. App Store Connect → Users and Access → Integrations → API 키 발급 (`github-ci`, Admin) → Key ID·Issuer ID·`AuthKey_XXXX.p8`
3. **th 에서 이미 인증서를 만들었다면**: `--bundle-id` 만 바꿔 번들 ID 등록만 하고 `.p12` 는 th 것 재사용.
   처음이라면 여기서 만든 게 팀 공용이 된다:
   ```bash
   python -m pip install PyJWT cryptography requests
   python -X utf8 tools/ios/make_ios_cert.py --key-id XXXXXXXXXX --issuer-id <UUID> \
       --p8 AuthKey_XXXXXXXXXX.p8 --bundle-id com.talkverse.chatlish \
       --app-name "TalkVerse" --out ./ios_secrets
   ```
4. App Store Connect → Apps → ⊕ New App (iOS · TalkVerse · ko · com.talkverse.chatlish · SKU)
5. 시크릿 6개 + 변수 1개:
   ```bash
   while IFS='=' read -r k v; do gh secret set "$k" -R talkverselab/talkverse-m --body "$v"; done < ios_secrets/secrets.txt
   gh variable set IOS_TESTFLIGHT_ENABLED -R talkverselab/talkverse-m --body true
   ```
6. 푸시 → Actions `iOS TestFlight` 성공 확인 → App Store Connect → TestFlight → Internal Testing 그룹 + 본인 Apple ID → 아이폰 TestFlight 앱에서 수락

막히면 원본 안내서 §6 (자주 걸리는 곳) 참고.
