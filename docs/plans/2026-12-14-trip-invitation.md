# 초대·참여 서버 연결 (trip-invitation)

> 여행 남은 서버 연동 3부작 중 1/3. 2/3 `2026-12-14-trip-candidates.md`, 3/3 `2026-12-14-trip-schedule.md`.
> 이 문서는 2/3 과 독립적으로 구현할 수 있다. 3/3 은 이 문서(`TripInviteLink`, `TripInviteViewState+Domain`, `TripInvitationViewModel`)에 의존한다.
> 권장 순서는 1/3 → 2/3 → 3/3 이다. 같은 파일
> (`TripChange.swift`, `TripError.swift`, `RemoteTripRepository`, `AppContainer+Trip.swift`, `UITestTripRepository.swift`)
> 을 건드리므로 **동시에 구현하지 않고 한 번에 하나씩** 진행한다.

## 목표

- 초대 링크(`travelplanner://invite/<code>`, `https://…/invite/<code>`)로 들어오면 `GET /invitations/{code}`로
  초대 진입(7.1)을 그린다. 확정 여부와 관계없이 항상 진입 화면이다(명세, 결정 I3).
- "참여하기"가 `POST /invitations/{code}/join`을 부른다.
  - 의견 받는 중인 여행 → 후보 반응 화면(`TripRoute.candidateReactions`)을 push 한다(지금과 같다).
  - 확정된 여행 → 같은 화면에서 읽기 전용 일정(7.5, `TripCompanionScheduleView`)으로 바꾼다.
  - 이미 멤버여도 서버가 200 을 주므로 위와 똑같이 간다.
- 실패는 공통 오류 화면(9.x)으로 보인다: 없는 코드 404 → 유효하지 않은 링크, 410 → 삭제된 여행, 409 → 인원 초과,
  그 밖의 실패 → 연결 오류(다시 시도).
- 홈의 "초대코드 입력" 칸에 코드를 넣고 제출하면, 빈 홈의 "초대코드로 참여하기"를 누르고 코드를 넣으면
  같은 초대 진입 화면이 전체 화면 모달로 뜬다.
- 계획자 쪽 초대 화면(`TripRoute.invite`)과 확정 완료 화면의 초대 코드·링크·인원이 서버 값(`GET /trips/{id}`)이다.
- 참여가 성공하면 홈 목록이 다시 불러와진다(`TripChange.joined`).
- `./.claude/scripts/xcbuild.sh test`가 통과한다(UI 테스트 포함).

## 범위 밖

- Universal Link(Associated Domains, AASA 파일). 도메인이 없다. 커스텀 스킴 링크만 공유한다(결정 I5).
- 카카오톡 공유(SDK 없음). 지금처럼 버튼만 있다.
- 참여 뒤 후보 반응 화면의 서버 데이터. 2/3(후보·반응)에서 한다. 이번에는 push 만 하고 화면은 지금처럼 샘플이다.
- 확정 여행 참여 뒤 읽기 전용 일정의 **일정 내용**. 3/3(일정·확정)에서 `GET /schedule`로 채운다.
  이번에는 헤더(제목·지역·기간·인원·계획자)만 서버 값이고 일정 목록은 빈 배열이다(trip-core D8 과 같은 방식).
- 동행자 나가기 확인 팝업(시안 없음), "다시 보내기" 알림.
- 생성 코드(`*.generated.swift`)와 `openapi-patch.jq` 수정.

## 전제

구현 세션은 이 문서만 읽는다.

### 환경
- iOS 17.0 최소(`Tuist/ProjectDescriptionHelpers/AppConstants.swift:23`), Swift 6 언어 모드. 새 의존성 없음.
- 커스텀 스킴 `AppConstants.urlScheme = "travelplanner"`(같은 파일 29행). 이미 Info.plist 에 등록돼 있다.
- 새로 쓰는 시스템 API: `View.alert(_:isPresented:actions:message:)`의 `actions` 안 `TextField`(iOS 16). 폴백 불필요.
- 권한 키 없음.

