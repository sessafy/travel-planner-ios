# 핵심 흐름 5개 화면 뷰 구현

## 목표

Figma `디자인- 1차`(파일 키 `WrnhhtXr8EEUVUhKy7uIkP`, Page 1 > Rectangle 3) 의 핵심 흐름 5개 화면을
iOS 17 SwiftUI 뷰로 구현하고 앱에 연결한다. 데이터·서버 연동 없이 샘플 상태로 화면만 보인다.

| 화면 | Figma 노드 | 모듈 |
|---|---|---|
| 로그인 | `86:1227` | Login(신설) |
| 홈 · 여행 목록 | `86:1249` | Home(예시 코드 교체) |
| 여행 만들기 | `86:1301` | Trip(신설) |
| 여행 상세 · 후보 | `86:1338` | Trip |
| 여행 상세 · 일정 | `86:1388` | Trip |

완료 기준(관찰 가능):
- 앱을 실행하면 로그인 화면이 뜬다. 소셜 버튼(아무거나)을 누르면 홈으로 넘어간다(메모리 상태만 바뀌고 인증은 하지 않음).
- 홈 하단에 커스텀 탭바(홈 · 가운데 둥근 + "여행 만들기" · 마이)가 보인다. 마이는 자리표시자 화면이다.
- 홈의 "새 여행 만들기"와 탭바 + 를 누르면 여행 만들기가 push 된다. 계획 중인 여행 카드나 확정된 여행 행을 누르면 여행 상세가 push 된다.
- 여행 상세에서 상단 탭 "후보 / 반응 현황 / 일정"을 전환할 수 있다. 반응 현황은 자리표시자다. 일정 탭 안의 "첫째/둘째/셋째 날"도 전환된다.
- 다섯 화면이 390×844(iPhone 13/14/15 크기) 시뮬레이터에서 Figma 스크린샷과 눈으로 비교해 같은 배치, 색, 폰트로 보인다.
- `./.claude/scripts/xcbuild.sh build`와 `test`가 통과하고, SwiftLint 경고가 새로 생기지 않는다.

## 범위 밖

- 실제 소셜 로그인과 인증 세션 연결. `AuthRepository`, `SocialProvider` 같은 Domain 타입은 건드리지 않는다.
- 서버 연동, Domain 엔티티(`Trip` 등)와 Repository 추가. 화면은 피처 모듈 안의 표시용 상태 구조체만 쓴다.
  서버 연동 때 `TripDetailView` 의 반응·선택 날짜(`init` 에서 `state` 로 한 번만 채운다)는 뷰모델로 옮기거나
  `.onChange(of: state)` 로 다시 채운다. 지금은 `.sample` 고정이라 `state` 가 바뀌지 않는다(리뷰 R2-3).
- 나머지 22개 화면(스플래시, 약관, 반응 현황, 팝업, 시트, 동행자, 마이 등). 반응 현황 탭과 마이 탭은 자리표시자로 둔다.
- 여행 만들기 2/2 단계, 지역·날짜 피커, 입력 검증. 입력 칸은 `@State` 텍스트만 갖고, "다음 단계로"는 동작하지 않는다.
- 일정 항목 드래그 재정렬(손잡이 아이콘만 표시), 좋아요·별로 반응 저장(로컬 `@State` 토글만).
- 다크 모드 시안. 앱을 라이트로 고정한다.
- `Item`, `ItemRepository`, `CachedItemRepository` 등 템플릿 예시의 Domain/Data 정리. Home 피처가 더는 쓰지 않을 뿐 남겨 둔다(별도 정리 작업).
  UI 테스트 인자 `UITestLaunchArgument.stubItems`/`stubItemTitle`과 `AppContainer`의 해당 분기도 이 정리 작업에서 함께 지운다.
  UI 테스트는 더 이상 이 인자를 넘기지 않고, 유닛 테스트만 이 값을 참조한다.
- 홈 앱 바의 앱 이름. 시안의 자리표시자 `"[앱 이름]"`을 그대로 쓴다. 앱 이름이 정해지면 배포 전에 Home `Localizable.xcstrings` 값을 바꾼다.

## 전제

### 환경·브랜치
- iOS 17.0, Swift 6.0 언어 모드(`Tuist/ProjectDescriptionHelpers/AppConstants.swift`). Tuist 모듈형이다.
- 작업 브랜치는 `develop`에서 `feature/core-flow-views`로 딴다. 이 문서는 `feature/swagger-networking`에서 작성됐다.
  그 PR이 아직 `develop`에 머지되지 않았다면 이 작업도 그 브랜치에서 따는 게 맞는지 구현 시작 전에 사용자에게 확인한다.
- 생성 파일(`Derived/`, `*.xcodeproj`)은 편집하지 않는다. 모듈을 바꾼 뒤에는 Tuist generate를 다시 돌린다
  (`xcbuild.sh`가 하는지 구현 중 확인).

### Figma에서 읽은 사실 (2026-12-05 `get_design_context` 기준)
- Figma 변수(토큰)는 없다(`get_variable_defs` → `{}`). 레이어는 오토레이아웃이 없는 절대 좌표 "Box" 사각형과 텍스트다.
  좌표는 간격을 읽는 참고로만 쓰고, 레이아웃은 `VStack`/`HStack`/`ScrollView`로 다시 짠다.
- 폰트는 **Noto Sans KR** Regular, Bold 두 가지만 쓴다.
- 일러스트 레이어 중 실제 이미지가 들어 있는 것은 홈의 `IMG:cap`(`86:1257`, 92×94.3, PNG) 하나다.
  `IMG:main`(로그인), `IMG:sun`, `IMG:green`(홈 카드), `IMG:camera`(여행 만들기)는 `#F7F2FC` 단색 라운드 사각형(r12) 자리표시자다.
  그대로 자리표시자 사각형으로 구현한다.
