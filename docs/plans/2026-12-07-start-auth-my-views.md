# 시작·인증·마이 7개 화면 뷰 구현 (묶음 2)

## 목표

Figma `WrnhhtXr8EEUVUhKy7uIkP` Page 1 > Rectangle 3(디자인- 1차)의 묶음 2 화면 7개를 iOS 17 SwiftUI 뷰로 구현하고,
앱 시작 흐름과 마이 탭에 연결한다. 서버 연동 없이 표시용 상태와 샘플로 그린다.

| 노드 | 화면 | 완료 기준(시뮬레이터에서 관찰) |
|---|---|---|
| 86:1437 | 1.1 스플래시 | 앱을 켜면 스플래시가 잠깐 보이고 로그인 화면으로 바뀐다 |
| 86:1442 | 1.6 약관 동의 | 로그인 버튼 → 약관 화면 push. 전체 동의가 4개 항목을 함께 켜고 끈다. 필수 3개가 켜져야 "동의하고 시작"이 켜지고, 누르면 홈 탭이 뜬다. 뒤로 가면 로그인 화면이다 |
| 86:1501 | 1.3 탈퇴 계정 차단 | 실행 인자 `-SampleWithdrawnAccount`로 켜면 로그인 버튼이 약관 대신 차단 시트를 띄운다. "확인"이 시트를 닫는다 |
| 86:1476 | 1.4 홈 · 여행 없음 | 실행 인자 `-SampleEmptyHome`으로 켜면 홈이 빈 상태로 그려진다. "새 여행 만들기"가 여행 만들기를 push 한다 |
| 86:2209 | 8.1 마이 | 마이 탭 루트가 자리표시자 대신 마이 화면이다. 마케팅 스위치가 켜고 꺼진다. "로그아웃"이 로그인 화면으로 돌아간다 |
| 86:2248 | 8.6 프로필 변경 | "프로필 변경" → push. 단색 6개·캐릭터 6개 중 하나를 고르면 큰 아바타가 바뀐다. 닉네임 카운터 "n/13", 규칙 위반이면 오류 문구와 "저장" 비활성. "저장"은 pop |
| 86:2283 | 8.3 회원 탈퇴 | "회원 탈퇴" → push. "위 내용을 확인했어요"를 켜야 "탈퇴하기"가 켜지고, 누르면 로그인 화면으로 돌아간다 |

공통: 빌드·유닛 테스트·UI 스모크가 통과한다. 기존 UI 스모크 4개는 실행 인자로 스플래시·약관을 건너뛰어 지금과 같은 경로로 통과한다.

## 범위 밖

- **서버 연동 전부.** `AuthRepository`·`MemberRepository`·`TermsRepository`·`SettingsRepository`는 쓰지 않는다. UseCase도 만들지 않는다.
  약관 목록·동의 저장, 닉네임 저장, 탈퇴 호출, 로그아웃 토큰 삭제, 탈퇴 계정 판정(`AuthError`에 대응 케이스 없음)은 다음 계획이다.
- 로그인·약관 동의 여부 저장(`@AppStorage` 등). 로그인 상태는 지금처럼 메모리에만 있다. 그래서 로그인할 때마다 약관 화면이 나온다(샘플 흐름).
- Sign in with Apple 토큰 revoke, 카카오 연결 끊기(서버 작업).
- 약관 "보기"·약관 및 정책·고객센터·고객센터 문의·초대코드로 참여하기의 목적지. 버튼만 두고 동작은 비운다(묶음 1 D13과 같은 기준).
- 사진으로 아바타 만들기(`PhotosPicker`). 시안은 정해진 단색·캐릭터만 있다.
- 통계 카드(7.4). 묶음 3(86:2136) 화면에서만 쓰므로 묶음 3 계획으로 넘긴다.
- 로그아웃·탈퇴 확인 팝업, 탈퇴 완료 화면. 이번 7화면 시안에 없다.
- 홈 앱바의 프로필 버튼 동작(마이 탭 전환). 피처가 탭을 바꾸는 창구가 없어 이번에 만들지 않는다.
- 캐릭터 5종(sun, yhat, camera, boba, wink)과 sleep·tired·main 일러스트의 실제 이미지. 자리표시자로 둔다.
- 다크 모드, 지역·날짜 피커, 카카오 공유(이전 계획과 같음).

## 전제

구현 세션은 이 문서만 읽는다. 아래가 조사에서 확인한 사실이다.

### 환경·브랜치

- iOS 17.0, Swift 6.0 언어 모드(`Tuist/ProjectDescriptionHelpers/AppConstants.swift:23`). 폴백이 필요한 API는 쓰지 않는다.
- `develop`에서 `feature/start-auth-my-views`를 따고 PR은 `develop`으로 연다. 이 문서는 아직 커밋되지 않았다. 작업 브랜치의 첫 커밋에 함께 넣는다.
- 외부 UI 라이브러리는 없다(SPM은 openapi runtime/urlsession, http-types, Firebase뿐). 새 의존성을 더하지 않는다.
- 이번에 **새 피처 모듈 `My`(+`MyInterface`)를 만든다.** 나머지는 DesignSystem, Login(+Interface), Home, App을 고친다.

### Figma 사실과 한계

- Figma MCP는 Starter 요금제 호출 한도가 있다. 묶음 1 조사 때 한도에 걸렸다. 이번 조사에서는 `get_screenshot` 4회(1442·1501·2209·2283)로 걸리지 않았다.
  구현 중 호출은 **86:2248 `get_design_context` 1회**(아바타 6색 값)만 계획한다. 걸리면 아래 근사 토큰으로 가고 리뷰 기록에 "시안 대조 필요"로 남긴다.
- 화면 캡처와 노트는 저장소 밖 공유 노트 폴더에 있다:
  `/Users/kyh/Library/Application Support/Claude/side-session-notes/local_d2589d74-18bd-4903-9265-a20fdb21b940/`
  - `figma-captures/86-1437_splash.png`, `86-1476_home-empty.png`, `86-2248_profile-edit.png`. 문구·배치는 이 캡처를 기준으로 옮긴다.
  - `figma-remaining-screens.md`에 화면별 텍스트·크기 메모가 있다.
