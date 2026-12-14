# 일정·확정 서버 연결 (trip-schedule)

> 여행 남은 서버 연동 3부작 중 3/3. 1/3 `2026-12-14-trip-invitation.md`, 2/3 `2026-12-14-trip-candidates.md`.
> **선행 조건**: 2/3 이 병합돼 있어야 한다(`PlaceCandidateID`, `CandidateRepository`, 피처 `TripCandidate.scheduledDays`, `TripDetailViewState.isPlanner`, 상세의 병렬 읽기 C7).
> 1/3 도 병합돼 있어야 한다(확정 완료 화면의 초대 링크가 `TripInviteViewState+Domain`·`TripInviteLink`를 쓰고, 초대로 참여한 확정 여행의 일정을 이 계획이 채운다).
> 권장 순서: 1/3 → 2/3 → 3/3.

## 목표

- 상세의 일정 탭이 `GET /trips/{id}/schedule`로 DAY 1 ~ 마지막 날(빈 날 포함)과 장소를 그린다.
- 계획자가 그날의 "장소 추가"로 후보를 골라 `POST …/schedule/days/{day}/items`로 넣는다. 그날 이미 있는 후보는 "이 날 일정에 있어요"로 막는다.
- 계획자가 "일정 확정하기" → 확정 확인 시트(날짜별 장소 수, 아직 응답 안 한 동행자 수) → `POST /trips/{id}/confirmation` → 확정 완료 화면.
  멤버가 1명이면 지금처럼 "확정할 수 없어요" 시트, 일정이 모두 비었으면 확인 시트에서 확정을 막고 안내한다.
- 확정된 여행에서 계획자가 "확정 취소" → `DELETE /trips/{id}/confirmation` → 의견 받는 중으로 돌아간다.
- 확정 완료 화면의 요약·초대 링크가 서버 값이다.
- 동행자는 일정을 읽기만 한다(장소 추가·확정 CTA 없음). 초대로 참여한 확정 여행의 읽기 전용 일정(7.5)에 일정 내용이 나온다.
- 여행 수정에서 기간을 바꿀 때, 지워질 일정이 실제로 있을 때만 경고 시트를 띄운다(`GET /schedule`로 판단). 일정을 못 읽으면 지금처럼 기간만으로 경고한다.
- 확정·확정 취소가 성공하면 홈과 상세가 다시 읽는다. 일정 추가가 성공하면 상세가 다시 읽는다.
- `./.claude/scripts/xcbuild.sh test`가 통과한다(UI 테스트 포함).

## 범위 밖

- 일정 순서 바꾸기(`PUT …/order`)와 일정에서 빼기(`DELETE …/schedule/items/{id}`). 행의 손잡이 모양만 있고 상호작용 시안이 없다. 사용자 결정으로 남긴다(마지막 절).
- "일정 공유하기"(카카오 SDK), 확정 완료 화면의 카카오톡 공유.
- 확정 전 빈 날 안내 문구 변경. 지금 `TripScheduleHint`를 그대로 쓴다.
- 생성 코드·`openapi-patch.jq` 수정.

## 전제

구현 세션은 이 문서만 읽는다.

### 환경
- iOS 17.0 / Swift 6. 새 의존성·권한 키·새 시스템 API 없음.

### 서버 명세(`Modules/Core/Networking/OpenAPI/server-openapi.json`)