### 서버 명세(`Modules/Core/Networking/OpenAPI/server-openapi.json`)

`openapi-patch.jq` 7번이 operationId 를 바꾼다. 생성 메서드 이름은 아래와 같다(`Client.generated.swift` 571, 687).

| 경로 | 생성 메서드 | 성공 | 실패 출력 case | 비고 |
|---|---|---|---|---|
| `GET /invitations/{inviteCode}` | `previewInvitation(path: .init(inviteCode:))` | `.ok` → `InvitationPreviewResponse` | `.notFound`, `.gone`, `.undocumented` | 공개 operation(`PublicOperation.ids`에 `previewInvitation` 이미 있음) |
| `POST /invitations/{inviteCode}/join` | `joinTrip(path: .init(inviteCode:))` | `.ok` → `TripDetailResponse` | `.unauthorized`, `.notFound`, `.conflict`, `.undocumented` | 이미 멤버(계획자 포함)면 200 그대로 |

- 정확한 case·라벨은 `Types+Operations.generated.swift`의 `Operations.PreviewInvitation`, `Operations.JoinTrip`에서 확인한다.
- `InvitationPreviewResponse`: `tripId: Int64`, `title`, `region: RegionResponse`, `startDate`/`endDate: String("yyyy-MM-dd")`,
  `status: .collecting/.confirmed`, `plannerNickname`, `plannerProfile: ProfileResponse`, `memberCount`, `maxMemberCount`, `candidateCount`.
  필드는 모두 optional 이 아니게 생성됐는지 구현 중 확인한다(명세에 `required`가 없다 — optional 이면 `nil`은 `.unavailable`).
- 실패 code: 404 `INVITE_CODE_NOT_FOUND`(없는 코드·형식 오류), 410 `TRIP_DELETED`, 409 `TRIP_FULL`(최대 4명).
  404·409·410 은 status 하나에 code 하나라 code 로 가르지 않는다.
- 만료 개념은 명세에 없다.

### 기존 패턴(기준 코드)
- Data: `Modules/Core/Data/Sources/RemoteTripRepository.swift` — `do { output = try await client.x() } catch { reporter.reportNetworkFailure(error); throw .unavailable }`,
  `switch output`, `.unauthorized`/`.undocumented` → `.unavailable`, 본문은 `guard let response = try? ok.body.json`.
  성공한 변경은 반환 전에 `await hub.send(...)`.
- 변환: `Components.Schemas.TripDetailResponse+Domain.swift`의 `toDomain() throws(TripError)`, 날짜는 `LocalDate+ISOString.swift`,
  프로필은 `Components.Schemas.ProfileResponse.toDomain()`(`Components.Schemas.MemberResponse+Domain.swift:22`, **호출만** 한다).
- ViewModel: `Modules/Features/Trip/Sources/TripDetailViewModel.swift` — `@MainActor @Observable public final class`,
  `@ObservationIgnored private let` 의존성, `public private(set) var state`, `catch` 뒤 `Task.isCancelled`면 상태를 바꾸지 않음,
  변경은 버튼의 `Task {}`에서(진행 중 중복 무시), View 는 `_viewModel = State(initialValue:)`.
- 테스트 더블: `Domain/Testing/Sources/StubTripRepository.swift`(actor, `Result` 주입, `send`, `waitForCalls`),
  `Data/Tests/StubAPI.swift:152-158`(`previewInvitation`/`joinTrip`이 지금은 결과 없이 실패한다).