- 아이콘은 SVG 프레임이다. SF Symbol로 바꿔 쓰고, 카카오 말풍선만 에셋으로 내보낸다.

  | Figma 위치 | SF Symbol | 비고 |
  |---|---|---|
  | 홈 우상단 프로필, 탭바 마이 | `person` | `AppIcon`에 case 추가 |
  | 초대코드 입력 링크 | `link` | 추가 |
  | 확정된 여행 행 › | `chevron.right` | 기존 `.forward` |
  | 탭바 홈 | `house` | 기존 `.home` |
  | 탭바 + | `plus` | 기존 `.add` |
  | 뒤로 | `chevron.left` | 기존 `.back` |
  | 지역 드롭다운 | `chevron.down` | 기존 `.expand` |
  | 날짜 | `calendar` | 기존 `.calendar` |
  | 상세 우상단 … | `ellipsis` | 기존 `.more` |
  | 일정 항목 = (재정렬 손잡이) | `line.3.horizontal` | 추가. 시안과 모양을 비교해 `equal`과 견줘 본다(구현 중 확인) |
  | 로그인 카카오 말풍선 | 에셋 `kakaoSymbol` (SVG, Preserve Vector Data) | 로그인 노드 `86:1236` |
  | 로그인 네이버 "N" | 텍스트(시안이 Bold 14 글자 "N"이다) | |
- **에셋 URL은 7일 뒤(2026-12-12) 만료된다.** 구현 세션에서 해당 노드의 `get_design_context`를 다시 불러 새 URL로
  `curl -L`로 받는다. Figma MCP 사용 순서는 `create_session` → `get_figma_skill(skill://figma/figma-design-to-code/SKILL.md)` 읽기 →
  `get_design_context(skillNames: "resource:figma-design-to-code")`다.

#### 색 (모두 라이트)
| 용도 | hex | 쓰이는 곳 |
|---|---|---|
| 강조 글자 | `#6B36A8` | 앱 이름, 태그 글자, "1/2", 지역·기간 라벨, DAY 1, 선택된 반응 칩 글자, 선택된 날짜 탭 |
| CTA 배경 | `#D4BAF7` | 하단 큰 버튼, 탭바 + 원, 일정 번호 원. 로그인 상단 태그 테두리, "확정" 태그 테두리 |
| CTA 위 글자 | `#3B1A5E` | 큰 버튼 글자, 인원 배지 글자, 일정 번호 |
| 강조 테두리 | `#B58CE8` | 포커스 입력 밑줄, 선택된 상단 탭 밑줄(2pt), "의견 받는 중" 태그, 선택된 반응 칩 테두리 |
| 점선 연결선 | `#E3CCFA` | 일정 번호 사이 세로 점선 |
| 인원 배지 배경 | `#EDE0FC` | "4/4명" |
| 선택 칩 배경 | `#F7F0FF` | 선택된 좋아요·별로 칩 |
| 일러스트 자리 | `#F7F2FC` | IMG 자리표시자 |
| 본문 | `#1A1A1A` | 제목, 본문 |
| 보조 본문 | `#4A4A54` | 메모 박스 글자, 비선택 칩 글자 |
| 보조 | `#757575` | 설명, 날짜, 비선택 탭 |
| 플레이스홀더 | `#9999A3` | "초대코드를 입력하고 참여하기" |
| 컨트롤 테두리 | `#D9D9E3` | 비포커스 입력 밑줄, 칩·"동행자 초대"·"+ 여행지 추가" 테두리 |
| 카드 테두리 | `#EDEDF2` | 홈 액션 카드, 여행 카드 |
| 구분선 | `#F0F0F5` | 탭바 위 선, 목록 구분선, 상단 탭 아래 선 |
| 메모 박스 배경 | `#F7F7FA` | 후보 메모 |
| 배경 | `#FFFFFF` | 모든 화면 |
| 카카오 | `#FFE500` 배경 / `#1A1A1A` 글자 | 로그인 |
| 네이버 | `#03C759` 배경 / 흰 글자 | 로그인 |
| Apple | 흰 배경, `#1A1A1A` 1pt 테두리 / `#1A1A1A` 글자 | 로그인 |

홈 액션 카드에 그림자 `0 4 8 rgba(26,26,26,0.05)`가 있다. 나머지에는 그림자가 없다.

#### 타이포 (size / weight / 행간 px / 자간)
| 시안 | 쓰임 |
|---|---|
| 24 Bold / 33.6 / -0.5~-0.6 | 로그인·홈 헤드라인 |
| 22 Bold / 31.9 / -0.5 | 상세 여행 제목 |
| 20 Bold / 29 | 여행 만들기 헤드라인 |
| 18 Bold / 26.1 / -0.4 | 홈 앱 이름 |
| 16 Bold / 23.2 | 섹션 제목, 내비 제목 |
| 16 Regular / 23.2 | 입력 값 |
| 15 Bold / 21.8 | CTA 버튼, 후보·일정 장소명, "여행지 5" |
| 14 Bold / 20.3 | 로그인 버튼, 카드 제목, 선택된 상단 탭 |
| 14 Regular / 20.3 | 비선택 상단 탭, 플레이스홀더 |
| 13 Regular / 18.9~20.8 | 상세 기간, 메모, 로그인 부제 |
| 12 Bold / 17.4 | "동행자 초대", 선택 칩, 지역·기간 라벨 |
| 12 Regular / 17.4 | 보조 설명, 필드 라벨 |
| 11 Bold / 16 | 태그, 배지, 탭바 라벨(선택) |
| 11 Regular / 16~17.6 | 탭바 라벨(비선택), 약관 문구, DAY 1 |

#### 반복 수치
화면 좌우 여백은 20(로그인 28, 여행 만들기 24)이다. 라운드는 큰 버튼 12, 카드 12, 액션 카드 14, 태그 6, 로그인 태그 13(캡슐),
칩·"동행자 초대"는 17(캡슐, 높이 34)이다. 큰 버튼 높이는 52다. 하단 CTA는 화면 아래 34pt(=844-810, 홈 인디케이터 영역)에 붙는다.
탭바 높이는 82(구분선 포함)이고, + 원은 48pt로 탭바 위로 13pt 튀어나온다.