| 경로 | 생성 메서드 | 성공 | 실패 출력 case |
|---|---|---|---|
| `GET /trips/{tripId}/schedule` | `getSchedule(path:)` | `.ok` → `ScheduleResponse` | `.unauthorized`, `.notFound`, `.undocumented` |
| `POST /trips/{tripId}/schedule/days/{day}/items` | `addScheduleItems(path: .init(tripId:day:), body: .json(.init(candidateIds:)))` | `.ok` → `ScheduleDayResponse`(바뀐 그날) | `.unauthorized`, `.badRequest`, `.forbidden`, `.notFound`, `.conflict`, `.undocumented` |
| `POST /trips/{tripId}/confirmation` | `confirmTrip(path:)` | `.ok` → `TripDetailResponse` | `.unauthorized`, `.forbidden`, `.notFound`, `.conflict`, `.undocumented` |
| `DELETE /trips/{tripId}/confirmation` | `cancelConfirmation(path:)` | `.ok` → `TripDetailResponse` | `.unauthorized`, `.forbidden`, `.notFound`, `.conflict`, `.undocumented` |
| (참고) `GET /trips/{tripId}/candidates?sort=REACTION` | 2/3 의 `CandidateRepository.fetchCandidates(sort: .reaction)` | | |

- 정확한 라벨은 `Types+Operations.generated.swift`의 `Operations.GetSchedule`/`AddScheduleItems`/`ConfirmTrip`/`CancelConfirmation`에서 확인한다(`day`는 `Int32`).
- `ScheduleResponse.days[]{day: Int32, date: "yyyy-MM-dd", items[]{scheduleItemId: Int64, candidateId: Int64, name, address?}}` — 빈 날 포함.
- 일정 추가: 고른 후보들을 그날 맨 뒤에 보낸 순서대로 붙인다. 같은 후보를 다른 날·같은 날에 넣는 것도 서버는 막지 않는다(앱이 같은 날은 막는다).
- 확정: 응답 안 한 멤버가 있어도 된다. 확정되면 후보·반응·일정·여행 수정이 모두 409 `TRIP_CONFIRMED`. 확정 후 후보 목록은 일정에 들어간 후보만 준다.
- 기간 수정: "기간을 줄이면 범위 밖 DAY 의 일정이 지워진다. 앱은 `GET /schedule`로 지워질 일정이 있는지 보고 먼저 경고한다."

**실패 code**
- 일정 추가: 400 `INVALID_SCHEDULE_DAY`, 403 `NOT_TRIP_PLANNER`/`NOT_TRIP_MEMBER`, 409 `TRIP_CONFIRMED`, 404 `CANDIDATE_NOT_FOUND`/`TRIP_NOT_FOUND`.
- 확정: 409 `SCHEDULE_EMPTY` / `NOT_ENOUGH_MEMBERS` / `TRIP_CONFIRMED`, 403 `NOT_TRIP_PLANNER`/`NOT_TRIP_MEMBER`, 404 `TRIP_NOT_FOUND`.
- 확정 취소: 409 `TRIP_NOT_CONFIRMED`, 403, 404.

### 기존 패턴(기준 코드)
- 기능별 프로토콜 + `RemoteTripRepository` extension 채택(1/3 I1, 2/3 C1). 성공 변경 후 `hub.send`.
- 시트는 라우트 유지 + 시트별 ViewModel 이 직접 읽고, 성공하면 변경 알림으로 상세가 다시 읽는다(2/3 C4, 사용자 결정).
- 상세 읽기는 `TripDetailViewModel.fetch()`의 `async let` 병렬, 모두 성공해야 loaded(2/3 C7).
- 수정 화면: `Modules/Features/Trip/Sources/TripEditViewModel.swift:95-100`(`requiresShrinkWarning`: 시작일이 늦춰지거나 종료일이 당겨지면 true), `TripEditView.swift:44,130-150`(경고 시트 → `onDismiss` 뒤 저장).

### 변경 지점
- Domain: `TripChange.swift`(`.scheduleChanged`), `TripError.swift`(case 추가), 새 파일들(결정 S2).
- 피처 표시 모델: `TripScheduleDay.swift`(`id: String`, `title`, `dateText`, `places`), `TripSchedulePlace.swift`(`id: String`, `address: String`),
  `TripDetailViewState+Domain.swift`(`scheduleDays: []`), `TripScheduleHint.swift`, `TripScheduleList.swift`(`isEditable`, `onAddPlace`), `TripScheduleRow.swift`.
