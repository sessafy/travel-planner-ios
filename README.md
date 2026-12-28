# 위디 (TravelPlanner)

여행을 함께 정하는 iOS 앱. 계획자가 여행을 만들어 동행자를 초대하면, 동행자는 가고 싶은 장소에 반응을 남기고,
계획자는 그 반응을 보고 일정을 확정한다.

iOS 17 이상(iPhone) · Swift 6 · SwiftUI · Tuist

## 주요 기능

| 영역 | 내용 |
| --- | --- |
| 로그인 | 카카오·네이버·Apple 로그인, 약관 동의와 재동의, 세션 복원·만료 안내 |
| 여행 | 만들기, 수정, 삭제, 나가기, 홈의 여행 목록 |
| 초대 | 카카오톡으로 초대 링크 공유, 링크로 열어 미리보기 후 참여 |
| 후보와 반응 | 장소 후보 추가·제안, 후보별 반응, 반응 현황 |
| 일정 | 날짜별 일정 구성, 순서 바꾸기, 확정과 확정 취소, 확정 일정 공유 |
| 마이 | 내 정보, 프로필 변경, 고객센터, 회원 탈퇴 |

1.0.0 을 준비하고 있다. 푸시 알림과, 앱이 없는 사람을 위한 초대 링크는 다음 버전에서 제공한다.

## 기술 구성

- **구조**: MVVM + Router, Clean Architecture. Tuist 로 모듈을 나누고 의존 방향을 프로젝트 생성 시점에 강제한다.
- **서버 통신**: OpenAPI 명세에서 생성한 클라이언트([swift-openapi-generator](https://github.com/apple/swift-openapi-generator)).
  인증 헤더, 토큰 갱신, 재시도는 미들웨어가 맡는다.
- **외부 SDK**: Firebase(Crashlytics, Analytics, Remote Config), 카카오, 네이버. App 타깃의 어댑터만 SDK 를 알고, 모듈은 모른다.
- **테스트**: Swift Testing 단위 테스트, 디자인 시스템 스냅샷 테스트, XCUITest 스모크 테스트.

```
App/                조립: 의존성 주입, 화면 이동, SDK 어댑터
Modules/Features/   Home, Login, Trip, My
Modules/Core/       Domain, Data, Networking, Auth, DesignSystem, Navigation,
                    Persistence, Diagnostics, Tracking, FeatureFlags, Push
Configurations/     환경별 xcconfig
Tuist/              외부 패키지, 매니페스트 헬퍼, 모듈 템플릿
```

피처는 Domain 의 프로토콜만 알고 Data·Networking 을 모른다. 실제 구현은 App 이 넣어 준다.

![모듈 의존 그래프(테스트 타깃·외부 패키지 제외)](docs/images/module-graph.svg)

## 시작하기

Xcode 27.x, [mise](https://mise.jdx.dev), Homebrew 가 필요하다. 클론한 머신마다 한 번 한다.

```bash
mise install                 # tuist, swiftformat, swiftlint, OpenAPI 생성기
brew install jq xcbeautify xcode-build-server
tuist install                # 외부 패키지
cp Configurations/ClientKeys.xcconfig.example Configurations/ClientKeys.xcconfig
tuist generate               # TravelPlanner.xcworkspace 생성
./.claude/scripts/xcbuild.sh test
```

키가 없어도 시뮬레이터 빌드와 테스트는 된다. 아래 값은 저장소에 두지 않으며 팀에서 따로 받는다.

| 파일 | 없으면 |
| --- | --- |
| `Configurations/ClientKeys.xcconfig` | 카카오·네이버 로그인과 카카오톡 공유를 쓸 수 없다 |
| `Configurations/Firebase/Release/GoogleService-Info.plist` | Firebase 를 초기화하지 않고 로그로만 동작한다 |

`*.xcodeproj`, `*.xcworkspace`, `Derived/` 는 생성물이라 커밋하지 않는다. `Project.swift` 같은 매니페스트를 바꾸면
`tuist generate` 를 다시 실행한다.

Xcode 밖의 에디터에서 정의 이동·심볼 조회(LSP)를 쓰려면 build server 를 설정한다. `tuist generate` 를 다시 돌리면 이 명령도 다시 돌린다.

```bash
xcode-build-server config -workspace TravelPlanner.xcworkspace -scheme TravelPlanner-Workspace
```

## 기여하기

`develop` 에서 브랜치를 따고 `develop` 으로 PR 을 연다. 출시된 버전의 긴급 수정만 `main` 을 기준으로 한다.
올리기 전에 다음을 확인한다.

```bash
mise exec -- swiftformat --lint .
mise exec -- swiftlint lint --quiet
Scripts/openapi-generate.sh --check
tuist inspect dependencies
./.claude/scripts/xcbuild.sh test
```

## 문서

| 문서 | 내용 |
| --- | --- |
| [개발 가이드](docs/development.md) | 구조, 화면·API·모듈 추가, 환경, 스킴, 문제 해결 |
| [브랜치, CI, 배포](docs/release.md) | 브랜치 규칙, 출시 절차, CI 잡, 배포 설정 |
| `Modules/Core/<이름>/README.md` | 모듈별 사용법 |
| [Claude Code 설정](.claude/README.md) | 스킬, 훅, 빌드 스크립트 |
| `docs/plans/`, `docs/reviews/` | 기능별 계획과 리뷰 결정 기록 |

## 라이선스

코드는 [MIT 라이선스](LICENSE)를 따른다. 다음은 MIT 라이선스에 포함되지 않는다.

- 캐릭터 일러스트, 아바타, 앱 아이콘과 "위디" 이름
- 카카오·네이버·Apple 로고: 권리는 각 회사에 있다.
- Noto Sans KR 글꼴: [SIL Open Font License](Modules/Core/DesignSystem/Resources/Fonts/OFL.txt)를 따른다.