- 화면별 사실(조사에서 확인):
  - **1.1 스플래시 86:1437**: 일러스트 자리 `IMG:main` 150×141, "[앱 이름]", "어디 갈지는 같이, 정리는 한 번에". 배경색은 캡처로 확인한다(흰색이면 런치 화면 설정 변경 없음).
  - **1.6 약관 동의 86:1442**: 뒤로 버튼, 큰 제목 2줄, 부제 "닉네임은 가입하면 자동으로 만들어져요", 전체 동의 박스(342×54), 체크박스 4행([필수]×3, [선택] 마케팅, 각 행 오른쪽 "보기"), 안내 "마케팅 수신은 마이에서 언제든 바꿀 수 있어요", 하단 CTA "동의하고 시작". 이 화면은 캡처가 저장소 밖 폴더에도 없다. 큰 제목과 필수 3개 항목의 정확한 문구는 구현 중 확인한다(86:1442 `get_screenshot` 1회 추가 허용).
  - **1.3 탈퇴 계정 차단 86:1501**: 기존 노트의 "알림 카드"가 아니라 **로그인 화면 위 dim + 하단 시트**다. 제목 "탈퇴 처리된 계정이에요", 설명 "복구는 고객센터로 문의해주세요. 탈퇴 후 30일까지 복구할 수 있어요.", 버튼 회색 "확인" + 보라 "고객센터 문의".
  - **1.4 홈 빈 상태 86:1476**: 앱바는 앱 이름만(프로필 아이콘 없음), 인사 문구 없음. 일러스트 `IMG:sleep` 170×123, "아직 여행이 없어요", 부제 2줄, CTA "새 여행 만들기"(채움) + "초대코드로 참여하기"(외곽선), 안내 2줄, 탭 막대.
  - **8.1 마이 86:2209**: 제목 "마이", 아바타 + 닉네임 + "카카오 계정으로 로그인" + "프로필 변경" 외곽선 캡슐, 섹션 "설정"(마케팅 정보 수신 스위치, 약관 및 정책, 고객센터), 섹션 "계정"(로그아웃, 회원 탈퇴 — 회색 글자), 탭 막대.
  - **8.6 프로필 변경 86:2248**: 내비 제목, 큰 원형 아바타(단색 보라), "아이콘" > "단색" 원 6개(보라/파랑/노랑/초록/주황/회색), "캐릭터" 원 6개(cap/sun/yhat/camera/boba/wink, 44pt), "닉네임" 박스형 입력(외곽선 보라, "6/13" 카운터), 규칙 "2~13자 · 특수문자, 이모지, 띄어쓰기는 쓸 수 없어요", CTA "저장".
  - **8.3 회원 탈퇴 86:2283**: 내비 제목, 큰 제목 2줄, 오른쪽 위 일러스트 `IMG:tired` 96×54, 불릿 5행(구분선 포함), 체크 "위 내용을 확인했어요", CTA "탈퇴하기".

### 저장소에서 확인한 사실

- **로그인 게이트**: `App/Sources/Navigation/RootView.swift:19-30`. `@State private var isSignedIn = false` 하나로 `tabs`와 `container.makeLoginView { isSignedIn = true }`를 바꾼다.
  `tabs`에 `.onAppear { router.markReady() }`가 붙어 있다. 모달 바인딩(`.sheet(item: $router[presented: .sheet])`, `.fullScreenCover`)은 `tabs` 안에만 있다.
- **AppRouter**: `App/Sources/Navigation/AppRouter.swift`. `@MainActor @Observable`. `selectedTab`, `paths: [AppTab: [AppRoute]]`, `presented: PresentedRoute?`,
  딥링크 보류(`pending`, `isReady`, `markReady()`, `resumePending()`), `router(for:)`/`router(forPresented:)`가 `ScopedRouter`를 캐시한다.
  `AppDelegate.swift:17`이 `AppRouter(gate: AllowAllDeepLinkGate())`로 만든다. 파일 머리 주석의 원칙: "라우팅 상태는 모두 AppRouter".
- **ScopedRouter**: `App/Sources/Navigation/ScopedRouter.swift`. `Scope`는 `.tab(AppTab)`, `.presented(PresentedRoute.ID)`. `updatePath`와 `isActive(in:)`가 scope별로 분기한다.
- **AppRoute**: `App/Sources/Navigation/AppRoute.swift`. `case trip(TripRoute)`만 있다. 주석(12-13줄): HomeRoute·LoginRoute는 case가 없어 감싸지 않는다. 피처를 더하면 case와 `init?(_:)` 분기를 함께 늘린다.
- **AppContainer.makeView(for: AppRoute, router:)**: `App/Sources/DI/AppContainer+Navigation.swift:15-20`. `View+AppDestinations.swift`가 스택 루트에 `navigationDestination(for: AppRoute.self)`를 붙인다.
- **LoginRoute**: `Modules/Features/Login/Interface/Sources/LoginRoute.swift:13` 빈 enum. 주석이 "약관·회원가입처럼 로그인 흐름 안에서 push 할 화면이 생기면 case를 더한다"고 적는다.
- **Login 모듈**: `Sources/LoginView.swift`(`init(onSelect: (LoginOption) -> Void)`), `LoginOption.swift`, `SocialLoginButton.swift`. `Project.swift` 의존은 designSystem뿐(Navigation 없음). 데모 앱 있음.
- **마이 탭 자리표시자**: `App/Sources/Navigation/TabRootView.swift:30-33`. `AppStatusView.empty` + `.accessibilityIdentifier(UITestLaunchArgument.myPlaceholderIdentifier)`.
  `AppTab.swift:13-14`의 `.my` 주석과 `UITestLaunchArgument.swift`의 `myPlaceholderIdentifier` 주석이 "자리표시자"라고 적는다.