### 저장소에서 확인한 사실
- 색: `Modules/Core/DesignSystem/Sources/Tokens/ColorTokens.swift`
  - `ColorPalette`(internal, `:13` 부근)의 `neutral*`, `brand*`(파랑 `brand500=0x1557D8`) 원시값이 있다.
  - `ColorTokens`(public)는 시맨틱 필드를 갖고, public memberwise `init`이 있다. `static let standard`는 `:117` 부근이다.
  - 값은 `Color(light:dark:)`(`Color+Token.swift`, `nonisolated` 필요)로 만든다. 에셋 카탈로그 색은 쓰지 않는다.
  - 대비 테스트 목록은 `Sources/Diagnostics/ColorTokenContrastPairs.swift`에 있고(`text`, `status` 등), `Tests/DesignTokenTests.swift`가 라이트와 다크 모두 검사한다.
- 타이포: `Sources/Tokens/TypographyTokens.swift`
  - `FontToken(size:weight:textStyle:lineHeightMultiple:tracking:)` 하나가 스타일 하나다. `TypographyTokens`에는 display, titleLarge/Medium/Small, bodyLarge/Medium/Small, label, caption 9칸이 있다.
  - `FontProviding`을 `SystemFontProvider`나 `CustomFontProvider { weight in PostScript이름 }`로 갈아 끼운다. 커스텀 폰트는 `.custom(_, fixedSize:)`로 만들고, 스케일은 상위 `ScaledMetric`이 맡는다(`Modifiers/TextStyleModifier.swift`).
- `Theme`(`Tokens/Theme.swift`)는 colors, typography, metrics 묶음이고 `@Entry var theme`로 주입한다. 접근 헬퍼는 `theme.color(\.x)`다.
- 기존 컴포넌트: `Views/AppIcon.swift`(SF Symbol enum), `AppBadge`, `AppTextField`/`AppSearchField`, `AppListRow`, `Styles/AppButtonStyles.swift`. 여행 카드, 커스텀 탭바, 반응 칩, 밑줄 입력, 밑줄 세그먼트 탭은 없다.
- 스냅샷: `Tests/ComponentSnapshotTests.swift`가 light, dark, light-a11y 세 조건으로 `Tests/__Snapshots__/*.png`(21개)과 비교한다. 기록 경로는 `SnapshotSupport.swift:120` 부근이다. 기준 이미지가 없을 때 새로 쓰는 방식은 구현 중 확인한다.
- DesignSystem 매니페스트(`Modules/Core/DesignSystem/Project.swift`): `hasResources: true`, `isMainActorByDefault: true`, 데모 앱 있음. 리소스는 `Bundle.module`에서 읽는다.
- 모듈 규칙(`Tuist/ProjectDescriptionHelpers/Module.swift`)
  - Feature는 Domain, DesignSystem, Navigation, Tracking, FeatureFlags와 다른 피처의 **Interface**에만 의존한다. 위반하면 generate가 문구 없이 멈춘다.
  - 새 모듈은 `Scripts/new-module.sh feature <Name> --demo --resources`로 만든다. 스크립트가 `Module.all`(`:153`)과 `withDemoApp`(`:173`)에 등록한다. App 의존성 연결(`App/Project.swift`)은 직접 한다.
- 피처 패턴(`Modules/Features/Home`): `Project.feature(...)`, `Interface/Sources/HomeRoute.swift`(Route enum), `Sources/HomeView.swift`·`HomeViewModel.swift`(`@State viewModel`), 데모 `Demo/Sources/HomeDemoApp.swift`, 문자열은 `String(localized:, bundle: .module)`에 `Resources/Localizable.xcstrings`.
- 앱 내비게이션(`App/Sources/Navigation/`)
  - `RootView.swift:16` `TabView(selection:)`에 `.tabItem`을 단다. `TabRootView.swift`는 탭마다 `NavigationStack` + `.appDestinations`를 쓴다. `AppTab.swift`는 `.home`, `.more`(자리표시자)다.
  - `AppRoute.swift`는 `case home(HomeRoute)`와 `init?(_ route:)` 캐스팅이다. `View+AppDestinations.swift`, `AppContainer+Home.swift`의 `makeView(for:)`가 Route를 화면으로 바꾼다.
  - `DeepLinkParser.swift:24`에서 `home` 세그먼트 뒤를 `HomeRoute(pathComponents:)`(`["items", id]`)로 넘긴다.
- `HomeRoute.detail(id: Item.ID)`와 `items` 딥링크를 쓰는 테스트: `App/Tests/AppRouteTests.swift`, `AppRouterTests.swift`, `ScopedRouterTests.swift`, `DeepLinkParserTests.swift`, `Modules/Features/Home/Tests/HomeRoutePathComponentsTests.swift`.
  UI 스모크 `App/UITests/TravelPlannerSmokeUITests.swift`는 탭 라벨 "홈"/"더보기", `morePlaceholderIdentifier`, `stubItems`에 의존한다.
- App DI: `App/Sources/DI/AppContainer+Home.swift`가 `HomeViewModel(fetchItems:router:)`를 만든다. `AppContainerItem*Tests`는 Item 저장소를 검사하는데, 이 작업에서는 그대로 둔다.
- Info.plist 키는 `Project+Templates.swift:219`의 `.runnable(..., additionalEntries:)`로만 넣는다(`Settings+Common.swift:74`).
- 규약 `.claude/rules/swift.md`: `!`, `try!` 금지. UI 리터럴 숫자와 문자열 금지(수치는 파일 하단 `private enum Layout`, 문자열은 `String(localized:)`, 데모 문구만 예외). 타입당 한 파일. `swiftlint:disable` 범위 억제 금지. UI 타입은 `@MainActor`.
  테스트는 Swift Testing(`@Test`, `#expect`)으로 쓰고, 이름은 `동작_조건_기대결과` 형식이다.

### 쓰기로 한 API (iOS 17 기준, 폴백 필요 없음)
| API | 도입 | 용도 |
|---|---|---|
| `safeAreaInset(edge:alignment:spacing:content:)` | iOS 15 | 커스텀 탭바, 하단 고정 CTA |
| `toolbar(_:for:)` (`.hidden`, `.tabBar`) | iOS 16 | 시스템 탭바 숨김. iOS 27.3 SDK에서 `toolbarVisibility`(iOS 18+)로 이름이 바뀌어 deprecated다. 배포 타깃 17에서 경고가 뜨는지 구현 중 확인한다. 경고가 뜨면 `if #available(iOS 18, *)` 분기를 쓴다 |
| `containerRelativeFrame(_:count:span:spacing:alignment:)` | iOS 17 | 여행 카드 2열 폭 |
| `Font.custom(_:fixedSize:)` + `ScaledMetric` | iOS 14 | 기존 `CustomFontProvider` 경로 |
| `CTFontManagerRegisterFontsForURL(_:_:_:)` | iOS 4.1 | DesignSystem 번들 폰트 등록. `UIAppFonts`는 메인 번들 전용이라 쓰지 않는다 |
| `ContentUnavailableView` | iOS 17 | 반응 현황, 마이 자리표시자(기존 `AppStatusView.empty`로 충분하면 그것을 쓴다) |

