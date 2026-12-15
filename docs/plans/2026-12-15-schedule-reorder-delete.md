# 일정 순서 바꾸기·일정에서 빼기 (schedule-reorder-delete)

> 선행 계획 `2026-12-14-trip-schedule.md`가 범위 밖으로 남긴 두 기능이다. 그 계획은 병합돼 있다.
> 동작 방식은 사용자가 정했다(2026-12-15). 오른쪽 손잡이를 잡고 끌어 순서를 바꾼다. 스와이프하면 휴지통이 나오고,
> 그 버튼을 누르거나 끝까지 스와이프하면 확인 팝업을 띄우며, 확인하면 뺀다.

## 목표

- 계획자가 확정 전 여행의 일정 탭에서 장소 행 **오른쪽 손잡이를 잡고 끌 때만** 그날 순서가 바뀐다. 행의 다른 곳을 길게 눌러도 끌리지 않는다.
- 놓는 즉시 새 순서와 번호(1, 2, 3…)·연결선이 보이고, `PUT /trips/{tripId}/schedule/days/{day}/order`가 그날 항목 ID 전체를 새 순서로 보낸다.
  실패하면 "요청을 처리하지 못했어요" 알림을 띄우고 이전 순서로 되돌린 뒤 다시 읽는다.
- 행을 왼쪽으로 스와이프하면 빨간 휴지통 버튼이 나온다. 버튼을 누르거나 끝까지 스와이프하면 **행은 그대로 남고** 스와이프가 닫히며 가운데 확인 팝업이 뜬다.
  팝업에서 "삭제"를 누르면 `DELETE /trips/{tripId}/schedule/items/{scheduleItemId}` 후 팝업이 닫히고 상세가 다시 읽어 그 행이 빠진다. "취소"면 아무것도 바뀌지 않는다.
- 동행자, 또는 확정된 여행에서는 손잡이가 없고 스와이프도 되지 않는다(지금과 같은 읽기 전용).
- VoiceOver 사용자도 행의 사용자 지정 동작으로 위로/아래로 옮기기와 일정에서 빼기를 할 수 있다.
- `./.claude/scripts/xcbuild.sh test`가 통과한다(UI 테스트 포함).

## 범위 밖

- 날짜 사이 이동(다른 DAY로 끌기). 서버 API가 그날 안의 순서만 받는다.
- 여러 항목 한꺼번에 빼기, 실행 취소(undo).
- 후보 탭·반응 탭의 레이아웃. 상세 `ScrollView` 구조는 그대로 둔다.
- 하루 일정이 화면보다 길 때 끄는 중 바깥 화면 자동 스크롤(위험 요소 R2 참고).
- 생성 코드(`*.generated.swift`)·`openapi-patch.jq` 수정. 필요한 operation은 이미 생성돼 있다.

## 전제

구현 세션은 이 문서만 읽는다.

### 환경
- iOS 17.0(`Tuist/ProjectDescriptionHelpers/AppConstants.swift:23`) / Swift 6 / typed throws(`throws(TripError)`).
- 새 SPM 의존성·권한 키 없음. 시스템 프레임워크(UIKit, SwiftUI)만 쓴다. Trip 피처는 이미 UIKit을 import한다(`Modules/Features/Trip/Sources/SystemPasteboard.swift:6`).

### 서버 명세(`Modules/Core/Networking/OpenAPI/server-openapi.json:2147`, `:2206`)

| 경로 | 생성 메서드(`Operations.*`) | 성공 | 실패 출력 case |
|---|---|---|---|
| `PUT /trips/{tripId}/schedule/days/{day}/order` | `reorderScheduleItems(path: .init(tripId:day:), body: .json(.init(scheduleItemIds:)))` (`ReorderScheduleItems`) | `.ok` → `ScheduleDayResponse`(바뀐 그날) | `.unauthorized`, `.badRequest`, `.forbidden`, `.notFound`, `.conflict`, `.undocumented` |
| `DELETE /trips/{tripId}/schedule/items/{scheduleItemId}` | `removeScheduleItem(path: .init(tripId:scheduleItemId:))` (`RemoveScheduleItem`) | `.noContent`(204) | `.unauthorized`, `.forbidden`, `.notFound`, `.conflict`, `.undocumented` |

- 정확한 라벨은 `Modules/Core/Networking/Sources/Generated/Types+Operations.generated.swift:7816`(Reorder), `:8226`(Remove)에서 확인한다. `day`는 `Int32`, ID는 `Int64`. 이름은 `openapi-patch.jq:118-119`가 정한다.
- 순서 바꾸기: 계획자만. 그날 항목 ID **전체**를 새 순서로 보낸다(`scheduleItemIds`, minItems 1). 서버가 가진 그날 항목과 하나라도 다르면(빠짐, 추가, 다른 날 것) 거절한다. 앱은 일정을 다시 읽으면 된다.
  - 실패 code: 400 `INVALID_SCHEDULE_DAY`, 400 `SCHEDULE_ORDER_MISMATCH`, 403 `NOT_TRIP_PLANNER`/`NOT_TRIP_MEMBER`, 409 `TRIP_CONFIRMED`, 404 `TRIP_NOT_FOUND`.
