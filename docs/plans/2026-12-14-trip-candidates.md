# 후보·반응 서버 연결 (trip-candidates)

> 여행 남은 서버 연동 3부작 중 2/3. 1/3 `2026-12-14-trip-invitation.md`, 3/3 `2026-12-14-trip-schedule.md`.
> 3/3 은 이 문서의 Domain 후보 타입(`PlaceCandidate`, `PlaceCandidateID`)과 피처 `TripCandidate` 변경에 의존하므로 **이 문서가 먼저** 병합돼야 한다.
> 1/3 과는 독립이지만 같은 파일을 건드리므로 동시에 구현하지 않는다.

## 목표

- 상세의 후보 탭이 `GET /trips/{id}/candidates`로 후보를 그린다. 좋아요·별로 칩을 누르면
  `PUT …/reaction`(같은 칩을 다시 누르면 `DELETE …/reaction`)을 부르고 수가 서버 값으로 바뀐다.
- 상세의 반응 현황 탭이 `GET /trips/{id}/reactions`로 응답 진행(응답 n / 전체 m명, 멤버별 응답 여부)과
  여행지별 반응·묶음(모두 좋아요/과반/의견 갈림/별로 많음)을 서버 값으로 그린다. 멤버별 `hasResponded`도 이 응답에서 채운다.
- 계획자의 "여행지 추가하기" 시트와 동행자의 "가고 싶은 장소 제안하기" 화면이 `POST /trips/{id}/candidates`로 후보를 더한다.
  같은 이름의 후보가 있으면 먼저 "같은 이름의 후보가 이미 있어요"를 보이고, "추가하기"를 누르면 그대로 추가한다.
  같은 이름 판정은 명세 규칙(장소명만, 띄어쓰기·대소문자·특수문자 무시)이다.
- 후보 삭제 시트가 `DELETE /trips/{id}/candidates/{cid}`로 지운다(계획자만).
- 동행자 반응 화면(7.2)이 서버 후보로 카드를 넘기며 반응을 저장하고, 완료(7.4)의 통계가 서버 값이다.
- 후보·반응이 바뀌면 열려 있는 상세가 다시 읽는다(`TripChange.candidatesChanged`).
- `./.claude/scripts/xcbuild.sh test`가 통과한다(UI 테스트 포함).

## 범위 밖

- 일정 탭·일정에 장소 추가 시트·확정/확정 취소·확정 완료 화면 → 3/3. 이번에는 상세의 `scheduleDays`가 계속 `[]`다.
  단, 일정 시트가 쓰는 후보 목록(`TripCandidatePickerSheet`)은 피처 `TripCandidate` 모양이 바뀌어 **컴파일만** 맞춘다(여전히 `.sample`).
- 후보 수정(`PUT /candidates/{cid}`): 화면이 없다.
- 반응 현황의 "다시 보내기"(알림 API 없음).
- 확정 여행의 숨긴 후보 수(`hiddenCandidateCount`) 표시: Domain 까지만 옮기고 화면에는 쓰지 않는다(시안 없음).
- 후보 정렬 선택 UI. 후보 탭은 `sort=ADDED`, 동행자 반응 카드도 `ADDED`, 일정 후보 선택(3/3)은 기존 `TripCandidatePickerOrdering`을 쓴다.
- 홈 카드의 장소 수(목록 응답에 없음, 서버 요청 사항으로 남김. 지금처럼 숨김).
- 생성 코드·`openapi-patch.jq` 수정.

## 전제

구현 세션은 이 문서만 읽는다.

### 환경
- iOS 17.0 / Swift 6. 새 의존성·권한 키 없음. 새 시스템 API 없음(`.sheet`, `.contextMenu`, `async let`).

### 서버 명세(`Modules/Core/Networking/OpenAPI/server-openapi.json`)

생성 메서드 이름은 `openapi-patch.jq` 7번이 정한 것이다(`Client.generated.swift` 2140~2914, 3497).

