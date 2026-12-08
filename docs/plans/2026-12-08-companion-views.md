# 동행자 6개 화면 뷰 구현 (묶음 3)

## 목표

Figma `WrnhhtXr8EEUVUhKy7uIkP` Page 1 > Rectangle 3(디자인- 1차)의 묶음 3 화면 6개를 iOS 17 SwiftUI 뷰로 구현한다.
초대 링크로 들어오는 경로와 연결한다. 서버 연동 없이 표시용 상태와 샘플로 그린다. 시안 1차의 마지막 묶음이다.

| 노드 | 화면 | 완료 기준(시뮬레이터에서 관찰) |
|---|---|---|
| 86:2089 | 7.1 초대 링크 진입 | 로그인 뒤 `travelplanner://invite/K7Q2MX`를 열면 홈 탭 위에 전체 화면 모달로 뜬다. 로그인 전에 열면 로그인 뒤에 뜬다. X는 모달을 닫는다. "참여하기"는 7.2를 push 한다 |
| 86:2113 | 7.2 후보 카드 반응 | 진행 막대와 "n/5"가 보인다. "별로"·"좋아요"를 누르면 다음 카드로 넘어간다. X는 모달을 닫는다. "가고 싶은 장소 제안하기"는 7.6을 push 한다 |
| 86:2136 | 7.4 반응 완료 | 마지막 카드에 반응하면 같은 화면이 완료 상태로 바뀐다. 통계 카드에 고른 좋아요·별로 수와 멤버 응답 수가 보인다. "반응 수정하기"는 첫 카드로 돌아가고, 이미 남긴 반응을 유지한다. "가고 싶은 장소 제안하기"는 7.6을 push 한다 |
| 86:2157 | 7.5 확정 일정(읽기 전용) | 확정 샘플 코드 링크를 열면 이 화면이 모달 루트로 뜬다. 세그먼트 탭이 없고 날짜 탭과 손잡이 없는 일정만 있다. 뒤로 버튼은 모달을 닫는다 |
| 86:2187 | 7.6 장소 제안 | 장소명이 비면 "제안하기"가 꺼진다. 누르면 pop 한다 |
| 86:2313 | 9.3–9.6 공통 오류 | 인원 초과 샘플 코드는 "참여 인원이 다 찼어요"를 띄운다. 알 수 없는 코드는 유효하지 않은 링크 문구를 띄운다. "홈으로"와 X는 모달을 닫는다 |

공통: 빌드, 유닛 테스트, UI 테스트(기존과 신규 모두)가 통과한다.

## 범위 밖

- **서버 연동 전부.** 초대 코드 조회, 참여, 반응 저장, 제안 저장, 여행 나가기는 다루지 않는다. UseCase와 Repository도 쓰지 않는다.
- **유니버설 링크.** Associated Domains 엔타이틀먼트와 서버 AASA 파일이 필요하다. 지금은 웹 URL(`https://travelplanner.example/invite/<코드>`)도 파서가 해석은 하지만, 앱이 실제로 받는 것은 커스텀 스킴뿐이다.
- 홈 화면 "초대코드 입력" 필드와 "초대코드로 참여하기"(홈 빈 상태)의 동작. 지금처럼 비워 둔다.
- "여행에서 나가기"의 동작과 확인 팝업. 시안에 팝업이 없어 `Button {}`로 둔다(묶음 1 D13).
- 장소 제안의 중복 이름 안내. 계획자의 후보 추가 시트와 달리 시안에 흐름이 없다.
- **동행자 아바타와 `MyAvatar`의 DS 승격.** 묶음 3 화면 6개를 모두 확인했고 아바타가 없다. 그래서 묶음 2 D9의 승격 조건("묶음 3이 쓰면")이 성립하지 않는다.
- 일러스트(yhat, green, camera, wink)의 실제 이미지. 자리표시자로 둔다. 새 에셋은 없다.
- 카카오 공유, 다크 모드, 지역·날짜 피커(이전 계획과 같음).
- 7.3(시안 번호상 빠진 화면). 시안에 없다.

## 전제

구현 세션은 이 문서만 읽는다. 아래가 조사에서 확인한 사실이다.

### 환경·브랜치

- 최소 지원 버전은 iOS 17.0이고 Swift 6.0 언어 모드다(`Tuist/ProjectDescriptionHelpers/AppConstants.swift:23`). 폴백이 필요한 API는 쓰지 않는다. 새 의존성은 더하지 않는다.
- `develop`에서 `feature/companion-views`를 딴다. PR은 `develop`으로 연다. 이 문서는 아직 커밋되지 않았으니 작업 브랜치의 첫 커밋에 함께 넣는다.
- 고치는 곳은 Trip(+Interface), DesignSystem, App이다. **새 모듈은 만들지 않는다.**

### Figma 사실과 한계

- Figma MCP는 Starter 요금제 호출 한도가 있다. 이번 계획에서 `get_screenshot` 4회를 썼고 한도에 걸리지 않았다. **구현 중에는 Figma를 호출하지 않는다.** 6화면 캡처가 모두 저장소 밖 공유 노트 폴더에 있다.
  - 폴더: `/Users/kyh/Library/Application Support/Claude/side-session-notes/local_d2589d74-18bd-4903-9265-a20fdb21b940/figma-captures/`
  - 캡처: `86-2089_invite-entry.png`, `86-2113_card-reaction.png`, `86-2136_reaction-done.png`, `86-2157_readonly-schedule.png`, `86-2187_place-suggest.png`, `86-2313_common-error.png`
  - 문구와 배치는 이 캡처에서 옮긴다. 캡처는 324×700(원본 390×844의 0.83배)이라 크기는 1.2배로 환산한다.