- **HomeView**: `Modules/Features/Home/Sources/HomeView.swift:22-47` 한 `ScrollView`에 앱바·인사·액션 카드·계획 중/확정 섹션. 섹션은 빈 배열이면 숨길 뿐 빈 상태 분기는 없다.
  `HomeViewState(nickname:plannedTrips:confirmedTrips:)`, 샘플은 `HomeViewState+Sample.swift`. 앱은 `AppContainer+Home.swift`에서 `.sample`을 넣는다.
  Home 에셋 `homeCap`은 Home 리소스 번들에 있고 `HomeAsset.homeCap.swiftUIImage`로 읽는다(`Image(.homeCap)`은 메인 번들을 찾는다).
- **DesignSystem에 이미 있는 것**(`Modules/Core/DesignSystem/Sources/`):
  - `Overlays/AppFittedSheet.swift`, `Overlays/AppConfirmSheetLayout.swift`(`init(title:message:detail:actions:)`) → 탈퇴 차단 시트.
  - `Styles/AppButtonStyles.swift`: `.appPrimary`, `.appSecondary`, `.appMuted`(회색), `.appDestructive`, `.appCapsule`, `.appTextButton`.
  - `Styles/AppToggleStyle.swift`: `AppSwitchToggleStyle()`, `AppCheckboxToggleStyle(alignment:)` → 마케팅 스위치, 약관·탈퇴 체크.
  - `Views/AppListRow.swift`: `AppSectionHeader`, `AppListRow`, `AppChevron`, `AppRowDetail`, `AppDivider` → 마이 설정·계정 행.
  - `Views/AppTextField.swift:90`: `AppTextField(title:placeholder:text:state:helperText:...)`, `AppFieldState`(`.normal/.error/.success`). **글자 수 카운터 인자는 없다.**
  - `Views/AppIllustrationPlaceholder.swift`, `Views/AppStatusViews.swift`.
  - 색은 `Tokens/ColorTokens.swift` 팔레트(`neutral*`, `brand*`, `green`, `amber`, `red`, `blue`(+Subtle), `kakaoYellow`, `naverGreen`)와 시맨틱 토큰. 대비 쌍은 `Diagnostics/ColorTokenContrastPairs.swift`, `Tests/DesignTokenTests.swift`가 고정한다.
    **아바타 6색(보라·파랑·노랑·초록·주황·회색)에 맞는 토큰은 없다.**
  - 스냅샷: `Tests/ComponentSnapshotTests.swift`, `Tests/FlowComponentSnapshotTests.swift`, 카탈로그 `Demo/Sources/Catalog/Pages/*Catalog.swift`. 새 컴포넌트는 스냅샷과 카탈로그를 함께 늘리는 게 관행이다.
- **새 모듈 만들기**: `Scripts/new-module.sh`가 `Tuist/Templates/feature`로 `Modules/Features/<Name>/`을 만들고 `Tuist/ProjectDescriptionHelpers/Module.swift`의 `Module.all`(데모면 `withDemoApp`)에 등록한다(README "모듈 추가").
  App은 `App/Project.swift:16-21`에 `.module(.feature("My"))`, `.module(.featureInterface("My"))`를 직접 적는다. 모듈이 늘면 `Scripts/module-graph.sh`로 README 그래프를 다시 만든다.
  import를 늘리면 해당 타깃 `*Dependencies`에 모두 적는다(`enforceExplicitDependencies`). 안 쓰는 의존은 CI `tuist inspect dependencies`가 막는다.
- **의존 규칙**(`Module.swift` `mayDepend`): 피처 구현은 다른 피처 구현에 의존할 수 없고 `featureInterface`·domain·designSystem·navigation·tracking·featureFlags만 된다. 피처 Interface는 domain·navigation만 된다.
- **런치 화면**: `Tuist/ProjectDescriptionHelpers/Settings+Common.swift:86`의 `"UILaunchScreen": [:]`(빈 설정 = 시스템 배경).
- **UI 스모크**(`App/UITests/TravelPlannerSmokeUITests.swift`): 4개. 고정 조건 — 앱 시작 후 10초 안에 "Apple로 시작하기" 버튼, 로그인 직후 "새 여행 만들기"(`signIn()` 헬퍼), 탭 "홈"/"마이", `my.placeholder` 식별자, 딥링크 보류 후 "반응 현황".
  실행 인자 상수는 `App/Sources/DI/UITestLaunchArgument.swift`에 있고 UI 테스트 타깃이 같은 파일을 따로 컴파일한다. 앱 쪽 동작은 DEBUG에서만 켠다.
- **Domain**: `SignInResult.termsAgreementRequired`(`Modules/Core/Domain/Sources/SignInResult.swift:11`)가 있다. 약관이 로그인 **뒤**에 오는 설계라는 근거다. 이번엔 쓰지 않는다.

### 쓰기로 한 API (모두 iOS 17 이하 도입, 폴백 없음)

| API | 도입 | 용도 |
|---|---|---|
| `@Observable`(Observation) | iOS 17 | `AppRouter`의 새 상태(이미 쓰는 중) |
| `Task.sleep(for:)` + `.task` | iOS 16 / 15 | 스플래시 최소 표시 시간 |
| `transition(_:)` + `animation(_:value:)` | iOS 13 / 15 | 게이트 단계 교체 시 페이드 |
| `onChange(of:initial:_:)` | iOS 17 | 필요할 때만. `onChange(of:perform:)`는 17에서 deprecated라 쓰지 않는다 |
| `ToggleStyle`(DS `AppCheckboxToggleStyle`, `AppSwitchToggleStyle`) | iOS 13 | 약관·탈퇴 체크, 마케팅 스위치 |
| `LazyVGrid` 또는 `HStack` 고정 6칸 | iOS 14 | 단색·캐릭터 선택 행 |
| `focused(_:)`, `scrollDismissesKeyboard(_:)` | iOS 15 / 16 | 닉네임 입력 |
| `sensoryFeedback(_:trigger:)` | iOS 17 | 선택 햅틱. 선택 사항, DS `AppHaptic`이 있으면 그걸 따른다 |
| `foregroundStyle` | iOS 15 | `foregroundColor`는 쓰지 않는다 |

### 알려진 함정