| 경로 | 생성 메서드 | 성공 | 실패 출력 case |
|---|---|---|---|
| `GET /trips/{tripId}/candidates?sort=ADDED\|REACTION` | `getCandidates(path:query: .init(sort: .added))` | `.ok` → `CandidateListResponse` | `.unauthorized`, `.notFound`, `.undocumented` |
| `POST /trips/{tripId}/candidates` | `createCandidate(path:body: .json(CandidateRequest))` | `.created` → `CandidateResponse` | `.unauthorized`, `.badRequest`, `.notFound`, `.conflict`, `.undocumented` |
| `DELETE /trips/{tripId}/candidates/{candidateId}` | `deleteCandidate(path:)` | `.noContent` | `.unauthorized`, `.forbidden`, `.notFound`, `.conflict`, `.undocumented` |
| `PUT /trips/{tripId}/candidates/{candidateId}/reaction` | `react(path:body: .json(ReactionRequest(_type: .like)))` | `.ok` → `CandidateResponse` | `.unauthorized`, `.notFound`, `.conflict`, `.undocumented` |
| `DELETE …/reaction` | `cancelReaction(path:)` | `.ok` → `CandidateResponse` | `.unauthorized`, `.notFound`, `.conflict`, `.undocumented` |
| `GET /trips/{tripId}/reactions` | `getReactionStatus(path:)` | `.ok` → `ReactionStatusResponse` | `.unauthorized`, `.notFound`, `.undocumented` |

- 정확한 라벨(`_type` 등)과 쿼리 타입(`Operations.GetCandidates.Input.Query.SortPayload`, `Types+Operations.generated.swift:4194`)은 구현 중 확인한다.
- 403 `NOT_TRIP_MEMBER`는 목록·반응·현황 출력에 `.forbidden`이 없어 `.undocumented`로 온다 → `.unavailable`(구현 중 확인).

**스키마**
- `CandidateResponse`: `candidateId: Int64`, `name`, `address: String?`, `memo: String?`,
  `suggester: SuggesterResponse?`(`memberId`, `nickname`; 탈퇴 회원이면 null → "탈퇴한 회원"), `likeCount`, `dislikeCount`,
  `myReaction: .LIKE/.DISLIKE?`(null = 반응 안 함), `scheduledDays: [Int32]`(이 후보가 들어간 DAY 번호들, 없으면 빈 배열).
- `CandidateListResponse`: `candidates`, `hiddenCandidateCount`(확정 후 일정 밖 후보 수).
- `CandidateRequest`: `name`(필수, 서버 임시 30자), `address?`, `memo?`(각 100자, `[변경 가능]`).
- `ReactionStatusResponse`: `memberCount`, `respondedMemberCount`,
  `members[]{memberId, nickname, profile, reactedCount, responded}`(`responded`: 모든 후보에 반응했으면 true, 후보가 늘면 false),
  `candidates[]{candidateId, name, likeCount, dislikeCount, group, scheduledDays, reactions[]{memberId, type}}`.
- `group`: `ALL_LIKE`(모두 좋아요), `MAJORITY_LIKE`(좋아요가 절반 초과), `SPLIT`(같음), `DISLIKE`(별로가 절반 초과), `NONE`(반응 없음, 보이지 않음).
  **반응한 사람만** 놓고 센다. `[변경 가능]` — 기준이 바뀌어도 서버만 고친다.

**실패 code**
- 후보 추가 400 `BAD_REQUEST`(이름 비었거나 길이 초과), 409 `TRIP_CONFIRMED`, 404 `TRIP_NOT_FOUND`.
- 삭제 403 `NOT_TRIP_PLANNER`/`NOT_TRIP_MEMBER`, 409 `TRIP_CONFIRMED`, 404 `CANDIDATE_NOT_FOUND`/`TRIP_NOT_FOUND`.
- 반응·반응 취소 409 `TRIP_CONFIRMED`, 404 `CANDIDATE_NOT_FOUND`/`TRIP_NOT_FOUND`. 같은 값 재전송·반응 없는 취소는 오류 없음.
- 같은 이름은 서버가 막지 않는다(409 없음).

### 기존 패턴(기준 코드)
- Data: `Modules/Core/Data/Sources/RemoteTripRepository.swift`(catch→report→`.unavailable`, `switch output`, 본문 `code` 분기는 파일 하단 `private enum ErrorCode`, 성공 변경 후 `await hub.send`).
- 기능별 프로토콜 + `RemoteTripRepository` extension 채택: 1/3 의 결정 I1. 1/3 이 먼저 병합됐으면 `client/reporter/hub`가 이미 internal 이다. 아니면 이 계획 2단계에서 넓힌다.
- ViewModel: `TripDetailViewModel.swift`(로드 상태 `TripDetailLoadState`, `LatestRequestGate`, `reload(showsFailure:)`, `observeChanges`, `Task.isCancelled`),
  변경은 버튼의 `Task {}`, 확인 시트에서 고른 변경은 시트 `onDismiss` 뒤 시작(`TripDetailView.swift:117-133`).