- 화면별 사실(캡처에서 확인):
  - **7.1 86:2089**: 우상단 X, 일러스트 자리 약 120×100, 보라 작은 글씨 "여행가는구름 님이 초대했어요", 제목 "강릉 바다 보러 가자", 구분선 있는 키-값 4행(지역 "강원 강릉" / 기간 "12.27 (일) - 12.29 (화)" / 후보 "5곳" / 참여 인원 "3/4명"), 회색 안내 2줄("참여하면 후보에 좋아요·별로를 남기고 / 가고 싶은 장소를 제안할 수 있어요"), 하단 CTA "참여하기".
  - **7.2 86:2113**: 좌상단 X, 진행 막대, 오른쪽 "2/5". 회색 작은 글씨 여행 제목, 큰 제목 "이 장소, 어때요?". 테두리 카드 안에 일러스트 자리 150×134, 장소명 "경포해변", 주소, 옅은 보라 메모 상자("해 질 때 산책하기 좋대요"), "노을구름 님이 제안"이 있다. 그 아래 "별로"(외곽선)·"좋아요"(채움) 버튼이 가로로 반씩 놓인다. 하단에 보라 텍스트 버튼 "+ 가고 싶은 장소 제안하기"가 있다.
  - **7.4 86:2136**: 우상단 X, 일러스트 자리 약 130×116, "반응을 모두 남겼어요", 부제 2줄("계획자가 일정을 확정하면 / 같은 링크에서 확인할 수 있어요"). 테두리 통계 카드는 3칸이고 칸 사이에 세로 구분선이 있다(좋아요 **3**(보라) / 별로 **2** / 멤버 응답 **2/3**). 회색 안내 "확정 전까지 반응을 바꿀 수 있어요". 하단에 "가고 싶은 장소 제안하기"(채움)와 "반응 수정하기"(외곽선).
  - **7.5 86:2157**: 뒤로 chevron, 헤더("강원 강릉 · 2박 3일" + 태그 "확정", 제목, "계획자 여행가는구름 · 3/4명"), 옅은 보라 배너 "계획자가 확정한 일정이에요. 보기만 할 수 있어요", 날짜 탭(첫째 날 12.27 / 둘째 날 / 셋째 날), 손잡이 없는 일정 목록, 하단 회색 텍스트 버튼 "여행에서 나가기". 상단 세그먼트 탭과 "동행자 초대"·더보기는 없다.
  - **7.6 86:2187**: 뒤로 chevron + 내비 제목 "장소 제안". 큰 제목 2줄 "가고 싶은 곳을 / 제안해주세요", 부제 "제안한 장소도 모두의 반응을 받아요", 그 오른쪽 일러스트 자리 84×68. 밑줄 입력 3개가 있다. 장소명 *(값 "주문진 수산시장"), 주소(플레이스홀더 "주소를 입력해주세요"), 메모(플레이스홀더 "같이 가고 싶은 이유를 적어주세요", 여러 줄 높이). 회색 안내 "제안한 후보는 계획자만 수정·삭제할 수 있어요", 하단 CTA "제안하기". 지도나 검색은 없다.
  - **9.x 86:2313**: 우상단 X, 일러스트 자리 150×134, "참여 인원이 다 찼어요", 설명 2줄("한 여행에는 계획자를 포함해 / 최대 4명까지 참여할 수 있어요"), 하단 CTA "홈으로". 카드는 없다. **시안은 인원 초과 하나뿐이다.** 유효하지 않은 링크·삭제된 여행·네트워크 오류 문구는 시안에 없다(D9).
  - 7.1·7.4·9.x는 모두 "X + 일러스트 + 제목 + (카드) + 하단 버튼" 구조라 DS `AppCompletionLayout`과 맞는다. 다만 7.1은 제목 **위에** 보라 작은 글씨(초대자)가 있어 지금 틀에 자리가 없다(D7).
  - CTA의 옅은 보라는 기존 `.appPrimary`와 같은 버튼이다(묶음 1·2 화면과 같은 색).

### 저장소에서 확인한 사실

- **딥링크 입구**: `App/Sources/TravelPlannerApp.swift:30` `.onOpenURL { appDelegate.router.handle($0) }`, `AppDelegate.swift:76`(푸시)도 `router.handle(url)`이다.
- **파서**: `App/Sources/Navigation/DeepLinkParser.swift:17-34`. 첫 세그먼트를 소문자로 바꿔 탭(`home`만 있음)을 고르고, 나머지는 `TripRoute(pathComponents:)`에 맡긴다. 커스텀 스킴은 host가 첫 세그먼트이고 웹 URL은 path만 쓴다(38-46줄). 쿼리와 프래그먼트는 무시한다. 해석할 수 없으면 `nil`이다.
- **DeepLink**: `App/Sources/Navigation/DeepLink.swift:9-13`. `tab: AppTab`, `path: [AppRoute]`만 있다. 주석: "모달 목적지가 필요해지면 필드를 추가한다."
- **AppRouter**: `App/Sources/Navigation/AppRouter.swift`.
  - `handle(_:)`(140-148)은 `isReady`가 아니거나 게이트가 거부하면 마지막 링크 하나를 `pending`에 둔다. `markReady()`(151)와 `resumePending()`(157)이 보류한 링크를 연다.
  - `apply(_:)`(187-191)는 `presented = nil`, `selectedTab`, `paths[tab]`만 바꾼다.
  - `completeSignIn()`은 `presented = nil` 뒤 `.signedIn`이 된다. 그 뒤 `tabs`가 나타나며 `markReady()`가 불리므로, 로그인 전에 온 링크는 로그인 **뒤에** 적용된다.
  - 게이트는 `AllowAllDeepLinkGate`다(`AppDelegate.swift`).
- **PresentedRoute**: `App/Sources/Navigation/PresentedRoute.swift:12-24`. `id: UUID`, `root: AppRoute`, `style: PresentationStyle`, `path: [AppRoute]`로 되어 있고 Equatable이 아니다.
  - 모달은 `RootView.swift:38,41`(`.sheet`, `.fullScreenCover`)이 띄운다. 98-99줄에서 `router(forPresented:)` 라우터와 `NavigationStack(path: $router[presentedPath:])`로 감싸므로 **모달 안에서 push가 된다.**
- **TripRoute**: `Modules/Features/Trip/Interface/Sources/TripRoute.swift`. 11개 case가 있다. 연관값에는 식별자만 싣는다(묶음 1 D2·D6). 기존 `invite(id:isNewlyCreated:)`는 **계획자의** 동행자 초대 화면이다(이름이 겹치지 않게 주의).
  - `TripRoute+PathComponents.swift:16-26`은 `["trips", "new"|<id>]`만 해석한다. 테스트는 `Modules/Features/Trip/Tests/TripRoutePathComponentsTests.swift`.