### 변경 지점
- Domain: `Modules/Core/Domain/Sources/TripChange.swift`(case 추가), `TripRepository.swift`(새 프로토콜과 같은 파일에 두지 않는다).
- Data: `RemoteTripRepository.swift`(새 프로토콜 채택은 별도 파일 extension), `TripChangeHub.swift`(변경 없음).
- Trip
  - `Modules/Features/Trip/Sources/TripInvitationView.swift:13-31` — `outcome = .sample(for: code)`, ViewModel 없음
  - `TripInvitationOutcome.swift`, `TripInvitationOutcome+Sample.swift`(`.confirmed` 케이스는 참여 뒤로 옮긴다)
  - `TripInvitationEntryView.swift:30-33` — "참여하기"가 바로 push. 참여 요청으로 바꾼다
  - `TripInvitationError.swift`(full/invalidLink/tripDeleted/network, 문구 있음), `TripInvitationErrorView.swift`
  - `TripInvitationViewState.swift`(표시 모델, 유지), `TripCompanionScheduleViewState.swift`(`trip`, `plannerNickname`)
  - `TripInviteView.swift`, `TripInviteViewState.swift`(`memberSummary` "1/4명 · 3자리 남음", `inviteCode`, `inviteLink`), `TripInviteViewState+Sample.swift:56`(링크 형식)
  - `TripConfirmedView.swift:14` — `invite: TripInviteViewState`를 받는다(링크 복사)
- Home
  - `Modules/Features/Home/Sources/HomeView.swift:93,196-212` — `@State inviteCode`, `TextField` 제출 동작 없음
  - `HomeEmptyContent.swift:34` — "초대코드로 참여하기" 빈 클로저
  - Home 은 `TripInterface`만 안다. `router.present(TripRoute.invitation(code:), style: .fullScreenCover)`로 띄운다
    (딥링크가 같은 모양으로 띄운다: `App/Sources/Navigation/DeepLinkParser.swift` `topLevelLink`).
- App
  - `App/Sources/DI/AppContainer+Trip.swift:30-41,61` — `.invite`, `.invitation`, `.confirmed` 분기
  - `App/Sources/DI/AppContainer.swift` — `tripRepository` 조립 위치
  - `App/Sources/DI/UITestTripRepository.swift` — UI 테스트 스텁
  - `App/UITests/TravelPlannerInvitationUITests.swift:33,68` — 샘플 코드 `InvitationCode.open/full`에 의존
- 이미 되는 것: 딥링크는 로그인 전이면 기다렸다가 로그인 뒤 모달을 띄운다(`App/Tests/AppRouterDeepLinkModalTests.swift:51-70`).
  그래서 초대 화면은 항상 로그인한 상태에서 뜨고, "로그인 전에 받은 코드 기억"을 새로 만들 필요가 없다.