- 빼기: 계획자만. 일정에서만 빠지고 후보는 남는다. 뒤 순서가 당겨진다.
  - 실패 code: 403 `NOT_TRIP_PLANNER`/`NOT_TRIP_MEMBER`, 409 `TRIP_CONFIRMED`, 404 `SCHEDULE_ITEM_NOT_FOUND`/`TRIP_NOT_FOUND`.

### 지금 코드(변경 지점)
- 일정 탭: `Modules/Features/Trip/Sources/TripDetailView.swift:208`의 `ScrollView > VStack` 안, `:314-331`의 `case .schedule`이 `TripScheduleList`를 그린다. 편집 가능 조건은 `isEditable: !isConfirmed && state.isPlanner`(`:325`). 상세 전체에 `.refreshable`(`:222`).
- `Modules/Features/Trip/Sources/TripScheduleList.swift:41-50`: 고른 날의 `places`를 `ForEach(Array(places.enumerated()), id: \.element.id)` + `VStack(spacing: 0)`으로 그린다. `List`도 `LazyVStack`도 아니다. 콜백은 `onAddPlace`뿐.
- `Modules/Features/Trip/Sources/TripScheduleRow.swift:49-55`: `showsHandle`이면 `Image(.dragHandle)`(SF Symbol `equal`, `Core/DesignSystem/Sources/Views/AppIcon.swift:40`)를 그린다. 모양만 있고 동작이 없으며 `accessibilityHidden`. 행 전체가 `accessibilityElement(children: .combine)`. 번호(`number`)와 연결선(`showsConnector`)은 행 위치에 따라 바깥에서 넘긴다. 연결선 높이는 고정값 `connectorHeight 29`.
- `TripSchedulePlace.id`는 `ScheduleItemID`다(후보 id가 아님. 같은 후보가 한 날에 두 번 들어가도 구분된다). `TripScheduleDay.id`는 DAY 번호(1부터). 둘 다 `let`.
- `TripDetailViewState`(`Modules/Features/Trip/Sources/TripDetailViewState.swift:13`)의 필드는 모두 `let`(`scheduleDays` `:54`). 상태는 `TripDetailLoadState.loaded(viewState, isRefreshing:)`.
- `Modules/Core/Domain/Sources/ScheduleRepository.swift:11-21`: `fetchSchedule`, `addScheduleItems`, `confirmTrip`, `cancelConfirmation`만 있다. `:11`의 주석("일정 순서 바꾸기·항목 빼기는 아직 화면이 없어 두지 않는다")은 이번에 지운다.
- `ScheduleRepository` 구현체는 **4곳**이다. 프로토콜에 메서드를 더하면 모두 고쳐야 컴파일된다.
  - `Modules/Core/Data/Sources/RemoteTripRepository+Schedule.swift`
  - `Modules/Core/Domain/Testing/Sources/StubScheduleRepository.swift` (actor, `Call` 기록, `holdNextWrite()`/`releaseHeldWrites()`, `waitForCalls(count:)`)
  - `Modules/Features/Trip/Sources/PreviewTripRepository.swift:80-`
  - `App/Sources/DI/UITestTripRepository.swift:193-`
- Data의 에러 매핑: `RemoteTripRepository+Schedule.swift:140` `scheduleBadRequestError(code:)`(400), `RemoteTripRepository.swift:264` `notFoundError(code:)`(404), `:276` `conflictError(code:)`(409), `forbiddenError(code:)`(403). code 상수는 `RemoteTripRepository.swift:~300`의 `TripErrorCode`. 성공한 쓰기 뒤 `await hub.send(.scheduleChanged(tripID))`(`+Schedule.swift:75`).
- `TripError`(`Modules/Core/Domain/Sources/TripError.swift`)는 `Equatable` enum이다. case를 더하면 exhaustive switch인 `Modules/Features/Trip/Sources/TripError+Message.swift:11`에 문구를 더해야 한다.
- `TripDetailViewModel`(`Modules/Features/Trip/Sources/TripDetailViewModel.swift`): `@MainActor @Observable`. `failure: TripError?`를 상세 `.alert`(`TripDetailView.swift:63`)가 보인다. `observeChanges()`는 `.scheduleChanged(id)`가 오면 `reload(showsFailure: false)`. `reload`는 `LatestRequestGate`로 최신 요청만 반영한다. 반응 저장의 "먼저 반영 → 실패 시 `failure` + 되돌림 + `reload`" 패턴이 `saveReaction`(`~:139-153`)과 `startReaction`(Task를 돌려줘 테스트가 기다림)이다. 이것을 기준으로 삼는다.
- 삭제 확인 팝업 패턴(기준 코드): `TripCandidateDeletePopup.swift` + `TripCandidateDeleteViewModel.swift`.
  - `AppConfirmPopupLayout(title:message:) { … } actions: { 취소 .appMuted / 삭제 .appDestructive }`
  - `.disabled(isDeleting)`, 실패는 팝업 안의 `.alert("요청을 처리하지 못했어요", presenting: failure)`, `.popupDismissDisabled(isDeleting)`
  - 제목 조사는 `KoreanParticle.object(for:)`. 성공하면 생성자로 받은 `onDeleted`(App이 `router.dismiss()`)를 부른다.
