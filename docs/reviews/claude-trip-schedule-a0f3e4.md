# claude/trip-schedule-a0f3e4 결정 기록

계획 문서: `docs/plans/2026-12-14-trip-schedule.md`(3부작 3/3). 계획의 "결정 사항"(S1~S11)은 아래에서 바꾸거나
구체화한 것을 빼고 그대로 유효하다. 아래는 구현 중에 더하거나 구체화한 결정이다. 계획·앞 기록과 번호가 겹치지 않도록 `Q` 를 붙인다.

## 가정 (서버 확인 필요)

**시작일만 옮기면 일정의 DAY 번호는 그대로이고 날짜만 밀린다.** 명세는 "기간을 줄이면 범위 밖 DAY 의 일정이 지워진다" 고만 한다.
그래서 새 기간의 일수보다 큰 DAY 에 장소가 있을 때만 지워진다고 본다(결정 S7).

- 이 가정에 기대는 코드는 `Modules/Features/Trip/Sources/TripScheduleShrink.swift` 의 `removedDays(in:newStart:newEnd:calendar:)` 한 곳뿐이다.
  `TripEditViewModel.requiresShrinkWarning`·`removedDays` 와 수정 화면 경고 문구는 이 함수의 결과만 쓴다.
- 서버가 날짜 기준으로 지운다면(시작일을 늦추면 앞날 일정이 지워짐) 이 함수만 바꾸면 된다. 테스트
  `TripEditViewModelShrinkTests.requiresShrinkWarning_시작일만늦추고길이같음_false` 가 이 가정을 고정하므로 함께 바꾼다.