- 테스트 더블: `StubTripRepository`(actor), `Data/Tests/StubAPI.swift:160-193`(후보·반응 operation 이 결과 없이 실패).

### 변경 지점
- Domain: `TripChange.swift`, `TripError.swift`(case 추가). 새 파일들(결정 C2).
- Trip 피처 표시 모델
  - `TripCandidate.swift:7-42` — `id: String`, `dayNumber: Int`, `address: String`, `proposer: String`. 결정 C3 으로 바꾼다.
    사용처: `TripCandidateRow.swift:26-29`("DAY n", "주소 · 제안자 제안"), `TripReactionRow.swift:27`, `TripCandidateDeleteSheet.swift:32`,
    `TripReactionSession.swift`(키 `String`), `TripCandidateList.swift:16`(`[TripCandidate.ID: TripReaction]`), `TripDetailView.swift:179-231`,
    `TripCandidatePickerSheet.swift`, `TripCandidatePickerRule/Ordering.swift`, `TripDetailViewState+Sample.swift:80-140`, 데모, 테스트 7개(`rg "dayNumber:"`).
  - `TripMember.swift` — `hasResponded` 유지, `TripDetailViewState+Domain.swift:28-31`에서 채운다.
  - `TripReactionCategory.swift` — `classify(likes:dislikes:memberCount:)` 클라이언트 판정. 결정 C5 로 서버 `group`에 맞춘다.
  - `TripReactionTally.swift` — 완료 화면 통계(`reactions`, `members`).
  - `TripCandidateDuplicateFinder.swift:13-21` — trim + 대소문자만.
- Trip 화면
  - `TripDetailViewModel.swift` `fetch()`/`apply()`(후보·현황을 함께 읽는다), `observeChanges()`(`.updated(id)`만 봄)
  - `TripDetailView.swift` — `TripCandidateList`의 반응 바인딩(로컬 `@State`만 바뀜), 삭제는 `router.present(.deleteCandidate)`
  - `TripReactionSummaryView.swift` — 응답 진행·필터·행(`state.members`, `state.candidates`, `TripReactionCategory`)
  - `TripCandidateAddSheet.swift:16-63`, `TripCandidateDuplicateSheet.swift`, `TripCandidateDeleteSheet.swift`, `TripPlaceSuggestView.swift`, `TripCandidateReactionView.swift`
- Interface: `TripRoute.swift` — `duplicateCandidate(tripID:candidateID: String)`, `deleteCandidate(tripID:candidateID: String)`
- App: `AppContainer+Trip.swift:42-52`, `UITestTripRepository.swift`, `AppContainer.swift`(새 저장소 속성)