- 라우트: `Modules/Features/Trip/Interface/Sources/TripRoute.swift:33-`("상세에서 띄우는 화면", 딥링크 대상 아님). 띄우기는 `router.present(TripRoute…, style: .popup)`.
  `TripRoute`를 exhaustive switch하는 곳은 다음과 같다. 새 case를 더하면 모두 고친다. 구현 중 `grep`으로 빠진 곳을 확인한다.
  - `App/Sources/DI/AppContainer+Trip.swift`: `makeView`, `makeCandidateView`, `makeScheduleView`의 `EmptyView` 나열
  - `Modules/Features/Trip/Demo/Sources/TripDemoApp.swift:110-`
  - `Modules/Features/Trip/Interface/Sources/TripRoute+PathComponents.swift`
  - `App/Sources/Navigation/*`

### 쓰기로 한 API(모두 iOS 17에서 폴백 불필요)

| API | 도입 | 용도 |
|---|---|---|
| `UICollectionView` + `UICollectionViewCompositionalLayout.list(using:)` / `UICollectionLayoutListConfiguration(appearance: .plain)` | iOS 14 | 일정 영역만 UIKit 목록으로 |
| `UICollectionViewDiffableDataSource<Int, ScheduleItemID>` + `reorderingHandlers`(`canReorderItem`, `didReorder`) | iOS 14 | 손잡이로 옮긴 결과(`transaction.finalSnapshot.itemIdentifiers`)를 받는다 |
| `UICellAccessory.reorder(displayed: .always, options: .init(tintColor:))` | iOS 14 | 편집 모드 없이 늘 보이는 손잡이. 끌기는 이 손잡이에서만 시작된다 |
| `UICollectionLayoutListConfiguration.trailingSwipeActionsConfigurationProvider` + `UISwipeActionsConfiguration.performsFirstActionWithFullSwipe` | iOS 14 / 11 | 휴지통, 끝까지 스와이프 |
| `UIContextualAction(style: .normal, …)` + `backgroundColor`, 핸들러의 `completion(false)` | iOS 11 | 행을 지우지 않고 스와이프만 닫는다 |
| `UIHostingConfiguration { TripScheduleRow(...) }.margins(.all, 0)` | iOS 16 | 지금 SwiftUI 행을 셀에 그대로 쓴다 |
| `UIViewRepresentable.sizeThatFits(_:uiView:context:)` | iOS 16 | 바깥 `ScrollView` 안에서 내용 높이를 알린다 |
| `UIAccessibilityCustomAction(name:actionHandler:)` | iOS 13 | VoiceOver 위로/아래로/빼기 |