- **Route → 화면**: `App/Sources/DI/AppContainer+Trip.swift:18-43`의 `switch route`(완전 열거)다. **TripRoute에 case를 더하면 같은 커밋에서 여기 분기도 더해야 빌드된다.**
- **재사용할 Trip 위젯**(모두 `Modules/Features/Trip/Sources/`, internal):
  - `TripDetailHeader(state:)`: 지역·태그, 제목, `state.periodSummary` 한 줄. 7.5는 셋째 줄 문구가 다르다.
  - `TripScheduleList(days:selectedDayID:isEditable:onAddPlace:)`: `isEditable: false`면 손잡이와 추가 버튼이 없다. 날짜 탭을 포함한다.
  - `TripConfirmedView`: `AppCompletionLayout` 사용례다. `.toolbar(.hidden, for: .navigationBar)`, `router.dismiss`.
  - `TripCandidateAddSheet.swift:41-48`: `AppUnderlineTextField(label:text:placeholder:)` 3개와 `isNameEmpty`(공백 제거 후 빈 값)로 CTA를 끈다. 메모 플레이스홀더는 "같이 보고 싶은 이유를 적어주세요"다(7.6과 한 글자 다르다).
  - `TripDetailViewState`(`id, title, regionSummary, region, dateRange, status, periodSummary, candidates, scheduleDays, members, capacity`), `TripCandidate`(`name, address, proposer, memo?, myReaction?` 등), `TripMember(id:nickname:hasResponded:)`, `TripReaction`(`.like`, `.dislike`).
  - 샘플 `TripDetailViewState.sample`(후보 5개, 동행자 3명, 정원 4), `.confirmedSample`, `.sample(for:)`. 샘플 상수는 `SampleValue`에 있고 `TripInviteViewState+Sample.swift:42-44`에 `inviteCode = "K7Q2MX"`, `inviteLink = "https://travelplanner.example/invite/K7Q2MX"`가 있다.
- **DesignSystem**(`Modules/Core/DesignSystem/Sources/`):
  - `Views/AppCompletionLayout.swift`: `init(title:subtitle:onClose:illustration:content:actions:)`. illustration·content는 **상태 없는 뷰여야 한다**(`ViewThatFits`가 두 벌을 만든다, 묶음 1 D8).
  - `AppKeyValueRow(title:value:)`, `AppInlineNotice(text:)`, `AppSummaryCard`, `AppIllustrationPlaceholder`, `AppDivider`(`Views/AppListRow.swift`), `AppUnderlineTextField`가 있다.
  - `Styles/AppProgressViewStyle.swift`의 `AppLinearProgressViewStyle`(7.2 진행 막대). 버튼 스타일은 `.appPrimary(size:)`, `.appSecondary(size:)`, `.appMuted`, `.appTextButton`, `.appCapsule`이다.
  - `Views/AppStatusViews.swift`의 `AppStatusView.error/offline`은 아이콘·제목·설명·재시도 구조라 9.x(일러스트 + 하단 고정 CTA + X)와 다르다. 앱 코드는 이것을 쓰지 않는다.
  - 스냅샷은 `Tests/FlowComponentSnapshotTests.swift`, 카탈로그는 `Demo/Sources/Catalog/Pages/FlowCatalog.swift`에 있다. 컴포넌트를 바꾸면 둘을 함께 늘리는 게 관행이다.
- **Navigation `Routing`**: `push`, `pop`, `popToRoot`, `present(_:style:)`, `dismiss`. 데모·프리뷰는 `Router()`.
- **의존 규칙**: 피처 구현끼리는 서로 의존하지 못한다. Trip이 My의 `MyAvatar`를 쓰려면 DS로 올려야 한다. 이번에는 아바타가 없어 해당 없다.
- **테스트 자리**:
  - App/Tests: `DeepLinkParserTests`, `AppRouterTests`(`type_body_length`에 가깝다. 묶음 2는 단계 전환을 `AppRouterSessionTests`로 분리했다), `AppRouteTests`.
  - UI 테스트는 `App/UITests/TravelPlannerSmokeUITests.swift`(딥링크 보류 2개가 `app.open(url)`을 쓴다)와 `TravelPlannerSessionUITests.swift`에 있다. `launch(skipOnboarding:extraArguments:)`, `Label`·`Language`·`Timeout`은 internal이다. SwiftLint `single_test_class` 때문에 파일당 테스트 클래스는 하나다.
- **문자열**: 새 문구는 `Modules/Features/Trip/Resources/Localizable.xcstrings`(DS는 DS 카탈로그)에 넣고 `String(localized:bundle: .module)`로 쓴다.

### 쓰기로 한 API (모두 iOS 17 이하 도입, 폴백 없음)

| API | 도입 | 용도 |
|---|---|---|
| `onOpenURL(perform:)` | iOS 14 | 이미 쓰는 딥링크 입구. 바꾸지 않는다 |
| `URL.pathComponents`, `URL.host()` | iOS 2 / iOS 16 | 파서가 이미 쓴다 |
| `ProgressView(value:total:)` + `AppLinearProgressViewStyle` | iOS 14 | 7.2 진행 막대 |
| `transition(_:)` + `withAnimation` | iOS 13 | 7.2 카드 교체, 7.2↔7.4 전환 |
| `navigationBarBackButtonHidden(_:)` | iOS 16 | 7.2 push 뒤 뒤로 버튼 숨김(X만) |
| `accessibilityElement(children: .combine)` | iOS 14 | 통계 칸을 "좋아요 3"처럼 한 요소로 읽기 |
| `safeAreaInset(edge: .bottom)` | iOS 15 | 7.2·7.5·7.6 하단 버튼 |

