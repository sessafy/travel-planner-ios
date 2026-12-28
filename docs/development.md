# 개발 가이드

구조와 규칙, 화면·API·모듈을 추가하는 법. 설치와 첫 실행은 [README](../README.md), 브랜치·CI·배포는 [release.md](release.md) 를 본다.

## 구조

```
App/                        앱 타깃. 모듈을 조립하는 곳
  Sources/DI/               AppContainer(구현 타입 생성·조립), AppConfiguration(Info.plist 설정), UI 테스트용 대체 저장소
  Sources/Navigation/       AppRouter(탭·탭별 스택·모달), AppRoute, 딥링크 해석·게이트, Route → 화면 매핑
  Sources/Diagnostics/      Firebase 초기화, Crashlytics 진단 싱크, 네트워크 브레드크럼 어댑터
  Sources/Tracking/         Firebase Analytics 이벤트 기록기
  Sources/FeatureFlags/     Remote Config 플래그 제공자
  Sources/Push/             APNs 토큰 문자열 변환
  Sources/SocialLogin/      카카오·네이버·Apple 로그인 SDK 어댑터
  Sources/Sharing/          카카오톡 공유
  Extensions/<Name>/        앱 익스텐션 소스 (NotificationService: 알림 이미지 첨부)
  Tests/, UITests/          앱 조립·라우팅·딥링크 테스트, UI 스모크 테스트
Modules/
  Core/
    Domain/                 엔티티, 에러, Repository 프로토콜, UseCase (+ DomainTesting: 스텁·픽스처)
    Data/                   Repository 구현(원격, 설정), DTO 변환
    Networking/             OpenAPI 생성 클라이언트(OpenAPI/server-openapi.json), 미들웨어 (+ NetworkingTesting: 기록용 관찰자)
    Auth/                   토큰 모델·저장소·갱신·세션 상태(AuthSession) (+ AuthTesting: 인메모리·실패 저장소, AuthDemo: Keychain 저장·세션 상태 전이)
    Persistence/            키-값 설정(UserDefaults) (+ PersistenceTesting: 인메모리 저장소, PersistenceDemo: 재실행 뒤 디스크 값 확인)
    Diagnostics/            진단 타입, 중복 억제 보고기, 로그 싱크 (+ DiagnosticsTesting: 스파이)
    Tracking/               이벤트 기록 프로토콜, 로그 기록기 (+ TrackingTesting: 스파이)
    FeatureFlags/           Bool 플래그 선언·조회 프로토콜, 기본값 제공자 (+ FeatureFlagsTesting: 스텁)
    Navigation/             Routing(이동 요청), Route(마커), PresentationStyle, 데모용 단독 Router (+ NavigationTesting: SpyRouter, NavigationDemo: 스택·모달 조작)
    DesignSystem/           토큰, 컴포넌트, 스냅샷 테스트 (+ DesignSystemDemo: 카탈로그 앱)
    Push/                   푸시 payload 규약과 알림 첨부 판정. 앱과 알림 익스텐션이 함께 쓴다
  Features/
    Home/                   홈(여행 목록). 각 피처는 Interface(Route) / 구현 / Tests / Demo 로 나뉜다
    Login/                  시작 화면, 소셜 로그인, 약관 동의, 강제 업데이트, 심사용 로그인
    Trip/                   여행 만들기·상세, 초대, 후보·반응, 일정, 확정
    My/                     내 정보, 프로필 변경, 회원 탈퇴
Configurations/             환경별 xcconfig (Debug, Staging, Release, ClientKeys, Signing)
  Firebase/<구성>/          구성별 GoogleService-Info.plist
Tuist/
  Package.swift             외부 패키지(OpenAPI 런타임, Firebase, 카카오, 네이버). Package.resolved 는 커밋한다
  Templates/                new-module.sh 가 쓰는 core / feature 모듈 템플릿
  ProjectDescriptionHelpers/
    AppConstants.swift      앱 이름, 번들 ID 접두사, URL 스킴, 배포 타깃, 클라이언트 키 목록
    Module.swift            모듈 등록부, 경로, 의존 규칙(mayDepend)
    Project+Templates.swift feature / core / app 템플릿, Staging 앱 스킴
    Scheme+Workspace.swift  <앱>-Workspace 스킴(모든 모듈 빌드·테스트)
    AppExtension.swift      앱 익스텐션 타깃 (알림 서비스, 위젯)
    Settings+Common.swift   공통 빌드 설정, MainActor 기본 격리 설정
Scripts/                    new-module, openapi-generate, module-graph, release, verify-templates 등
```