### 알려진 함정
- **이름 충돌**: 피처에 `TripCandidate`, `TripReaction`, `TripReactionCategory`가 있다. Domain 타입은 `PlaceCandidate…`, `PlaceReaction`, `ReactionStatus…`로 짓는다(C2).
- **생성 enum 닫힘**: `group`·`myReaction`·`type`에 새 값이 오면 디코딩 실패 → `.unavailable`. `group`은 `[변경 가능]`이라 위험이 더 크다(위험 요소).
- **`format: int32` 배열**은 `[Int32]`로 생성된다. Domain 은 `Int`로 바꾼다.
- **연속 탭**: 칩·카드 반응은 요청이 겹칠 수 있다. 후보별로 진행 중이면 같은 후보의 다음 탭을 무시한다(C6).
- **상세의 `@State reactions`**(`TripDetailView.swift:179,211-213`)는 `state.candidates`가 바뀔 때만 다시 맞춘다. 반응 실패로 되돌릴 때는 상태를 다시 내려 줘야 한다(C6).
- **라우터 시트는 데이터가 없다**: `TripRoute`는 식별자만 싣는다(문서 주석). 시트가 직접 읽는다(C4, 사용자 결정).
- **취소된 읽기**는 `.unavailable`로 온다. ViewModel 이 `Task.isCancelled`면 무시한다.

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| C1 | 저장소 모양 | 새 Domain 프로토콜 `CandidateRepository`. `RemoteTripRepository`가 extension 파일에서 채택. App 은 같은 인스턴스를 넘긴다. | 1/3 I1 과 같다. 변경 알림 hub 공유, 기존 `TripRepository` 구현체를 건드리지 않음. |
| C2 | Domain 타입 | `PlaceCandidateID`(`rawValue: Int64`, Hashable), `PlaceCandidate`(`id, name, address: String?, memo: String?, suggester: CandidateSuggester?, likeCount, dislikeCount, myReaction: PlaceReaction?, scheduledDays: [Int]`), `CandidateSuggester`(`memberID: Int64, nickname`), `PlaceReaction`(.like/.dislike), `PlaceCandidateList`(`candidates, hiddenCount`), `PlaceCandidateDraft`(`name, address?, memo?`), `ReactionStatus`(`memberCount, respondedMemberCount, members: [MemberReactionProgress], candidates: [CandidateReactionSummary]`), `MemberReactionProgress`(`memberID, reactedCount, hasResponded`), `CandidateReactionSummary`(`candidateID, group: ReactionGroup`), `ReactionGroup`(.allLike/.majorityLike/.split/.dislike/.none). `TripChange.candidatesChanged(TripID)`. `TripError` 추가: `.candidateNotFound`. | 피처 이름과 겹치지 않게. 현황 응답의 멤버 닉네임·프로필과 후보 이름은 상세·후보 목록에 이미 있어 Domain 에 옮기지 않는다(필요해지면 더한다). |
| C3 | 피처 `TripCandidate` | `id: PlaceCandidateID`, `scheduledDays: [Int]`(기존 `dayNumber` 대체), `address: String?`, `proposer: String?`(nil = 탈퇴 회원), `reactionGroup: TripReactionCategory?` 추가. 행의 "DAY n" 배지는 `scheduledDays`가 비면 숨기고, 여러 날이면 "DAY 1·3" 처럼 잇는다(`TripCandidateDayText` 순수 함수). 주소가 없으면 "제안자 제안"만, 제안자가 nil 이면 "탈퇴한 회원" 문구. 라우트의 `candidateID`도 `PlaceCandidateID`. | 서버가 후보를 날짜에 묶지 않는다(일정에 넣은 날들). String↔Int64 변환과 그 실패 경로를 없앤다. |
| C4 | 시트 데이터·갱신 | 사용자 결정(라우트 유지 + 시트별 ViewModel). 추가·삭제 시트, 제안 화면, 반응 화면은 각자 ViewModel 이 `fetchCandidates`로 필요한 값을 읽는다. 변경이 성공하면 Remote 가 `.candidatesChanged(tripID)`를 보내고, 상세 ViewModel 은 자기 id 의 `.updated`·`.candidatesChanged`에 다시 읽는다. | `TripRoute`의 "식별자만 싣고 도착 화면이 다시 읽는다" 규칙과 D2 알림 패턴을 그대로 따른다. 시트를 열 때 GET 이 하나 더 나가는 비용은 받아들인다. |
| C5 | 반응 묶음 기준 | 서버 `group`을 쓴다. `TripReactionCategory(group:)` 매핑(`ALL_LIKE→allLike`, `MAJORITY_LIKE→majority`, `SPLIT→split`, `DISLIKE→mostlyDislike`, `NONE→nil`), 클라이언트 `classify(…)`는 지운다. 상세는 후보 목록과 현황을 `candidateID`로 맞춰 `TripCandidate.reactionGroup`을 채운다. | 명세: "기준이 바뀌어도 서버만 고친다". 지금 클라이언트 규칙(전체 멤버 기준)과 서버 규칙(반응한 사람 기준)이 다르다. |
| C6 | 상세 칩 반응 | 칩을 누르면 화면의 `@State reactions`가 먼저 바뀌고(지금처럼), `TripCandidateList`의 새 콜백 `onReact(candidate, TripReaction?)`이 `viewModel.react(candidateID:reaction:)`을 `Task`로 부른다. nil 이면 `cancelReaction`. 같은 후보 요청이 진행 중이면 무시한다(`Set<PlaceCandidateID>`). 실패하면 `failure` 알림을 띄우고 상세를 다시 읽어 서버 값으로 되돌린다(`reload(showsFailure: false)`). 성공하면 알림(`.candidatesChanged`)으로 다시 읽어 수가 맞춰진다. | 롤백 상태를 따로 들지 않고 서버 재조회를 기준으로 삼는다(T2 최신 요청만 반영 재사용). 낙관적 표시만 하고 롤백은 재조회로 한다. |
| C7 | 상세 읽기 | `TripDetailViewModel.fetch()`가 `fetchTrip`, `fetchCandidates(sort: .added)`, `fetchReactionStatus`를 `async let`으로 함께 부르고 셋 다 성공해야 `loaded`다(하나라도 실패하면 그 에러). `TripDetailViewState(detail:candidates:status:calendar:)`로 바꾼다. 3/3 이 여기에 일정을 더한다. | 사용자 결정(응답 여부는 현황 API 추가 호출). 한 화면이 부분 데이터로 보이는 상태를 만들지 않는다. |
| C8 | 같은 이름 확인 흐름 | `TripRoute.duplicateCandidate`를 지운다. 추가 시트·제안 화면이 공용 `TripCandidateFormViewModel`(`init(tripID:candidateRepository:onAdded:)`, `load()`로 기존 후보를 읽음, `submit()`, `confirmDuplicate()`, `state`의 `.duplicate(TripCandidate)`)을 쓴다. 추가 시트는 같은 시트 안에서 내용을 같은 이름 안내(`TripCandidateDuplicateContent`, 기존 시트 본문을 뺀 뷰)로 바꾸고, 제안 화면은 화면 안 `.sheet`로 같은 내용을 띄운다. "추가하기"는 입력값 그대로 추가, "취소"는 입력 화면으로 돌아간다. 기존 후보를 못 읽었으면 확인 없이 추가한다(서버가 막지 않음). | 라우트로 바꾸면 입력값(이름·주소·메모)이 라우트에 실리지 않아 "추가하기"가 보낼 값을 잃는다. 두 화면 모두 명세 9.1 대상이다. |
| C9 | 같은 이름 규칙 | `TripCandidateDuplicateFinder.normalized(_:)`: 소문자로 바꾸고 `CharacterSet.letters ∪ .decimalDigits` 이외(공백·문장부호·기호) 모두 제거. 빈 결과면 비교하지 않는다. 주소는 보지 않는다. | 명세 규칙. 예: "강릉 중앙시장" == "강릉중앙시장!". 한글은 letters 에 포함된다. |
| C10 | 동행자 반응 화면 | `TripCandidateReactionViewModel`(`init(tripID:candidateRepository:)`): `load()`가 후보(`ADDED`)를 읽어 `TripReactionSession`을 만든다. 카드 반응은 **저장 성공 뒤** 다음 카드로 넘긴다(기존 `isAdvancing` 잠금 재사용). 실패하면 카드에 머물고 알림. 완료 모드에서 `fetchReactionStatus`로 통계(응답 인원)를 읽는다. 후보가 0개면 바로 완료 모드에 "아직 후보가 없어요" 문구(문구는 구현 중 기존 완료 화면에 맞춤). | 카드형은 되돌릴 화면이 없어 낙관적 진행 후 롤백이 어색하다. 요청 하나 대기는 받아들인다. |
| C11 | 삭제 시트 | `TripCandidateDeleteViewModel`(`init(tripID:candidateID:candidateRepository:onDeleted:)`): 열 때 후보를 읽어 요약(포함 일정 `scheduledDays`, 받은 반응 like+dislike)을 보이고, "삭제" → `deleteCandidate`, 성공하면 `router.dismiss()`. 실패 알림은 시트 안에서. 후보를 못 찾으면 지금처럼 이름 없이 묻는다. | 명세 3.4 가 이 두 값을 앱이 보여 주라고 한다. |
| C13 | 계획자 전용 동작 가림 | `TripDetailViewState`에 `isPlanner: Bool`(`detail.myRole == .planner`)을 더한다. 후보 행의 "삭제" 메뉴는 계획자이고 확정 전일 때만 보인다(`TripCandidateList`의 새 인자 `canDelete`). 3/3 이 같은 값으로 일정 편집·확정 CTA 를 가린다. | 서버는 삭제를 계획자만 허용한다(403). 지금은 역할과 관계없이 메뉴가 뜬다. |
| C12 | 홈·상세 외 갱신 | 후보 변경은 홈에 영향이 없다(목록에 후보 수가 없음). 홈 ViewModel 은 지금처럼 모든 변경에 다시 읽는다 — 반응마다 홈이 다시 읽는 비용이 생기므로 `HomeViewModel.observeChanges`가 `.candidatesChanged`는 무시하게 한 줄 거른다. | 불필요한 목록 재조회를 막는다. |