쓰지 않는 것: `Tab`(iOS 18), `TabView(.sidebarAdaptable)`, `toolbarVisibility`(iOS 18).

### 알려진 함정
- DesignSystem 리소스(폰트, 카카오 심볼, cap 일러스트)는 반드시 `bundle: .module`이나 Tuist 생성 접근자로 읽는다. 번들을 빼면 메인 번들에서 찾다가 아무 표시 없이 빈 화면이 된다.
- 폰트를 등록하지 않으면 `Font.custom`이 경고 없이 시스템 폰트로 대체된다. 등록 결과를 검증하는 테스트를 둔다.
- Xcode 에셋 심볼(`ColorResource`/`ImageResource`)과 Tuist 접근자가 함께 생기면 이름이 헷갈린다. 이미지 접근은 Tuist 접근자나 `Image(_:bundle: .module)` 하나로 통일하고, DesignSystem이 public API로 감싸 노출한다.
- 커스텀 탭바를 쓸 때 push된 상세 화면(여행 만들기, 여행 상세)에서는 탭바를 숨긴다. 시안의 상세 화면에는 탭바가 없다.
- 로그인 화면의 Apple 버튼은 시안대로 그리면 Apple 로고가 없다. 실제 인증을 붙일 때 HIG/App Review 4.8 대응이 필요하다(위험 요소 참고).

## 결정 사항

| 결정 | 선택 | 이유 |
|---|---|---|
| 연결 범위 | 앱에 연결(로그인 루트 → 커스텀 탭바 메인 → push) | 사용자 선택. 실제 앱에서 흐름을 확인한다 |
| 모듈 배치 | Login 신설, Home 예시 교체, Trip 신설(만들기·상세) | 사용자 선택. 화면 성격별로 나누고 Home 탭 루트는 Home에 둔다 |
| 색 정의 방식 | 코드 팔레트(`ColorPalette`/`ColorTokens`)의 값을 보라·회색 시안 값으로 교체하고 필요한 시맨틱 필드를 추가한다. 에셋 카탈로그 Color Set은 쓰지 않는다 | 사용자 선택. 플랫폼 조사는 에셋 카탈로그를 권했지만, 저장소는 코드 팔레트에 대비 테스트까지 붙어 있어 그 체계를 유지한다 |
| 다크 모드 | 앱을 라이트로 고정(`UIUserInterfaceStyle = Light`). 바뀌거나 새로 생기는 토큰은 `Color(light: x, dark: x)`로 같은 값을 넣는다 | 사용자 선택. 시안이 라이트뿐이다. 같은 값을 넣어 두면 다크 대비·스냅샷 테스트도 의미가 유지되고, 다크 시안이 오면 값만 바꾼다 |
| 폰트 | Noto Sans KR Regular, Bold를 DesignSystem 리소스로 넣고 CoreText로 등록. `TypographyTokens.standard.provider`를 `CustomFontProvider`로 바꾼다 | 사용자 선택. 시안과 가장 가깝다. OFL 라이선스다 |
| 타이포 스케일 | 기존 9칸을 시안 값으로 다시 정의하고, 모자란 굵기·크기는 칸을 추가한다(아래 1·2단계 표) | 뷰에 숫자를 직접 쓰지 않기 위해서다 |
| 탭바 | `TabView(selection:)`는 그대로 두고(탭별 스택 보존) 시스템 탭바를 숨긴 뒤, DesignSystem의 `AppTabBar`를 `safeAreaInset(edge: .bottom)`으로 붙인다. 가운데 + 는 탭이 아니라 액션이다(여행 만들기 push) | iOS 17에는 `Tab` API가 없고, 시안이 가운데 튀어나온 버튼이라 시스템 탭바로는 재현할 수 없다 |
| 탭 구성 | `AppTab`을 `.home`, `.my`로 바꾼다. `.more`는 없앤다. 마이는 자리표시자 | 시안 탭바를 따른다 |
| 로그인 게이트 | `RootView`가 App 쪽 메모리 상태(`isSignedIn`)로 로그인 화면과 탭 화면을 바꾼다. 영속하지 않는다 | 인증은 범위 밖이다. 자리는 `SessionStatus` 연결로 쉽게 바꿀 수 있게 상태 하나로 둔다 |
| 화면 데이터 | 피처 모듈 안에 표시용 상태 구조체(예: `HomeViewState`, `TripSummary`, `TripDetailViewState`)를 두고, 샘플 값은 같은 모듈의 `<Type>+Sample.swift`에 `static let sample`로 둔다. 문자열은 그 모듈의 `Localizable.xcstrings`, 숫자는 enum 상수로 둔다 | Domain 엔티티는 범위 밖이다. App이 샘플을 주입해 화면을 띄운다. 리터럴 금지 규약을 지킨다 |
| 뷰모델 | 이번에는 두지 않는다. 화면은 상태 구조체와 액션 클로저(또는 `Routing`)를 받는 뷰다. 탭 선택, 반응 토글, 입력 같은 로컬 상태만 `@State`로 둔다 | "뷰만" 범위. 데이터가 붙는 시점에 `@Observable` 뷰모델을 더한다 |
| Route | `TripInterface`에 `TripRoute { case create; case detail(id: TripID) }`와 `TripID`(String 래퍼)를 둔다. `HomeRoute.detail(id: Item.ID)`는 없앤다. 딥링크는 `home/trips/<id>`로 바꾼다 | 상세는 Trip 소유다. Home은 `TripInterface`의 Route만 push 한다 |
| 아이콘 | SF Symbol(`AppIcon`에 `person`, `link`, `dragHandle` 추가)을 쓰고, 카카오 심볼만 에셋으로 넣는다 | 새 에셋을 최소로 한다 |
| 일러스트 | `IMG:cap`만 PNG(@2x/@3x 또는 단일 고해상도)로 넣고, 나머지는 `#F7F2FC` 자리표시자 사각형으로 둔다 | 시안에 실제 이미지가 없다 |