의존 방향과 각 모듈의 역할은 `Module.swift` 상단 주석에 그림으로 있다. 그림과 어긋나면 `mayDepend(on:)` 코드가 기준이고,
`tuist generate` 가 이 규칙을 강제한다. 모듈마다 쓰는 법은 그 모듈의 `README.md` 에 있다(Auth, DesignSystem, Diagnostics,
FeatureFlags, Navigation, Networking, Persistence, Tracking).

모든 타깃은 Swift 6 언어 모드라 동시성 검사가 에러로 강제된다. Core 모듈 중 DesignSystem 과 Navigation 만
`isMainActorByDefault: true` 로 기본 격리를 MainActor 로 켰다. 피처 모듈과 앱은 이 설정이 없으므로 뷰모델에 `@MainActor` 를 붙인다
(피처 템플릿의 뷰모델에는 이미 붙어 있다).

![모듈 의존 그래프(테스트 타깃·외부 패키지 제외)](images/module-graph.svg)

그래프는 `Scripts/module-graph.sh` 가 `tuist graph` 로 만든다(graphviz 필요). CI 가 최신인지 검사하지 않으므로
모듈이나 의존을 바꾸면 다시 돌려 함께 커밋한다.

## 화면 이동

MVVM + Router. 최상위는 TabView 이고, 이동 상태는 App 의 `AppRouter` 하나가 모두 가진다(선택된 탭, 탭별 스택, 모달 한 단계).
뷰모델은 Navigation 모듈의 `Routing` 프로토콜만 안다. `AppRouter` 가 탭·모달 문맥마다 `ScopedRouter` 를 만들어 `Routing` 으로 넘긴다.

```
뷰모델: router.push(TripRoute.detail(id:))         뷰모델은 Routing 만 안다(실체는 그 탭의 ScopedRouter)
  └─ AppRoute(route) → .trip(.detail(id:))         App 이 피처 Route 를 AppRoute 로 감싸 탭 스택에 쌓는다
       └─ NavigationStack(path:)
            └─ .appDestinations(container, router:)
                 └─ container.makeView(for: AppRoute, router:) → makeView(for: TripRoute) → 여행 상세 화면
```

- Route 는 각 피처 Interface 의 enum 이고 Navigation 의 `Route`(Hashable)를 채택한다. 연관값에는 식별자만 담는다.
- 다른 피처로 갈 때도 그 피처 Interface 의 Route 를 push 한다. 피처끼리 구현을 import 하지 않는다.
- `Routing` 은 `push`, `pop`, `popToRoot`, `present(_:style:)`(`.sheet`/`.fullScreenCover`), `dismiss` 를 갖는다.
  모달은 한 단계만 띄우고(이미 떠 있으면 교체), 모달 안에도 자기 스택이 있다. 모달 안 화면은 그 모달에 묶인 라우터를 받으므로
  push 가 뒤의 탭 스택에 쌓이지 않고, 모달이 닫힌 뒤 늦게 온 요청은 무시된다.
- 라우터가 띄우지 않는 가벼운 표시(알림 창, 확인 다이얼로그, 토스트)는 각 화면이 자기 상태로 띄운다.
- 피처 데모 앱은 `AppRouter` 를 볼 수 없으므로 Navigation 의 단독 `Router` 로 스택 하나를 흉내 낸다.

**화면을 추가할 때**

1. 피처 Interface 의 Route 에 case 를 더한다.
2. 뷰모델에서 `router.push(...)` 나 `router.present(...)` 로 요청한다. 테스트는 NavigationTesting 의 `SpyRouter` 로 확인한다.
3. `App/Sources/DI/AppContainer+<Feature>.swift` 의 `makeView(for: <Feature>Route)` 에 화면을 연결한다.

**피처를 추가할 때**는 위에 더해 App 에서 다음을 늘린다.

1. `App/Sources/Navigation/AppRoute.swift`: case(`.profile(ProfileRoute)`)와 `init?(_:)` 의 캐스팅 분기.
   캐스팅 분기가 빠지면 push·present 가 디버그에서 `assertionFailure` 로 멈추고 릴리스에서는 무시된다.
