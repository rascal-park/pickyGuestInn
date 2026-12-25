# iOS 빌드·테스트·TestFlight

[열기: PickyGuestsInn.xcodeproj](../../ios/PickyGuestsInn.xcodeproj)

가로 전용 iPhone 앱이다. 전투 화면은 SpriteKit, 나머지 화면은 SwiftUI로 만든다. 앱은 실제 그림과 애니메이션 데이터만 오프라인 번들에 담는다. 웹 프로토타입은 별도 검수 자료로 저장소에 남아 있다.

## 시뮬레이터 또는 내 아이폰에서 바로 실행

1. Xcode 26 이상에서 프로젝트를 열고 스킴이 **PickyGuestsInn**인지 확인한다. 첫 실행 시 iOS 플랫폼이나 테스트할 iPhone 런타임을 설치한다.
2. 시뮬레이터는 실행 대상으로 iPhone을 고른 뒤 **Run**을 누른다.
3. 내 아이폰으로 바로 실행하려면 USB로 연결하고 필요하면 iPhone의 **설정 → 개인정보 보호 및 보안 → 개발자 모드**를 켠다. **Xcode → Settings → Accounts**에서 Apple 계정으로 로그인하고, 앱 타깃의 **Signing & Capabilities**에서 **Automatically manage signing**과 팀을 선택한다. 실행 대상을 아이폰으로 바꿔 **Run**을 누른다. 무료 개인 계정도 개인 기기 직접 테스트에 사용할 수 있다. [Apple의 직접 실행 안내](https://developer.apple.com/documentation/xcode/running-your-app-on-simulated-or-physical-devices) · [개발자 모드](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)

## TestFlight

1. TestFlight 배포용 Apple Developer Program 팀에서 Xcode에 로그인한다. 현재 번들 ID는 **com.rascalpark.pickyguestsinn**이다. 팀에서 사용할 번들 ID를 등록하고 App Store Connect에서 같은 ID로 앱을 준비한다. 이미 다른 팀에 등록된 경우 소유한 ID로 바꾼다.
2. 타깃 **Signing & Capabilities**에서 해당 팀을 선택한다. 기기 대상에서 **Any iOS Device**를 선택하고 **Product → Archive**를 누른다. 터미널에서는 저장소 루트에서 다음과 같이 같은 작업을 할 수 있다.

   ```bash
   bash ios/archive-testflight.sh TEAM_ID 1
   ```

3. Xcode의 **Window → Organizer**에서 아카이브를 선택한다. 팀 내부 테스트만 할 경우 **Distribute App → TestFlight Internal Only**를 고른다. 외부 테스트까지 필요하면 App Store Connect 방식과 외부 테스트 절차를 사용한다. [Apple의 아카이브·배포 안내](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases/)
4. 업로드 처리가 끝나면 App Store Connect의 **TestFlight**에서 내부 테스트 그룹에 빌드를 추가한다. 아이폰에 **TestFlight** 앱을 설치하고 초대를 받은 계정에서 수락한다. [내부 테스트 그룹 안내](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers)

Xcode 자체와 SDK 사용권 동의, 시뮬레이터, 개인 기기 직접 테스트는 무료다. TestFlight 배포는 Apple Developer Program 구성원 권한이 필요하다. [Apple 계정 안내](https://developer.apple.com/help/account/basics/about-your-developer-account/) · [업로드 SDK 요구 사항](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)

## 빌드 확인 순서

- **여정 시작**: 손님 2명과 첫 소품을 고르고 첫 방에 들어간다. 전투, 보상, 영입이나 상점, 문 선택까지 이어지는지 본다.
- **방명록·관찰 일지**: 손님 17명과 몬스터 41종이 맞게 나오는지 본다.
- **테스트** 버튼(테스트 빌드에만 있음): 보상, 영입, 배치, 상점, 문 화면을 바로 연다.
- 규칙은 저장소 루트에서 `bash ios/verify-journey.sh`와 `bash ios/verify-rules.sh`로 확인한다.

Xcode 빌드 단계는 `ios/native-assets.txt`에 열거한 그림을 앱에 담는다. 아카이브와 서명 자격 증명은 Git에 추가하지 않는다.

## 빌드 상태를 구분하기

- `bash ios/compile-device.sh`는 iPhoneOS SDK로 실제 arm64 실행 파일을 컴파일하고 링크하는 검증 명령이다. 이 실행 파일에는 앱 리소스나 배포 서명이 붙지 않아 TestFlight에 직접 올릴 수 없다.
- 설치 가능한 빌드는 Xcode가 앱 번들을 만들고 Apple 팀으로 서명해야 한다. iOS 대상이 아직 설치되지 않았다면 **Xcode → Settings → Components**의 iOS 항목 설치부터 완료한다.