- 화면
  - `TripDetailView.swift` — 일정 탭 `TripScheduleList(isEditable: !isConfirmed)`, CTA "일정 확정하기"/"확정 취소"(역할 무관하게 보임), `TripConfirmEligibility.route(for:)`
  - `TripCandidatePickerSheet.swift:14-45` — `init(state:dayID:router:)`, "n곳 추가"가 닫기만, `TripCandidatePickerOrdering`/`Rule`
  - `TripConfirmSheet.swift:15-57` — `unrespondedCount`(멤버 `hasResponded`), "확정하기"가 확정 완료 화면만 띄움
  - `TripCancelConfirmationSheet.swift:14-32` — 두 버튼 모두 닫기만
  - `TripConfirmedView.swift:14-67` — `state`, `invite`(샘플)
  - `TripConfirmUnavailableSheet.swift` — 변경 없음(멤버 수 판정만)
  - `TripCompanionScheduleView.swift`, 1/3 의 `TripInvitationViewModel`(참여 뒤 `.joinedConfirmed`의 일정이 `[]`)
  - `TripEditViewModel.swift`, `TripEditView.swift`
- Interface: `TripRoute.swift` — `pickCandidates(tripID:dayID: String)`, `cancelConfirmation(id:)`, `confirmSchedule(id:)`, `confirmed(id:)`
- App: `AppContainer+Trip.swift`(`.pickCandidates`, `.cancelConfirmation`, `.confirmSchedule`, `.confirmed`, `.edit`), `AppContainer.swift`, `UITestTripRepository.swift`