### 알려진 함정
- **`.destructive` 스타일을 쓰지 않는다.** `UIContextualAction(style: .destructive)`이나 SwiftUI `Button(role: .destructive)`는 확인 전에 행이 지워지는 애니메이션으로 이어질 수 있다(커뮤니티 보고). `.normal` + 빨간 `backgroundColor`를 쓰고, 핸들러에서는 팝업만 띄운 뒤 `completion(false)`로 스와이프를 닫는다. 데이터는 팝업의 "삭제" 성공 후 다시 읽기로만 바뀐다.
- **바깥 `ScrollView` 안의 컬렉션 뷰.** `isScrollEnabled = false`로 두고 `sizeThatFits`에서 `collectionViewLayout.collectionViewContentSize.height`를 돌려준다. 날을 바꾸거나 데이터가 바뀌면 높이를 다시 알려야 한다. `invalidateIntrinsicContentSize`나 SwiftUI 쪽 재계산이 필요한지는 구현 중 확인한다.
- **끄는 중에는 SwiftUI 상태로 스냅샷을 덮어쓰지 않는다.** 끄는 중에 다시 읽기가 끝나 `updateUIView`가 스냅샷을 apply하면 상호작용이 깨진다. `collectionView.hasActiveDrag`나 Coordinator 플래그로 끄는 중이면 apply를 미루고, 놓은 뒤 최신 값으로 apply한다.
- **번호와 연결선은 위치에 따라 바뀐다.** 놓은 뒤(그리고 데이터가 바뀔 때마다) `snapshot.reconfigureItems(_:)`(iOS 15)로 모든 셀을 다시 구성해 `number`/`showsConnector`를 맞춘다. 끄는 중에는 번호가 옛 값이어도 된다.
- **스와이프와 셀 탭.** 셀 선택은 쓰지 않는다. `collectionView.allowsSelection = false`로 하이라이트를 막는다.
- **바깥 `.refreshable`과 겹침.** 컬렉션 뷰가 스크롤하지 않으므로 세로 당김은 바깥 `ScrollView`로 간다. 가로 스와이프는 셀이 받는다. 실기기에서 확인한다.
- **같은 위치에 놓기.** `didReorder`가 원래 순서와 같은 결과로 불릴 수 있다. ViewModel이 순서가 같으면 요청을 보내지 않는다.

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| D1 | 목록 구현 | **일정 영역만 `UICollectionView` 브리지**(`UIViewRepresentable`). 상세의 나머지는 SwiftUI 그대로 | iOS 17 SwiftUI에서 손잡이로만 끄는 방법은 `List` 편집 모드뿐이다. 그런데 편집 모드에서는 스와이프 액션이 함께 동작하는지 불확실하다(UIKit 관례로는 편집 중 스와이프가 꺼진다). 컬렉션 뷰 리스트는 편집 모드 없이 늘 보이는 손잡이와 스와이프를 같이 쓸 수 있다. 상세 전체를 `List`로 바꾸면 다른 탭까지 손봐야 하고, 커스텀 제스처는 자동 스크롤·충돌·접근성을 다 만들어야 한다. iOS 27의 `reorderable()`/`swipeActionsContainer()`는 최소 버전 밖이다. 사용자 결정(2026-12-15) |
| D2 | 행 모양 | `UIHostingConfiguration`으로 기존 `TripScheduleRow`(`showsHandle: false`)를 넣고, 손잡이는 셀 accessory `.reorder`가 그린다 | 번호 원·점선 모양을 유지한다. 끌기 시작점은 시스템 손잡이여야 한다 |
| D3 | 손잡이 아이콘 | 시스템 reorder 아이콘(가로줄)을 `textTertiary` 색으로 쓴다 | `.reorder` accessory는 그림을 바꾸는 API가 없다. 지금 아이콘(`equal`)과 모양이 비슷하다. 시안과 크게 다르면 R1 대응을 따른다 |
| D4 | 삭제 확인 UI | **가운데 팝업**. 새 라우트 `TripRoute.removeScheduleItem(tripID:itemID:placeName:)` + `TripScheduleItemRemovePopup` + `TripScheduleItemRemoveViewModel`. `TripCandidateDeletePopup` 패턴을 그대로 따른다 | Trip의 다른 삭제 확인과 맞춘다. 사용자 결정(2026-12-15) |
| D5 | 팝업 제목에 쓸 이름 | 라우트에 `placeName: String`을 싣는다 | 일정 항목을 하나만 읽는 API가 없다. 이미 화면에 있는 이름을 넘기는 게 가장 단순하다. 딥링크 대상이 아니라 경로 문자열화가 필요 없다 |
| D6 | 순서 저장 | **먼저 반영, 실패 시 되돌림**. 놓으면 ViewModel이 상태의 그날 순서를 바꾸고 PUT. 실패하면 `failure` + 이전 상태로 되돌리고 `reload(showsFailure: false)` | 반응 저장(`saveReaction`)과 같은 패턴이다. 서버가 MISMATCH 때 다시 읽으라고 한다. 사용자 결정(2026-12-15) |
| D7 | 빼기 반영 | 낙관적 반영 없음. 팝업이 요청을 기다리고, 성공하면 `.scheduleChanged` 알림으로 상세가 다시 읽는다 | 확인 팝업이 이미 기다림을 보여 준다. 후보 삭제(C11)와 같다 |
| D8 | 순서 요청 겹침 | 순서 요청이 진행 중이면 `isReorderingSchedule = true`. 브리지는 이때 `canReorderItem`을 `false`로 돌려 다음 끌기를 막는다 | 두 PUT이 엇갈리면 MISMATCH나 되돌림 순서가 꼬인다 |
| D9 | 새 에러 | `TripError`에 `.scheduleOrderMismatch`(400 `SCHEDULE_ORDER_MISMATCH`), `.scheduleItemNotFound`(404 `SCHEDULE_ITEM_NOT_FOUND`)를 더한다 | `.invalidInput`/`.notFound`로 뭉치면 문구가 틀린다. `.notFound`는 "여행이 없다"는 뜻이다 |
| D10 | 접근성 | 셀에 `UIAccessibilityCustomAction` 3개를 단다. "위로 옮기기"(첫 행 제외), "아래로 옮기기"(마지막 행 제외), "일정에서 빼기". 옮기기는 끌기와 같은 ViewModel 경로를 쓴다 | 스와이프·끌기는 VoiceOver로 하기 어렵다 |
| D11 | 문구 | 아래 문구를 **임시**로 쓴다. Figma 시안이 오면 맞춘다(시안이 기준) | 저장소에 이 화면 시안이 없다 |

임시 문구(D11). 모두 `String(localized:bundle: .module)`로 쓴다.
- 팝업 제목: "\(name)\(을/를) 일정에서 뺄까요?" (이름을 못 받으면 "이 장소를 일정에서 뺄까요?")
- 팝업 본문: "후보에는 그대로 남아요."
- 버튼: "취소" / "삭제"
- 스와이프 버튼 접근성 이름: "일정에서 빼기"(휴지통 이미지 `trash`)
- 에러: `.scheduleOrderMismatch` → "일정이 바뀌어 다시 불러왔어요. 다시 옮겨 주세요.", `.scheduleItemNotFound` → "이미 일정에서 빠진 장소예요."