- **한글 조합 중 잘라내기 금지.** 13자 제한을 `onChange`에서 문자열을 잘라 구현하면 IME 조합 중에 글자가 깨진다. 입력은 자르지 않고 카운터·오류 상태와 CTA 비활성으로만 막는다(D8).
- **`presentationSizing(_:)`는 iOS 18부터**라 쓸 수 없다. 시트 높이는 기존 `AppFittedSheet`를 쓴다(묶음 1 D3).
- **HIG는 런치 화면에 텍스트·브랜딩을 넣지 말라고 한다.** 런치 화면(`UILaunchScreen`)은 배경색만 두고, 스플래시는 앱 안 SwiftUI 뷰로 그린다. 두 배경색을 맞춰 깜빡임을 없앤다.
- **App Review 5.1.1(v)**: 앱 안에서 탈퇴를 시작할 수 있어야 한다. 마이 → 회원 탈퇴(2탭)로 닿게 둔다. 실제 탈퇴·revoke는 서버 연동 계획에서 한다.
- **딥링크 보류 순서.** `markReady()`는 탭이 나타난 뒤 불려야 한다(`testDeepLinkBeforeSignIn_opensTripDetailAfterSignIn`). 단계 분기를 바꿔도 `tabs`의 `.onAppear`에 그대로 둔다.
  로그아웃 뒤에는 다시 보류해야 하므로 `signOut()`이 `isReady`를 `false`로 되돌린다.
- **모달 바인딩 위치.** 지금 모달 바인딩은 `tabs` 안에만 있어 로그인 화면 위에서 `present`해도 뜨지 않는다. 바인딩을 단계 분기 바깥(공통 컨테이너)으로 옮긴다.
- **"새 여행 만들기" 라벨 중복.** 홈 빈 상태의 CTA도 같은 라벨이다. 빈 상태와 기본 상태는 동시에 그려지지 않으니 UI 테스트 탐색은 하나만 잡아야 한다. 빈 상태 UI 테스트에서 확인한다.
- **Home 에셋 공유 불가.** My는 Home 구현에 의존할 수 없어 `HomeAsset.homeCap`을 쓸 수 없다. 캐릭터 cap은 My 리소스에 같은 이미지셋을 복사한다(D10).
- **`AppTextField` 시그니처 변경.** 기존 호출부가 깨지지 않게 새 인자는 기본값이 있는 마지막 쪽 인자로 더한다.

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| D1 | 서버 연동 | **범위 밖.** 표시용 상태 + 샘플, 동작은 화면 전환만 | 사용자 선택. 앞 두 계획(swagger "쓰는 Feature가 아직 없다", 묶음 1)과 같은 흐름이다 |
| D2 | 모듈 배치 | 마이·프로필 변경·회원 탈퇴는 **새 `My` 피처(+Interface)**. 스플래시·약관·탈퇴 차단은 **기존 Login**(`LoginRoute`에 case 추가). 홈 빈 상태는 Home | 사용자 선택. Login의 Route 주석이 이미 이 확장을 예고한다 |
| D3 | 시작 단계 상태 위치 | **`AppRouter`**에 `phase: LaunchPhase`(`.splash`, `.signedOut`, `.signedIn`)와 로그인 흐름 스택 `authPath: [AppRoute]`를 둔다. `RootView`는 바인딩만 한다 | 사용자 선택. **충돌:** 플랫폼 조사는 RootView의 `@Observable` 상태 enum을 권했지만 저장소 원칙은 "라우팅 상태는 모두 AppRouter"다. AppRouter에 두면 `AppRouterTests`로 전환을 고정할 수 있다 |
| D4 | 약관 순서 | 로그인 **뒤 push**(`LoginRoute.termsAgreement`를 `authPath`에). 뒤로 = 로그인 화면 | 사용자 선택. 시안에 뒤로 버튼이 있고 Domain의 `termsAgreementRequired`도 로그인 뒤 설계다 |
| D5 | UI 테스트 대응 | DEBUG 실행 인자 `-UITestSkipOnboarding`이면 시작 단계를 `.signedOut`으로 두고(스플래시 생략) 로그인 버튼이 약관 없이 바로 `completeSignIn()`한다. 기존 4개는 이 인자를 쓴다. 약관 경로는 인자 없는 새 UI 테스트 1개로 본다 | 사용자 선택. 기존 테스트 경로와 속도를 지킨다 |
| D6 | 세션 동작 전달 | App 내부 프로토콜 `SessionControlling`(`completeSignIn()`, `signOut()`, `finishSplash()`)을 `AppRouter`가 채택한다. `appDestinations(_:router:session:)`과 `AppContainer.makeView(for:router:session:)`에 `session`을 더해 넘긴다. **피처는 클로저만 받는다**(`onAgree`, `onSignOut`, `onWithdraw`) | `Routing`(Navigation 모듈)에 세션 개념을 넣지 않는다. `Route`는 클로저를 실을 수 없다(묶음 1 D6). 기존 `LoginView(onSelect:)`와 같은 방식이다 |
| D7 | 시트·모달 | 탈퇴 차단 시트는 `LoginRoute.withdrawnAccount`를 로그인 흐름 라우터로 `present(.sheet)`한다. 루트는 `AppFittedSheet { AppConfirmSheetLayout }`, 회색 "확인"(`.appMuted`) + 보라 "고객센터 문의"(`.appPrimary`, 동작 없음). 드래그 닫기는 막지 않는다 | 묶음 1 D2·D3·D4 그대로. "확인"과 드래그가 같은 결과(닫기)라 `interactiveDismissDisabled`는 필요 없다 |
| D8 | 닉네임 입력 | DS `AppTextField`에 `characterLimit: Int? = nil`을 더해 도움말 줄 오른쪽에 "n/limit"을 그린다. **입력을 자르지 않는다.** 규칙은 My의 순수 함수 `NicknameRule.validate(_:)`(빈 값 / 2자 미만 / 13자 초과 / 허용 외 문자 — 공백·특수문자·이모지)로 판정하고 오류면 `.error(문구)` + "저장" 비활성. 글자 수는 `String.count`(한글 음절 1자) | 한글 IME 조합 함정을 피한다(공유 노트에서 확인). 카운터는 박스형 입력의 일부라 DS에 둔다 |
| D9 | 아바타 | 아바타 모델(`MyAvatar`: `.color(MyAvatarColor)` 6종 / `.character(MyAvatarCharacter)` 6종)과 원형 아바타 뷰·선택 행은 **My 안에** 둔다. 6색만 DS `ColorTokens`에 시맨틱 토큰 `avatarPurple`…`avatarGray`로 더한다. 값은 86:2248 `get_design_context` 1회로 확인하고, 한도에 걸리면 근사(`brand400`, `blue`, `kakaoYellow`, `green`, `amber`, `neutral400`)로 두고 리뷰 기록에 남긴다 | 묶음 1 D5(두 화면 이상에서 쓰는 것만 DS로). 마이·프로필 변경은 같은 모듈이다. 묶음 3이 동행자 아바타로 쓰면 그때 DS로 올린다. 색은 "코드 팔레트" 규칙상 토큰에 둔다 |
| D10 | 캐릭터·일러스트 에셋 | 캐릭터 cap만 Home의 `homeCap.imageset`을 My `Resources/Assets.xcassets`에 `myCap`으로 복사한다. 나머지 캐릭터 5종과 main·sleep·tired 일러스트는 `AppIllustrationPlaceholder`(원형 캐릭터는 원으로 자른 자리표시자) | 실제 이미지는 cap 하나뿐이다. Figma `download_assets`는 한도 때문에 쓰지 않는다. **2026-12-15 갱신:** Figma「1차 화면 디자인」에서 내보낸 화면 일러스트 9종을 DesignSystem `AppIllustration`(에셋 `illustration*`)으로, 캐릭터 표의 아바타 6종을 My 에셋 `avatar*`로 넣었다. `myCap` 은 `avatarCap` 으로 바뀌었다. Home 헤더의 `homeCap` 도 시안(06_2.2)에서 3x 로 다시 내보낸 이미지로 바꿨다 |
| D11 | 홈 빈 상태 | `HomeView`가 `state.plannedTrips.isEmpty && state.confirmedTrips.isEmpty`이면 빈 상태 본문(`HomeEmptyContent`, Home 안 `private` 아닌 internal 뷰)을 그린다. 앱바는 빈 상태에서 앱 이름만. 샘플 `HomeViewState.emptySample` 추가. 앱은 DEBUG 실행 인자 `-SampleEmptyHome`이면 `emptySample`을 넣는다 | 상태가 비었는지로 갈라 서버 연동 때 그대로 쓴다. 서버 없이 앱에서 볼 길이 실행 인자뿐이다 |
| D12 | 탈퇴 차단 진입 | DEBUG 실행 인자 `-SampleWithdrawnAccount`이면 로그인 버튼이 약관 대신 차단 시트를 띄운다 | 판정 서버가 없다. 실행 인자는 D5·D11과 같은 창구(`UITestLaunchArgument`)다 |
| D13 | 스플래시 | `LaunchPhase.splash`에서 Login의 `SplashView`를 그리고, `RootView`가 `.task`에서 최소 표시 시간(1초, `RootView` 안 `private enum Timing`) 뒤 `finishSplash()`를 부른다. 런치 화면은 배경색만(스플래시 배경이 흰색이 아니면 App 에셋에 색을 더하고 `UILaunchScreen.UIColorName`을 채운다 — 구현 중 확인) | **충돌:** 플랫폼 조사는 HIG를 근거로 고정 지연을 피하라고 했다. 시안에 스플래시가 있고 지금 기다릴 초기화 작업이 없어 짧은 고정 시간으로 둔다. 서버 연동 때 세션 확인 작업으로 바꾼다 |
| D14 | 로그아웃·탈퇴 결과 | 둘 다 `session.signOut()`: `phase = .signedOut`, 탭 스택·모달·`authPath` 비우기, `selectedTab = .home`, `isReady = false`. 확인 팝업 없이 바로 | 시안에 확인 팝업이 없다. 탭 상태를 남기면 다음 로그인 때 이전 스택이 보인다 |
| D15 | 마이 탭 식별자 | `UITestLaunchArgument.myPlaceholderIdentifier`("my.placeholder")를 `myRootIdentifier`("my.root")로 바꾸고 마이 화면 루트에 붙인다. UI 테스트를 함께 고친다 | 자리표시자가 사라지면 이름과 주석이 거짓이 된다 |
| D16 | 약관 화면 상태 | 약관 4항목은 `TermsAgreementViewState`(+`+Sample.swift`)에 두고 화면 `@State`로 체크를 들고 있다. 전체 동의/필수 충족 계산은 순수 함수(`TermsAgreementSelection`)로 테스트한다 | 피처 모듈 안 표시용 상태 구조체 + 샘플 관행 |
| D17 | 동작 없는 버튼 | 약관 "보기", 약관 및 정책, 고객센터, 고객센터 문의, 초대코드로 참여하기는 `Button {}` | 묶음 1 D13과 같다. 목적지 URL·화면이 정해지지 않았다 |