## 변경 계획

각 단계는 독립적으로 빌드와 테스트가 통과해야 하고, 커밋 하나 분량이다.

### 1. 색상 토큰을 시안 팔레트로 교체하고 라이트로 고정
- 파일: `Modules/Core/DesignSystem/Sources/Tokens/ColorTokens.swift`, `Sources/Diagnostics/ColorTokenContrastPairs.swift`,
  `Tests/DesignTokenTests.swift`, `Tests/__Snapshots__/*.png`, `Tuist/ProjectDescriptionHelpers/Project+Templates.swift`(또는 `App/Project.swift`의 `additionalInfoPlist`)
- 변경:
  - `ColorPalette`의 `brand*`를 보라로 바꾼다: `brand50 #F7F2FC`, `brand75 #F7F0FF`, `brand100 #EDE0FC`, `brand200 #E3CCFA`, `brand300 #D4BAF7`,
    `brand400 #B58CE8`, `brand700 #6B36A8`, `brand900 #3B1A5E`. 이름은 구현하며 다듬는다. 쓰지 않게 된 파랑 상수는 지운다.
  - `neutral*` 라이트 값을 시안 회색으로 맞춘다: `#FFFFFF`, `#F7F7FA`, `#F0F0F5`, `#EDEDF2`, `#D9D9E3`, `#9999A3`, `#757575`, `#4A4A54`, `#1A1A1A`.
  - 시맨틱 매핑(라이트·다크 같은 값):
    `background`/`surface`/`backgroundElevated` 흰색. `surfaceMuted #F7F7FA`. `textPrimary #1A1A1A`. `textSecondary #757575`.
    `textTertiary #9999A3`(플레이스홀더). `border #EDEDF2`. `borderStrong #D9D9E3`. `separator #F0F0F5`.
    `accent #D4BAF7`. `onAccent #3B1A5E`. `accentSubtle #F7F2FC`. `accentPressed`와 `accentDisabled`는 시안에 없어 값을 정해야 한다(구현 중 확인. 예: pressed는 accent보다 한 단계 짙게).
  - 새 필드: `textBody #4A4A54`, `accentText #6B36A8`, `accentBorder #B58CE8`, `accentLine #E3CCFA`, `accentBadge #EDE0FC`, `accentSelected #F7F0FF`,
    `socialKakao #FFE500`, `socialNaver #03C759`. memberwise `init`과 `.standard`를 함께 고친다.
  - 대비 쌍에 `accentText / background`, `textBody / surfaceMuted`, `onAccent / accentBadge`를 더한다. `textTertiary`(#9999A3, 약 2.8:1)는 플레이스홀더 전용이라 본문 쌍에 넣지 않는다. 이 사실을 필드 문서 주석에 남긴다.
  - 상태 색(success, warning, danger, info)은 그대로 둔다. `info`가 brand를 참조하고 있으면 기존 파랑 값을 상수로 옮겨 유지한다.
  - 앱 Info.plist에 `UIUserInterfaceStyle: Light`를 넣는다.
  - 스냅샷 PNG를 다시 기록한다(기존 PNG를 지우고 테스트를 돌려 새로 쓰는 방식인지 `SnapshotSupport.swift`에서 구현 중 확인).
- 검증: `xcbuild.sh test -only-testing:DesignSystemTests`가 통과한다. 새 PNG를 열어 보라와 회색이 보이는지 눈으로 확인한다. 다크 모드 시뮬레이터에서도 앱이 라이트로 보인다.

### 2. Noto Sans KR 번들, 등록, 타이포 스케일 교체
- 파일: `Modules/Core/DesignSystem/Resources/Fonts/NotoSansKR-Regular.*`, `NotoSansKR-Bold.*`, `OFL.txt`, 새 `Sources/Tokens/FontRegistrar.swift`(이름은 구현하며 정함),
  `Sources/Tokens/TypographyTokens.swift`, `Tests/` 폰트 등록 테스트, 스냅샷 PNG
- 변경:
  - 폰트 파일은 **파일 다운로드라 구현 시작 시 사용자에게 출처와 크기를 알리고 허락을 받는다**(Google Fonts의 Noto Sans KR 정적 Regular/Bold). 사용자가 파일을 직접 넣어 줘도 된다.
    가변 폰트 하나로 갈지 정적 두 개로 갈지, 실제 PostScript 이름은 구현 중 확인한다.
  - `FontRegistrar.registerBundledFonts()`: `Bundle.module`의 폰트 URL을 `CTFontManagerRegisterFontsForURL(.process)`로 등록하고, 이미 등록된 에러는 무시한다(이유 주석). 실패하면 `Error` 타입으로 돌려준다.
    싱글턴을 만들지 않는다. 앱 시작(`TravelPlannerApp`/`AppDelegate`)과 각 데모 앱 진입점, 스냅샷 테스트 준비에서 한 번 부른다.
  - `TypographyTokens.standard`의 `provider`를 `CustomFontProvider { weight in weight >= .semibold ? Bold : Regular }`로 바꾼다.
  - 스케일 재정의(행간은 `lineHeightMultiple`로 환산):

    | 토큰 | 값 | textStyle |
    |---|---|---|
    | display | 24 Bold, ×1.4, -0.5 | largeTitle |
    | titleLarge | 22 Bold, ×1.45, -0.5 | title |
    | titleMedium | 20 Bold, ×1.45 | title2 |
    | titleSmall | 18 Bold, ×1.45, -0.4 | title3 |
    | headline(신규) | 16 Bold, ×1.45 | headline |
    | bodyLarge | 16 Regular, ×1.45 | body |
    | label | 15 Bold, ×1.45 | callout |
    | bodyMediumStrong(신규) | 14 Bold, ×1.45 | subheadline |
    | bodyMedium | 14 Regular, ×1.45 | subheadline |
    | bodySmall | 13 Regular, ×1.45 | footnote |
    | captionStrong(신규) | 12 Bold, ×1.45 | caption |
    | caption | 12 Regular, ×1.45 | caption |
    | micro(신규), microStrong(신규) | 11 Regular/Bold, ×1.45 | caption2 |

    이름과 칸 수는 구현하며 다듬어도 된다. 기존 컴포넌트가 쓰는 칸 이름은 유지해서 호출부를 깨지 않는다.
  - 스냅샷 PNG를 다시 기록한다.
- 검증: 폰트 등록 테스트(`등록후_PostScript이름으로_UIFont생성_성공`)가 통과한다. 데모 앱에서 한글이 Noto로 보인다(시스템 폰트와 "ㄹ", "ㅎ" 모양을 비교).

### 3. DesignSystem 공통 컴포넌트
- 파일: `Modules/Core/DesignSystem/Sources/Views/` 아래 타입당 한 파일, `Sources/Styles/AppButtonStyles.swift`, `Views/AppIcon.swift`,
  `Resources/Assets.xcassets`(`kakaoSymbol`), `Tests/ComponentSnapshotTests.swift`, `Demo/Sources/DesignSystemDemoApp.swift`
- 변경:
  - `AppIcon`에 `person`, `link`, `dragHandle`을 추가한다.
  - 큰 버튼 스타일: 52 높이, r12, `accent` 배경, `onAccent` 글자 `label`. 기존 primary 스타일을 시안에 맞게 고치는 것이 우선이고, 성격이 다르면 새 스타일로 만든다.
  - 외곽선 버튼: 흰 배경, `borderStrong` 테두리 1, r12. "+ 여행지 추가"에 쓴다. Apple 버튼은 `textPrimary` 테두리 변형으로 쓴다.
  - `AppTag`: 외곽선(테두리 `accent`/`accentBorder`, 글자 `accentText`, r6 또는 캡슐)과 채움(`accentBadge` 배경, `onAccent` 글자) 두 변형. 기존 `AppBadge`를 확장할 수 있으면 확장한다.
  - `AppChip`(선택 가능한 캡슐 34 높이): 선택 시 `accentSelected` 배경, `accentBorder` 테두리, `accentText` Bold. 비선택 시 흰 배경, `borderStrong`, `textBody` Regular. 반응 칩과 "동행자 초대"에 쓴다.
  - `AppUnderlineField`: 라벨(`caption`, `textSecondary`), 값, 밑줄(포커스 `accentBorder`, 기본 `borderStrong`). 선택형(선행 아이콘, 후행 `chevron.down`)과 텍스트 입력형.
  - `AppUnderlineTabs`: 세그먼트 탭. 균등 분할에 선택 밑줄 2pt `accentBorder`, 아래 구분선(`separator`)이 붙는 변형(상세 상단 탭)과, 내용 폭 밑줄에 선택 글자가 `accentText`인 변형(날짜 탭).
  - `AppTabBar`: 항목 배열(아이콘, 라벨, 선택 여부)과 가운데 액션(아이콘, 라벨, 클로저). 82 높이, 위쪽 `separator` 선, 가운데 48pt 원이 위로 튀어나온다. 선택 라벨은 `microStrong`/`textPrimary`, 비선택은 `micro`/`textSecondary`. 선택 상태는 VoiceOver `isSelected` trait로 알린다.
  - `AppIllustrationPlaceholder`: `accentSubtle` r12 사각형.
  - 각 컴포넌트를 스냅샷 테스트 3조건(light, dark, light-a11y)으로 추가하고 데모 카탈로그에 노출한다.
- 검증: DesignSystem 테스트가 통과하고, 새 PNG가 시안 조각(Figma 스크린샷)과 같은 모양이다.

### 4. Login 피처 신설
- 파일: `Scripts/new-module.sh feature Login --demo --resources` 생성물, `Modules/Features/Login/Sources/LoginView.swift`, `LoginOption.swift`(카카오/네이버/Apple 표시용 enum),
  `Resources/Localizable.xcstrings`, `Demo/Sources/LoginDemoApp.swift`, `App/Project.swift`(의존 추가)
- 변경:
  - `LoginView(onSelect: (LoginOption) -> Void)`. 상단 캡슐 태그, 헤드라인 2줄(`display`), 부제, 일러스트 자리표시자(190×179), 버튼 3개, 약관 문구.
    약관 문구는 "이용약관"과 "개인정보처리방침"만 `textPrimary`인 한 줄이다. `Text` 연결이나 `AttributedString`으로 만든다. 링크 동작은 범위 밖이다.
  - 버튼은 하단에 붙고, 위쪽 콘텐츠는 `Spacer`로 배치한다. 작은 화면(SE)에서는 `ScrollView`로 감싸 잘리지 않게 한다.
  - Interface 타깃이 생기면 비워 두거나 `LoginRoute`가 필요 없다는 주석만 남긴다(생성 템플릿에 따라 구현 중 확인).
- 검증: Login 데모 앱 빌드, 시뮬레이터에서 노드 `86:1227` 스크린샷과 비교, 버튼 탭 시 클로저 호출 단위 테스트(필요하면 버튼 액션을 노출하는 작은 테스트).

### 5. Trip 피처 신설: 여행 만들기, 여행 상세(후보, 일정)
- 파일: `new-module.sh feature Trip --demo --resources` 생성물.
  Interface: `TripRoute.swift`, `TripID.swift`, `TripRoute+PathComponents.swift`.
  Sources: `TripCreateView.swift`, `TripDetailView.swift`, `TripDetailHeader.swift`, `TripCandidateList.swift`, `TripCandidateRow.swift`, `TripScheduleList.swift`, `TripScheduleRow.swift`,
  상태 구조체(`TripDetailViewState.swift`, `TripCandidate.swift`, `TripScheduleDay.swift` 등)와 `+Sample.swift`, `Localizable.xcstrings`.
  Tests: `TripRoutePathComponentsTests.swift`, 상태 계산 테스트.
- 변경:
  - `TripRoute: Route { case create; case detail(id: TripID) }`. 경로 `["trips", id]` → `.detail`, `["trips", "new"]` → `.create`(형식은 구현 중 확정).
  - 여행 만들기: 내비 바(뒤로 + 가운데 제목. 시스템 `navigationTitle`/툴바를 쓰고 글꼴만 맞춤), 단계 헤더("1/2"), 카메라 자리표시자, 여행 이름 텍스트 입력, 지역 선택 2칸, 날짜 2칸, 안내 문구, 하단 고정 CTA와 그 위 안내 문구(`safeAreaInset`).
  - 여행 상세: 헤더(지역·기간 라벨, "의견 받는 중" 태그, 제목, 기간·인원), 우상단 "동행자 초대" 칩과 … 버튼(툴바), 상단 탭 3개.
    - 후보 탭: "여행지 N" + "추가한 순", 후보 행(장소명, DAY 라벨, 주소·제안자, 메모 박스(있을 때만), 반응 칩 2개), 하단 CTA "여행지 추가하기".
    - 일정 탭: 날짜 탭, 번호 원 + 점선 연결선 + 장소명·주소 + 손잡이 아이콘 행, "+ 여행지 추가" 외곽선 버튼, 안내 문구, 하단 CTA "일정 확정하기".
    - 반응 현황 탭: 자리표시자.
  - 반응 칩은 로컬 `@State`로 선택만 토글한다. 카운트 변화 규칙은 범위 밖이다.
    반응과 선택한 날짜는 탭을 오가도 남도록 `TripDetailView`가 들고 하위 뷰에 바인딩으로 넘긴다(리뷰 R1-2).
  - 하단 CTA와 탭바 숨김: 이 화면들은 push된 화면이라 7단계에서 탭바를 숨긴다. 여기서는 CTA만 `safeAreaInset`으로 붙인다.
- 검증: Trip 데모 앱에서 세 화면을 노드 `86:1301`, `86:1338`, `86:1388` 스크린샷과 비교한다. `TripRoute` 경로 파싱 테스트(정상, 알 수 없는 세그먼트, 빈 id)가 통과한다.

### 6. Home 예시 코드를 여행 목록 홈으로 교체
- 파일: `Modules/Features/Home/Sources/HomeView.swift`(재작성), `HomeDetailView.swift`·`HomeViewModel.swift`(삭제), `TripCard.swift`, `ConfirmedTripRow.swift`, `HomeViewState.swift`(+Sample),
  `Interface/Sources/HomeRoute.swift`, `HomeRoute+PathComponents.swift`, `Tests/HomeViewModelTests.swift`·`HomeRoutePathComponentsTests.swift`(삭제 또는 교체),
  `Project.swift`(`TripInterface` 의존 추가, Domain 의존이 필요 없으면 정리), `Resources/` cap 일러스트, `Demo/Sources/HomeDemoApp.swift`,
  App 쪽 `App/Sources/DI/AppContainer+Home.swift`, `AppRoute.swift`, `View+AppDestinations.swift`, `DeepLinkParser.swift`와 관련 테스트
- 변경:
  - 홈 화면: 앱 이름(`titleSmall`, `accentText`), 프로필 아이콘, 인사 2줄 + cap 일러스트(우측, 제목과 겹쳐 배치), 액션 카드(초대코드 입력 행 + "새 여행 만들기" CTA, 테두리 `border`, r14, 그림자), "계획 중인 여행" 섹션(2열 카드, `containerRelativeFrame`), "확정된 여행" 섹션(행 + ›).
  - 초대코드 행은 `TextField`(플레이스홀더 `textTertiary`)다. 참여 동작은 범위 밖이다.
  - 인원 배지가 시안에서 잘려 보인다("4/4" 뒤 "명"이 일러스트에 가린다). 구현에서는 배지를 일러스트보다 위에 그린다(시안 의도로 판단. 구현 중 사용자에게 스크린샷으로 확인).
  - `HomeView(state:router:)`: "새 여행 만들기"는 `router.push(TripRoute.create)`, 카드와 행은 `router.push(TripRoute.detail(id:))`다.
  - `HomeRoute.detail`을 없앤다. Home에 남는 Route가 없으면 `HomeRoute`를 빈 enum으로 둘지 지울지 구현 중 결정한다(Interface 타깃 구조상 지우기 어려우면 남긴다).
  - App: `AppRoute`에 `case trip(TripRoute)`를 추가하고 `.home(HomeRoute)` 처리를 정리한다. `AppContainer+Trip.swift`를 새로 만들어 `makeView(for: TripRoute)`를 둔다.
    `DeepLinkParser`의 `home` 분기에서 `TripRoute(pathComponents:)`를 쓴다. `makeHomeView`는 `HomeViewState.sample`을 주입한다.
  - 테스트 수정: `AppRouteTests`, `AppRouterTests`, `ScopedRouterTests`, `DeepLinkParserTests`에서 `HomeRoute.detail`/`items`를 `TripRoute.detail`/`trips`로 바꾼다.
  - Item 관련 App DI(`itemRepository`, 캐시 비우기)는 그대로 둔다. Home이 더는 안 쓰는 경고(미사용)가 나오면 구현 중 확인한다.
- 검증: 전체 `xcbuild.sh test`가 통과한다(UI 스모크는 7단계에서 고치므로 이 커밋에서 깨지면 7단계와 합친다). Home 데모에서 노드 `86:1249`와 비교한다.

### 7. 앱 셸: 로그인 게이트, 커스텀 탭바, 탭 구성
- 파일: `App/Sources/Navigation/AppTab.swift`, `RootView.swift`, `TabRootView.swift`, `App/Sources/DI/AppContainer+Login.swift`(신설), `App/Sources/TravelPlannerApp.swift`(폰트 등록 호출이 2단계에서 안 들어갔다면),
  `App/UITests/TravelPlannerSmokeUITests.swift`, `App/Sources/DI/UITestLaunchArgument.swift`
- 변경:
  - `AppTab`: `.home`, `.my`. 제목과 아이콘은 `house`/`person`이다.
  - `RootView`: `isSignedIn == false`이면 `LoginView`, 로그인 후에는 `TabView(selection:)` + 각 탭 `.toolbar(.hidden, for: .tabBar)` + `safeAreaInset(edge: .bottom) { AppTabBar(...) }`.
    가운데 액션은 현재 탭 라우터에 `TripRoute.create`를 push 한다. 현재 탭 경로가 비어 있지 않으면(push된 화면) 탭바를 숨긴다.
  - 마이 탭: 자리표시자(`AppStatusView.empty`)를 둔다. 접근성 식별자는 UI 테스트용으로 유지하고 이름만 바꾼다.
  - UI 스모크 테스트: 시작 → 로그인 화면 → Apple 버튼 탭 → 홈 표시 → 마이 탭 → 홈 탭, 그리고 딥링크 `home/trips/<id>`가 상세를 연다.
    커스텀 탭바는 `app.tabBars`로 찾을 수 없으니 버튼 라벨이나 접근성 식별자로 찾는다. `stubItems` 인자가 더는 필요 없으면 정리한다.
  - UI 테스트나 딥링크로 시작할 때 로그인을 건너뛰는 실행 인자(`UITestLaunchArgument.skipLogin` 등)가 필요한지 구현 중 결정한다. 딥링크가 로그인 전에 도착하는 경우는 기존 `DeepLinkGate`를 따른다.
- 검증: 시뮬레이터에서 완료 기준의 흐름을 직접 따라간다. 전체 `xcbuild.sh test`(UI 테스트 포함)가 통과한다. 다섯 화면을 노드 스크린샷과 나란히 비교한다.

## 테스트 전략

- 추가
  - DesignSystem: 대비 쌍(새 시맨틱 필드), 폰트 등록(등록 후 `UIFont(name:size:)`가 nil이 아님, 두 번 등록해도 에러가 아님), 새 컴포넌트 스냅샷 3조건(`AppTag` 2변형, `AppChip` 선택/비선택, `AppUnderlineField` 포커스/기본/선택형, `AppUnderlineTabs` 2변형, `AppTabBar`, 큰 버튼, 외곽선 버튼).
  - Trip: `TripRoute(pathComponents:)`의 정상(`trips/<id>` → detail), 알 수 없는 세그먼트 → nil, 빈 id → nil, 생성 경로. 일정 상태의 "비어 있는 날" 안내 문구 계산 같은 순수 로직이 생기면 그것도 테스트한다.
  - App: `AppRoute(TripRoute)` 래핑, `DeepLinkParser`의 `home/trips/<id>`, 탭 구성 변경 후 `AppRouter` 탭 선택과 경로 보존.
- 수정: `AppRouteTests`, `AppRouterTests`, `ScopedRouterTests`, `DeepLinkParserTests`(HomeRoute.detail → TripRoute.detail), `TravelPlannerSmokeUITests`(로그인 게이트, 커스텀 탭바, 탭 라벨 "마이"), 기존 컴포넌트 스냅샷 PNG 전부 재기록(색과 폰트가 바뀜).
- 삭제: `HomeViewModelTests`, `HomeRoutePathComponentsTests`(대상 타입이 없어짐).
- 뷰 레이아웃 자체는 유닛 테스트하지 않는다. 시뮬레이터 스크린샷을 Figma와 비교해 확인한다.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 스냅샷 PNG 21개를 다시 기록해야 해서 리뷰에서 회귀를 놓친다 | 높음 | 1·2단계를 커밋으로 분리하고, PR에 이전·이후 이미지를 몇 장 붙인다 |
| Noto Sans KR 파일 크기(한글 정적 폰트 2개로 수 MB)로 앱 크기가 늘어난다 | 높음 | 허용 범위로 본다. 문제가 되면 가변 폰트 하나나 서브셋을 검토한다 |
| 폰트 등록 누락으로 데모나 테스트에서 시스템 폰트가 조용히 쓰인다 | 중간 | 등록 테스트를 두고, 스냅샷 준비 단계와 각 데모 진입점에서 등록한다 |
| `toolbar(.hidden, for: .tabBar)`의 deprecated 경고, 또는 push 시 커스텀 탭바 숨김 타이밍이 어긋난다 | 중간 | 경고가 나면 `#available` 분기. 탭바 표시는 라우터 경로 상태로 결정해 애니메이션 중 깜빡임을 줄인다 |
| `HomeRoute`, `AppTab` 변경으로 App 테스트가 대량으로 깨진다 | 높음 | 6·7단계에서 같은 커밋 안에 고친다. 빌드와 테스트 통과 없이는 커밋하지 않는다 |
| 시안의 Apple 버튼에 로고가 없어 실제 인증을 붙일 때 HIG/App Review 4.8 문제가 된다 | 중간 | 이번에는 시안대로 그린다. 인증 작업 때 `SignInWithAppleButton`이나 로고 추가를 디자이너와 맞춘다(후속 메모) |
| 카카오·네이버 버튼이 각 사 브랜드 가이드(로고, 색)와 다르다 | 중간 | 시안대로 그린다. 인증 작업 때 가이드를 확인한다 |
| 회색 팔레트를 바꿔 기존 컴포넌트의 대비가 떨어진다(`textTertiary` 등) | 중간 | 대비 테스트로 잡고, 실패하면 해당 토큰의 용도를 문서 주석으로 좁히거나 값을 조정한다 |
| Figma 에셋 URL 만료(2026-12-12) | 중간 | 구현 세션에서 `get_design_context`로 다시 받는다 |
| `feature/swagger-networking`이 `develop`에 머지되지 않은 상태에서 `develop`에서 따면 Domain 파일 구성이 다르다 | 낮음 | 이 작업은 swagger 쪽 Domain 타입을 쓰지 않는다. 시작 전에 브랜치 기준을 사용자에게 확인한다 |

## 롤백

- 단계마다 커밋이 하나라 `git revert <커밋>`으로 되돌린다. 순서 의존: 7 → 6 → 5·4 → 3 → 2 → 1 역순으로 되돌린다.
- 모듈 신설(Login, Trip)을 되돌리면 `Module.all`, `withDemoApp`, `App/Project.swift` 등록도 같은 커밋 안에서 함께 빠진다. 되돌린 뒤 Tuist generate를 다시 돌린다.
- 디자인 토큰만 되돌리고 싶으면 1·2단계 커밋만 revert 하고 스냅샷 PNG도 같이 복원된다(같은 커밋에 들어 있으므로).