2. `App/Sources/DI/AppContainer+Navigation.swift`: `makeView(for: AppRoute, router:)` 의 분기. `switch` 라 case 만 더하고
   분기를 빼먹으면 컴파일 에러가 난다. 화면이 다시 이동하면 받은 `router` 를 넘긴다.
3. (딥링크로 열 때) `DeepLinkParser` 의 탭 분기와, 피처 Interface 의 `init?(pathComponents:)`(예: `TripRoute`)
4. `App/Tests/AppRouteTests.swift` 에 새 Route 가 감싸지는지 확인하는 테스트

**탭을 추가할 때**는 `AppTab` 에 case 를, `TabRootView.root` 에 그 탭의 루트 화면을 더한다.

### 딥링크와 푸시 이동

모든 링크는 `AppRouter.handle(_:)` 한 입구로 들어온다. 커스텀 스킴(`travelplanner://home/trips/42`, `AppConstants.urlScheme`)과
푸시 payload 의 `link`(`AppDelegate` → `PushPayload.link`)가 여기로 온다.

- 초대 링크(`travelplanner://invite/<코드>`)는 탭 아래가 아닌 최상위 링크로, 홈 위에 전체 화면 모달로 뜬다.
- `DeepLinkParser` 가 첫 세그먼트로 탭을 고르고 나머지를 피처 Interface 의 `init?(pathComponents:)` 에 맡긴다. URL 형식은 피처가 소유한다.
  해석할 수 없는 URL 은 무시한다.
- 링크를 열면 모달을 닫고 그 탭으로 가서 탭 스택을 링크의 경로로 바꾼다.
- 루트 화면이 뜨기 전(콜드 스타트)이나 `DeepLinkGate` 가 거부한 링크는 마지막 하나만 보류했다가 `markReady()`·`resumePending()` 에서 연다.
  지금 게이트는 모두 허용한다(`AllowAllDeepLinkGate`). 로그인이 필요한 목적지가 생기면 세션을 보는 게이트로 바꾸고, 로그인 뒤 `resumePending()` 을 부른다.
- 파서는 `https://<도메인>/home/trips/42` 형태도 같은 경로로 해석하지만, 유니버설 링크를 받으려면 Associated Domains 엔타이틀먼트와
  서버의 `apple-app-site-association` 이 따로 필요하다. 아직 없다.

## UseCase

규칙이 있는 조회는 뷰모델이 Repository 대신 Domain 의 UseCase 프로토콜에 의존한다.
지금은 UseCase 가 없다. 여행·회원 화면은 아래 기준에 따라 Repository 에 직접 의존한다.

- UseCase 는 Domain 에 둔다. Foundation 외에는 import 하지 않는다.
- **만드는 기준**: 도메인 규칙(정렬·필터·검증)이 있거나 Repository 를 둘 이상 조합할 때.
  Repository 를 그대로 전달만 하는 UseCase 는 만들지 않는다. 그때는 뷰모델이 Repository 에 직접 의존해도 된다.
- 이름은 `<동사><대상>UseCase`(프로토콜), `Default<...>UseCase`(구현), `Stub<...>UseCase`(DomainTesting)다.
- 규칙은 `Default...UseCase` 테스트(DomainTests, DomainTesting 의 `Stub...Repository` 사용)가 검증한다.
  뷰모델 테스트는 `Stub...UseCase` 로 결과만 정하고 규칙을 다시 검증하지 않는다.
- 조립은 App 이 한다(`AppContainer+<Feature>.swift`).

## API 추가

서버 API 는 OpenAPI 명세에서 Swift 클라이언트를 생성해 쓴다. 생성기는 빌드 플러그인이 아니라 CLI 로 돌고,
생성물(`Modules/Core/Networking/Sources/Generated/*.generated.swift`)을 커밋한다.

1. `Scripts/openapi-fetch.sh <spec-url>` 로 서버 명세(`Modules/Core/Networking/OpenAPI/server-openapi.json`)를 다시 받는다. base URL 은 명세에서 쓰지 않는다(`API_BASE_URL` 로 주입).
2. `Scripts/openapi-generate.sh` 로 생성물을 다시 만든다. 원본의 결함은 생성 직전에 `OpenAPI/openapi-patch.jq` 가 보정한다
   (무엇을 왜 고치는지는 Networking README 의 "보정 규칙"). 생성 파일이 늘면 `mise exec -- tuist generate --no-open` 을 돌린다.
   원본·생성물을 함께 커밋한다. CI 의 `lint` 가 `--check` 로 명세와 생성물이 같은지 본다.