## 변경 계획

각 단계는 독립적으로 빌드가 통과해야 하고 커밋 하나 분량이다. 각 단계 끝에 `./.claude/scripts/xcbuild.sh build`(필요하면 `test -only-testing:`)를 돌린다.

### 1. DS: 입력 글자 수 카운터, 아바타 색 토큰

- 파일:
  - `Modules/Core/DesignSystem/Sources/Views/AppTextField.swift`: `characterLimit: Int? = nil` 인자(기존 인자 뒤, 기본값). 도움말·오류 줄 오른쪽에 `"\(text.count)/\(limit)"`, 초과면 `danger` 색. 접근성 값에 "n자 중 limit자"를 더한다. 입력은 자르지 않는다.
  - `Modules/Core/DesignSystem/Sources/Tokens/ColorTokens.swift`: 아바타 6색 시맨틱 토큰(`avatarPurple`, `avatarBlue`, `avatarYellow`, `avatarGreen`, `avatarOrange`, `avatarGray`). 팔레트 값은 86:2248 `get_design_context` 1회로 확인(D9). 새 팔레트 상수가 필요하면 팔레트 섹션에 더한다.
  - `Modules/Core/DesignSystem/Resources/*.xcstrings`(카운터 접근성 문구), `Demo/Sources/Catalog/Pages/ControlsCatalog.swift`(카운터 예), `FoundationCatalog.swift`(아바타 색).