### TripError 추가 매핑
- `.candidateNotFound` — 404 `CANDIDATE_NOT_FOUND`. 404 `TRIP_NOT_FOUND`는 기존 `.notFound`. 404 를 code 로 가른다.
- 409 `TRIP_CONFIRMED` → 기존 `.alreadyConfirmed`, 400 `BAD_REQUEST` → 기존 `.invalidInput`, 403 → 기존 `forbiddenError(code:)`.
- `TripError+Message.swift`에 `.candidateNotFound` 문구("이미 삭제된 후보예요" 등, `String(localized:)`)를 더하고, `TripError`를 `switch`하는 곳을 고친다.

## 변경 계획

각 단계는 독립적으로 빌드·테스트가 통과해야 하고 커밋 하나 분량이다. 단계마다 관련 타깃 테스트, 마지막에 전체 `test`.

### 1. Domain — 후보 타입·프로토콜·스텁
- 추가(`Modules/Core/Domain/Sources/`): C2 타입 파일 각각(타입당 한 파일), `CandidateRepository.swift`
  ```swift
  public protocol CandidateRepository: Sendable {
      func fetchCandidates(tripID: TripID, sort: CandidateSort) async throws(TripError) -> PlaceCandidateList
      /// 성공하면 `TripRepository.tripChanges()` 에 `.candidatesChanged` 가 온다. 같은 이름도 막지 않는다.
      func addCandidate(tripID: TripID, _ draft: PlaceCandidateDraft) async throws(TripError) -> PlaceCandidate
      func deleteCandidate(tripID: TripID, candidateID: PlaceCandidateID) async throws(TripError)
      /// `reaction` 이 nil 이면 내 반응을 지운다. 바뀐 후보를 돌려준다.
      func setReaction(tripID: TripID, candidateID: PlaceCandidateID, _ reaction: PlaceReaction?) async throws(TripError) -> PlaceCandidate
      func fetchReactionStatus(tripID: TripID) async throws(TripError) -> ReactionStatus
  }
  ```
  `CandidateSort`(.added/.reaction). `TripChange.candidatesChanged(TripID)`, `TripError.candidateNotFound`.