### 알려진 함정
- **생성 enum 은 닫혀 있다.** `status`에 새 값이 오면 디코딩 전체가 실패해 `.unavailable` → 연결 오류 화면이 된다. 패치하지 않는다(trip-core 와 같음).
- **모달 라우터는 탭 스택을 pop 할 수 없다.** 초대 화면은 전체 화면 모달이다. 참여 뒤 이동은 모달 안 push 거나 화면 내용 교체로만 한다.
- **취소** — `.task` 취소는 `.unavailable`로 온다. ViewModel 은 `Task.isCancelled`면 상태를 바꾸지 않는다.
- **이름 충돌** — Trip 피처에 `TripInvitationOutcome`, `TripInvitationError`가 있다. Domain 타입은 `Invitation…`으로 짓는다(결정 I1).
- **`TripID` 사용 시 `import Domain`** 이 필요하다(전이 import 로 보이지 않음).

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| I1 | 저장소 모양 | 새 Domain 프로토콜 `InvitationRepository`(`previewInvitation(code:)`, `joinTrip(code:)`). `RemoteTripRepository`가 같은 인스턴스로 함께 채택한다(`RemoteTripRepository+Invitation.swift`). App 은 같은 인스턴스를 `tripRepository`와 `invitationRepository`로 넘긴다. | `TripRepository`에 메서드를 계속 더하면 모든 구현체(Remote·Stub·Preview·UITest·스파이)가 매번 깨진다. 같은 구조체가 채택해야 `TripChangeHub`를 공유해 홈이 참여를 알 수 있다. 3부작이 모두 이 방식(기능별 프로토콜 + Remote 하나가 채택)을 쓴다. |
| I2 | Domain 타입 | `InvitationPreview`(`tripID, title, region, startDate, endDate, phase, plannerNickname, plannerProfile: MemberProfile, memberCount, maxMemberCount, candidateCount`), `InvitationError`(`.notFound`, `.tripDeleted`, `.tripFull`, `.unavailable`), `TripChange.joined(TripID)` | 초대 실패는 여행 실패와 화면이 달라(9.x) 별도 에러로 둔다. 기존 `TripError`를 건드리지 않아 2/3·3/3 과 충돌이 적다. |
| I3 | 확정된 여행 초대 | 명세대로. 조회 결과는 항상 진입(7.1). 참여 성공 응답 `TripDetail.phase`가 `.confirmed`면 같은 화면에서 `TripCompanionScheduleView`로 바꾸고, `.collecting`이면 `candidateReactions`를 push. | 사용자 결정. 멤버가 아니면 일정 조회가 403 이라 참여 전 일정 표시는 불가능하다. |
| I4 | 홈 코드 입력 | 홈 카드의 `TextField`는 `.onSubmit`(키보드 "참여" `submitLabel(.join)`)으로 제출한다. 빈 홈 버튼은 `.alert` 안 `TextField`로 코드를 받는다. 둘 다 코드를 다듬어(`trimmingCharacters(.whitespacesAndNewlines)`, 대문자) 비어 있지 않으면 `router.present(TripRoute.invitation(code:), style: .fullScreenCover)`. 형식 검증은 서버(404)에 맡긴다. 제출 후 칸을 비운다. | 사용자 결정(코드 입력도 연결). 같은 API·같은 화면이라 추가 비용이 작고 딥링크와 같은 경로를 탄다. 코드 형식이 명세에 없다. |
| I5 | 공유 링크 형식 | `travelplanner://invite/<code>`. 스킴은 App 이 주입한다(`TripInviteLink.make(code:scheme:)`, Trip 안 순수 함수). 샘플의 `https://travelplanner.example/...`는 지운다. | 도메인·AASA 가 없어 https 링크는 열리지 않는다. 커스텀 스킴은 `DeepLinkParser`가 이미 처리한다(host 가 첫 세그먼트). 도메인이 생기면 이 함수만 바꾼다. |
| I6 | 초대 화면 상태 | `TripInvitationViewModel`(`init(code:invitationRepository:)`), `state: TripInvitationLoadState { loading, entry(TripInvitationViewState), failed(TripInvitationError), joinedConfirmed(TripCompanionScheduleViewState) }`, `isJoining`, `join() -> TripJoinResult?`. 참여 중 실패는 같은 오류 화면으로 바꾼다(410·409·404). 연결 실패만 알림으로 띄우고 진입 화면을 둔다. | 9.x 시안은 전체 화면 오류라 참여 실패도 같은 화면이 맞다. 연결 실패는 다시 누르면 되므로 화면을 바꾸지 않는다. |
| I7 | 참여 뒤 push | View 가 `join()` 결과로 push 한다(`TripRoute.candidateReactions(tripID:)`). ViewModel 은 라우터를 모른다. | 기존 `TripInvitationEntryView`가 `router`로 push 한다. 상세의 D7 처럼 결과를 화면이 받아 이동한다. |
| I8 | `TripInvitationError.network` 다시 시도 | 오류 화면에 "다시 시도"가 있으면 `load()`를 다시 부른다. 없으면 `TripInvitationErrorView`에 `onRetry: (() -> Void)?`를 더해 `.network`일 때만 보인다(문구 `String(localized:)`). | 일시 오류로 링크를 다시 눌러야 하는 일을 없앤다. |
| I9 | 계획자 초대 화면 | `TripInviteViewModel`(`init(id:tripRepository:inviteLinkScheme:)`)이 `fetchTrip`으로 `TripInviteViewState`를 만든다(`TripInviteViewState+Domain.swift`). `memberSummary`는 "참여 n/최대명 · m자리 남음"(남은 자리 0 이면 "자리 없음", 문구는 구현 중 기존 샘플 문구에 맞춤). 확정 완료 화면(`TripConfirmedView`)의 `invite`도 같은 변환을 쓰되, 이번에는 `.confirmed(id)` 화면 전체가 3/3 에서 서버로 바뀌므로 **이번에는 `invite`만** `fetchTrip` 결과로 바꾸지 않고 둔다 — 3/3 에서 함께 바꾼다. | 초대 코드는 상세 응답에 있다. 확정 완료 화면은 확정 흐름(3/3)과 함께 바꿔야 상태가 맞는다. |
| I10 | 홈 갱신 | `RemoteTripRepository.joinTrip`이 성공하면(이미 멤버인 200 포함) `hub.send(.joined(tripID))`. 홈 ViewModel 은 이미 모든 변경에 다시 읽는다. 상세 ViewModel 은 자기 id 의 `.updated`만 보므로 영향 없음. | 기존 D2 패턴. |