- 검증: build. `ComponentSnapshotTests`에 카운터 있는 `AppTextField`(정상·초과) 추가, 기존 기준 이미지는 바뀌지 않아야 한다. `DesignTokenTests` 통과(아바타 색은 글자 배경이 아니므로 대비 쌍에 넣지 않는다 — 넣어야 하는 테스트 규칙이면 구현 중 확인).

### 2. Login: 스플래시, 약관 동의, 탈퇴 차단 시트

- 파일:
  - `Modules/Features/Login/Project.swift`: `dependencies`에 `.module(.navigation)`(시트·push를 `Routing`으로 요청). 데모 의존에도 더한다.
  - `Modules/Features/Login/Interface/Sources/LoginRoute.swift`: `case termsAgreement`, `case withdrawnAccount`. 주석 갱신.
  - `Sources/SplashView.swift`(신규): 일러스트 자리 150×141, 앱 이름, 슬로건.
  - `Sources/TermsAgreementView.swift`(신규): `init(state: TermsAgreementViewState, router: any Routing, onAgree: @escaping () -> Void)`. 큰 제목·부제·전체 동의 박스·4행(체크박스 + "보기")·안내·하단 CTA(`safeAreaInset`). 뒤로는 기존 Trip push 화면의 뒤로 버튼 방식을 따른다.
  - `Sources/TermsAgreementViewState.swift`, `+Sample.swift`(신규): 항목 id·제목·필수 여부.
  - `Sources/TermsAgreementSelection.swift`(신규, 순수): `isAllSelected`, `toggleAll`, `canSubmit`(필수 모두).
  - `Sources/WithdrawnAccountSheet.swift`(신규): `AppFittedSheet { AppConfirmSheetLayout(...) }`, `.toolbar(.hidden, for: .navigationBar)`, "확인" → `router.dismiss()`.
  - `Resources/Localizable.xcstrings`, `Demo/Sources/LoginDemoApp.swift`(Navigation `Router`로 세 화면을 열 수 있게. Home·Trip 데모를 참고).
- 검증: build, 각 화면 `#Preview`. `TermsAgreementSelectionTests` 통과. 앱 연결은 다음 단계라 앱 동작은 아직 바뀌지 않는다.

### 3. App: 시작 단계 게이트와 로그인 흐름 연결

- 파일:
  - `App/Sources/Navigation/AppRouter.swift`: `enum LaunchPhase { case splash, signedOut, signedIn }`, `private(set) var phase`(init 인자 `initialPhase: LaunchPhase = .splash`), `var authPath: [AppRoute]`, `router(forAuth:)` 대신 `authRouter`(캐시). `finishSplash()`(splash일 때만 → signedOut), `completeSignIn()`(→ signedIn, `authPath`·`presented` 비움), `signOut()`(D14). `SessionControlling` 채택.
  - `App/Sources/Navigation/SessionControlling.swift`(신규): `@MainActor protocol SessionControlling: AnyObject { func finishSplash(); func completeSignIn(); func signOut() }`.
  - `App/Sources/Navigation/ScopedRouter.swift`: `Scope.auth` 추가. `updatePath`는 `authPath`, `isActive`는 `phase == .signedOut`일 때만 참.
  - `App/Sources/Navigation/AppRoute.swift`: `case login(LoginRoute)`와 `init?` 분기. 주석 갱신.
  - `App/Sources/Navigation/RootView.swift`: `@State isSignedIn` 삭제. `switch router.phase`로 `SplashView`(`.task` → 최소 시간 뒤 `finishSplash()`) / 로그인 흐름 `NavigationStack(path: $router.authPath) { loginView.appDestinations(container, router: router.authRouter, session: router) }` / `tabs`. 모달 바인딩을 switch 바깥으로 옮긴다(함정 참고). 단계 교체에 페이드 전환. `tabs`의 `.onAppear { router.markReady() }` 유지.
  - `App/Sources/Navigation/View+AppDestinations.swift`, `App/Sources/Navigation/TabRootView.swift`: `session` 인자 전달.
  - `App/Sources/DI/AppContainer+Navigation.swift`: `makeView(for:router:session:)`, `.login` 분기.
  - `App/Sources/DI/AppContainer+Login.swift`: `makeSplashView()`, `makeLoginView(router:session:)`(D5·D12 분기: 건너뛰기 → `completeSignIn()`, 탈퇴 샘플 → `present(.withdrawnAccount, .sheet)`, 그 밖 → `push(.termsAgreement)`), `makeView(for: LoginRoute, router:session:)`.
  - `App/Sources/DI/UITestLaunchArgument.swift`: `skipOnboarding = "-UITestSkipOnboarding"`, `sampleWithdrawnAccount = "-SampleWithdrawnAccount"`, `sampleEmptyHome = "-SampleEmptyHome"`(단계 4에서 사용). 주석에 DEBUG 전용임을 적는다.
  - `App/Sources/AppDelegate.swift:17`: DEBUG이고 `skipOnboarding`이 있으면 `initialPhase: .signedOut`.
  - `App/UITests/TravelPlannerSmokeUITests.swift`: `setUp`의 `launchArguments`에 `skipOnboarding`을 더한다(기존 4개). 클래스 주석 갱신.
- 검증: build, 앱 실행 → 스플래시 → 로그인 → 약관 → 뒤로 → 다시 로그인 → 약관 → 동의 → 홈. `-SampleWithdrawnAccount`로 차단 시트. UI 스모크 4개 통과. `AppRouterTests`·`ScopedRouterTests`·`AppRouteTests` 추가분 통과(테스트 전략 참고).

### 4. Home: 빈 상태