- 일정을 못 읽으면 지금처럼 기간만으로(시작일이 늦춰지거나 종료일이 당겨지면) 경고한다. 이 폴백은 가정과 상관없다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| Q1 | 확정 확인 시트 ViewModel 은 `init(tripID:scheduleRepository:candidateRepository:onConfirmed:)` 다. 계획 S6 의 `tripRepository` 는 받지 않는다 | 일정(날짜별 장소 수)과 반응 현황(미응답 인원)만 읽는다. 쓰지 않는 의존성을 두지 않는다 |
| Q2 | 후보 선택 시트는 `init(viewModel:router:)` 다. 성공 뒤 닫기는 `onAdded`(App 이 `router.dismiss()`), 라우터는 읽기 실패 화면의 "닫기" 에만 쓴다. 확정·확정 취소 시트도 같은 모양이다 | 계획 4·5 단계 모양 유지. 성공 이동은 2/3 K2 처럼 클로저로 맡긴다 |
| Q3 | 후보 선택·확정 확인·확정 완료가 읽기 상태 `TripScheduleLoadState`(`loading`/`loaded`/`failed`)를 함께 쓴다. 읽은 값은 각 ViewModel 이 따로 든다 | 세 화면 모두 "처음 읽기 → 다시 시도" 만 있다. 2/3 `TripCandidateReactionLoadState` 와 같은 모양 |
| Q4 | 병렬 읽기의 실패를 값으로 받는 `TripResult.of` 를 Trip 모듈에 두고 새 ViewModel 들(선택·확정·완료·수정)이 쓴다. 상세 ViewModel 의 기존 private 도우미는 건드리지 않았다 | 같은 도우미를 네 번 복사하지 않는다. 상세는 이번 범위의 변경을 최소로 둔다 |
| Q5 | 일정 하루 제목은 "첫째 날"~"열째 날", 열하루 이상은 "DAY 11" 이다(`TripScheduleDay.title(forDay:)`) | 기존 샘플 형식("첫째 날")을 따르되 여행은 최대 99일이라 긴 우리말 서수를 피한다 |
| Q6 | `notFoundError(code:)` 를 후보 extension 의 private 에서 `RemoteTripRepository` 의 internal static 으로 옮겼다. 409 공용 `conflictError(code:)` 도 같은 곳에 둔다 | 계획 "404 는 2/3 의 code 분기를 재사용". 일정 extension 이 같은 분기를 쓴다 |
| Q7 | 일정 추가의 400 은 `INVALID_SCHEDULE_DAY` 만 `.invalidScheduleDay`, 그 밖은 `.invalidInput` 이다. DAY 가 `Int32` 를 넘으면 요청 없이 `.invalidScheduleDay` 다 | 생성 경로 파라미터가 `Int32` 다. 넘치는 값은 여행 기간에 있을 수 없는 날이다 |
| Q8 | App 의 여행 저장소는 `TripRepositories`(네 프로토콜 합성) 하나를 만들고 `AppContainer.init` 이 네 프로퍼티에 나눠 담는다. `UITestStubs` 의 여행 필드도 `trip` 하나로 줄였다 | 넷째 저장소를 튜플로 더하면 SwiftLint `large_tuple` 경고가 난다. `AppContainer.init` 줄 수(51)를 늘리지 않는다 |
| Q9 | App `makeView(for:router:)` 와 데모 `screen(for:router:)` 는 일정·확정 라우트를 `makeScheduleView`/`scheduleScreen` 으로 넘긴다. 넘겨받는 쪽의 나머지 case 는 `EmptyView()` 다 | 시트 ViewModel 이 붙으며 `function_body_length`(50) 를 넘었다 |
| Q10 | 확정 확인 시트의 미응답 인원은 `memberCount - respondedMemberCount`(0 미만이면 0, 계획자 포함)다. 일정이 모두 비었으면 미응답 안내 대신 "일정이 모두 비어 있어요 · 장소를 넣어야 확정할 수 있어요" 를 보이고 "확정하기" 를 막는다 | 계획 S6. 두 안내가 함께 보이면 막힌 이유가 흐려진다 |
| Q11 | 동행자는 의견 받는 중 일정 탭에 CTA 가 없고, 확정된 여행 일정 탭에는 "일정 공유하기" 만 보인다("확정 취소" 는 계획자만) | 계획 S4. 공유는 역할과 상관없는 동작이라 남긴다 |
| Q12 | 초대로 확정 여행에 참여한 뒤 일정 읽기 실패는 `TripInvitationViewModel.scheduleFailure: TripError?` 와 별도 알림("일정을 불러오지 못했어요")이다 | 기존 `failure`(`TripInvitationError`)는 참여 실패용이고 맞는 case 가 없다. 참여는 이미 성공했다 |
| Q13 | `TripCompanionScheduleViewState.init(detail:schedule:calendar:)`, `TripDetailViewState.init(detail:candidates:status:schedule:calendar:)` 의 `schedule` 이 `nil` 이면 날이 하나도 없다 | 일정을 읽지 않는 화면(동행자 반응 등)과 읽기 실패를 같은 값으로 그린다 |
| Q14 | `StubScheduleRepository` 는 쓰기(추가·확정·확정 취소) 하나를 붙잡을 수 있다(`holdNextWrite`) | 진행 중 중복 탭 무시 분기를 지나가게 한다(2/3 K11 과 같다) |
| Q15 | `UITestTripRepository` 일정은 여행마다 같은 3일이고 1일차에 고정 후보 둘이 있다. 고정 후보의 `scheduledDays` 를 `[1]` 로 맞췄다. 확정·확정 취소는 바뀐 단계를 돌려주지만 상태는 두지 않는다 | 후보 선택 시트의 "이 날 일정에 있어요" 를 UI 에서 볼 수 있게 한다. 스텁은 상태를 두지 않는다는 기존 원칙 |
| Q16 | 후보 선택 시트는 일정을 읽어 그날 날짜를 제목에 붙인다("첫째 날 12.27 일정"). 일정에 그날이 없으면 날짜 없이 "첫째 날 일정" 이다. 제목은 DAY 번호로만 정한다 | R1-1(a). 계획 S5 "그날 제목·날짜". 일정 읽기가 화면에 더하는 값이 있어야 실패할 곳을 하나 늘릴 이유가 있다 |
| Q17 | 확정된 여행에 참여하면 일정을 읽기 전에 화면을 빈 일정의 `.joinedConfirmed` 로 바꾸고 `isJoining` 을 끈 뒤 일정을 채운다. `TripCompanionScheduleView` 는 날 목록이 바뀌면 선택을 첫날로 맞춘다(`TripDetailView` 와 같다) | R1-7. 참여는 이미 끝났다. 일정 읽기가 길어져도 "참여하기" 가 진행 중으로 보이지 않게 한다 |
| Q18 | `StubScheduleRepository` 는 일정 읽기 하나도 붙잡을 수 있다(`holdNextFetch`·`releaseHeldFetches`) | Q17 의 중간 상태(빈 일정·참여 중 아님)를 테스트로 고정한다 |
| Q19 | 화면만 쓰는 새 값은 `internal` 이다(`TripEditViewModel.removedDays`, `TripConfirmViewModel.isScheduleEmpty`·`unrespondedCount`, 선택 시트 `dateText`, 완료 `canRetry`). `TripEditViewModel.schedule` 은 `private` 다. `TripScheduleLoadState` 는 `public state` 의 타입이라 `public` 으로 둔다 | R1-6. 모듈 밖에서 쓰는 곳이 없다. `state` 는 기존 VM 관례(`public private(set)`)를 따른다 |
| Q20 | 후보가 0개면 선택 시트에 "후보 탭에서 먼저 장소를 추가해 주세요." 를 보인다 | R1-4. 시안에 없는 빈 상태라 임시 문구다. 디자인 확인이 필요하다 |
| Q21 | 후보 선택 시트는 후보 읽기만 성공하면 목록을 그린다. 일정 읽기가 실패하면 날짜(`dateText`)만 빼고 "첫째 날 일정" 으로 보인다 | Q16 보완. 일정은 날짜 표시에만 쓰여 그 실패로 장소 넣기를 막을 이유가 없다(R1-1 의 원래 지적) |