3. 토큰 없이 부르는 operation 이면 `Networking/Sources/Middleware/PublicOperation.swift` 에도 적는다. 나머지는 `AuthMiddleware` 가
   헤더를 넣고 401 이면 한 번 갱신한다.
4. Domain 에 Repository 프로토콜(필요하면 UseCase)을, Data 에 생성 타입 → 도메인 엔티티 변환과 구현을 둔다
   (`RemoteMemberRepository`, `Components.Schemas.MemberResponse+Domain.swift` 가 견본). 피처는 생성 타입을 보지 않는다.
5. App 의 `AppContainer` 에서 구현을 만들어 넘긴다.

미들웨어(로그, 요청 ID, 재시도, 인증)와 설정은 [Networking README](../Modules/Core/Networking/README.md) 에 있다.

## 환경 (Debug / Staging / Release)

| 구성 | 용도 | 최적화 | 번들 ID | 표시 이름 | 서버 | Firebase | APNs |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Debug | 로컬 개발, 테스트 | 없음 | `com.kyh.travelplanner` | 위디 Dev | `api.wedy.co.kr` | 쓰지 않음 | development |
| Staging | QA·내부 배포 | Release 와 같음 | `com.kyh.travelplanner` | 위디 Stg | `api.wedy.co.kr` | `Release/` 를 같이 씀 | production |
| Release | App Store | 최적화 | `com.kyh.travelplanner` | 위디 | `api.wedy.co.kr` | `Configurations/Firebase/Release/` | production |

- 값은 `Configurations/<구성>.xcconfig` 에 있다. 서버는 아직 하나라 세 구성이 같은 주소를 쓴다.
- **번들 ID 접미사**: 출시 전까지 세 구성이 같은 번들 ID 를 써서 기기에서 서로 덮어쓴다. 출시 뒤 나눌 때
  `BUNDLE_ID_SUFFIX` 를 Debug 는 `.dev`, Staging 은 `.stg` 로 바꾸고 `Configurations/Firebase/Staging/` 을 만든다.
  소셜 로그인 콘솔(카카오·네이버)에도 새 번들 ID 를 등록한다. `grep -rn "출시 후 되돌림" Configurations` 로 고칠 곳을 찾는다.
- Staging 은 컴파일 조건이 Release 와 같다. `#if STAGING` 같은 분기를 만들지 않고, 환경 차이는 xcconfig →
  Info.plist 값으로만 낸다. 그래야 QA 가 본 코드 경로와 배포되는 코드 경로가 같다.
- Staging 으로 실행·아카이브하려면 `TravelPlanner-Staging` 스킴을 쓴다. 명령줄에서는
  `./.claude/scripts/xcbuild.sh build -configuration Staging` 이다.
- 외부 패키지도 같은 구성 이름을 갖도록 `Tuist/Package.swift` 의 `baseSettings` 에 적어 두었다.
  구성을 더하거나 이름을 바꾸면 `Settings+Common.swift` 와 이곳을 함께 고친다.
- Firebase 설정 파일은 `Configurations/Firebase/README.md` 를 본다. 빌드 단계가 구성에 맞는 파일을 번들에 복사하고,
  없으면 Firebase 는 로그로만 동작한다. dSYM 업로드도 Staging·Release 에서 돈다.

## 앱 익스텐션

`Project.app(extensions:)` 에 `AppExtension` 을 넘기면 타깃을 만들고 앱에 포함한다(`AppExtension.swift`).

```swift
extensions: [
    .notificationService(dependencies: [.module(.core("Push"))]),
    // .widget(name: "Widget", entitlements: .dictionary(["com.apple.security.application-groups": ["group.<번들 ID>"]])),
]
```

- 소스는 `App/Extensions/<Name>/Sources/` 에 둔다. 번들 ID 는 `<앱 번들 ID>.<name 소문자>` 이고,
  버전·환경 접미사·서명은 앱과 같은 xcconfig 를 따른다.
- 모듈 의존은 앱과 같은 규칙이다(`*Testing` 불가). 앱과 나눌 로직은 익스텐션에 복사하지 않고 Core 모듈로 둔다.
  익스텐션 타깃에는 테스트 타깃이 없으므로, 검증할 로직도 모듈로 빼서 모듈 테스트로 확인한다(예: `PushPayloadTests`, `PushImageAttachmentTests`).