- 파일:
  - `Modules/Features/Home/Sources/HomeView.swift`: 비었으면 빈 상태 본문(D11). 빈 상태 앱바는 앱 이름만.
  - `Sources/HomeEmptyContent.swift`(신규): 일러스트 자리 170×123, 제목·부제, "새 여행 만들기"(`.appPrimary`, `router.push(TripRoute.create)`), "초대코드로 참여하기"(`.appSecondary`, 동작 없음), 안내 2줄. 문구는 캡처 `86-1476_home-empty.png`에서 옮긴다.
  - `Sources/HomeViewState.swift`: `var isEmpty: Bool`. `HomeViewState+Sample.swift`: `emptySample`.
  - `App/Sources/DI/AppContainer+Home.swift`: DEBUG `sampleEmptyHome`이면 `emptySample`.
  - `Resources/Localizable.xcstrings`, `Demo/Sources/HomeDemoApp.swift`(빈 상태 전환).
- 검증: build, `-SampleEmptyHome`로 앱 실행. `HomeViewStateSampleTests`에 `emptySample.isEmpty`, `sample.isEmpty == false` 추가.

### 5. My 모듈 생성과 마이 화면

- 파일:
  - `Scripts/new-module.sh`로 `My` 피처 생성(Resources, Demo 켬). `Modules/Features/My/Project.swift`: 구현 의존 designSystem·navigation, Interface 의존 navigation. 템플릿 샘플 소스·테스트는 실제 내용으로 바꾼다.
  - `Interface/Sources/MyRoute.swift`: `case profileEdit`, `case withdraw`.
  - `Sources/MyView.swift`: `init(state: MyViewState, router: any Routing, onSignOut: @escaping () -> Void)`. 제목, 프로필 영역(`MyAvatarView` + 닉네임 + "카카오 계정으로 로그인" + "프로필 변경" `.appCapsule` → `push(MyRoute.profileEdit)`), "설정" 섹션(마케팅 스위치 `@State`, 약관 및 정책, 고객센터), "계정" 섹션(로그아웃 → `onSignOut()`, 회원 탈퇴 회색 글자 → `push(MyRoute.withdraw)`). 루트에 `.accessibilityIdentifier`는 App이 붙인다.
  - `Sources/MyViewState.swift`, `+Sample.swift`, `Sources/MyAvatar.swift`(모델), `Sources/MyAvatarView.swift`(원형, 지름 인자).
  - `Tuist/ProjectDescriptionHelpers/Module.swift`(스크립트가 등록. 의존 규칙은 기존 feature 규칙으로 충분한지 확인), `App/Project.swift`(feature·featureInterface "My" 추가, App 테스트에서 `MyRoute`를 쓰면 `testDependencies`에도).
  - `App/Sources/DI/AppContainer+My.swift`(신규): `makeMyView(router:session:)`, `makeView(for: MyRoute, router:session:)`. `AppRoute`에 `case my(MyRoute)`.
  - `App/Sources/Navigation/TabRootView.swift`: `.my`가 `container.makeMyView(...)` + `.accessibilityIdentifier(UITestLaunchArgument.myRootIdentifier)`. `AppTab.swift` 주석, `UITestLaunchArgument`(D15).
  - `App/UITests/TravelPlannerSmokeUITests.swift`: 식별자 이름 변경.
  - README 의존 그래프: `Scripts/module-graph.sh` → `docs/images/module-graph.svg`.
- 검증: `tuist generate`(스크립트 안내대로) 성공, build, 마이 탭에서 화면 확인, "로그아웃" → 로그인 화면. UI 스모크 통과. CI와 같은 `tuist inspect dependencies`가 통과하는지 확인(로컬에서 가능하면).

### 6. 프로필 변경

- 파일:
  - `Modules/Features/My/Sources/MyProfileEditView.swift`(신규): `init(state: MyProfileEditViewState, router: any Routing)`. 큰 아바타, "아이콘" > "단색" 6개 · "캐릭터" 6개 선택 행(`MyAvatarPicker`, 선택 표시 테두리), 닉네임 `AppTextField(characterLimit: 13)` + 규칙 안내, 하단 "저장"(`.appPrimary`, `NicknameRule` 통과 시만 활성, 누르면 `router.pop()`).
  - `Sources/MyAvatarPicker.swift`, `Sources/NicknameRule.swift`(순수), `Sources/MyProfileEditViewState.swift`, `+Sample.swift`.
  - `Resources/Assets.xcassets/myCap.imageset`(Home의 `homeCap.imageset` 복사, D10).
  - `App/Sources/DI/AppContainer+My.swift`: `.profileEdit` 분기.
- 검증: build, 앱에서 선택·입력·저장. 13자 넘게 한글로 입력해도 조합이 깨지지 않는지 직접 본다. `NicknameRuleTests` 통과.

### 7. 회원 탈퇴

- 파일:
  - `Modules/Features/My/Sources/MyWithdrawView.swift`(신규): `init(state: MyWithdrawViewState, onWithdraw: @escaping () -> Void)`. 큰 제목, 일러스트 자리 96×54, 불릿 5행 + 구분선, `Toggle("위 내용을 확인했어요")` + `AppCheckboxToggleStyle`, "탈퇴하기"(체크 시만 활성) → `onWithdraw()`.
  - `Sources/MyWithdrawViewState.swift`, `+Sample.swift`(불릿 문구는 스크린샷에서 옮긴다 — 캡처가 없으니 86:2283 문구가 노트에 없으면 구현 중 Figma 1회 확인).
  - `App/Sources/DI/AppContainer+My.swift`: `.withdraw` 분기, `onWithdraw: session.signOut`.
- 검증: build, 마이 → 회원 탈퇴 → 체크 → 탈퇴하기 → 로그인 화면, 다시 로그인하면 홈 탭 스택이 비어 있다.

### 8. UI 스모크 보강과 정리

- 파일: `App/UITests/TravelPlannerSmokeUITests.swift`(별도 클래스로 나눠도 된다. 실행 인자가 다르므로 `setUp`이 다른 클래스가 자연스럽다), `.claude/README.md`나 README의 모듈 목록(있다면), 리뷰 기록 `docs/reviews/feature-start-auth-my-views.md`(Figma 대조 필요 항목).
- 변경: 테스트 전략의 UI 테스트 3건 추가. 남은 "자리표시자" 주석 정리.
- 검증: `./.claude/scripts/xcbuild.sh test` 전체 통과.

## 테스트 전략

새 테스트는 모두 Swift Testing(UI 테스트는 XCTest)으로 쓴다.

