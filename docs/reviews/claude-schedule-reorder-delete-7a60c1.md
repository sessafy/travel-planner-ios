# claude/schedule-reorder-delete-7a60c1 결정 기록

계획 문서: `docs/plans/2026-12-15-schedule-reorder-delete.md`. 계획의 "결정 사항" 표(D1~D11)는 그대로 유효하다.
리뷰 지적 번호(`R<라운드>-<n>`)·계획의 위험 번호(R1~R8)와 헷갈리지 않도록, 구현·리뷰 반영 중 더한 결정은 `T` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| T1 | 순서 바꾸기 목록의 높이는 Coordinator 가 `contentSize` 를 관찰해 `@Binding` 으로 올리고 `TripScheduleList` 가 `.frame(height:)` 를 건다(계획 위험 R3 대응). 처음엔 최소 1pt | `sizeThatFits` 에서 `layoutIfNeeded()` 로 재면 SwiftUI 레이아웃 도중 셀 안 SwiftUI 행이 다시 그려져 AttributeGraph precondition 으로 앱이 죽었다(시뮬레이터에서 놓는 순간 재현). 크기가 0 이면 컬렉션 뷰가 배치를 건너뛰어 높이를 알리지 못한다 |
| T2 | VoiceOver 동작(D10)은 `UIAccessibilityCustomAction` 대신 셀 안 SwiftUI 행의 `.accessibilityActions` 로 단다 | 행이 `.accessibilityElement(children: .combine)` 이라 접근성 요소는 셀이 아니라 호스팅된 SwiftUI 행이다. 셀에 달면 VoiceOver 가 못 볼 수 있다. 동작 세 가지와 첫/마지막 행 제외는 D10 그대로 (R1-9) |
| T3 | `PreviewTripRepository` 의 순서 바꾸기·빼기는 계획(성공)과 달리 `.unavailable` 을 던진다 | 이 파일은 "지역만 주고 나머지는 모두 실패" 가 원칙이고, 순서대로 돌려줄 일정 데이터도 없다 (R1-9) |
| T4 | 빼기의 404 `SCHEDULE_ITEM_NOT_FOUND` 도 `.scheduleChanged` 를 보낸다(다른 실패는 보내지 않는다) | 서버에 이미 없는 항목이다. 알리지 않으면 상세가 옛 일정을 들고 있어 같은 빼기가 되풀이된다 (R1-2) |
| T5 | 끄는 중 판정은 셀의 `configurationUpdateHandler` 로 본 `state.isReordering` 을 주로 쓰고, `hasActiveDrag`·`hasUncommittedUpdates` 는 보조로 둔다 | 손잡이 끌기는 드래그 앤 드롭 세션이 아니라서 두 속성만으로는 끄는 중을 모를 수 있다 (R1-1) |
| T6 | 스냅샷 판단은 순수 타입 `TripScheduleReorderUpdate`(입력을 받을 때 `onInput`, 놓은 뒤 `AfterDrop.decide`)로 빼서 단위 테스트한다 | UIKit 호출과 섞이면 미루기·애니메이션·튐 방지를 고정할 수 없다. 계획 5단계가 선택 사항으로 둔 "순수 함수로 빼기" 와 같은 취지다 (R1-10) |
| T7 | 놓은 뒤: 미룬 입력이 없으면 번호만 다시 매긴다. 미룬 입력이 항목 집합이 다르면 최신 입력으로 맞춘다. 집합은 같고 방금 바깥에 알린 순서면 번호만 다시 매긴다(옛 입력으로 apply 하면 잠깐 옛 순서로 튄다). 셀 상태 변화가 `didReorder` 보다 먼저 와 순서는 바뀌었는데 알린 순서가 없으면 `didReorder` 를 기다린다 | `didReorder` 와 셀 상태 변화의 순서가 정해져 있지 않다. 같은 자리에 놓으면 `didReorder` 가 오지 않아 셀 상태 변화가 미룬 입력을 흘려야 한다 (R1-1, R1-5) |
| T8 | 항목 일부만 늘거나 줄 때만 애니메이션한다. 겹침이 없으면(날짜 탭 전환, 처음 그림) 갈아 끼운다 | 날을 바꿀 때마다 지우고 들어오는 애니메이션과 높이 변화가 보였다 (R1-6) |
| T9 | `TripScheduleReorderList` 는 편집할 수 있을 때만 쓴다. `isEditable` 입력을 두지 않는다 | 읽기 전용 일정은 `TripScheduleList` 가 기존 SwiftUI 스택으로 그린다(계획 6단계). 쓰이지 않는 분기를 남기지 않는다 (R1-7) |
| T10 | 순서 저장이 진행 중이면 VoiceOver "위로/아래로 옮기기" 를 숨긴다("일정에서 빼기" 는 남긴다) | 진행 중에는 ViewModel 이 받지 않아(D8) 눌러도 반응이 없다. 잠김이 바뀌면 `update` 가 모든 셀을 다시 구성해 되돌아온다 (R1-8) |
| T11 | 놓은 뒤 순서 알림을 기다리는 동안(`.waitForReport`)도 끄는 중으로 쳐서 새 입력을 미룬다. 놓은 뒤 처리 자체는 손·컬렉션 뷰 상태(`isDragging`)만 보고 막는다. 끌기를 시작할 때 지난 끌기의 시작·알린 순서와 기다림 표시를 지운다 | 기다리는 틈에 들어온 입력은 옛 순서라 apply 하면 튄다. 기다림까지 막으면 `didReorder` 뒤 처리도 영영 막힌다. 앞선 값이 지워지지 못했을 때 다음 끌기 판단에 섞이지 않게 한다 (R2-2, R2-3) |
| T12 | 빼기가 `.scheduleItemNotFound` 로 실패하면 D11 알림을 보이고, 알림을 닫을 때 팝업도 닫는다(`dismissFailure()` 가 `onRemoved` 를 부른다). 다른 실패는 팝업을 남긴다 | 이미 빠진 항목이라 "삭제" 를 다시 눌러도 같은 404 다. 상세는 T4 의 알림으로 다시 읽는다 (R2-5) |
| T13 | `didReorder` 가 오면 그 자리에서 기다림 표시(`isAwaitingReport`)를 푼다. 기다림 여부는 `AfterDrop.defersNextInput` 이 정한다 | 뒤따르는 `finishReorder` 가 컬렉션 뷰 상태(`hasUncommittedUpdates`)로 막히면 기다림을 풀 곳이 없어 다음 끌기 전까지 모든 입력이 미뤄진다. 알림이 온 뒤의 입력은 새 순서라 미룰 까닭이 없다. 판단을 순수 타입에 두어 테스트로 고정한다(T6) (R3-1, R3-2) |
| T14 | 놓은 뒤 처리가 컬렉션 뷰 커밋(`hasUncommittedUpdates`·`hasActiveDrag`)에 막히면 다음 차례에 다시 시도한다. 최대 3번(`Reorder.finishRetryLimit`)이고, 손으로 다시 잡았으면 시도하지 않는다 | 막힌 채 끝나면 미룬 입력과 번호 다시 매기기가 다음 입력까지 밀려 끈 행이 옛 번호를 달 수 있다. 다시 잡은 끌기는 그 놓기가 다시 부른다. 횟수를 두어 끝없이 돌지 않게 한다 (R4-1) |
| T15 | T14 의 재시도는 150ms 간격(`Reorder.finishRetryIntervalMilliseconds`)을 둔다. 다시 시도할지는 순수 함수 `AfterDrop.retriesAfterBlock(isHandleHeld:retriesLeft:)` 가 정한다. Coordinator 가 사라졌으면(`[weak self]`) 다시 시도하지 않는다 | 간격 없이 다음 차례로만 넘기면 놓기 애니메이션(약 0.25초) 동안 세 번이 몇 ms 안에 소진될 수 있다. 3×150ms 로 애니메이션보다 길게 덮는다. 판단은 T6 취지로 테스트에 고정한다 (R5-1, R5-2) |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `de18f097be4d17500602fcaadd0490a3337fa2c1`
- 사용자 요청("전부 수정해줘")으로 Consider 까지 모두 반영했다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | 셀 `configurationUpdateHandler` 의 `isReordering` 으로 끄는 중을 추적하고, 손을 놓으면 미룬 입력을 처리 (T5, T7) |
| R1-2 | 반영 | 404 `SCHEDULE_ITEM_NOT_FOUND` 면 `.scheduleChanged` 를 보낸다. 알림 없음 테스트는 403 으로 바꾸고 `removeScheduleItem_itemNotFound_sendsChange` 추가 (T4) |
| R1-3 | 반영 | `reorderScheduleItems_dayOverflowsInt32_throwsInvalidDayWithoutRequest`, `reorderScheduleItems_transportFailure_reportsAndThrowsUnavailable` 추가. 파일 길이(`file_length`) 때문에 순서·빼기 테스트를 `RemoteTripRepositoryScheduleEditTests.swift` 로 옮겼다 |
| R1-4 | 반영 | `startReorder_실패_그사이항목이바뀌었으면되돌리지않는다` 추가 |
| R1-5 | 반영 | 미룬 입력이 있어도 방금 알린 순서면 번호만 다시 매긴다 (T7) |
| R1-6 | 반영 | 겹침이 없으면 애니메이션하지 않는다 (T8) |
| R1-7 | 반영 | `isEditable` 입력과 분기를 지웠다 (T9) |
| R1-8 | 반영 | 잠긴 동안 옮기기 동작을 숨긴다 (T10) |
| R1-9 | 반영 | Preview·접근성 차이를 기록 (T2, T3) |
| R1-10 | 반영 | `TripScheduleReorderUpdate` + `TripScheduleReorderUpdateTests` (T6) |
| R1-11 | 반영 | 마지막 행 아래로, 그날에 없는 항목, 없는 날 테스트 추가 |