- 샘플 `NotificationService` 는 payload 의 `image_url`(https 만)을 내려받아 첨부한다. 알림에 `mutable-content: 1` 이
  있어야 불린다. 다운로드는 20초에서 끊어 시스템 제한(약 30초) 전에 항상 돌아온다.
- 위젯·공유 익스텐션처럼 앱과 데이터를 나누면 앱과 익스텐션 양쪽 `entitlements` 에 같은 App Group 을 넣는다.

## 서명, 푸시, Privacy Manifest

**코드 서명**은 `Configurations/Signing.xcconfig` 한 곳에서 정한다(자동 서명). `DEVELOPMENT_TEAM` 의
Team ID 는 비밀 값이 아니고 팀 전원이 같은 값을 쓴다. 실기기 실행과 Archive 에만 필요하다. 개인 팀으로 기기에서 돌려볼 때처럼 나만 다른 값을 써야 하면
`Configurations/Signing.local.xcconfig`(커밋하지 않음)에 같은 키를 적는다.

**푸시**는 앱 타깃 엔타이틀먼트의 `aps-environment` 가 xcconfig 의 `APS_ENVIRONMENT`
(Debug `development`, Staging·Release `production`)를 따른다. 데모 앱에는 넣지 않는다.

- `AppDelegate` 가 실행할 때마다 APNs 에 등록한다. 토큰은 지금은 로그로만 남긴다
  (`didRegisterForRemoteNotificationsWithDeviceToken`). 서버 API 가 생기면 거기서 넘긴다.
- 배너·소리 권한 요청(`UNUserNotificationCenter.requestAuthorization`)은 하지 않는다. 첫 실행에 바로 묻지 말고
  제품이 정한 화면에서 요청한다. 권한이 없으면 토큰은 받지만 알림이 보이지 않는다.
- 알림 탭 → 딥링크 이동은 `PushPayload`(Push 모듈)와 `AppRouter` 가 맡는다(위 "화면 이동").
- 표시 전 이미지 첨부는 `NotificationService` 익스텐션이 맡는다(위 "앱 익스텐션").
- 1.0.0 은 푸시 알림을 제공하지 않는다. 토큰 전송과 권한 요청은 다음 버전에서 붙인다.
- 실기기에 설치하려면 개발자 계정의 App ID 에 Push Notifications·Sign in with Apple 기능이 켜져 있어야 한다.

**Privacy Manifest**는 `App/Resources/PrivacyInfo.xcprivacy` 다. 모듈은 정적 프레임워크로 앱에 링크되므로 모듈 코드의
Required Reason API(UserDefaults, 파일 타임스탬프, `systemUptime` 등) 사용도 여기에 사유 코드와 함께 적는다.
외부 SDK 는 자기 매니페스트를 가져온다. 합쳐진 결과는 Archive 후 Organizer 의
"Generate Privacy Report" 로 확인한다. 파일이 번들에 실리고 plist 로 읽히는지는 `PrivacyManifestTests` 가 확인한다.

## 스킴

Tuist 는 프로젝트마다 스킴 하나를 만든다. 데모 타깃은 그 프로젝트 스킴의 실행 대상이다.

| 스킴 | 실행(⌘R) | 테스트(⌘U) |
| --- | --- | --- |
| `TravelPlanner` | 앱 | 앱 테스트와 UI 스모크 테스트 |
| `TravelPlanner-Staging` | 앱 (Staging) | 없음. Staging 아카이브(QA 배포)용 |
| `TravelPlanner-Workspace` | 앱 | 모든 모듈의 테스트와 앱 UI 스모크 테스트 (빌드는 앱·모듈·데모 앱만. `Scheme+Workspace.swift`. 배포 아카이브는 `TravelPlanner` 스킴으로) |
| `Home`, `Login`, `Trip`, `My` | `<Name>Demo` | `<Name>Tests` |
| `DesignSystem` | DesignSystemDemo (카탈로그) | DesignSystemTests |
| `Navigation` | NavigationDemo (Router 스택·모달) | NavigationTests |
| `Persistence` | PersistenceDemo (재실행 뒤 UserDefaults 값) | PersistenceTests |
| `Auth` | AuthDemo (Keychain 토큰·세션 상태 전이) | AuthTests |
| `NotificationService` | 익스텐션 (실행 시 호스트 앱을 고른다) | 없음 |
| 그 밖의 모듈(`Domain`, `Data`, `Networking` …) | 없음 | `<Name>Tests` |