## 변경 계획

각 단계는 독립적으로 빌드가 통과해야 하고, 커밋 하나 분량이다.

### 1. Domain: 에러 case와 저장소 메서드
- 파일:
  - `Modules/Core/Domain/Sources/TripError.swift`
  - `Modules/Core/Domain/Sources/ScheduleRepository.swift`
  - `Modules/Features/Trip/Sources/TripError+Message.swift`
  - 구현체 4곳: `RemoteTripRepository+Schedule.swift`, `StubScheduleRepository.swift`, `PreviewTripRepository.swift`, `UITestTripRepository.swift`
- 변경:
  - `TripError`에 `.scheduleOrderMismatch`, `.scheduleItemNotFound`를 더하고(문서 주석 포함), `TripError+Message`에 D11 문구를 더한다.
  - `ScheduleRepository`에 두 메서드를 더하고, `:11`의 "아직 두지 않는다" 주석을 지운다.
    - `/// 그날 항목 전체를 새 순서로 보낸다. 바뀐 그날을 돌려준다. 성공하면 .scheduleChanged 가 온다.`
      `func reorderScheduleItems(tripID: TripID, day: Int, itemIDs: [ScheduleItemID]) async throws(TripError) -> ScheduleDay`
    - `/// 일정에서 뺀다(후보는 남는다). 성공하면 .scheduleChanged 가 온다.`
      `func removeScheduleItem(tripID: TripID, itemID: ScheduleItemID) async throws(TripError)`
  - Remote는 이 단계에서 실제 구현까지 한다(2단계로 미루면 빌드가 안 된다). 아래 2단계 내용을 함께 넣는다.
  - Stub은 `Call`에 `.reorderScheduleItems(TripID, day: Int, [ScheduleItemID])`, `.removeScheduleItem(TripID, ScheduleItemID)`를 더한다. 결과 프로퍼티와 `set…Result`를 기존 모양대로 두고, 두 쓰기 모두 `holdNextWrite` 대상에 넣는다.
  - Preview와 UITest 구현은 성공을 돌려준다. Preview는 받은 순서로 만든 `ScheduleDay`, UITest는 기존 일정 고정값 모양을 따른다.
- 검증: `./.claude/scripts/xcbuild.sh build` 통과.

### 2. Data: Remote 구현과 테스트
- 파일:
  - `Modules/Core/Data/Sources/RemoteTripRepository+Schedule.swift`
  - `Modules/Core/Data/Sources/RemoteTripRepository.swift`(`TripErrorCode`, `notFoundError`)
  - `Modules/Core/Data/Tests/RemoteTripRepositoryScheduleTests.swift`
  - `Modules/Core/Data/Tests/StubAPI.swift`(두 operation의 결과 주입과 입력 기록. 구현 중 추가, 사용자 승인 2026-12-15)
- 변경:
  - `reorderScheduleItems`는 `addScheduleItems`와 같은 모양으로 쓴다.
    - `Int32(exactly: day)`가 안 되면 `.invalidScheduleDay`.
    - `itemIDs.map(\.rawValue)`로 body를 만든다.
    - `.ok` → `toDomain()`, `.badRequest` → `scheduleBadRequestError`, `.forbidden` → `forbiddenError`, `.notFound` → `notFoundError`, `.conflict` → `conflictError`, 그 밖은 `.unavailable`.
    - 성공 후 `hub.send(.scheduleChanged(tripID))`.
  - `removeScheduleItem`도 같다. `.noContent` → 성공 후 `hub.send(.scheduleChanged(tripID))`.
  - `TripErrorCode`에 `scheduleOrderMismatch = "SCHEDULE_ORDER_MISMATCH"`, `scheduleItemNotFound = "SCHEDULE_ITEM_NOT_FOUND"`를 더한다.
  - `scheduleBadRequestError`에 MISMATCH → `.scheduleOrderMismatch`, `notFoundError`에 `scheduleItemNotFound` → `.scheduleItemNotFound`를 더한다. 이 함수들을 쓰는 기존 경로에는 해당 code가 오지 않으므로 동작이 바뀌지 않는다.
- 검증: 아래 테스트 전략 2절이 통과(`-only-testing:` Data 테스트 타깃).

### 3. ViewModel: 순서 바꾸기 경로
- 파일:
  - `Modules/Features/Trip/Sources/TripDetailViewModel.swift`
  - `Modules/Features/Trip/Sources/TripDetailViewState.swift`(또는 `TripDetailViewState+Reorder.swift`)
  - 새 테스트 `Modules/Features/Trip/Tests/TripDetailViewModelReorderTests.swift`