쓰지 않기로 한 것은 다음과 같다(플랫폼 조사 후보).
- `ContentUnavailableView`: 하단 고정 CTA·DS 폰트와 맞지 않는다.
- 유니버설 링크(`onContinueUserActivity`): 범위 밖이다.
- `@Entry` 읽기 전용 환경 플래그: 저장소 관행이 명시 플래그(`isEditable`)라서 쓰지 않는다(D5).

### 알려진 함정

- **완전 열거 switch.** `TripRoute` case를 더하는 커밋은 `AppContainer+Trip.swift`의 분기도 함께 더해야 빌드된다.
- **`AppCompletionLayout` 안의 상태.** 7.4 통계 카드와 7.1 키-값 목록은 값만 받는 뷰로 만든다. 상태는 바깥 화면이 든다.
- **딥링크 순서.** 모달 딥링크를 `apply`하기 전에 `presented = nil`을 거친다. 로그인 전에 온 초대 링크는 `completeSignIn()`이 `presented`를 비운 **뒤** `markReady()`에서 적용된다. 그래서 순서가 맞다. `markReady()`는 `tabs`의 `.onAppear`에 그대로 둔다.
- **`home/invite/<코드>`가 탭 스택에 push 되면 안 된다.** 초대 Route는 `TripRoute(pathComponents:)`가 아니라 별도 이니셜라이저로 만든다. 그래야 `home` 아래 경로로는 만들어지지 않는다(D3).
- **커스텀 스킴은 누구나 등록할 수 있다.** 코드는 외부 입력이다. 파서는 형식만 보고(빈 값·세그먼트 수), 유효성은 샘플 판정(서버 자리)이 정한다.
- **모달 루트의 뒤로 버튼.** 7.5가 모달 루트로 뜨면 시스템 뒤로 버튼이 없다. 시안의 chevron은 툴바 leading 버튼으로 그리고 `router.dismiss()`를 부른다. 아이콘 이름은 기존 push 화면(약관 등)의 뒤로 버튼 방식을 따른다(구현 중 확인).
- **7.2 → 7.4 상태 공유.** 7.4 통계는 7.2에서 방금 고른 반응으로 센다. Route에는 식별자만 실을 수 있으니 두 화면을 한 뷰의 두 모드로 둔다(D6).
- **`.buttonStyle(.plain)` 행의 터치 영역**은 라벨 안에서 `frame`·`contentShape`로 넓힌다(묶음 2 리뷰 D5). 7.2 텍스트 버튼과 7.5 "여행에서 나가기"에 적용한다.

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| D1 | 서버 연동 | **범위 밖.** 표시용 상태 + 샘플이고 동작은 화면 전환만 한다 | 묶음 1·2와 같다 |
| D2 | 모듈 배치 | **Trip 확장.** `TripRoute`에 case를 더하고 화면은 `Modules/Features/Trip/Sources/`에 둔다 | 사용자 선택. 6화면 중 5개가 Trip 내부 위젯으로 그려진다. 새 모듈이면 위젯을 DS로 올리거나 복제해야 한다 |
| D3 | 초대 링크 URL | 최상위 세그먼트 `invite/<코드>`. 커스텀 스킴은 `travelplanner://invite/K7Q2MX`, 웹은 `https://<도메인>/invite/K7Q2MX`(해석만 한다)다. 형식은 Trip이 소유한다. `public init?(invitationPathComponents: [String])`가 `["invite", <비어 있지 않은 코드>]`만 받고, 세그먼트 수가 다르면 `nil`이다. 코드는 대소문자를 그대로 둔다 | 기존 샘플 링크(`TripInviteViewState+Sample.swift:44`)와 맞는다. 플랫폼·저장소 조사 모두 같은 방향이다. `TripRoute(pathComponents:)`와 나눠 `home/invite/…`가 탭 push로 해석되지 않게 한다 |
| D4 | 링크 진입 표현 | **홈 탭 위 전체 화면 모달.** `DeepLink`에 `modal: DeepLink.Modal?`(`route: AppRoute`, `style: PresentationStyle`, Equatable)를 더한다. 초대 링크는 `DeepLink(tab: .home, path: [], modal: .init(route: .trip(.invitation(code:)), style: .fullScreenCover))`다. `apply`는 탭·스택을 바꾼 뒤 `modal`이 있으면 `presented = PresentedRoute(root:style:)`로 띄운다. 7.2·7.6은 모달 스택에 push 한다 | 사용자 선택. 7.1·7.2·7.4·9.x 시안이 모두 X 닫기다. 기존 보류 장치(`pending`/`markReady`)를 그대로 쓰므로 로그인 게이트가 공짜로 따라온다. 홈 스택은 루트로 비운다(닫으면 홈이 보인다) |
| D5 | 7.5 읽기 전용 | **별도 뷰 `TripCompanionScheduleView`**를 만든다. `TripDetailHeader`(셋째 줄을 바꿀 인자를 더함), `AppInlineNotice`, `TripScheduleList(isEditable: false)`를 조립한다. `TripDetailView`는 건드리지 않는다 | 사용자 선택. 탭·CTA·헤더·툴바가 모두 달라 역할 플래그로 분기하면 상세 뷰가 커진다. 읽기 전용 표현 자체는 기존 `isEditable` 플래그를 쓴다(플랫폼 조사의 `@Entry` 환경값 대신 저장소 관행) |
| D6 | 7.2와 7.4 | **한 화면 `TripCandidateReactionView`의 두 모드**로 둔다. 반응 진행은 순수 값 타입 `TripReactionSession`(후보 목록, 현재 위치, 반응 사전, `react(_:)`, `isFinished`, `restart()`)에 두고 뷰는 `@State`로 든다. 완료 모드는 `AppCompletionLayout`으로 그린다. "반응 수정하기"는 `restart()`(위치만 0, 반응 유지)다. Route는 `.candidateReactions(tripID:)` 하나다 | 7.4 통계가 7.2에서 고른 반응에 의존하는데 Route에는 식별자만 실을 수 있다(묶음 1 D2·D6). 별도 Route로 나누면 "반응 수정하기" pop 때 7.2 위치를 되돌리는 처리도 따로 필요하다. **충돌:** 다른 화면은 화면마다 Route가 있다. 서버 연동 뒤 반응이 서버에 남으면 나눌 수 있다 |
| D7 | 7.1 초대자 문구 자리 | DS `AppCompletionLayout`에 `eyebrow: String? = nil`을 더한다. 제목 위 보라 `captionStrong`(`accentText`)이다. `nil`이면 지금과 똑같이 그린다 | 7.1이 완료 틀과 같은 구조인데 제목 위 한 줄만 다르다. illustration 슬롯에 끼우면 간격이 시안과 어긋난다. 기본값이 `nil`이라 기존 호출부와 스냅샷이 바뀌지 않는다 |
| D8 | 서버 상태 흉내 | **초대 코드 샘플 분기.** `TripInvitationOutcome.sample(for code:)`가 결과를 돌려준다. `.open(TripInvitationViewState)` → 7.1, `.confirmed(TripCompanionScheduleViewState)` → 7.5, `.unavailable(TripInvitationError)` → 9.x다. 코드 대응: `K7Q2MX` → open, `SampleValue.confirmedInviteCode` → confirmed, `fullInviteCode` → `.full`, `deletedInviteCode` → `.tripDeleted`, `offlineInviteCode` → `.network`, 그 밖 → `.invalidLink`. 코드 문자열은 구현 때 6자 대문자로 정해 `SampleValue`에 둔다 | 사용자 선택. 여행 상태를 `sample(for: id)` 식별자로 가르는 기존 관행과 같다. URL만 바꿔 각 화면을 열 수 있고 UI 테스트도 URL로 연다 |
| D9 | 공통 오류 화면 | Trip 안 `TripInvitationErrorView(error:router:)`다. `AppCompletionLayout`(content 비움, 버튼 "홈으로" 하나)을 쓰고 X·"홈으로" 모두 `router.dismiss()`다. `TripInvitationError`는 `.full`, `.invalidLink`, `.tripDeleted`, `.network` 4가지다. `.full` 문구는 시안 그대로 옮긴다. 나머지 셋은 임시 문구를 쓴다. 유효하지 않은 링크는 "유효하지 않은 초대 링크예요" / "링크가 맞는지 계획자에게 확인해주세요", 삭제된 여행은 "삭제된 여행이에요" / "계획자가 여행을 삭제해 참여할 수 없어요", 네트워크는 "연결이 원활하지 않아요" / "네트워크 상태를 확인하고 다시 시도해주세요"다. 리뷰 기록에 "시안 대조 필요"로 남긴다 | 플랫폼 조사 A안(완료 틀 재사용)이다. 쓰는 곳이 초대 흐름 하나라 DS로 올리지 않는다(묶음 1 D5). `AppStatusView`는 구조가 달라 확장하지 않는다 |
| D10 | 통계 카드(7.4) | Trip 안 internal `TripReactionStatsCard(tally:)`다. 숫자는 순수 함수 `TripReactionTally(reactions:members:)`가 센다. 좋아요 수, 별로 수, 멤버 응답은 "응답 완료 인원/전체 인원"이다. 3칸 `HStack` + 세로 `AppDivider`, 테두리 라운드 카드다. 좋아요 숫자만 보라(`accentText`)다. 칸마다 `accessibilityElement(children: .combine)` | 묶음 2에서 넘긴 항목이다. 86:2136에서만 쓰므로 DS로 올리지 않는다. 차트나 게이지가 아니다(플랫폼 조사) |
| D11 | 멤버 응답 수 | `members.filter(\.hasResponded).count` / `members.count`다. 7.4에 들어온 나를 따로 더하지 않는다(샘플 값을 그대로 보인다) | 서버가 내 반응 저장 뒤의 값을 줄 자리다. 시안 "2/3"은 샘플 동행자 3명 중 2명 응답과 같다(구현 때 샘플 값 확인) |
| D12 | 7.6 입력 폼 | `TripCandidateAddSheet`의 입력 3개를 internal `TripPlaceFormFields(name:address:memo:memoPlaceholder:)`로 떼어 두 화면이 쓴다. 장소명 빈 값 판정도 같이 옮긴다(`TripPlaceFormFields.isNameEmpty(_:)` 정적 함수). 7.6 "제안하기"는 `router.pop()`이다 | 두 화면 이상이 쓰는 것만 공용으로 올리는 기준(묶음 1 D5)을 모듈 안에서도 적용한다. 메모 플레이스홀더는 화면마다 다르다 |
| D13 | 7.5 헤더 셋째 줄 | `TripDetailHeader(state:subtitle:)`에 `subtitle: String? = nil`(nil이면 `periodSummary`)을 더한다. 7.5 문구 "계획자 여행가는구름 · 3/4명"은 순수 함수 `TripCompanionSummary.headerText(plannerNickname:memberCount:capacity:)`가 만든다. 계획자 닉네임은 `TripCompanionScheduleViewState(trip:plannerNickname:)`가 든다 | `TripDetailViewState`의 public init을 바꾸지 않는다. `TripMember`에는 계획자 표시가 없다 |
| D14 | 동작 없는 버튼 | "여행에서 나가기"는 `Button {}`(회색 텍스트 버튼)다 | 묶음 1 D13과 같다. 확인 팝업 시안이 없다 |
| D15 | 아바타 | `MyAvatar`·`MyAvatarView`는 My에 그대로 둔다 | 묶음 3 화면 6개에 아바타가 없다(캡처로 확인). 묶음 2 D9의 승격 조건이 성립하지 않는다 |
| D16 | 에셋 | 새 에셋은 없다. 일러스트는 모두 `AppIllustrationPlaceholder`이고 크기는 각 화면 `Layout`에 캡처 환산값을 둔다 | 실제 이미지는 cap 하나뿐이고, 이 묶음은 cap을 쓰지 않는다 |