리소스가 있는 모듈에는 Tuist 가 리소스 번들용 스킴(`Home_Home` 처럼 `<Name>_<Name>`)도 만든다. 직접 쓸 일은 없다.

데모 앱은 단위 테스트로는 확인할 수 없고 실제로 띄워 봐야 보이는 동작(실제 화면 전환, 실제 디스크, 실제 Keychain)이
있는 모듈에만 둔다. Domain·Data 는 프로토콜과 구현이라 화면이 없고, Data 를 띄우면 앱을 다시 만드는 셈이다.
Networking 은 서버가 필요하고 미들웨어는 테스트가 덮는다. Diagnostics·Tracking 은 로그 한 줄, FeatureFlags 는
기본값 제공자, Push 는 파싱 함수뿐이라 테스트로 충분하다.

**UI 스모크 테스트**(`App/UITests`, `TravelPlannerUITests`)는 앱을 실제로 띄워 탭 전환, 초대 딥링크, 세션, 강제 업데이트, 심사용 로그인 같은 큰 흐름만 확인한다.
`-UITestSkipOnboarding` 같은 인자로 실행하면 앱이 서버·소셜 SDK 대신 스텁 저장소(`UITestAuthRepository`, `UITestTripRepository` 등)를 쓴다.
이 분기는 DEBUG 에서만 켜지고 Release 에는 코드가 없다. 앱과 테스트가 공유하는 인자·식별자는
`App/Sources/DI/UITestLaunchArgument.swift` 한 파일에 있고 두 타깃이 함께 컴파일한다.

```bash
./.claude/scripts/xcbuild.sh test -only-testing:TravelPlannerUITests
```

## 모듈 추가

```bash
Scripts/new-module.sh feature Profile --demo
Scripts/new-module.sh core Payments --testing
mise exec -- tuist generate
```

형식은 `Scripts/new-module.sh <feature|core> <Name> [--demo] [--testing] [--resources]` 이다.
이름은 대문자로 시작하는 영숫자(UpperCamel)다.

| 옵션 | 만드는 것 | `Project.swift` |
| --- | --- | --- |
| `--demo` | `Demo/Sources/<Name>DemoApp.swift`, `Module.withDemoApp` 등록 | `hasDemoApp: true` |
| `--testing` | `Testing/Sources/` 의 픽스처(다른 모듈의 테스트·데모용) | `hasTestingSupport: true` |
| `--resources` | `Resources/Localizable.xcstrings` | `hasResources: true` |

직접 하는 일:

- 피처는 `App/Project.swift` 의 `dependencies` 에 `.module(.feature("Name"))` 와
  `.module(.featureInterface("Name"))` 를 추가하고, App 이 `<Name>Route` 를 화면으로 바꾸도록 연결한다
  (위 "화면 이동"의 **피처를 추가할 때**). 탭으로 노출하면 **탭을 추가할 때**도 따른다.
- 새 Core 모듈은 `.core("Name")` 으로 참조한다(`.module(.core("Payments"))`). 기존 Core 모듈은 이름 있는 case 그대로다.
- 새 Core 모듈을 다른 모듈이 쓰거나, 이 모듈(테스트·데모 포함)이 다른 모듈을 쓰면
  `Module.swift` 의 `mayDepend(on:)` 에 `(.feature, .core("Payments"))`, `(.core("Payments"), .domain)` 같은 규칙을 더한다.
  없으면 generate 가 문구 없이 멈춘다. App 은 규칙 없이 의존할 수 있다.
- 모듈이 늘었으니 `Scripts/module-graph.sh` 로 이 문서의 의존 그래프를 다시 만든다.
- `Project+Templates.swift` 나 DesignSystem API 를 바꾸면 템플릿(`Tuist/Templates/`)이 따라가지 못할 수 있다.
  `Scripts/verify-templates.sh` 가 작업 트리 사본에서 모든 옵션으로 모듈을 만들어 generate·inspect·빌드·테스트까지 해 본다
  (원본은 건드리지 않는다). CI 도 `Tuist/**` 등이 바뀐 PR 에서 같은 검사를 돈다.

스크립트가 하는 일(손으로 할 때도 같다):