- 추가(`Domain/Testing/Sources/`): `StubCandidateRepository.swift`(actor, 결과 주입·호출 기록·`waitForCalls`), `Candidate+Fixtures.swift`.
- `TripError`·`TripChange`를 `switch`하는 곳 컴파일 수정(`TripError+Message.swift`, `HomeViewModel` 등).
- 검증: Domain·Home·Trip 빌드·테스트.

### 2. Data — Remote 채택과 변환
- 추가: `RemoteTripRepository+Candidate.swift`, `Components.Schemas.CandidateResponse+Domain.swift`, `…CandidateListResponse+Domain.swift`, `…ReactionStatusResponse+Domain.swift`.
  - `setReaction`: nil → `cancelReaction`, 값 → `react`. 성공하면 `.candidatesChanged`.
  - `addCandidate`: 이름은 앞뒤 공백 제거, 주소·메모는 공백뿐이면 nil.
  - `ErrorCode`에 `candidateNotFound = "CANDIDATE_NOT_FOUND"`, `tripNotFound = "TRIP_NOT_FOUND"`. 404 는 code 로 가른다(모르는 code → `.notFound`).
  - 1/3 이 아직 없으면 `RemoteTripRepository.swift`의 `client/reporter/hub`를 internal 로 넓힌다.
- 테스트: `StubAPI.swift`에 6개 operation `Result?` 필드·init 인자·`recorder` 기록, `RemoteTripRepositoryCandidateTests.swift`.
- 검증: Data 테스트.

### 3. 피처 표시 모델 교체(C3, C5, C9)
- `TripCandidate.swift`: C3 필드. `TripCandidate(_ candidate: PlaceCandidate, group: TripReactionCategory?)` 변환은 `TripCandidate+Domain.swift`.
- 추가: `TripCandidateDayText.swift`, `TripReactionCategory+Domain.swift`(`init?(group:)`).
- `TripReactionCategory.swift`: `classify` 삭제, `candidates(_:matching:)`가 `reactionGroup`으로 거른다.
- `TripCandidateDuplicateFinder.swift`: C9.
- `TripCandidateRow.swift`, `TripReactionRow.swift`, `TripCandidateDeleteSheet.swift`: 배지·주소·제안자 표시.
- `TripReactionSession.swift`, `TripCandidateList.swift`: 키 `PlaceCandidateID`.
- `TripDetailViewState+Sample.swift`, 데모, 관련 테스트의 픽스처를 새 필드로(기계적 치환).
- `TripRoute.swift`: `deleteCandidate(tripID:candidateID: PlaceCandidateID)`. `duplicateCandidate`는 4단계에서 지운다(이 단계는 타입만).
- 검증: Trip·App 테스트(`TripReactionCategoryTests`를 매핑 테스트로 교체, `TripCandidateDuplicateFinderTests` 규칙 추가).