### InvitationError 매핑(I2)

```swift
public enum InvitationError: Error, Equatable, Sendable {
    case notFound      // 404 INVITE_CODE_NOT_FOUND (없는 코드·형식 오류)
    case tripDeleted   // 410 TRIP_DELETED
    case tripFull      // 409 TRIP_FULL (참여만)
    case unavailable   // 전송 실패, 401, undocumented, 본문·날짜 파싱 실패
}
```

Trip 피처에서 `TripInvitationError(_ error: InvitationError)`로 바꾼다: `.notFound → .invalidLink`, `.tripDeleted → .tripDeleted`, `.tripFull → .full`, `.unavailable → .network`.

## 변경 계획

각 단계는 독립적으로 빌드·테스트가 통과해야 하고, 커밋 하나 분량이다. 단계마다 관련 타깃만
`./.claude/scripts/xcbuild.sh test -only-testing:<타깃>`으로 돌리고, 마지막 단계에서 전체 `test`를 돌린다.

### 1. Domain — 초대 타입·프로토콜·스텁
- 파일(`Modules/Core/Domain/Sources/`)
  - 추가: `InvitationPreview.swift`, `InvitationError.swift`, `InvitationRepository.swift`
    ```swift
    public protocol InvitationRepository: Sendable {
        /// 초대 링크·코드로 여행을 미리 본다. 멤버가 아니어도 볼 수 있다.
        func previewInvitation(code: String) async throws(InvitationError) -> InvitationPreview
        /// 여행에 참여한다. 이미 멤버면 실패 없이 그 여행을 돌려준다. 성공하면 `TripRepository.tripChanges()` 에 `.joined` 가 온다.
        func joinTrip(code: String) async throws(InvitationError) -> TripDetail
    }
    ```
  - `TripChange.swift`: `case joined(TripID)` 추가(문서 주석 "내가 초대로 참여했다").
- 파일(`Modules/Core/Domain/Testing/Sources/`)
  - 추가: `StubInvitationRepository.swift`(actor, `Result` 주입, 호출 기록 `previewedCodes`/`joinedCodes`, `waitForCalls`). `StubTripRepository`와 모양을 맞춘다.
  - `Trip+Fixtures.swift`: `InvitationPreview.fixture(...)` 추가.
- `TripChange`에 case 가 늘어 `switch`하는 곳이 있으면 고친다(`rg "case .left"`로 확인, 구현 중 확인).
- 검증: Domain·Home·Trip 테스트 빌드 통과.