### 알려진 함정
- **기간 축소 판정의 의미**: 명세는 "범위 밖 DAY"라고만 한다. DAY 는 번호(1부터)라 시작일만 늦추고 길이가 같으면 지워지는 일정이 없다고 읽힌다(날짜만 밀림). 결정 S7 은 이 해석을 따른다. 서버에 확인할 것(위험 요소).
- **확정 시트 → 완료 화면**: 지금 `router.present(.confirmed, .fullScreenCover)`가 시트를 갈아 끼운다. 확정 요청 성공 뒤에만 바꾼다.
- **모달 라우터는 탭 스택을 pop 하지 못한다**: 시트들은 닫기(`dismiss`)·갈아 끼우기만 한다. 상세 갱신은 변경 알림으로 한다.
- **확정 후 후보 목록이 줄어든다**(일정에 든 후보만). 2/3 의 후보 탭은 그 응답을 그대로 그린다.
- **생성 `day`는 `Int32`**. Domain 은 `Int`.
- 취소된 읽기 `.unavailable` 무시(`Task.isCancelled`).

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| S1 | 저장소 모양 | 새 Domain 프로토콜 `ScheduleRepository`(`fetchSchedule`, `addScheduleItems`, `confirmTrip`, `cancelConfirmation`). `RemoteTripRepository` extension 채택. | 1/3·2/3 과 같다. 확정은 일정 화면 흐름의 일부라 같은 프로토콜에 둔다. 순서·빼기는 범위 밖이라 메서드를 만들지 않는다. |
| S2 | Domain 타입 | `ScheduleItemID`(`rawValue: Int64`), `TripSchedule`(`days: [ScheduleDay]`), `ScheduleDay`(`day: Int, date: LocalDate, items: [ScheduleItem]`), `ScheduleItem`(`id: ScheduleItemID, candidateID: PlaceCandidateID, name, address: String?`). `TripChange.scheduleChanged(TripID)`. `TripError` 추가: `.scheduleEmpty`, `.notEnoughMembers`, `.notConfirmed`, `.invalidScheduleDay`. | 피처 `TripScheduleDay`/`TripSchedulePlace`와 겹치지 않는 이름. |
| S3 | 피처 일정 모델 | `TripScheduleDay.id: Int`(DAY 번호), `TripSchedulePlace.id: ScheduleItemID`, `address: String?`(없으면 주소 줄 숨김). 제목("첫째 날")·날짜("12.27") 문구는 기존 샘플 형식에 맞춰 `TripScheduleDay+Domain.swift`에서 만든다. `TripRoute.pickCandidates(tripID:day: Int)`. | String id 변환 경로를 없앤다. DAY 번호가 서버 경로 파라미터다. |
| S4 | 상세 일정 | `TripDetailViewModel.fetch()`에 `fetchSchedule`을 네 번째로 더하고 `TripDetailViewState(detail:candidates:status:schedule:calendar:)`. `observeChanges()`가 `.scheduleChanged(id)`에도 다시 읽는다. 일정 편집(장소 추가)과 확정·확정 취소 CTA 는 `isPlanner`일 때만 보인다. 동행자는 의견 받는 중에도 일정을 읽기만 한다. | 서버가 일정 편집·확정을 계획자만 허용한다(403). |
| S5 | 장소 추가 시트 | `TripCandidatePickerViewModel`(`init(tripID:day:candidateRepository:scheduleRepository:onAdded:)`): `load()`가 후보(`sort: .reaction`)와 일정(그날 제목·날짜)을 병렬로 읽는다. 그날 이미 있는지는 후보의 `scheduledDays.contains(day)`로 본다. "n곳 추가" → `addScheduleItems`(고른 순서는 목록 순서) → 성공하면 `router.dismiss()`. 서버 정렬을 쓰므로 `TripCandidatePickerOrdering`은 지운다(표시 규칙 `TripCandidatePickerRule`은 유지). | 명세 "반응 좋은 순서"를 서버가 정한다(2/3 C5 와 같은 원칙). `scheduledDays`가 있어 일정 대조가 필요 없다. |
| S6 | 확정 흐름 | `TripConfirmViewModel`(`init(tripID:tripRepository:scheduleRepository:candidateRepository:onConfirmed:)`): `load()`가 일정(날짜별 장소 수)과 반응 현황(아직 응답 안 한 인원 = `memberCount - respondedMemberCount`)을 읽는다. 모든 날이 비었으면 "확정하기"를 막고 안내 문구(`String(localized:)`, 문구는 구현 중 기존 힌트에 맞춤). "확정하기" → `confirmTrip` → 성공하면 `onConfirmed` → App 이 `router.present(.confirmed(id), .fullScreenCover)`. 409 `SCHEDULE_EMPTY`/`NOT_ENOUGH_MEMBERS`/`TRIP_CONFIRMED`는 시트 안 알림. 확정·확정 취소 성공 시 Remote 가 `.updated(id)`를 보낸다(홈 섹션·상세 상태가 바뀜). 1명 판정은 지금처럼 상세 CTA 에서 `TripConfirmEligibility`로 먼저 한다. | 명세: "앱이 1명·빈 일정 안내를 먼저 보여 줄 수 있다. 서버도 다시 검사한다". 기존 시트 흐름 유지. |
| S7 | 기간 축소 경고 | `TripEditViewModel.load()`가 여행과 함께 일정을 읽는다(`async let`). `requiresShrinkWarning`: 일정을 읽었으면 "새 기간 일수보다 큰 DAY 에 장소가 있다"일 때만 true. 일정을 못 읽었으면(실패) 지금 규칙(시작일이 늦춰지거나 종료일이 당겨짐)으로 폴백. 일정 읽기 실패는 화면 실패로 만들지 않는다. 경고 문구에 지워질 DAY 목록("DAY 3 일정이 지워져요")을 넣는다(문구는 구현 중 확인). | 목표(지금은 무조건 경고). 실패 시 데이터 유실 경고를 잃지 않는 쪽이 안전하다. |
| S8 | 확정 취소 | `TripCancelConfirmationViewModel`(`init(tripID:scheduleRepository:onCancelled:)`): "확정 취소" → `cancelConfirmation` → 성공하면 `router.dismiss()`. 실패(409 `TRIP_NOT_CONFIRMED` 포함)는 시트 안 알림. | 기존 시트 모양 유지, 시트별 VM(2/3 C4). |
| S9 | 확정 완료 화면 | `TripConfirmedViewModel`(`init(tripID:tripRepository:scheduleRepository:inviteLinkScheme:)`)이 여행과 일정을 읽어 `TripDetailViewState`와 `TripInviteViewState`(1/3 의 `+Domain`)를 만든다. 로딩·실패(다시 시도). | 샘플 제거. |
| S10 | 초대 참여 뒤 확정 일정 | 1/3 의 `TripInvitationViewModel.join()`이 확정 여행이면 `fetchSchedule`을 이어 불러 `TripCompanionScheduleViewState`에 일정을 넣는다. 일정 읽기가 실패하면 빈 일정으로 보이고 알림을 띄운다(참여는 이미 성공). | 1/3 범위 밖으로 남긴 부분. |
| S11 | 홈 갱신 | 홈 `observeChanges`가 `.scheduleChanged`는 무시한다(2/3 C12 와 같은 이유). 확정·확정 취소는 `.updated`라 홈이 다시 읽는다. | 섹션(계획 중/확정)이 바뀌는 건 확정뿐이다. |