### 4. 상세 — 후보·현황 읽기와 칩 반응(C6, C7)
- `TripDetailViewModel.swift`: `init`에 `candidateRepository` 추가, `fetch()` 3개 병렬, `react(candidateID:reaction:)`, `observeChanges()`가 `.updated(id)`·`.candidatesChanged(id)`에 반응.
- `TripDetailViewState+Domain.swift`: `init(detail:candidates:status:calendar:)` — 후보·`reactionGroup`·`hasResponded`(memberID 로 맞춤, 현황에 없으면 false). D8 주석 갱신.
- `TripDetailView.swift`: `TripCandidateList(onReact:canDelete:)` 연결(C13), 확정 여행은 지금처럼 칩 비활성.
- `TripDetailViewState.swift`: `isPlanner` 추가(C13). 샘플·프리뷰 값 갱신.
- `TripReactionSummaryView.swift`: 응답 진행을 `respondedMemberCount/memberCount`가 아닌 `state.members`의 `hasResponded`로 계속 센다(같은 값). 필터는 `reactionGroup`.
- `App/Sources/DI/AppContainer.swift`: `candidateRepository` 속성(같은 Remote 인스턴스), `AppContainer+Trip.swift` `.detail` 분기.
- `UITestTripRepository.swift`: `CandidateRepository` 채택(후보 2~3개, 현황 고정값).
- `PreviewTripRepository.swift`: 상세 프리뷰가 쓰면 함께 채택.
- 검증: Trip·App 테스트, UI 테스트(상세 진입).

### 5. 후보 추가·같은 이름·제안(C8)
- 추가: `TripCandidateFormViewModel.swift`, `TripCandidateFormState.swift`, `TripCandidateDuplicateContent.swift`(기존 `TripCandidateDuplicateSheet` 본문).
- `TripCandidateAddSheet.swift`: `init(viewModel:router:)`. 미리 채운 샘플 이름 삭제. 성공 → `router.dismiss()`.
- `TripPlaceSuggestView.swift`: `init(viewModel:router:)`. 성공 → `router.pop()`. 미리 채운 이름 삭제.
- 삭제: `TripCandidateDuplicateSheet.swift`, `TripRoute.duplicateCandidate`와 `AppContainer+Trip.swift` 분기.
- 검증: Trip 테스트(`TripCandidateFormViewModelTests`), 데모에서 같은 이름 흐름.

### 6. 후보 삭제 시트(C11)
- 추가: `TripCandidateDeleteViewModel.swift`. `TripCandidateDeleteSheet.swift`: `init(viewModel:router:)`, 확인 → 시트 닫힘은 성공 뒤.
- `AppContainer+Trip.swift` 분기.
- 검증: Trip 테스트(`TripCandidateDeleteSheetTests` 수정 + VM 테스트).

### 7. 동행자 반응 화면(C10)
- 추가: `TripCandidateReactionViewModel.swift`. `TripCandidateReactionView.swift`: `init(viewModel:router:)`, 로딩·실패·카드·완료.
- `TripReactionTally.swift`: 응답 인원을 `ReactionStatus`에서 받게 바꾼다(내 반응 수는 세션에서).
- `AppContainer+Trip.swift` `.candidateReactions` 분기, `.suggestPlace` 분기.
- 검증: Trip 테스트(`TripReactionSessionTests`, `TripReactionTallyTests` 수정 + VM 테스트).

### 8. 정리와 전체 검증
- 홈 `observeChanges`의 `.candidatesChanged` 무시(C12) + 테스트 하나.
- "서버 연동 전이라 …" 주석 정리(`TripCandidateAddSheet.swift:14`, `TripPlaceSuggestView.swift:12,53`, `TripCandidateReactionView.swift:14` 등).
- `./.claude/scripts/xcbuild.sh test` 전체, SwiftLint.

## 테스트 전략