- 변경:
  - `TripDetailViewState`에 `func reorderingPlaces(day: Int, to itemIDs: [ScheduleItemID]) -> TripDetailViewState?`를 더한다. 그날의 `places`를 `itemIDs` 순서로 바꾼 사본을 돌려준다. 집합이 다르면(항목이 빠지거나 늘었으면) `nil`. `let` 필드라 사본을 만든다. `TripScheduleDay`에도 같은 일을 하는 `init`/메서드가 필요하다.
  - `TripDetailViewModel`에 `public private(set) var isReorderingSchedule = false`를 더하고, 다음 메서드를 둔다.
    - `@discardableResult public func startReorder(day: Int, itemIDs: [ScheduleItemID]) -> Task<Void, Never>?`
      - `.loaded`가 아니거나, `isReorderingSchedule`이거나, 순서가 지금과 같거나, `reorderingPlaces`가 `nil`이면 `nil`을 돌려준다.
      - 그 밖이면 이전 상태를 기억하고, 상태를 새 사본으로 바꾸고, `isReorderingSchedule = true`로 둔 뒤 Task를 시작한다. `startReaction`처럼 표시는 Task 밖에서 곧바로 바꾼다.
    - Task 안에서 `scheduleRepository.reorderScheduleItems`를 부른다.
      - 성공: `isReorderingSchedule = false`. 상태는 그대로 둔다. `.scheduleChanged` 알림이 다시 읽어 맞춘다.
      - 실패: `failure = error`. 지금 상태가 여전히 `.loaded`면 그날 순서를 이전 순서로 되돌린다. 그 뒤 `isReorderingSchedule = false`, `await reload(showsFailure: false)`.
    - `moveScheduleItem(day:itemID:by offset: Int)`(접근성 위/아래)는 새 순서를 계산해 `startReorder`를 부른다.
  - 진행 중 다시 읽기와 엇갈리는 문제: 요청 중 다른 이유로 끝난 `reload`가 옛 순서를 그릴 수 있다. 반응 저장과 같은 한계로 두고 위험 요소 R4에 적는다.
- 검증: 테스트 전략 3절 통과.

### 4. 빼기 확인 팝업과 라우트
- 파일:
  - `Modules/Features/Trip/Interface/Sources/TripRoute.swift`
  - 새 파일 `Modules/Features/Trip/Sources/TripScheduleItemRemoveViewModel.swift`, `TripScheduleItemRemovePopup.swift`
  - `App/Sources/DI/AppContainer+Trip.swift`, `Modules/Features/Trip/Demo/Sources/TripDemoApp.swift`
  - `TripRoute`를 switch하는 나머지 곳(전제 참고)
  - 새 테스트 `Modules/Features/Trip/Tests/TripScheduleItemRemoveViewModelTests.swift`
- 변경:
  - `TripRoute`에 `/// 일정 항목 빼기 확인 팝업. placeName 은 제목에 쓴다.` `case removeScheduleItem(tripID: TripID, itemID: ScheduleItemID, placeName: String)`을 더한다. Interface가 `ScheduleItemID`를 볼 수 있는지 확인한다(`TripID`·`PlaceCandidateID`와 같은 Domain 타입).
  - ViewModel은 `TripCandidateDeleteViewModel`과 같은 모양이다. 다만 `load()`는 없다.
    - 상태: `isRemoving`, `failure`
    - `remove()`: 진행 중이면 무시한다. 성공하면 `onRemoved()`, 실패하면 `failure`.
  - Popup은 `TripCandidateDeletePopup`과 같은 모양이다. 요약 카드는 없고 D11 문구를 쓴다. 제목은 `static func title(for name: String) -> String`이다. 이름을 다듬고 `KoreanParticle.object`를 붙이며, 비었으면 이름 없는 문구를 쓴다.
  - App은 `makeScheduleView`에 case를 더한다. `onRemoved: { router.dismiss() }`, `scheduleRepository` 주입.
  - 다른 switch들은 `EmptyView` 나열에 새 case를 더한다. Demo도 같은 방식으로 띄운다.
- 검증: 빌드 통과, 테스트 전략 4절 통과.

### 5. UIKit 브리지 목록
- 파일:
  - 새 파일 `Modules/Features/Trip/Sources/TripScheduleReorderList.swift`(`UIViewRepresentable`과 `Coordinator`)
  - 필요하면 행 위치 계산을 순수 함수로 뺀 `TripScheduleRowPosition.swift`