### 2. Data — RemoteTripRepository 가 InvitationRepository 채택
- 파일(`Modules/Core/Data/Sources/`)
  - 추가: `RemoteTripRepository+Invitation.swift` — `extension RemoteTripRepository: InvitationRepository`.
    `hub`가 `private`이면 `fileprivate`로는 extension 파일에서 못 본다 → `RemoteTripRepository.swift`의 `hub`, `client`, `reporter`를 `let`(internal)로 넓힌다(모듈 안에서만 보임).
  - 추가: `Components.Schemas.InvitationPreviewResponse+Domain.swift` — `toDomain() throws(InvitationError)`(날짜 실패 → `.unavailable`).
    `RegionResponse` 변환은 `TripSummaryResponse+Domain`에 있는 것을 재사용한다(없으면 그 파일에서 공용 확장으로 뺀다, 구현 중 확인).
  - `joinTrip` 응답은 기존 `TripDetailResponse.toDomain() throws(TripError)`을 부르고 실패를 `.unavailable`로 바꾼다.
- 매핑: preview `.ok`/`.notFound → .notFound`/`.gone → .tripDeleted`/`.undocumented → .unavailable`.
  join `.ok → hub.send(.joined(id))`/`.notFound`/`.conflict → .tripFull`/410 은 생성 출력에 `.gone`이 있는지 확인하고 없으면 `.undocumented(statusCode: 410)`를 `.tripDeleted`로 매핑한다(구현 중 확인).
- 테스트: `Data/Tests/StubAPI.swift`에 `previewInvitationResult`, `joinTripResult` 필드·init 인자를 더하고 `recorder`로 `inviteCode`를 기록한다. 추가 `RemoteTripRepositoryInvitationTests.swift`.
- 검증: Data 테스트 통과.

### 3. Trip — 초대 진입 ViewModel 과 참여
- 파일(`Modules/Features/Trip/Sources/`)
  - 추가: `TripInvitationViewModel.swift`(I6), `TripInvitationLoadState.swift`, `TripJoinResult.swift`(`.reactions(TripID)`, `.confirmed`),
    `TripInvitationViewState+Domain.swift`(`init(preview:calendar:)`: 지역 `fullName`, 기간 `TripDateText`의 요일 포함 범위 — 없으면 `TripDateText`에 추가),
    `TripInvitationError+Domain.swift`(위 매핑), `TripCompanionScheduleViewState+Domain.swift`(`init(detail:calendar:)` → `TripDetailViewState(detail:calendar:)` + 계획자 닉네임은 `participants`에서 `role == .planner`).
  - `TripInvitationView.swift`: `init(viewModel:router:)`. `.task { await viewModel.load() }`. 로딩은 `ProgressView`.
    `.entry`면 `TripInvitationEntryView(state:isJoining:onJoin:onClose:)`, `.failed`면 오류 화면, `.joinedConfirmed`면 `TripCompanionScheduleView(…, isPresentedAsRoot: true)`.
    프리뷰는 `PreviewInvitationRepository`(Trip 안 `PreviewTripRepository`와 같은 위치·방식)로 바꾼다.
  - `TripInvitationEntryView.swift`: `router` 대신 `onJoin`/`onClose` 클로저와 `isJoining`(버튼 비활성·진행 표시). 주석 "참여 요청은 서버 연동 때" 삭제.
  - `TripInvitationOutcome.swift`, `TripInvitationOutcome+Sample.swift`: 삭제. 쓰는 곳(프리뷰, `TripInvitationOutcomeSampleTests`, 데모)을 새 상태로 옮긴다.
    샘플 코드 상수는 UI 테스트 스텁이 쓰므로 `App/Sources/DI/UITestTripRepository.swift`로 옮긴다(5단계).
  - `TripInvitationErrorView.swift`: I8.
- 검증: Trip 테스트 통과. 데모에서 진입 → 참여 → 반응 화면 push.