| 테스트 | 위치 | 검증하는 분기 |
|---|---|---|
| `AppRouterTests` 추가 | App/Tests | 기본 `phase`는 `.splash`; `finishSplash()`는 splash에서만 `.signedOut`으로(이미 signedIn이면 그대로); `completeSignIn()`은 `.signedIn` + `authPath`·`presented` 비움; `signOut()`은 `.signedOut` + 탭 스택·모달 비움 + `selectedTab == .home`; `signOut()` 뒤 온 링크는 `markReady()` 전까지 보류 |
| `ScopedRouterTests` 추가 | App/Tests | `.auth` 라우터의 push가 `authPath`에 쌓인다; 로그인 뒤(`signedIn`)에는 `.auth` 라우터 요청이 무시된다; `.auth` 라우터의 `present`가 `presented`를 채운다 |
| `AppRouteTests` 추가 | App/Tests | `LoginRoute`, `MyRoute`가 `AppRoute`로 감싸진다 |
| `TermsAgreementSelectionTests` | Login/Tests | 전체 동의가 모두 켜고 끈다; 하나 끄면 전체 동의 해제; 필수만 켜면 `canSubmit`; 선택만 켜면 불가 |
| `NicknameRuleTests` | My/Tests | 빈 값, 1자, 2자(경계), 13자(경계), 14자, 공백 포함, 특수문자, 이모지, 한글·영문·숫자 혼합 정상 |
| `HomeViewStateSampleTests` 추가 | Home/Tests | `emptySample.isEmpty`, `sample.isEmpty == false` |
| `MyViewStateSampleTests` | My/Tests | 샘플 아바타가 6+6 선택지 안에 있다; 선택지 id 중복 없음 |
| DS 스냅샷 | DesignSystem/Tests | 카운터 있는 `AppTextField`(정상, 초과 오류). 기존 light/dark/a11y 조건 배열을 따른다 |
| UI: 시작 흐름 | App/UITests | 인자 없이 실행 → (스플래시 지나) "Apple로 시작하기" → 약관 → 전체 동의 → "동의하고 시작" → "새 여행 만들기" |
| UI: 로그아웃 | App/UITests | 건너뛰기 인자 → 로그인 → 마이 → 로그아웃 → "Apple로 시작하기" |
| UI: 홈 빈 상태 | App/UITests | 건너뛰기 + `-SampleEmptyHome` → "아직 여행이 없어요" 보이고 "새 여행 만들기"가 하나만 잡혀 여행 만들기를 push |

수정이 필요한 기존 테스트:
- `TravelPlannerSmokeUITests` 4개: `setUp`에 `-UITestSkipOnboarding`. `my.placeholder` → `my.root`(D15).
- `AppRouterTests`의 `readyRouter()` 헬퍼: 새 init 인자에 기본값이 있으니 그대로 둔다. `phase`에 기대는 테스트만 명시한다.
- DS 스냅샷 기준 이미지: 기존 이미지는 바뀌지 않아야 한다. `AppTextField` 기존 스냅샷이 바뀌면 회귀다.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 모달 바인딩을 분기 바깥으로 옮기면서 단계가 바뀔 때 떠 있던 시트가 남거나 새 단계 위에 뜬다 | 중 | `completeSignIn()`·`signOut()`이 `presented`를 비운다(테스트로 고정). 앱에서 탈퇴 차단 시트 → 확인 → 로그인 → 약관 흐름을 직접 본다 |
| `RootView`의 단계 교체 때 `NavigationStack(path: $router.authPath)`가 사라지며 바인딩에 빈 배열을 써서 상태가 꼬인다 | 중 | `authPath` 쓰기는 `phase == .signedOut`일 때만 반영한다(presentedPath와 같은 가드). `ScopedRouterTests`에 고정 |
| 스플래시 1초 + 약관 때문에 인자 없는 UI 테스트가 느리거나 10초 타임아웃에 걸린다 | 낮음 | 스플래시 시간은 1초로 짧다. 실패하면 첫 대기만 타임아웃을 늘린다 |
| 딥링크 보류 테스트가 단계 전환 뒤 `markReady()` 타이밍 변화로 깨진다 | 중 | `markReady()`는 `tabs`의 `.onAppear`에 그대로 둔다. 단계 3 검증에서 UI 스모크 4개를 먼저 돌린다 |
| `new-module.sh`·`tuist generate`가 의존 규칙이나 등록 누락으로 문구 없이 멈춘다 | 중 | README 안내대로 실패한 `Project.swift`의 `--tuist-dump` 명령을 직접 돌려 문구를 본다 |
| Figma 한도로 아바타 6색·약관 문구·탈퇴 불릿 문구를 못 본다 | 중 | 근사 토큰과 노트의 문구로 구조를 맞추고 리뷰 기록에 "시안 대조 필요"로 남긴다 |
| `AppTextField`에 인자를 더하며 기존 호출부·스냅샷이 바뀐다 | 낮음 | 기본값 `nil`이면 기존 레이아웃과 완전히 같게 그린다(카운터 줄을 만들지 않는다). 기존 스냅샷이 증거다 |
| 한글 조합 중 카운터가 잠깐 자모를 따로 센다 | 낮음 | 표시만 잠깐 다르고 입력은 깨지지 않는다. 저장 판정은 조합이 끝난 값으로 한다. 리뷰 기록에 남긴다 |

## 롤백

- 단계별 커밋이라 문제 단계만 `git revert` 한다. 의존 순서상 7 → 6 → 5, 4는 독립, 3 → 2 → 1 역순으로 되돌린다.
- 단계 3(게이트)은 앱 시작 흐름을 바꾸는 유일한 단계라 독립 커밋으로 둔다. 되돌리면 `isSignedIn` 불리언 게이트로 돌아가고 Login의 새 화면은 쓰이지 않는다.
- 단계 5는 모듈 추가라 되돌릴 때 `Module.swift` 등록과 `App/Project.swift` 의존도 함께 빠지는지 확인한다(같은 커밋에 둔다).
- 전체 롤백은 PR을 머지하지 않거나 머지 커밋을 revert 한다. 서버·데이터 변경이 없어 데이터 롤백은 없다.