1. `Tuist/Templates/<feature|core>` 템플릿으로 `Modules/Features/<Name>/` 또는 `Modules/Core/<Name>/` 에
   `Project.swift`(`Project.feature(...)` / `Project.core(...)`)와 샘플 소스·테스트를 만든다.
   이미 같은 이름의 폴더나 등록이 있으면 아무것도 바꾸지 않고 멈춘다.
2. `Module.swift` 의 `Module.all` 에 등록한다. 데모 앱을 켜면 `Module.withDemoApp` 에도 넣는다.
   두 목록 끝의 마커 주석 바로 위에 넣으므로 마커를 지우거나 옮기지 않는다.
   워크스페이스 스킴이 이 목록으로 빌드·테스트 대상을 정하므로, 빠지거나 어긋나면 `tuist generate` 가 멈춘다.
3. 옵션을 켠 폴더만 남긴다. 템플릿이 기대하는 폴더는 다음과 같다.

   | 폴더 | 언제 |
   | --- | --- |
   | `Sources/`, `Tests/` | 항상 |
   | `Interface/Sources/` | feature |
   | `Resources/` | `hasResources: true` |
   | `Testing/Sources/` | `hasTestingSupport: true` |
   | `Demo/Sources/` (`@main` 포함) | `hasDemoApp: true` |
   | `README.md` 등 `*.md`, `docs/` | 선택. 있으면 빌드와 무관하게 Xcode 탐색기에 자동으로 보인다 |

만든 뒤 import 를 늘리면 `enforceExplicitDependencies` 때문에 그 모듈을 해당 타깃의
`*Dependencies` 에 모두 적어야 한다. 빠지면 `tuist generate` 가 실패한다.
반대로 import 하지 않는 모듈을 적으면 CI 의 `tuist inspect dependencies` 가 중복 의존으로 실패한다.
자기 `<Name>Testing` 도 마찬가지다. 템플릿은 자동으로 연결하지 않으므로, 자기 테스트·데모가 그 픽스처를
import 하게 되면 `testDependencies`/`demoDependencies` 에 `.testing(.core("Name"))`(피처는 `.testing(.feature("Name"))`)를 적는다.

## 코드 스타일

- 포맷은 swiftformat(`.swiftformat`), 린트는 SwiftLint(`.swiftlint.yml`)가 기준이다.
  둘이 겹치는 규칙(trailing comma, 수식어 순서)은 swiftformat 이 맡는다.
- 저장소는 항상 `swiftformat .` 을 돌린 상태를 유지한다. 규칙을 바꾸면 전체를 다시 포맷해서 별도 커밋으로 남긴다.

## 문제 해결

**`tuist generate` 가 실패한다** — 원인은 대개 셋 중 하나다.

- `enforceExplicitDependencies`: import 하는 모듈이 해당 타깃의 `*Dependencies` 에 빠져 있다. 에러 메시지가 타깃과 의존성을 알려준다.
- 의존 규칙(`mayDepend(on:)`) 위반이나 등록부(`Module.all`, `Module.withDemoApp`) 불일치: 매니페스트가 `fatalError` 로 멈추는데,
  Tuist 가 그 문구를 보여 주지 않고 실패한 `Project.swift` 경로만 낸다. 오류에 찍힌
  `xcrun swift ... Project.swift --tuist-dump` 명령을 그대로 실행하면 `[의존 규칙]` 으로 시작하는 이유가 보인다.
- Xcode 메이저가 `Tuist.swift` 의 `compatibleXcodeVersions`(27.x)와 다르다.

**Xcode 에서 정의 이동이 안 된다** — `buildServer.json` 이 없거나 낡았다.
README "시작하기" 의 `xcode-build-server config` 를 다시 실행한 뒤 한 번 빌드한다.

**앱은 빌드되는데 데모 타깃이 깨져 있다** — `TravelPlanner` 스킴은 앱과 그 의존성만 빌드해서
데모 앱(`Module.withDemoApp` 에 등록된 모든 `<Name>Demo`)의 컴파일 에러를 놓친다. `TravelPlanner-Workspace` 는 데모까지
포함하므로, 커밋 전 검증은 이 스킴으로 한다(`.claude/scripts/xcbuild.sh` 가 쓰는 스킴이다).

Claude Code 쪽 문제(훅이 안 돈다, LSP 가 붙지 않는다 등)는
[.claude/README.md](../.claude/README.md) 의 "문제 해결" 을 본다.