### 4. Trip — 계획자 초대 화면 서버 값
- 파일
  - 추가: `TripInviteViewModel.swift`(I9), `TripInviteViewState+Domain.swift`, `TripInviteLink.swift`(I5, `static func make(code: String, scheme: String) -> String`).
  - `TripInviteView.swift`: `init(viewModel:isNewlyCreated:router:)`, 로딩·실패(다시 시도)·본문. 본문은 지금 내용 그대로 `TripInviteViewState`를 받는다.
  - `TripInviteViewState+Sample.swift`: 링크를 `travelplanner://invite/K7Q2MX`로(프리뷰·`TripConfirmedView`가 계속 쓴다).
- 검증: Trip 테스트 통과(`TripInviteViewStateSampleTests` 링크 기대값 수정).

### 5. App·Home 연결과 UI 테스트 스텁
- 파일
  - `App/Sources/DI/AppContainer.swift`: `let invitationRepository: any InvitationRepository`. 조립은 `tripRepository`와 **같은 인스턴스**
    (`let remoteTrip = RemoteTripRepository(...)`를 한 번 만들어 둘 다에 넣는다). 스텁이면 `UITestTripRepository`가 두 프로토콜을 채택한다.
  - `App/Sources/DI/AppContainer+Trip.swift`
    - `.invitation(code)` → `TripInvitationView(viewModel: TripInvitationViewModel(code:invitationRepository:), router:)`
    - `.invite(id, isNewlyCreated)` → `TripInviteView(viewModel: TripInviteViewModel(id:tripRepository:inviteLinkScheme: AppURLScheme.value), …)`.
      스킴 값은 네이버 스킴과 같은 방식으로 읽는다: `AppConstants`는 Tuist 매니페스트 전용이라 앱 코드에서 못 보므로,
      `Project+Templates.swift:219`의 `additionalInfoPlist`(또는 App 매니페스트)에 Info 키(예: `APP_URL_SCHEME` = `AppConstants.urlScheme`)를 더하고
      `App/Sources/DI/AppConfiguration.swift:38-62`의 `InfoKey`/`nonEmptyValue(for:)`로 읽는다. 키를 넣는 정확한 위치는 구현 중 확인한다.
  - `App/Sources/DI/UITestTripRepository.swift`: `InvitationRepository` 채택. 코드별 결과: `K7Q2MX` → 의견 받는 중 미리보기·참여 성공, `D0NE27` → 확정 미리보기·확정 참여,
    `FULL44` → 참여 시 `.tripFull`, `GONE00` → `.tripDeleted`, 그 밖 → `.notFound`. (기존 샘플과 같은 값)
  - Home
    - `HomeView.swift`: `TextField`에 `.submitLabel(.join)`, `.onSubmit { submitInviteCode() }`. 상수·문구 규칙 준수.
    - `HomeEmptyContent.swift`: 버튼 → `@State isEnteringCode`, `.alert(String(localized: "초대코드 입력"), isPresented:) { TextField(...); Button("참여") ; Button("취소", role: .cancel) }`.
    - 공통 정리 함수 `HomeInviteCode.normalized(_:) -> String?`(빈 값 nil, 공백 제거, 대문자)를 Home 안에 둔다.
    - 주석 "초대코드 참여는 아직 동작이 없다"(`HomeView.swift:17`, `HomeEmptyContent.swift:13`)를 고친다.
  - 데모: `TripDemoApp.swift`의 초대 메뉴를 `StubInvitationRepository`로.
- 검증: App·Home·Trip 테스트 통과, `TravelPlannerInvitationUITests` 통과.

### 6. 정리와 전체 검증
- "서버 연동 전이라 …" 주석 정리(`AppContainer+Trip.swift:13-15` 등).
- `./.claude/scripts/xcbuild.sh test` 전체, SwiftLint 경고 없음.

## 테스트 전략