## 변경 계획

각 단계는 독립적으로 빌드가 통과해야 하고 커밋 하나 분량이다. 각 단계 끝에 `./.claude/scripts/xcbuild.sh build`(필요하면 `test -only-testing:`)를 돌린다.

### 1. DS: 완료 틀 eyebrow

- 파일:
  - `Modules/Core/DesignSystem/Sources/Views/AppCompletionLayout.swift`: `eyebrow: String? = nil` 인자를 `title` 앞에 둔다(기본값이 있어 기존 호출부는 그대로다). 제목 바로 위에 `captionStrong` + `accentText`로 그리고, `nil`이면 아무것도 만들지 않는다. 제목과 함께 읽히도록 순서를 확인한다.
  - `Modules/Core/DesignSystem/Tests/FlowComponentSnapshotTests.swift`: eyebrow 있는 완료 틀 스냅샷을 더한다(기존 조건 배열을 따른다).
  - `Modules/Core/DesignSystem/Demo/Sources/Catalog/Pages/FlowCatalog.swift`: eyebrow 예를 더한다.
- 검증: build. 기존 `AppCompletionLayout` 스냅샷 기준 이미지가 바뀌지 않는다. 새 스냅샷을 기록한다.

### 2. Trip: 초대 결과 모델·샘플과 순수 로직