### TripError 추가 매핑
- 409 은 code 로 가른다: `TRIP_CONFIRMED` → 기존 `.alreadyConfirmed`, `SCHEDULE_EMPTY` → `.scheduleEmpty`, `NOT_ENOUGH_MEMBERS` → `.notEnoughMembers`, `TRIP_NOT_CONFIRMED` → `.notConfirmed`, 모르는 code → `.unavailable`.
  (기존 `updateTrip`의 `.conflict → .alreadyConfirmed`는 그대로 둔다.)
- 400 `INVALID_SCHEDULE_DAY` → `.invalidScheduleDay`. 404 는 2/3 의 code 분기(`CANDIDATE_NOT_FOUND`/`TRIP_NOT_FOUND`)를 재사용.
- `TripError+Message.swift`에 문구 4개 추가.

## 변경 계획

### 1. Domain — 일정 타입·프로토콜·스텁
- 추가: S2 타입 파일, `ScheduleRepository.swift`
  ```swift
  public protocol ScheduleRepository: Sendable {
      /// DAY 1 부터 마지막 날까지, 빈 날도 포함한다.
      func fetchSchedule(tripID: TripID) async throws(TripError) -> TripSchedule
      /// 고른 후보를 그날 맨 뒤에 순서대로 붙인다. 성공하면 `.scheduleChanged` 가 온다.
      func addScheduleItems(tripID: TripID, day: Int, candidateIDs: [PlaceCandidateID]) async throws(TripError) -> ScheduleDay
      /// 성공하면 `.updated` 가 온다.
      func confirmTrip(tripID: TripID) async throws(TripError) -> TripDetail
      /// 성공하면 `.updated` 가 온다.
      func cancelConfirmation(tripID: TripID) async throws(TripError) -> TripDetail
  }
  ```
  `TripChange.scheduleChanged`, `TripError` 4 case.
- 추가: `StubScheduleRepository.swift`, `Schedule+Fixtures.swift`. `TripError`/`TripChange` `switch` 컴파일 수정.
- 검증: Domain·Home·Trip 빌드·테스트.

### 2. Data — Remote 채택과 변환
- 추가: `RemoteTripRepository+Schedule.swift`, `Components.Schemas.ScheduleResponse+Domain.swift`, `…ScheduleDayResponse+Domain.swift`(날짜 파싱 실패 → `.unavailable`).
- `ErrorCode`에 409·400 code 상수 추가, `conflictError(code:)` 공용 함수.
- 테스트: `StubAPI.swift`에 4개 operation 결과·기록, `RemoteTripRepositoryScheduleTests.swift`.
- 검증: Data 테스트.