새 테스트는 Swift Testing, 이름은 `동작_조건_기대결과`.

**Data — `RemoteTripRepositoryInvitationTests`**
- 미리보기 성공 매핑(날짜·지역·프로필·인원).
- 미리보기 404 → `.notFound`, 410 → `.tripDeleted`, undocumented → `.unavailable`, 날짜 오류 → `.unavailable`.
- 참여 성공 → `TripDetail` 반환, `tripChanges()`에 `.joined(id)` 하나.
- 참여 409 → `.tripFull`, 실패 시 변경 없음.
- 전송 실패 → `.unavailable`, reporter 호출. 서버 응답 실패는 reporter 미호출.
- 요청 path 에 코드가 그대로 들어간다.

**Trip — `TripInvitationViewModelTests`**(StubInvitationRepository)
- `load` 성공 → `.entry`(확정 여행도 `.entry`).
- `load` 실패 매핑 4종 → `.failed(...)`.
- `join` 의견 받는 중 → 결과 `.reactions(id)`, 상태 유지.
- `join` 확정 → 상태 `.joinedConfirmed`.
- `join` 409/410/404 → `.failed`, `.unavailable` → 상태 유지 + `failure` 알림.
- 참여 중 중복 호출 무시.
- 취소된 `load`는 상태를 바꾸지 않는다(가능하면, 어려우면 리뷰에서 확인).

**Trip — 변환**
- `TripInvitationViewState(preview:calendar:)` 문구(지역, "12.27 (일) - 12.29 (화)", 인원).
- `TripInviteViewState(detail:scheme:)` 인원 요약·링크.
- `TripInviteLink.make` 형식.

**Trip — `TripInviteViewModelTests`**: 성공·실패·다시 시도.

**Home — `HomeInviteCodeTests`**: 공백만 → nil, 소문자 → 대문자, 앞뒤 공백 제거.

**수정할 기존 테스트**
- `TripInvitationOutcomeSampleTests` → 삭제 또는 UI 테스트 스텁 코드표 테스트로 대체.
- `TripInviteViewStateSampleTests` 링크 기대값.
- `TravelPlannerInvitationUITests`: 확정 코드 흐름이 "바로 일정"에서 "진입 → 참여 → 일정"으로 바뀌면 단계 추가.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 2/3·3/3 과 같은 파일(`TripChange`, `AppContainer`, `UITestTripRepository`, `RemoteTripRepository` 접근 수준) 충돌 | 중 | 한 번에 하나씩 구현·병합한다. 이 계획이 `RemoteTripRepository`의 `client/reporter/hub` 접근 수준을 넓히므로 먼저 병합되면 나머지가 그대로 쓴다. |
| 생성 `InvitationPreviewResponse` 필드가 optional | 중 | 명세에 `required`가 없다. optional 이면 `guard`로 꺼내고 없으면 `.unavailable`. |
| 410 이 join 출력에 `.gone`으로 생성되지 않음 | 중 | `.undocumented(statusCode: 410, _)`를 `.tripDeleted`로 매핑한다. |
| 커스텀 스킴 링크를 메신저가 링크로 인식하지 않음 | 높음 | 알려진 한계. 코드 입력(I4)이 대안 경로다. 도메인이 생기면 I5 함수만 바꾼다. |
| 확정 여행 참여 뒤 일정이 비어 보임 | 높음 | 범위 밖에 명시. 3/3 에서 채운다. 빈 일정 표시가 깨지지 않는지만 확인한다. |
| 서버 `status` 새 값 | 낮음 | 연결 오류 화면. trip-core 와 같은 위험. |

## 롤백

- 단계별 커밋. 3~5단계(화면 연결)만 되돌리면 Domain·Data(1~2)는 남아도 앱은 샘플 상태로 돌아간다.
- 3단계에서 지운 `TripInvitationOutcome(+Sample)`은 되돌리기 커밋으로 함께 돌아온다.