- 파일(모두 `Modules/Features/Trip/Sources/`, 신규):
  - `TripInvitationViewState.swift`, `+Sample.swift`: 7.1 값(`tripID`, `inviterNickname`, `title`, `region`, `dateRangeWithWeekday`("12.27 (일) - 12.29 (화)"), `candidateCount`, `memberCount`, `capacity`). 샘플은 `TripDetailViewState.sample`과 같은 여행이다.
  - `TripCompanionScheduleViewState.swift`, `+Sample.swift`: `trip: TripDetailViewState`(샘플은 `.confirmedSample`), `plannerNickname`.
  - `TripInvitationError.swift`: 4 case와 `title`, `message`(D9 문구).
  - `TripInvitationOutcome.swift`, `+Sample.swift`: `.open`, `.confirmed`, `.unavailable`, `static func sample(for code: String)`(D8). 샘플 코드 상수는 `SampleValue`에 더한다(`SampleValue`가 있는 파일에서 위치 확인).
  - `TripReactionSession.swift`: D6. `init(candidates: [TripCandidate])`는 `myReaction`으로 반응 사전을 채운다. 위치는 0부터다. `current: TripCandidate?`, `progressText`/`position`(1부터), `react(_:)`(기록 후 다음, 마지막이면 `isFinished`), `restart()`(위치 0, 반응 유지, `isFinished = false`). 빈 후보면 처음부터 `isFinished`다.
  - `TripReactionTally.swift`: D10·D11.
  - `TripCompanionSummary.swift`: D13 문구 함수.
  - `Resources/Localizable.xcstrings`: 새 문구.
- 테스트(`Modules/Features/Trip/Tests/`, 신규): `TripInvitationOutcomeSampleTests`, `TripReactionSessionTests`, `TripReactionTallyTests`, `TripCompanionSummaryTests`(테스트 전략 참고).
- 검증: build, `test -only-testing:TripTests`. 화면 변화는 아직 없다.

### 3. Trip: 초대 진입(7.1)·공통 오류(9.x)·읽기 전용 일정(7.5)과 Route

- 파일:
  - `Modules/Features/Trip/Interface/Sources/TripRoute.swift`: `case invitation(code: String)`. 주석에 계획자용 `invite(id:isNewlyCreated:)`와 다르다는 점과 딥링크 대상이라는 점을 적는다.
  - `Modules/Features/Trip/Interface/Sources/TripRoute+PathComponents.swift`: `init?(invitationPathComponents:)`(D3). 문서 주석에 예시를 적는다.
  - `Sources/TripInvitationView.swift`(신규, public): `init(code: String, router: any Routing)`. `TripInvitationOutcome.sample(for:)`로 분기한다. 서버 연동 때 조회 결과로 바뀔 자리라는 주석을 단다. `.open`이면 `TripInvitationEntryView`, `.confirmed`면 `TripCompanionScheduleView(isPresentedAsRoot: true)`, `.unavailable`이면 `TripInvitationErrorView`다.
  - `Sources/TripInvitationEntryView.swift`(신규, internal): `AppCompletionLayout(eyebrow:title:onClose:)`. content는 `AppDivider`를 사이에 둔 `AppKeyValueRow` 4개와 회색 안내 2줄이고, actions는 "참여하기"(`.appPrimary(size: .large)`) → `router.push(TripRoute.candidateReactions(tripID:))`다. 이 push는 단계 4에서 연결한다. 이 단계에서는 Route가 아직 없으니 버튼만 두고 단계 4에서 채운다.
  - `Sources/TripInvitationErrorView.swift`(신규, internal): D9.
  - `Sources/TripCompanionScheduleView.swift`(신규, public): D5·D13. 헤더, 배너, `TripScheduleList(isEditable: false)`(선택 날짜 `@State`), 하단 `safeAreaInset`의 "여행에서 나가기"(D14)가 들어간다. 모달 루트일 때 툴바 leading chevron → `router.dismiss()`. `.toolbarRole(.editor)`는 상세와 같다.
  - `Sources/TripDetailHeader.swift`: `subtitle: String? = nil`(D13).
  - `App/Sources/DI/AppContainer+Trip.swift`: `.invitation(code)` → `TripInvitationView(code:router:)`.
  - `Modules/Features/Trip/Demo/Sources/`(Trip 데모 앱): 샘플 코드별로 4화면을 열 수 있게 한다(기존 데모 진입 방식을 따른다).
  - `Resources/Localizable.xcstrings`.
- 테스트: `TripRoutePathComponentsTests`에 `invitationPathComponents` 케이스를 더한다.
- 검증: build. 데모에서 7.1, 7.5, 9.x(full, invalid)를 본다. 앱 딥링크는 단계 6에서 연결한다.

### 4. Trip: 후보 카드 반응(7.2)·반응 완료(7.4)

