# claude/trip-candidates-3f47cb 결정 기록

계획 문서: `docs/plans/2026-12-14-trip-candidates.md`(3부작 2/3). 계획의 "결정 사항"(C1~C13)은 아래에서 바꾸거나
구체화한 것을 빼고 그대로 유효하다. 아래는 구현·리뷰 반영 중에 더하거나 구체화한 결정이다. 계획과 번호가 겹치지 않도록 `K` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| K1 | 동행자 반응 화면 ViewModel 은 `init(tripID:tripRepository:candidateRepository:)` 다. 처음 읽을 때 여행(이름)과 후보를 함께 읽는다 | 계획 C10 은 `candidateRepository` 만 받았지만 카드 위에 여행 이름을 보여 줘야 한다. 시안 유지 |
| K2 | 후보 추가 시트·장소 제안 화면은 `init(viewModel:)` 만 받는다. 성공 뒤 이동은 `onAdded`(App 이 `router.dismiss()`/`router.pop()` 으로 묶음)가 한다 | 계획 5단계는 `init(viewModel:router:)` 였지만 라우터를 쓸 곳이 없다. `TripEditView` 와 같은 모양 |
| K3 | `Data` 의 실패 code 모음은 `TripErrorCode`(internal)다. 후보 extension 이 함께 쓴다 | `RemoteAuthRepository` 의 `ErrorCode` 와 이름이 겹쳤다 |
| K4 | `TripReactionCategory` 를 public 으로 올렸다 | public `TripCandidate.reactionGroup`(C3)의 타입이다 |
| K5 | 반응 완료 통계(`TripReactionTally`)는 `init(reactions:status: ReactionStatus?)` 다. 현황을 읽기 전·실패면 멤버 응답 칸을 "–" 로 둔다 | 현황 실패를 알림으로 띄울 만큼 중요한 값이 아니다. 나머지 숫자와 동작은 그대로 쓸 수 있다 |
| K6 | 상세 칩 선택을 다시 맞출 때(후보 목록 변경·롤백 카운터 증가) 저장 중인 후보(`reactingCandidateIDs`)는 화면 값을 둔다 | 다른 후보의 저장 성공으로 다시 읽은 값으로 덮으면 저장 중인 칩이 꺼졌다 켜진다. 실패한 후보는 catch 에서 저장 중 목록에서 먼저 빠지므로 그대로 되돌아간다 (R1-1) |
| K7 | 후보 추가 시트는 보내는 중에 쓸어 내려 닫을 수 없다(`interactiveDismissDisabled`) | 늦게 온 성공(`onAdded` = `router.dismiss()`)이 그때 떠 있는 다른 시트를 닫는다. 제안 화면(뒤로 가기 숨김)·삭제 시트와 같은 처리 (R1-2) |
| K8 | 같은 이름 확인 폼은 기존 후보 읽기가 끝나기 전(`hasLoaded == false`)에는 제출할 수 없다. 읽기 실패는 끝난 것으로 보고 확인 없이 더한다 | C8 의 "못 읽었으면" 은 "아직 읽는 중" 과 다르다. 읽는 중 제출이 확인을 건너뛰지 않게 한다 (R1-4) |
| K9 | 후보 삭제의 404 `CANDIDATE_NOT_FOUND` 는 Remote 가 성공으로 보고 `.candidatesChanged` 를 보낸다. 반응·반응 취소의 같은 code 는 계속 `.candidateNotFound` 다 | 이미 지워졌으면 바라던 결과다. 알림이 가야 옛 목록을 든 상세가 지워진 후보를 걷어 낸다 (R1-5) |
| K10 | 후보 404 code 분기(`notFoundError`)는 `TRIP_NOT_FOUND` 를 명시적으로 `.notFound` 로 둔다. 모르는 code 도 `.notFound` 다 | 선언만 있고 쓰이지 않던 상수를 분기에 드러냈다 (R1-6) |
| K11 | `StubCandidateRepository` 는 반응(`holdNextReaction`)과 추가(`holdNextAdd`)를 붙잡을 수 있다 | 진행 중 중복 탭 무시 분기를 스텁이 곧바로 끝나면 지나가지 않는다 (R1-7) |
| K12 | 상세 칩 탭은 동기 `startReaction(candidateID:reaction:)` 을 부른다. 저장 중 표시(`reactingCandidateIDs`)를 곧바로 올리고 저장만 Task 에서 한다. async `react` 는 같은 저장 경로를 직접 기다리는 입구로 남긴다. `startReaction` 은 만든 Task 를, 무시했으면 `nil` 을 돌려준다(`@discardableResult`, 테스트가 저장 끝을 기다린다) | 표시를 Task 안에서 올리면 칩이 바뀐 뒤 Task 가 돌기 전에 끝난 다시 읽기가 K6 의 보호를 받지 못해 칩이 깜빡인다 (R2-1, R3-1) |
| K13 | 후보 추가·장소 제안의 제출 버튼은 기존 후보를 읽는 동안(`!hasLoaded`) 문구를 `opacity(0)` 로 가리고 그 자리에 `onAccent` 색 진행 표시를 겹치며, VoiceOver 값으로 "진행 중" 을 읽힌다(`AsyncButton` `.replacesLabel` 과 같은 모양). 두 화면이 `TripCandidateSubmitButton`(internal)을 함께 쓰고, 문구는 `DesignSystemStrings` 가 internal 이라 Trip 모듈에 따로 둔다 | K8 로 막힌 버튼이 이유 없이 눌리지 않는 것처럼 보이지 않게 한다 (R2-2, R3-2, R4-1~3) |