### 2라운드

- 리뷰 기준 스냅샷: `2ae104a2f3348f168d18bf58dc33a3143a8cf7c5`
- 사용자 요청("전부 수정해줘")으로 Consider 까지 모두 반영했다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | `removeScheduleItem_tripNotFound_sendsNoChange` 추가. 404 안의 분기 거짓 쪽을 고정한다 (T4) |
| R2-2 | 반영 | 끌기 시작 때 시작·알린 순서와 기다림 표시를 초기화 (T11) |
| R2-3 | 반영 | `isAwaitingReport` 동안 새 입력을 미룬다. 놓은 뒤 처리는 `isDragging` 으로만 막는다 (T11) |
| R2-4 | 반영 | `afterDrop_미룬입력이놓인순서와같음_번호만다시매긴다`, `afterDrop_시작순서를모름_알림을기다리지않는다` 추가 |
| R2-5 | 반영 | 이미 빠진 항목이면 알림을 닫을 때 팝업도 닫는다. D11 문구는 그대로 (T12) |

### 3라운드

- 리뷰 기준 스냅샷: `0dd23af3af747e610d2639a5327eefff2e6dec72`
- 사용자 요청("전부 수정해줘")으로 Consider 까지 모두 반영했다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | `didReorder` 에서 `isAwaitingReport` 를 푼다 (T13) |
| R3-2 | 반영 | `AfterDrop.defersNextInput` 으로 옮기고 `defersNextInput_*` 테스트 추가 (T13) |