- 파일:
  - `TripRoute.swift`: `case candidateReactions(tripID: TripID)`.
  - `Sources/TripCandidateReactionView.swift`(신규, public): `init(state: TripDetailViewState, router: any Routing)`. `@State session: TripReactionSession`이고, `session.isFinished`로 두 모드를 바꾼다(`withAnimation`).
    - 반응 모드(7.2): `.toolbar(.hidden)`과 자체 상단 줄(X → `router.dismiss()`, `ProgressView(value:total:)` + `AppLinearProgressViewStyle`, "n/총")을 둔다. 회색 여행 제목, 큰 제목 "이 장소, 어때요?", `TripReactionCard`, "별로"(`.appSecondary`)·"좋아요"(`.appPrimary`) 가로 반반, 하단 `safeAreaInset` 텍스트 버튼 "+ 가고 싶은 장소 제안하기" → `router.push(TripRoute.suggestPlace(tripID:))`(단계 5에서 Route 추가, 이 단계는 버튼만)이 들어간다. 카드 교체는 `.transition`이다. 접근성 라벨에 "n번째 후보, 총 m개"를 넣는다.
    - 완료 모드(7.4): `AppCompletionLayout`, content는 `TripReactionStatsCard` + 안내 문구다. actions는 "가고 싶은 장소 제안하기"(`.appPrimary`, 위와 같은 push), "반응 수정하기"(`.appSecondary`) → `session.restart()`다. X → `router.dismiss()`.
  - `Sources/TripReactionCard.swift`(신규, internal): 테두리 카드, 일러스트 자리 150×134, 장소명, 주소, 메모 상자(`memo`가 있을 때만), "<제안자> 님이 제안".
  - `Sources/TripReactionStatsCard.swift`(신규, internal): D10.
  - `Sources/TripInvitationEntryView.swift`: "참여하기" push를 연결한다.
  - `App/Sources/DI/AppContainer+Trip.swift`: `.candidateReactions(tripID)` → `TripCandidateReactionView(state: .sample(for: tripID), router:)`. 7.2는 7.1 위에 push 되므로 `.navigationBarBackButtonHidden(true)`를 뷰 안에서 건다.
  - 데모, `Localizable.xcstrings`.
- 검증: build. 데모에서 7.1 → 참여하기 → 카드 5장 반응 → 완료 통계 → 반응 수정하기 → 첫 카드 순서로 진행되는지 본다. `TripReactionSessionTests`가 통과한다.

### 5. Trip: 장소 제안(7.6)과 입력 폼 공용화

- 파일:
  - `TripRoute.swift`: `case suggestPlace(tripID: TripID)`.
  - `Sources/TripPlaceFormFields.swift`(신규, internal): D12.
  - `Sources/TripCandidateAddSheet.swift`: `TripPlaceFormFields`를 쓰도록 바꾼다. 동작과 문구는 그대로다.
  - `Sources/TripPlaceSuggestView.swift`(신규, public): `init(state: TripDetailViewState, router: any Routing)`. 내비 제목 "장소 제안"(`.navigationTitle` + `.inline`, 뒤로는 시스템 버튼)을 둔다. 큰 제목 2줄 + 부제 + 오른쪽 일러스트 84×68, `TripPlaceFormFields`(메모 플레이스홀더 "같이 가고 싶은 이유를 적어주세요"), 회색 안내, 하단 `safeAreaInset` "제안하기"(빈 장소명이면 비활성) → `router.pop()`이 들어간다.
  - `TripCandidateReactionView.swift`: 두 제안 버튼의 push를 연결한다.
  - `App/Sources/DI/AppContainer+Trip.swift`: `.suggestPlace(tripID)` 분기.
  - 데모, `Localizable.xcstrings`.
- 검증: build. 데모에서 7.2·7.4 → 7.6 → 제안하기 → 원래 화면으로 돌아오는지(7.2는 위치 유지) 본다. 계획자 상세 → 여행지 추가 시트가 전과 같게 동작하는지도 본다.

### 6. App: 초대 링크 딥링크 연결

- 파일:
  - `App/Sources/Navigation/DeepLink.swift`: `modal: Modal?`(기본 `nil`)과 중첩 `struct Modal: Equatable { let route: AppRoute; let style: PresentationStyle }`. 주석을 갱신한다. `AppRoute`·`PresentationStyle`의 Equatable 여부는 구현 중 확인하고, 아니면 이 파일 안에서 비교를 정의하지 말고 타입 쪽을 확인한다.
  - `App/Sources/Navigation/DeepLinkParser.swift`: 첫 세그먼트가 탭이 아니면 `TripRoute(invitationPathComponents: segments)`를 시도한다(전체 세그먼트를 넘기고 `invite` 문자열은 Trip이 소유한다). 성공하면 D4의 `DeepLink`다. 머리 주석에 초대 링크 형식을 더한다.
  - `App/Sources/Navigation/AppRouter.swift` `apply(_:)`: 탭·스택 적용 뒤 `link.modal`이 있으면 `presented = PresentedRoute(root: modal.route, style: modal.style)`.
- 테스트: `DeepLinkParserTests`, `AppRouterTests`(본문 길이가 넘으면 `AppRouterDeepLinkModalTests` 새 파일. 묶음 2 리뷰 D3과 같은 처리).
- 검증: build, `test -only-testing:TravelPlannerTests`. 시뮬레이터에서 앱 실행 → 로그인 → `xcrun simctl openurl $(./.claude/scripts/xcbuild.sh udid) travelplanner://invite/K7Q2MX`로 7.1이 뜨는지 본다. 확정·인원 초과 코드로 7.5와 9.x도 본다. 로그인 전에 열면 로그인 뒤에 뜨는지 확인한다.

### 7. UI 테스트와 정리

- 파일:
  - `App/UITests/TravelPlannerInvitationUITests.swift`(신규 한 클래스): 테스트 전략의 UI 테스트 3건.
  - `docs/reviews/feature-companion-views.md`: 구현 중 결정과 "시안 대조 필요" 항목(D9 임시 문구 3종, 일러스트 크기 환산값)을 적는다.
- 검증: `./.claude/scripts/xcbuild.sh test` 전체 통과.

## 테스트 전략

새 테스트는 Swift Testing으로 쓴다(UI 테스트는 XCTest).