## 알려진 위험

- **위 가정**(시작일 이동 시 DAY 처리). 서버 확인 전이다.
- **상세는 읽기 네 개가 모두 성공해야 그린다**(2/3 C7 + S4). 2/3 기록의 R1-8 이 "일정을 더할 때 현황만 실패를 허용할지 다시 볼 것" 을
  남겼다. 이번에는 계획 S4 대로 정책을 바꾸지 않았다. 바꾸려면 `TripDetailViewModel.fetch()` 한 곳에서 고친다.
- 반응 묶음(`group`) 닫힌 enum 위험은 2/3 기록 그대로다. 확정 확인 시트도 반응 현황을 읽으므로 같은 영향(시트 읽기 실패)을 받는다.
- 일정 순서 바꾸기·빼기가 없어 잘못 넣은 장소를 고칠 수 없다(계획 범위 밖, 사용자 결정).
- `AppContainer.init` 51줄 `function_body_length` 경고는 그대로다(늘리지 않았다).
- 새 문구를 `Localizable.xcstrings` 에 넣지 않았다(1/3·2/3 과 같다).
- 후보 선택 시트의 빈 상태 문구(Q20)는 디자인 확인 전이다.

## 라운드 이력

### R1 — 스냅샷 `b12f1736b874e7a3beb71ef64dc2582cc1151735`

| 지적 | 처리 | 한 줄 |
|---|---|---|
| R1-1 | 반영 | (a) 를 골랐다. 시트 제목에 그날 날짜를 붙이고(Q16), 동어반복 테스트를 `dateText` 단언(있는 날·없는 날)으로 바꿨다 |
| R1-2 | 반영 | `addScheduleItems_dayOverflowsInt32_throwsInvalidDayWithoutRequest` 추가. 요청이 나가지 않음도 단언한다 |
| R1-3 | 반영(사용자 요청) | `selectedIDs` 를 거르는 줄을 지웠다. `load()` 시점에 고른 값이 늘 비어 있다 |
| R1-4 | 반영(사용자 요청) | 빈 상태 임시 문구(Q20). 디자인 확인은 남았다 |
| R1-5 | 반영(사용자 요청) | `TripConfirmedViewModel.canRetry` 로 옮기고 성공·없는 여행·일시 실패를 테스트한다 |
| R1-6 | 반영(사용자 요청) | 접근 수준을 좁혔다(Q19) |
| R1-7 | 반영(사용자 요청) | 화면을 먼저 바꾸고 일정을 채운다(Q17·Q18). 선택이 빈 채 남는 회귀를 UI 테스트가 잡아 동행자 일정 화면에 선택 맞추기를 더했다. 테스트 파일이 길어져(type_body_length) 확정 참여 테스트를 `TripInvitationViewModelConfirmedJoinTests` 로 옮겼다 |

### R2 — 스냅샷 `c18b8b97272fc4f266ad39258a229b076b369529`

| 지적 | 처리 | 한 줄 |
|---|---|---|
| R2-1 | 반영(사용자 요청) | 선택 시트 VM 문서 주석을 Q16 에 맞췄다(일정에서는 날짜만, 제목은 DAY 번호) |
| R2-2 | 반영(사용자 요청) | `load_후보없음_loaded이고목록비어있음` 추가. 빈 상태 문구(Q20)는 여전히 디자인 확인 전이다 |
| (PR 후) | 반영(사용자 요청) | R1-1 의 원래 지적(일정 읽기만 실패해도 시트 전체가 실패)이 (a) 뒤에도 남아 있어 고쳤다(Q21). `load_일정읽기실패_failed` 를 `load_일정읽기실패_날짜없이목록을그린다` 로 바꾸고 `load_후보읽기실패_failed` 를 더했다 |