- 변경:
  - 입력:
    - `places: [TripSchedulePlace]`
    - `isEditable: Bool`
    - `isReorderLocked: Bool`(= `isReorderingSchedule`)
    - `onReorder: ([ScheduleItemID]) -> Void`
    - `onRemove: (TripSchedulePlace) -> Void`
    - `onMove: (ScheduleItemID, Int) -> Void`(접근성)
  - `makeUIView`:
    - 리스트 설정: `.plain`, `showsSeparators = false`, `backgroundColor = .clear`
    - `trailingSwipeActionsConfigurationProvider`: `isEditable`이 아니면 `nil`.
      - 편집 가능하면 `UIContextualAction(style: .normal)`을 만든다. `image` = `UIImage(systemName: "trash")`, `backgroundColor` = 테마 경고 색, 접근성 이름 D11.
      - 핸들러는 `onRemove(place)`를 부르고 `completion(false)`.
      - `performsFirstActionWithFullSwipe = true`
    - 컬렉션 뷰: `isScrollEnabled = false`, `allowsSelection = false`, 배경 투명.
    - 셀 등록은 `UICollectionView.CellRegistration<UICollectionViewListCell, ScheduleItemID>`로 한다.
      - `contentConfiguration` = `UIHostingConfiguration { TripScheduleRow(number:place:showsConnector:showsHandle: false) }.margins(.all, 0)`. 테마 환경값이 전달되는지 확인한다.
      - `accessories` = 편집 가능하면 `[.reorder(displayed: .always, options: .init(tintColor: textTertiary))]`, 아니면 `[]`.
      - `accessibilityCustomActions`는 D10대로 단다.
    - diffable data source를 만든다.
      - `reorderingHandlers.canReorderItem` = 편집 가능 && 잠기지 않음.
      - `didReorder` = `onReorder(transaction.finalSnapshot.itemIdentifiers)`, 이어서 모든 항목 `reconfigureItems`.
  - `updateUIView`:
    - Coordinator에 최신 입력을 넣는다.
    - 끄는 중이 아니면 새 스냅샷을 apply한다(애니메이션은 데이터가 바뀐 경우만). 항목이 같고 위치만 바뀌었거나 편집 가능 여부가 바뀌었으면 `reconfigureItems`.
    - 높이가 바뀌면 SwiftUI에 다시 재게 한다.
  - `sizeThatFits`: 제안 너비로 `layoutIfNeeded()` 후 `collectionViewContentSize.height`를 돌려준다.
  - 수치(액션 아이콘 크기 등)는 파일 하단 `private enum Layout`에, 시스템 이미지 이름은 `private enum Symbol`에 모은다.
- 검증: 빌드 통과. 데모 앱 또는 시뮬레이터에서 수동으로 다음을 본다.
  - 손잡이로만 끌린다.
  - 놓으면 번호가 다시 매겨진다.
  - 스와이프 버튼과 끝까지 스와이프 모두 행이 남은 채 콜백만 불린다.
  - 바깥 스크롤과 당겨서 새로고침이 계속 동작한다.

### 6. 화면 연결
- 파일:
  - `Modules/Features/Trip/Sources/TripScheduleList.swift`
  - `Modules/Features/Trip/Sources/TripDetailView.swift`
  - `Modules/Features/Trip/Sources/TripScheduleRow.swift`(주석만)
- 변경:
  - `TripScheduleList`의 `VStack { ForEach … }` 부분을 바꾼다.
    - 편집 가능하면 `TripScheduleReorderList`, 아니면 지금 `VStack`을 그대로 쓴다. 읽기 전용 경로의 모양과 테스트가 바뀌지 않는다.
    - `onReorder`/`onRemove`/`onMove` 콜백과 `isReorderLocked`를 받는다.
  - `TripDetailView`의 `case .schedule`에서 다음처럼 연결한다.
    - `onReorder: { ids in viewModel.startReorder(day: day.id, itemIDs: ids) }`
    - `onRemove: { place in router.present(TripRoute.removeScheduleItem(tripID:itemID:placeName:), style: .popup) }`
    - `isReorderLocked: viewModel.isReorderingSchedule`
    - 상세 뷰가 `viewModel`을 직접 받는지, 콜백 묶음으로 받는지는 기존 `onReact`와 같은 방식을 따른다.
  - `TripScheduleRow`의 "순서 바꾸기 동작은 아직 없다" 주석을 고친다.
- 검증:
  - `./.claude/scripts/xcbuild.sh test` 전체 통과.
  - 시뮬레이터(`xcbuild.sh udid`의 기기)에서 계획자 계정으로 목표 항목을 하나씩 확인한다.
  - 동행자 또는 확정된 여행에서는 손잡이와 스와이프가 없는지 확인한다.

## 테스트 전략

새 테스트는 Swift Testing(`@Test`, `#expect`, `#require`)으로 쓴다. 이름은 `동작_조건_기대결과`.

**2. Data**(`RemoteTripRepositoryScheduleTests.swift`, 기존 `StubAPI` 사용)
- `reorderScheduleItems_성공_바뀐그날을돌려주고scheduleChanged를보낸다`
- `reorderScheduleItems_요청_항목ID를받은순서대로보낸다` (body 검사)
- `reorderScheduleItems_400ORDER_MISMATCH_scheduleOrderMismatch`
- `reorderScheduleItems_400INVALID_SCHEDULE_DAY_invalidScheduleDay`
- `reorderScheduleItems_409TRIP_CONFIRMED_alreadyConfirmed`
- `reorderScheduleItems_403NOT_TRIP_PLANNER_notPlanner`
- `reorderScheduleItems_실패_scheduleChanged를보내지않는다`
- `removeScheduleItem_204_scheduleChanged를보낸다`
- `removeScheduleItem_404SCHEDULE_ITEM_NOT_FOUND_scheduleItemNotFound`
- `removeScheduleItem_404TRIP_NOT_FOUND_notFound`
- `removeScheduleItem_네트워크실패_unavailable`