### 3. 피처 일정 모델과 상세 일정 탭(S3, S4)
- `TripScheduleDay.swift`, `TripSchedulePlace.swift`: S3. 추가 `TripScheduleDay+Domain.swift`.
- `TripScheduleRow.swift`: 주소 없으면 숨김.
- `TripRoute.swift`: `pickCandidates(tripID:day: Int)`.
- `TripDetailViewModel.swift`·`TripDetailViewState+Domain.swift`: 일정 읽기(S4), `scheduleRepository` 주입.
- `TripDetailView.swift`: `TripDetailContent`의 `selectedDayID` 타입 `Int?`(빈 일정이면 nil), 일정 편집·확정 CTA 를 `isPlanner`로 가림.
- 샘플(`TripDetailViewState+Sample.swift`, `TripCompanionScheduleViewState+Sample.swift`), 데모, 테스트(`TripScheduleHintTests`, `TripCandidatePickerRuleTests` 등) 치환.
- App: `AppContainer.swift`에 `scheduleRepository`(같은 Remote), `.detail` 분기, `UITestTripRepository` 채택(일정 3일, 1일차 장소 2개).
- 검증: Trip·App 테스트, UI 테스트.

### 4. 장소 추가 시트(S5)
- 추가: `TripCandidatePickerViewModel.swift`. `TripCandidatePickerSheet.swift`: `init(viewModel:router:)`, 로딩·실패·목록, 추가 중 버튼 비활성.
- 삭제: `TripCandidatePickerOrdering.swift`와 테스트.
- `AppContainer+Trip.swift` `.pickCandidates` 분기.
- 검증: Trip 테스트(`TripCandidatePickerViewModelTests`).

### 5. 확정·확정 취소·확정 완료(S6, S8, S9)
- 추가: `TripConfirmViewModel.swift`, `TripCancelConfirmationViewModel.swift`, `TripConfirmedViewModel.swift`.
- `TripConfirmSheet.swift`, `TripCancelConfirmationSheet.swift`, `TripConfirmedView.swift`: `init(viewModel:router:)`, 진행 중 버튼 비활성, 알림.
- `AppContainer+Trip.swift`: `.confirmSchedule`(onConfirmed → `router.present(.confirmed(id), style: .fullScreenCover)`), `.cancelConfirmation`, `.confirmed`.
- 검증: Trip 테스트(VM 3개), 데모에서 확정 → 완료 → 확정 일정 보기 → 확정 취소.

### 6. 기간 축소 경고(S7)
- `TripEditViewModel.swift`: `scheduleRepository` 주입, `load()` 병렬 읽기, `requiresShrinkWarning`·`removedDays: [Int]`.
- `TripEditView.swift`: 경고 문구에 지워질 DAY. 주석 "계획 D10" 갱신.
- `AppContainer+Trip.swift` `.edit` 분기.
- 검증: `TripEditViewModelTests` 추가·수정.

### 7. 초대 참여 뒤 확정 일정(S10)
- `TripInvitationViewModel.swift`(1/3): `scheduleRepository` 주입, 확정 참여 뒤 일정 읽기.
- `AppContainer+Trip.swift` `.invitation` 분기, `UITestTripRepository`의 확정 코드 일정.
- 검증: `TripInvitationViewModelTests` 추가, `TravelPlannerInvitationUITests`.

### 8. 정리와 전체 검증
- 홈 `.scheduleChanged` 무시(S11) + 테스트.
- "서버 연동 전이라 …" 주석 정리(`TripConfirmSheet.swift:13`, `TripCancelConfirmationSheet.swift:12`, `TripCandidatePickerSheet.swift:12`, `AppContainer+Trip.swift:13-15`).
- 모든 `.sample(for:)`가 프리뷰·데모·테스트에서만 쓰이는지 `rg "\.sample\(for:" App/Sources`로 확인(App 에는 없어야 한다).
- `./.claude/scripts/xcbuild.sh test` 전체, SwiftLint.

## 테스트 전략

**Data — `RemoteTripRepositoryScheduleTests`**
- 일정 매핑(빈 날 포함, 주소 nil, 날짜 파싱), 날짜 오류 → `.unavailable`.
- 추가 요청 path(`day`)·본문(후보 id 순서), 성공 → `.scheduleChanged` 하나.
- 확정·취소 성공 → `.updated(id)` 하나, 반환 `TripDetail.phase`.
- 409 code 4종, 400 `INVALID_SCHEDULE_DAY`, 403·404 분기, 실패 시 알림 없음, 전송 실패 reporter 규칙.