| 테스트 | 위치 | 검증하는 분기 |
|---|---|---|
| `TripRoutePathComponentsTests` 추가 | Trip/Tests | `["invite","K7Q2MX"]` → `.invitation(code: "K7Q2MX")`. 코드 대소문자를 그대로 둔다. `["invite"]`, `["invite",""]`, `["invite","A","B"]`, `["trips","1"]` → nil. 기존 `init?(pathComponents:)`는 `["invite","X"]`에 nil |
| `DeepLinkParserTests` 추가 | App/Tests | 커스텀 스킴 `travelplanner://invite/K7Q2MX`와 웹 `https://…/invite/K7Q2MX`가 같은 `DeepLink`(tab `.home`, path `[]`, modal invitation/fullScreenCover)다. `home/invite/X` → nil. `invite` 단독 → nil. 쿼리가 붙어도 같은 결과 |
| `AppRouterTests`(또는 분리 파일) 추가 | App/Tests | 준비된 라우터에 초대 링크를 넣으면 `presented.root == .trip(.invitation)`, style이 `.fullScreenCover`, 홈 스택은 비고 `selectedTab == .home`. 다른 모달이 떠 있어도 교체된다. 준비 전에 온 초대 링크는 `markReady()` 뒤 모달로 뜬다. modal 없는 기존 링크는 `presented`를 비운다(기존 동작 유지) |
| `TripInvitationOutcomeSampleTests` | Trip/Tests | 각 샘플 코드 → 기대 결과(open, confirmed, full, tripDeleted, network). 알 수 없는 코드 → invalidLink. 샘플 코드끼리 중복이 없다 |
| `TripReactionSessionTests` | Trip/Tests | 초기 위치 0과 기존 `myReaction` 반영. `react`가 기록 후 다음으로 간다. 마지막 반응 뒤 `isFinished`. `restart`는 위치 0, 반응 유지, `isFinished == false`. 이미 반응한 후보에 다시 반응하면 덮어쓴다. 빈 후보는 바로 완료 |
| `TripReactionTallyTests` | Trip/Tests | 좋아요·별로 수, 반응 없는 후보는 세지 않는다. 멤버 응답 "n/m"(D11). 멤버 0명 |
| `TripCompanionSummaryTests` | Trip/Tests | "계획자 <닉네임> · n/m명" 문구 |
| DS 스냅샷 | DesignSystem/Tests | eyebrow 있는 `AppCompletionLayout`. 기존 기준 이미지 불변 |
| UI: 초대 링크 반응 흐름 | App/UITests | 건너뛰기 인자로 실행 → 로그인 → `app.open(travelplanner://invite/K7Q2MX)` → "참여하기" → "좋아요"를 5번 → "반응을 모두 남겼어요" → X → "새 여행 만들기"(홈) |
| UI: 로그인 전 초대 링크 | App/UITests | 건너뛰기 인자로 실행 → 로그인 전 `app.open` → 로그인 → "참여하기"가 보인다 |
| UI: 인원 초과 | App/UITests | 인원 초과 코드 링크 → "참여 인원이 다 찼어요" → "홈으로" → 홈 |

수정이 필요한 기존 테스트:
- `DeepLinkParserTests` 기존 단언: `DeepLink` 이니셜라이저에 `modal` 기본값이 있으면 그대로다. 없으면 기대값에 `modal: nil`을 더한다.
- `TravelPlannerSmokeUITests`의 딥링크 보류 2개는 바뀌지 않아야 한다(회귀 확인).
- `AppCompletionLayout` 기존 스냅샷: 바뀌면 회귀다.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 로그인 직후 `completeSignIn()`의 `presented = nil`과 `markReady()`의 모달 적용 순서가 바뀌어 초대 모달이 바로 닫힌다 | 중 | `AppRouterTests`에 "준비 전 초대 링크 → 로그인 → markReady → presented 유지"를 고정한다. UI 테스트 "로그인 전 초대 링크"로 E2E 확인 |
| fullScreenCover 안 NavigationStack에서 7.2의 뒤로 숨김·`toolbar(.hidden)`이 7.1로 돌아가는 제스처를 남긴다 | 중 | 7.2는 `navigationBarBackButtonHidden(true)`이다. 스와이프 뒤로가 남으면 시안상 문제 없음으로 두고 리뷰 기록에 남긴다(돌아가면 7.1이 보일 뿐이다) |
| `ViewThatFits` 안 `AppCompletionLayout`에 상태가 들어가 7.4 통계가 두 벌로 갈린다 | 낮음 | 통계 카드는 `tally` 값만 받는다. 상태(`session`)는 `TripCandidateReactionView`가 든다 |
| `TripRoute`에 case를 더하는 커밋에서 App 분기를 빠뜨려 빌드가 깨진다 | 중 | 단계 3·4·5 각각 `AppContainer+Trip.swift`를 같은 커밋에 넣는다(함정 참고) |
| 오류 문구 3종이 시안과 다르다 | 높음 | 임시 문구로 두고 리뷰 기록 "시안 대조 필요"에 남긴다(D9) |
| `TripCandidateAddSheet`를 공용 폼으로 바꾸며 기존 시트 동작이 바뀐다 | 낮음 | 단계 5 검증에서 계획자 여행지 추가 → 중복 안내 흐름을 직접 본다. 빈 이름 판정은 같은 함수다 |
| 커스텀 스킴 UI 테스트에서 `app.open(url)`이 시스템 확인 대화상자를 띄운다 | 낮음 | 기존 딥링크 UI 테스트가 같은 방식으로 통과한다. 같은 헬퍼를 따른다 |

## 롤백

- 단계별 커밋이라 문제 단계만 `git revert` 한다. 의존 순서상 7 → 6 → 5 → 4 → 3 → 2 → 1 역순으로 되돌린다.
- 단계 6(딥링크)은 앱 동작을 바꾸는 유일한 단계라 독립 커밋으로 둔다. 되돌리면 초대 링크는 파서에서 `nil`로 무시되고 기존 링크는 그대로 동작한다. Trip 화면들은 데모에서만 보인다.
- 단계 5의 폼 공용화가 문제면 그 커밋만 되돌린다. 7.6도 같은 커밋이니 함께 빠진다.
- 전체 롤백은 PR을 머지하지 않거나 머지 커밋을 revert 한다. 서버·데이터 변경이 없어 데이터 롤백은 없다.