**3. ViewModel**(`TripDetailViewModelReorderTests.swift`, `StubScheduleRepository.holdNextWrite()`로 진행 중 상태 재현)
- `startReorder_요청중_새순서가곧바로보인다`
- `startReorder_성공_요청에새순서를보낸다` (Stub `calls`)
- `startReorder_실패_failure를올린다`
- `startReorder_실패_이전순서로되돌리고다시읽는다` (fetch 호출 수 증가 + 되돌린 순서. 단언이 많으면 쪼갠다)
- `startReorder_진행중_두번째요청은nil이고보내지않는다`
- `startReorder_순서가같음_보내지않는다`
- `startReorder_항목집합이다름_보내지않는다`
- `moveScheduleItem_위로_한칸앞으로옮긴순서를보낸다`
- `moveScheduleItem_첫행을위로_보내지않는다`
- `TripDetailViewState.reorderingPlaces_다른날은그대로다`

**4. 빼기 팝업**(`TripScheduleItemRemoveViewModelTests.swift`)
- `remove_성공_onRemoved를한번부른다`
- `remove_실패_failure를올리고onRemoved를부르지않는다`
- `remove_진행중_다시부르면무시한다`
- `title_받침있는이름_을을붙인다` / `title_받침없는이름_를을붙인다` / `title_빈이름_이름없는문구`

**수정이 필요한 기존 테스트**
- `StubScheduleRepository`의 `Call`이 늘어난다. `calls`를 전체 비교(`== [...]`)하는 기존 테스트는 영향이 없다. 새 호출을 만들지 않기 때문이다. 다만 `holdNextWrite`가 붙잡는 쓰기 목록 주석을 고친다.
- `TripError`에 case가 늘어 `TripError`를 exhaustive switch하는 테스트가 있으면 고친다(구현 중 `grep`).
- 읽기 전용 경로의 `TripScheduleList`는 그대로라 `TripScheduleHintTests`, `TripDetailViewModelScheduleTests`는 바뀌지 않아야 한다.

**UI 테스트**: 끌기·스와이프 자동화는 불안정해 이번에는 더하지 않는다. 기존 UI 테스트(`App/UITests/`)가 `UITestTripRepository` 변경 뒤에도 통과하는지만 본다.

## 위험 요소

| # | 위험 | 가능성 | 대응 |
|---|---|---|---|
| R1 | 시스템 reorder 손잡이 아이콘이 시안과 다르다 | 중 | 시안이 오면 비교한다. 꼭 바꿔야 하면 `UICellAccessory.customView`로 시안 아이콘을 두고 그 위에 `.reorder`를 투명하게 겹치는 방법을 검토한다. 이번 범위에서는 시스템 아이콘을 쓴다 |
| R2 | 바깥 `ScrollView` 안이라 하루 일정이 화면보다 길면 끄는 중 자동 스크롤이 안 된다 | 중(하루 장소 수가 많을 때) | 수동 확인에서 장소 10개 이상으로 시험한다. 문제가 크면 후속 작업(상세 전체 구조 변경)으로 넘긴다 |
| R3 | `sizeThatFits` 높이가 늦게 갱신돼 행이 잘리거나 빈 공간이 남는다 | 중 | 날 바꾸기, 추가, 빼기, 다시 읽기 뒤 높이를 확인한다. 필요하면 Coordinator가 높이를 `@Binding`으로 올려 `.frame(height:)`를 건다 |
| R4 | 순서 요청 중 다른 이유의 다시 읽기(당겨서 새로고침)가 끝나 잠깐 옛 순서가 보인다 | 낮음 | 요청 성공 뒤 `.scheduleChanged` 다시 읽기가 맞춘다. 반응 저장과 같은 한계로 받아들인다 |
| R5 | 끄는 중 `updateUIView`가 스냅샷을 apply해 상호작용이 깨진다 | 중 | 끄는 중 apply를 미룬다(함정 참고). 수동 확인에서 끄는 중 당겨서 새로고침이나 다른 기기 변경으로 시험한다 |
| R6 | `UIHostingConfiguration`에 `\.theme` 환경값이 전달되지 않아 색이 기본값이 된다 | 중 | Coordinator가 받은 테마를 `.environment(\.theme, theme)`로 다시 주입한다. 구현 중 확인 |
| R7 | 끝까지 스와이프 뒤 `completion(false)`가 셀을 원위치로 되돌리지 않거나 깜빡인다 | 낮음 | 실기기에서 확인한다. 안 되면 `completion(true)` 뒤 `reconfigureItems`로 바꾼다 |
| R8 | 시안·문구 미정(D11) | 높음 | 임시 문구는 모두 `String(localized:)`라 시안이 오면 문구만 바꾼다 |

## 롤백

- 단계별 커밋이라 6 → 1 순서로 되돌린다. 6단계만 되돌리면 화면은 지금과 같아진다. 브리지와 팝업은 남지만 쓰이지 않는다.
- 서버·생성 코드·DB 변경이 없어 앱 쪽 되돌림만으로 끝난다.
- 기능 브랜치를 `develop`에 병합한 뒤 문제가 생기면 병합 커밋을 `git revert`한다.