## 알려진 위험

- **반응 묶음 `group` 의 생성 enum 이 닫혀 있다.** 서버가 `[변경 가능]` 으로 표시한 값이라 새 값(예: 새 묶음)이 오면
  `ReactionStatusResponse` 디코딩이 실패하고, 상세는 세 읽기가 모두 성공해야 그리므로(C7) **상세 전체가 `.unavailable`** 이 된다.
  `myReaction`·반응 `type` 도 같은 구조다. 명세가 바뀌면 `openapi-patch.jq` 로 재생성하고
  `Components.Schemas.ReactionStatusResponse+Domain.swift` 의 닫힌 switch 를 함께 고친다. 3/3 이 상세 읽기에 일정을 더할 때
  현황만 실패를 허용할지 다시 볼 것 (R1-8, 계획 위험 요소).
- `AppContainer.init` 이 51줄로 SwiftLint `function_body_length`(50) 경고 하나가 남는다. 후보 저장소 대입이 한 줄에 들어가지 않는다.
- 새 문구를 `Localizable.xcstrings` 에 넣지 않았다(1/3 과 같다).

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `e31e57dedf8a526dc69e5fedcd74e89c21b8a387`
- 사용자 결정: Should fix 와 Consider 를 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | `resyncReactions()` 로 저장 중 후보의 칩을 유지 (K6). 뷰 안의 동작이라 유닛 테스트는 없다 |
| R1-2 | 반영 | 추가 시트 `interactiveDismissDisabled(state == .submitting)` (K7) |
| R1-3 | 반영 | `load_이미읽음_진행을두고다시읽지않음`, `load_후보읽기실패_nil이고삭제할수있음` 추가 |
| R1-4 | 반영 | `hasLoaded` 전 제출 막음 (K8). `canSubmit_기존후보읽기전_제출불가`, `submit_기존후보읽기전_추가하지않음` 추가 |
| R1-5 | 반영 | 삭제 404 CANDIDATE_NOT_FOUND 를 Remote 에서 성공 처리 (K9). Data 테스트를 `deleteCandidate_candidateNotFound_succeedsAndSendsChange` 로 바꿈 |
| R1-6 | 반영 | `TRIP_NOT_FOUND` 를 분기에서 명시 (K10) |
| R1-7 | 반영 | 스텁 `holdNextAdd`, `confirmDuplicate_보내는중두번_한번만추가` 추가 (K11) |
| R1-8 | 반영 | "알려진 위험" 에 기록 |

### 2라운드

- 리뷰 기준 스냅샷: `1d498266166d7f29053972f1c2bc19330749c97f`
- 사용자 결정: Consider 를 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 동기 `startReaction` 으로 저장 중 표시를 먼저 올림 (K12). `startReaction_부르자마자_저장중으로표시`, `startReaction_같은후보진행중_두번째탭무시` 추가 |
| R2-2 | 반영 | 읽는 동안 제출 버튼에 `ProgressView` 를 겹침 (K13). 뷰 표시라 유닛 테스트는 없다 |

### 3라운드

- 리뷰 기준 스냅샷: `c2c470f1cedc9ee95b77f8553cf85cb1ea468c18`
- 사용자 결정: Consider 를 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | `startReaction` 이 Task 를 돌려줌 (K12). 두 테스트가 Task 끝을 기다리고, 두 번째 탭은 `nil` 인지 확인 |
| R3-2 | 반영 | 문구를 가리고 진행 표시를 그 자리에 (K13) |
| R3-3 | 반영 | `TripDetailView.resyncReactions` 주석의 함수 이름을 `saveReaction` 으로 |

### 4라운드

- 리뷰 기준 스냅샷: `cfec8df7a8821f0aecfbcc3ce1e52ee7d95adbfb`
- 사용자 결정: Consider 를 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R4-1 | 반영 | 진행 표시에 `.tint(theme.colors.onAccent)` (K13) |
| R4-2 | 반영 | 읽는 동안 `.accessibilityValue("진행 중")`. 문구는 Trip 모듈에 둠 (K13) |
| R4-3 | 반영 | 두 화면의 버튼을 `TripCandidateSubmitButton` 으로 묶음 (K13). 표시 전용 뷰라 유닛 테스트는 없다 |

### 5라운드

- 리뷰 기준 스냅샷: `036c6016e35aec6c4eb81185eb962cbf2d6861d6`
- 지적 없음.
