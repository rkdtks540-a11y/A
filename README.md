# 광고차단 (SafariShield)

아이폰·아이패드 **Safari**에서 팝업 광고, 일반 광고, 유해(악성·피싱·사기) 사이트를 막는 개인용 앱입니다.
Safari 공식 기능인 **콘텐츠 차단기(Content Blocker)** 로 동작해서 방문 기록을 앱이 볼 수 없고, 배터리·속도 부담도 거의 없습니다.

## 구성

| Safari 확장 | 하는 일 | 규칙 수 |
|---|---|---|
| **팝업 차단** | 다른 사이트로 뜨는 팝업 창 차단, 팝언더 광고망 차단, 광고 자리 숨김. 로그인(구글·애플·카카오·네이버)과 결제(이니시스·KCP·토스·나이스페이 등) 팝업은 예외 | 41 |
| **광고 차단** | 광고·추적기 도메인 + 국내 광고망(모비온, 데이블, 리얼클릭 등) | 약 9.1만 |
| **유해 사이트 차단** | 악성코드·피싱·사기 도메인 | 약 12.6만 |

앱에서는 세 확장이 켜졌는지 확인하고, **차단하지 않을 사이트(허용 목록)** 를 관리할 수 있습니다.
허용 목록은 팝업·광고 차단에만 적용되고, 유해 사이트 차단은 항상 동작합니다.

## 설치 방법 (Mac 필요)

1. Mac에 **Xcode**(App Store)와 **XcodeGen** 설치
   ```sh
   brew install xcodegen
   ```
2. 이 저장소를 받고 `project.yml` 맨 위의 `BUNDLE_ID_BASE` 를 나만의 값으로 바꿉니다.
   예: `com.hong.safarishield` (다른 사람과 겹치면 안 됨)
3. 프로젝트 생성 후 열기
   ```sh
   xcodegen generate
   open SafariShield.xcodeproj
   ```
4. Xcode에서 타깃 4개(SafariShield, PopupBlocker, AdBlocker, ThreatBlocker) 각각
   **Signing & Capabilities → Team** 에서 내 Apple ID를 선택합니다.
   (또는 `project.yml` 의 `DEVELOPMENT_TEAM` 에 팀 ID를 넣고 다시 `xcodegen generate`)
5. 아이폰을 연결하고 ▶︎ 실행. 처음이면 아이폰에서
   **설정 → 일반 → VPN 및 기기 관리** 에서 개발자 앱을 신뢰하고, **개발자 모드**를 켜야 할 수 있습니다.
6. 아이폰 **설정 → 앱 → Safari → 확장 프로그램** 에서 ‘팝업 차단’, ‘광고 차단’, ‘유해 사이트 차단’ 을 켭니다.
   (iOS 17 이하: 설정 → Safari → 확장 프로그램)
7. Safari **설정 → 앱 → Safari → 팝업 차단** 도 켜 두면 더 좋습니다.

### Apple ID 종류에 따른 차이
- **무료 Apple ID**: 설치는 되지만 **7일마다** Xcode로 다시 설치해야 합니다.
  App Groups 때문에 서명이 실패하면, `project.yml` 에서 `entitlements:` 블록(앱·PopupBlocker·AdBlocker)을 지우고
  다시 생성하세요. 이 경우 허용 목록 기능만 동작하지 않고 차단은 그대로 됩니다.
- **유료 개발자 계정(연 129,000원)**: 1년 유지됩니다.

## 차단 목록 최신화

목록은 공개 차단 목록에서 만들어집니다. 몇 달에 한 번 업데이트하고 다시 설치하면 됩니다.

```sh
python3 tools/generate_rules.py   # 목록 다운로드 및 변환
```

- 광고: [HaGeZi Multi LIGHT](https://github.com/hagezi/dns-blocklists) (GPL-3.0)
- 유해 사이트: [HaGeZi Threat Intelligence Feeds – mini](https://github.com/hagezi/dns-blocklists) (GPL-3.0)
- 국내 광고망·절대 차단하지 않을 도메인은 `tools/generate_rules.py` 상단에서 고칠 수 있습니다.

Safari는 확장 하나당 규칙 15만 개까지 허용하므로 생성기가 14만 개에서 자릅니다.

## 문제 해결

- **어떤 사이트가 깨져요** → 앱의 ‘차단하지 않을 사이트’ 에 주소를 추가하세요.
- **결제·로그인 창이 안 떠요** → `Extensions/PopupBlocker/popup-rules.json` 맨 아래 예외 목록에 도메인을 추가하고 다시 설치하세요.
  급하면 설정에서 ‘팝업 차단’ 확장만 잠깐 끄면 됩니다.
- **켰는데 효과가 없어요** → 처음 켤 때 규칙이 많아 적용에 수십 초 걸립니다. 앱의 ‘차단 규칙 다시 적용’ 을 누르고 Safari 탭을 새로고침하세요.
- 콘텐츠 차단기는 **Safari(와 Safari 기반 웹뷰)** 에서만 동작하며, 유튜브 앱·다른 앱 안의 광고는 막지 못합니다.

## 앱 없이 쓰는 방법: DNS 프로필

`DNSProfile/AdBlock-DNS.mobileconfig` 를 아이폰에 설치하면 앱 설치 없이도 광고·추적기·피싱·악성 사이트를 막습니다
(AdGuard DNS, 암호화 DNS-over-HTTPS). 모든 앱에 적용되고 재설치가 필요 없습니다.

1. 파일을 아이폰 Safari에서 다운로드하거나 ‘파일’ 앱에서 탭 → ‘프로파일이 다운로드됨’
2. 설정 → 일반 → VPN 및 기기 관리 → 다운로드된 프로파일 → 설치
3. 설정 → 일반 → VPN 및 기기 관리 → DNS 에서 이 프로필이 선택돼 있는지 확인
4. 설정 → 앱 → Safari → 팝업 차단 켜기

끄려면 같은 메뉴에서 프로필을 삭제하면 됩니다.