**Trip**
- `TripDetailViewModelTests`: 일정까지 네 읽기 성공 → 일정 반영, 일정 실패 → failed, `.scheduleChanged(같은 id)` 다시 읽기.
- `TripDetailViewStateDomainTests`: 일정 변환(제목·날짜 문구, 빈 날), `isPlanner`.
- `TripCandidatePickerViewModelTests`: 그날 있는 후보 선택 불가, 추가 성공 → `onAdded`, 실패 알림, 진행 중 중복 무시.
- `TripConfirmViewModelTests`: 날짜별 장소 수, 미응답 인원, 모두 빈 일정 → 확정 불가, 성공 → `onConfirmed`, 409 code별 알림.
- `TripCancelConfirmationViewModelTests`: 성공 → `onCancelled`, `.notConfirmed` 알림.
- `TripConfirmedViewModelTests`: 로드 성공·실패.
- `TripEditViewModelTests`: 일정 있음 + 기간 단축으로 범위 밖 DAY 에 장소 → true, 범위 밖 DAY 가 비었으면 false, 시작일만 늦추고 길이 같음 → false, 일정 읽기 실패 → 기존 규칙 폴백, `removedDays`.
- `TripInvitationViewModelTests`: 확정 참여 → 일정 포함, 일정 실패 → 빈 일정 + 알림.

**Home**: `.scheduleChanged`에는 다시 읽지 않는다.

**수정할 기존 테스트**: `TripScheduleHintTests`, `TripCandidatePickerRuleTests`, `TripCandidatePickerOrderingTests`(삭제), `TripConfirmEligibilityTests`, `TripDetailViewStateSampleTests`, `TripEditViewModelTests`, `TravelPlannerInvitationUITests`.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 시작일을 옮길 때 서버가 DAY 를 어떻게 다루는지(번호 유지 vs 날짜 유지) 명세와 다름 | 중 | S7 은 번호 기준. 서버에 확인 요청을 리뷰 문서에 남긴다. 다르면 `removedDays` 계산 함수 하나만 바꾼다. |
| 상세 읽기가 4개로 늘어 실패 확률·지연 증가 | 중 | 2/3 C7 과 같은 정책. `fetch()` 한 곳에서 바꿀 수 있게 둔다. |
| 확정 직후 상세·홈·완료 화면이 동시에 다시 읽어 요청 몰림 | 낮음 | `LatestRequestGate`가 최신만 반영. 기능 문제는 없다. |
| 1/3·2/3 미병합 상태에서 시작 | 중 | 선행 조건으로 명시. 구현 세션은 시작 전에 `PlaceCandidateID`, `TripInviteLink` 존재를 확인하고 없으면 멈춘다. |
| 순서 바꾸기·빼기가 없어 잘못 넣은 장소를 고칠 수 없음 | 높음 | 범위 밖으로 명시하고 사용자 결정으로 남긴다. |

## 롤백

- 단계별 커밋. 4~7단계를 되돌리면 각 시트·화면이 샘플로 돌아간다(라우트·App 분기도 같은 커밋에 있음).
- 3단계(피처 일정 모델)는 4~7단계가 의존하므로 단독으로 되돌리지 않는다.

## 사용자 결정으로 남긴 것

- 일정 순서 바꾸기·빼기 UI(시안 필요). 저장소 메서드는 그때 더한다.
- 서버 요청: 홈 목록 응답(`TripSummaryResponse`)에 `memberCount`·`maxMemberCount`·`candidateCount` 추가(홈 카드 "n/4명"·장소 수). 그 전까지 홈은 지금처럼 숨긴다.
- 서버 확인: 기간 수정에서 시작일만 옮길 때 일정 DAY 처리 방식.