### 4라운드

- 리뷰 기준 스냅샷: `5ea74056d91635738ba5cc3ecfa277ae81fef1a3`
- 사용자 요청("수정해줘")으로 Consider 를 반영했다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R4-1 | 반영 | `finishReorder(retriesLeft:)` 로 막혔을 때 최대 3번 다시 시도 (T14). UIKit 시점이라 단위 테스트는 없고, 시뮬레이터에서 연달아 끌기·날짜 전환을 확인했다 |

### 5라운드

- 리뷰 기준 스냅샷: `3443f11de4f68d6f8811bf6c80a15dfddfe6a4e3`
- 사용자 요청("전부 수정해줘")으로 Consider 까지 모두 반영했다.
- 구조체 본문 길이(`type_body_length`) 때문에 `Coordinator` 와 상수를 같은 파일의 `extension TripScheduleReorderList` 로 옮겼다(동작 변화 없음).

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R5-1 | 반영 | 재시도 사이에 150ms 간격. 최대 횟수와 다시 잡으면 시도 안 함은 T14 그대로 (T15) |
| R5-2 | 반영 | `retriesAfterBlock` 으로 판단을 빼고 `retriesAfterBlock_*` 테스트 3개 추가 (T15) |

### 6라운드

- 리뷰 기준 스냅샷: `f5ee858b78216aad438394f7cd464619433b05dc`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R6-1 | 반영 | 재시도 Task 는 저장하지 않아 취소되지 않는다. `catch` 주석과 T15 를 "화면이 사라지면 `[weak self]` 가 막는다" 로 바로잡았다(동작 변화 없음) |