**Data — `RemoteTripRepositoryCandidateTests`**
- 목록 매핑: 주소·메모 nil, 제안자 nil(탈퇴), `myReaction` nil/값, `scheduledDays`, `hiddenCount`.
- 요청: `sort=ADDED` 쿼리, 추가 본문(이름 trim, 빈 주소 nil), 반응 본문 LIKE/DISLIKE, nil 이면 `cancelReaction` 호출.
- 현황 매핑: `group` 5종, `responded`.
- 실패: 404 code 로 `candidateNotFound`/`notFound`, 409 `alreadyConfirmed`, 400 `invalidInput`, 403 code 분기, undocumented·전송 실패 `unavailable`(reporter 규칙).
- 변경 알림: 추가·삭제·반응 성공 시 `.candidatesChanged(tripID)` 하나, 실패 시 없음, 읽기는 없음.

**Trip**
- `TripDetailViewModelTests`(수정·추가): 세 읽기 모두 성공 → loaded(후보·group·hasResponded 반영), 하나 실패 → failed, `.candidatesChanged(같은 id)`면 다시 읽고 다른 id 무시, `react` 성공 시 저장소 호출, 실패 시 `failure` + 다시 읽기, 같은 후보 진행 중 중복 무시.
- `TripDetailViewStateDomainTests`: 현황에 없는 멤버는 false, 후보 순서 유지, group 매핑.
- `TripCandidateFormViewModelTests`: 같은 이름 → `.duplicate`, `confirmDuplicate` → 추가 호출, 이름 공백 → 제출 불가, 기존 후보 읽기 실패 → 확인 없이 추가, 추가 실패 알림, 성공 → `onAdded`.
- `TripCandidateDuplicateFinderTests`: 띄어쓰기·대소문자·특수문자 무시, 주소 무시, 빈 이름 nil.
- `TripCandidateDayTextTests`: [] → nil, [1] → "DAY 1", [1,3] → "DAY 1·3".
- `TripReactionCategoryTests`: group 매핑, 필터.
- `TripCandidateReactionViewModelTests`: 저장 성공 뒤 다음 카드, 실패 시 머묾, 마지막 카드 뒤 완료 + 현황 읽기, 후보 0개 → 완료.
- `TripCandidateDeleteViewModelTests`: 요약 값, 성공 → `onDeleted`, 실패 → 알림.

**Home**: `.candidatesChanged`에는 다시 읽지 않는다.

**수정할 기존 테스트**: `TripCandidateDeleteSheetTests`, `TripCandidatePickerRuleTests`, `TripCandidatePickerOrderingTests`, `TripReactionSessionTests`, `TripReactionTallyTests`, `TripReactionCategoryTests`, `TripCandidateDuplicateFinderTests`, `TripDetailViewStateSampleTests`, `TripDetailViewModelTests`(init 인자). UI 테스트는 기존 흐름이 스텁으로 통과해야 한다.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| `group` 기준·값이 바뀜(`[변경 가능]`) | 중 | 매핑은 서버 값만 따른다. 새 값이 추가되면 디코딩 실패 → 상세 전체가 `.unavailable`. 명세 갱신 시 재생성하도록 리뷰 문서에 기록. |
| 상세 읽기가 3개로 늘어 하나만 실패해도 상세가 실패 화면 | 중 | 의도한 동작(C7). 다시 시도 버튼이 있다. 현황 API 가 불안정하면 현황만 실패를 허용하도록 바꿀 수 있게 `fetch()`를 한 곳에 둔다. |
| 칩 연타·반응 화면 연타로 요청 경합 | 중 | 후보별 진행 중 무시(C6), 카드 `isAdvancing` 잠금(C10). |
| 반응마다 상세가 다시 읽어 GET 3개가 연달아 나감 | 중 | `LatestRequestGate`가 최신만 반영한다. 체감 문제가 있으면 `react` 응답의 후보로 부분 갱신하는 최적화를 후속으로. |
| 피처 `TripCandidate` 필드 변경이 3/3 일정 시트와 샘플·테스트로 넓게 번짐 | 높음 | 3단계에서 기계적 치환만 하고 동작 변화는 표시 규칙(C3)뿐이다. 빌드 오류를 따라 고친다. |
| 1/3 과 같은 파일 충돌 | 중 | 한 번에 하나씩 병합. |

## 롤백

- 단계별 커밋. 4~7단계(화면 연결)를 되돌리면 Domain·Data(1~2)와 표시 모델(3)은 남고 화면은 샘플로 돌아간다.
- 3단계는 4~7단계와 3/3 이 의존하므로 단독으로 되돌리지 않는다.
