# Trip 계획자 흐름 12개 화면 뷰 구현 (묶음 1)

## 목표

핵심 흐름 5개 화면(`docs/plans/2026-12-05-core-flow-views.md`)에 이어 계획자 흐름의 나머지 12개 화면을 뷰로 구현한다.
모두 샘플 상태로 그리고, 화면 간 이동은 `Routing`을 거친다.

완료 기준(앱에서 관찰 가능):
- 여행 만들기에서 "다음 단계로"를 누르면 생성 완료·동행자 초대 화면(2/2 단계)이 push 된다. X나 "나중에 하기"를 누르면 홈으로 돌아간다.
- 여행 상세 우상단 "동행자 초대"를 누르면 같은 초대 화면이 전체 화면으로 뜨고, X를 누르면 닫힌다.
- 후보 탭 "여행지 추가하기"를 누르면 후보 추가 시트가 뜬다. 이미 있는 장소명(예: "강릉 중앙시장")으로 추가하면 같은 이름 안내 시트로 바뀐다.
- 후보 행을 길게 눌러 "삭제"를 고르면 삭제 확인 시트가 뜬다.
- "반응 현황" 탭에 응답 진행, 멤버 행, 필터 칩, 여행지별 반응 목록이 보인다. 자리표시자 문구 "반응 현황은 준비 중이에요"는 사라진다.
- 일정 탭 "+ 여행지 추가"를 누르면 그날의 후보 선택 시트가 뜬다. 반응 좋은 순으로 정렬되고, 다중 선택하면 "n곳 추가" 버튼이 켜진다.
- "일정 확정하기"를 누르면 동행자가 2명 이상일 때 확정 확인 시트가 뜬다. "확정하기"를 누르면 확정 완료 화면이 전체 화면으로 뜬다.
  1명일 때(데모의 1인 샘플)는 확정 불가 시트가 뜬다.
- 홈의 "확정된 여행" 행을 누르면 확정 상태 상세(5.5)가 열린다. 정보 배너가 보이고 일정 손잡이가 사라지며,
  하단에 "일정 공유하기"/"확정 취소"가 보인다. "확정 취소"를 누르면 확정 취소 확인 시트가 뜬다.
- `./.claude/scripts/xcbuild.sh build`와 `test`가 통과한다. 기존 UI 스모크 테스트도 그대로 통과한다.

## 범위 밖

- **묶음 2 (시작·인증·마이, 7화면):** 스플래시 86:1437, 약관 동의 86:1442, 홈 빈 상태 86:1476, 탈퇴 계정 차단 86:1501,
  마이 86:2209, 프로필 변경 86:2248, 회원 탈퇴 86:2283. 마이 탭 자리표시자(`App/Sources/Navigation/TabRootView.swift:30-33`)와
  로그인 게이트(`RootView.swift:19-30`)는 건드리지 않는다.
- **묶음 3 (동행자, 6화면):** 초대 링크 진입 86:2089, 후보 카드 반응 86:2113, 반응 완료 86:2136, 읽기 전용 일정 86:2157,
  장소 제안 86:2187, 공통 오류 86:2313.
- 지역·날짜 피커. 시안에 없다. 여행 만들기의 지역·날짜 칸은 지금처럼 동작하지 않는다.
- 실제 공유·카카오톡 연동. "카카오톡으로 초대하기/공유하기"와 "일정 공유하기"는 버튼만 두고 동작하지 않는다(Kakao SDK 없음).
  "다시 보내기"도 동작하지 않는다.
- 상태 변경의 실제 반영. 추가·삭제·확정·확정 취소는 시트를 닫거나 다음 화면을 띄울 뿐, 상세의 샘플 상태는 바뀌지 않는다.
  서버 연동 때 뷰모델로 옮긴다.
- 반응 막대의 정밀한 시각 재현. 반응 현황 캡처를 받지 못했으므로(아래 전제) 텍스트 수치와 단순 비율 막대로 그린다.
- 통계 카드(7.4)와 아바타·색 선택(8.6) 컴포넌트. 쓰는 곳이 묶음 2·3이다.

## 전제

### 환경·브랜치
- iOS 17.0, Swift 6.0(`Tuist/ProjectDescriptionHelpers/AppConstants.swift`). 폴백이 필요한 API는 쓰지 않는다.
- `develop`에서 `feature/trip-planner-flow-views`를 따고 PR은 `develop`으로 연다. 이 문서는 아직 커밋되지 않았다.
  작업 브랜치의 첫 커밋에 함께 넣는다.
- 모듈 구성은 바꾸지 않는다. 새 모듈 없이 DesignSystem과 Trip(+Interface), App만 고친다.

### Figma 사실과 한계
- 파일 `WrnhhtXr8EEUVUhKy7uIkP`, Page 1. 화면 프레임은 페이지 최상위에 있다(`86:63`은 배경 사각형일 뿐이다). 모든 프레임은 390×844다.
- **Figma MCP가 Starter 요금제 호출 한도에 걸린다.** 조사 세션은 약 15회 호출 뒤에 막혔다.
  구현 세션은 화면마다 `get_design_context`를 부르지 않는다. 아래 텍스트와 캡처, 기존 토큰으로 구현한다.
  한도가 풀려 있으면 반응 현황 `86:1746`과 후보 추가 `86:1554` 두 노드만 조회한다(캡처가 없는 화면이다).
- 화면 텍스트·좌표 전체와 캡처: `/Users/kyh/Library/Application Support/Claude/side-session-notes/local_d2589d74-18bd-4903-9265-a20fdb21b940/`
  - `figma-remaining-screens.md`
  - `figma-captures/86-xxxx_*.png`. 이 계획 범위의 캡처는 1531, 1622, 1683, 1905, 1970이다.
  - 노트 폴더가 사라졌으면 아래 표만으로 구현한다.
- 일러스트(wink, boba)는 단색 자리표시자다. 기존 `AppIllustrationPlaceholder`를 쓰고 새 에셋은 없다.
- "여행 만들기 1/2"의 **2/2 단계가 곧 86:1531(생성 완료·동행자 초대)이다.** `AppContainer+Trip.swift`의 주석("2단계(동행자 초대) 화면은 아직 없다")을 이 화면으로 해소한다.

| 노드 | 화면 | 구성(위→아래) |
|---|---|---|
| 86:1531 | 2.2–2.3 생성 완료·동행자 초대 | 우상단 X / 일러스트 120×97 / "여행을 만들었어요" / "강릉 바다 보러 가자 · 강원 강릉 · 12.27 - 12.29" / 흰 카드(테두리): "동행자 초대" + 우측 "1/4명 · 3자리 남음", "초대코드", 옅은 보라 박스 안 큰 자간 "K7Q2MX" + 우측 "복사" 캡슐, 안내 "링크와 코드는 같아요. 확정 후에도 자리가 남아 있으면 참여할 수 있어요" / 하단: "카카오톡으로 초대하기"(보라 채움 + 카카오 아이콘), "링크 복사"(외곽선), "나중에 하기"(텍스트) |
| 86:1554 | 3.x 후보 직접 추가 (시트) | "여행지 추가" / "장소 정보를 직접 입력해주세요." / 장소명 *(필수 표시) / 주소 / 메모(플레이스홀더 "같이 보고 싶은 이유를 적어주세요") / CTA "여행지 추가" |
| 86:1622 | 9.1 같은 이름 후보 안내 (시트) | "같은 이름의 후보가 이미 있어요" / "그래도 추가할까요?" / 회색 카드: 이름 Bold, "주소 · 제안자 제안" / 취소(회색 채움) · 추가하기(보라 채움) 가로 반반 |
| 86:1683 | 3.4 후보 삭제 (시트) | "안목해변 카페거리를 삭제할까요?" / "삭제하면 일정에서도 빠지고, 받은 반응도 함께 지워져요." / 회색 카드 키-값 2행: 포함된 일정 · DAY 1, 받은 반응 · 2개 / 취소(회색) · 삭제(분홍 채움 + 빨강 글자) |
| 86:1746 | 4.1–4.3 반응 현황 탭 | "응답 진행" + "2 / 3명" / 멤버 행 3개: 닉네임 + 우측 "응답 완료"(회색 글자) 또는 "다시 보내기"(버튼), "초대하기" / "여행지별 반응" + 범례(좋아요·별로·미응답) / 가로 필터 칩: 전체 5, 모두 좋아요 1, 과반 1, 의견 갈림 1, 별로 많음 1 / 후보 행: 이름, DAY n, 주소, 좋아요 n · 별로 n |
| 86:1827 | 5.1 후보 선택 (시트) | "첫째 날 일정" / "반응 좋은 순이에요." / 행: 이름, "주소 · 좋아요 n"(별로가 더 많으면 "별로 n"), 이미 그날 일정에 있으면 "이 날 일정에 있어요"(선택 불가) / CTA "2곳 추가" |
| 86:1905 | 5.3 확정 확인 (시트) | "여행 계획을 확정할까요?" / "확정하면 일정·후보·반응을 수정할 수 없고, 일정에 없는 후보는 숨겨져요." / 회색 카드 키-값 3행: 첫째 날 12.27 · 3곳 … / 보라 글자 "아직 반응하지 않은 동행자가 1명 있어요" / 취소 · 확정하기 |
| 86:1970 | 5.4 확정 완료 | X / 일러스트 130×119 / "여행 계획을 확정했어요" / "동행자는 같은 초대 링크로\n확정된 일정을 볼 수 있어요" / 카드: 제목 Bold, "강원 강릉 · 12.27 - 12.29 · 장소 5곳", "멤버 3/4명 · 자리가 남아 있어 더 초대할 수 있어요" / 카카오톡으로 공유하기(채움) · 링크 복사(외곽선) · 확정 일정 보기(텍스트) |
| 86:1987 | 5.5 확정 후 일정 (잠금) | 상세 헤더(상태 태그 "확정") / 탭 / 옅은 보라 배너 "확정된 일정이에요. 수정하려면 확정을 취소해주세요" / 날짜 탭 / 일정 행(손잡이 없음, "+ 여행지 추가" 없음) / 하단 "일정 공유하기"(외곽선?) · "확정 취소" |
| 86:2034 | 5.6 확정 취소 확인 (시트) | "확정을 취소할까요?" / "'의견 받는 중'으로 돌아가요. 숨겨진 후보가 다시 보이고, 일정과 반응…"(텍스트 노드가 잘려 있다. 구현 중 확인: 한도가 풀리면 86:2034를 조회하고, 아니면 "일정과 반응을 다시 수정할 수 있어요."로 끝맺는다) / 닫기 · 확정 취소(파괴) |
| 86:2323 | 1명일 때 확정 불가 (시트) | "동행자를 초대해야 확정할 수 있어요" / "여행은 2명 이상일 때 확정돼요. 후보와 일정은 지금처럼 계속 준비할 수 있어요." / 닫기 · 초대하기 |

캡처로 본 공통 시트 모양: 흰 배경, 큰 상단 모서리, 좌측 정렬, 제목 Bold 약 17pt, 설명은 회색 본문, 회색 카드(r≈12), 하단 버튼 2개가 가로로 반씩 차지(높이 약 44, r≈12).

### 저장소에서 확인한 사실
- **표시:**
  - `Routing.present(_:style:)`는 모달을 하나만 띄운다. 이미 떠 있으면 교체한다(`Modules/Core/Navigation/Sources/Routing.swift`).
  - 앱 구현은 `App/Sources/Navigation/ScopedRouter.swift:49-61`에서 `appRouter.presented = PresentedRoute(...)`, `dismiss`는 `nil`이다.
  - `RootView.swift:48-53`이 `.sheet(item:)`/`.fullScreenCover(item:)`로 바인딩하고, 모달 내용은 `NavigationStack`으로 감싼다(`:66-74`). 시트에 detent를 주지 않는다.
  - 모달 라우터는 교체되면 비활성이 된다(`isActive(in:)`).
- **피처 → 라우터:**
  - `AppContainer+Navigation.swift`의 `makeView(for:router _:)`가 Trip에 라우터를 넘기지 않는다.
  - `AppContainer+Trip.swift:16-23`이 `.create`를 `TripCreateView(state: .sample) {}`로, `.detail`을 `TripDetailView(state: .sample)`로 만든다.
  - Home이 기준이다. `HomeView(state:router: any Routing)`, `Modules/Features/Home/Project.swift`는 `dependencies`에 `.module(.navigation)`을 둔다.
- **Route:**
  - `Modules/Features/Trip/Interface/Sources/TripRoute.swift`는 `.create`와 `.detail(id: TripID)` 두 개뿐이다.
  - `TripRoute+PathComponents.swift`는 딥링크로 이 둘만 만든다. 새 case는 딥링크 대상이 아니므로 그대로 둔다.
  - `AppRoute.init?(_:)`는 `TripRoute`를 통째로 감싸므로 바꿀 필요가 없다.
- **Trip 상태:**
  - `TripDetailViewState`(id, title, regionSummary, status, periodSummary, candidates, scheduleDays)와 `+Sample`이 있다.
  - 샘플 후보는 5개다(anmok, gyeongpo, jungang, …). `TripCandidate.id`는 `String`이다.
  - `TripStatus`는 `.collectingOpinions`/`.confirmed`다. 멤버·응답 데이터는 아직 없다.
- **Trip 뷰:**
  - `TripDetailView.swift:68-72` `.reactions` 분기가 `AppStatusView.empty(...)`(자리표시자)다.
  - CTA는 `:87-99`에 있고 `Button(title) {}`(동작 없음)다. 툴바 "동행자 초대"는 `:48`이고 동작이 없다.
  - `TripScheduleList.swift:36` "+ 여행지 추가"는 동작이 없다. `TripScheduleRow.swift:45`가 `Image(.dragHandle)`을 그린다.
- **Home:** 확정된 여행 행이 `TripRoute.detail(id:)`를 push 한다(`HomeView.swift:164`). 샘플 id는 `gyeongju-1n2d`(`HomeViewState+Sample.swift:40`)다.
- **DesignSystem**(`Modules/Core/DesignSystem/Sources/`):
  - 시트:
    - `Overlays/AppFittedSheet.swift`의 `AppFittedSheet`(public)는 PreferenceKey로 내용 높이를 재서 `presentationDetents`, 모서리, 배경을 스스로 건다.
      내용은 `ScrollView` 안이고, 키보드가 있으면 높이가 부족할 수 있다는 문서 주석이 있다.
    - `appFittedSheet(item:)`도 있다. `Overlays/AppBottomSheet.swift`에는 `AppSheetHeader`, `AppSheetContainer`, `appSheet`, `AppSheetFooter`가 있다.
    - `Overlays/AppDialog.swift`는 시스템 alert라 외형을 바꿀 수 없다.
  - 버튼(`Styles/AppButtonStyles.swift`):
    - `PrimaryButtonStyle`(:62, size small/medium/large=52), `SecondaryButtonStyle`(:116, `border:` 키패스)
    - `TextButtonStyle`(:180, `.destructive` 역할), `CapsuleButtonStyle`(:229)
    - 접근자는 `.appPrimary`, `.appSecondary`, `.appTextButton`, `.appCapsule`이다. 회색 채움과 분홍(파괴) 채움 버튼은 없다.
  - 색(`Tokens/ColorTokens.swift`): `surfaceMuted`(neutral50), `danger`(0xC41E17), `dangerSubtle`(0xFDE8E7), `accentSubtle`, `accentText`, `overlay`.
    대비 쌍은 `Diagnostics/ColorTokenContrastPairs.swift`와 `Tests/DesignTokenTests.swift`가 고정한다.
  - 기타:
    - `Views/AppBadge.swift:81` `AppChip(text:icon:isSelected:action:)`, `Views/AppListRow.swift`, `Views/AppIllustrationPlaceholder.swift`
    - `Views/AppBrandImage.swift`(`kakaoSymbol`), `Views/AppIcon.swift`(close, copy, link 등), `Overlays/AppToast.swift`(`appToast`), `Overlays/AppBanner.swift`
  - 카탈로그는 `Demo/Sources/Catalog/Pages/*Catalog.swift`, 스냅샷은 `Tests/ComponentSnapshotTests.swift`와 `FlowComponentSnapshotTests.swift`(기준 이미지 `Tests/__Snapshots__`)다.
- **Trip 데모:** `Modules/Features/Trip/Demo/Sources/TripDemoApp.swift`는 `[TripRoute]` 경로를 직접 쓴다.
  Navigation의 `Router`(`Modules/Core/Navigation/Sources/Router.swift`)는 `presented: (route: AnyHashable, style:)?`만 가지고 바인딩 헬퍼가 없다.
- **고정된 동작:**
  - UI 스모크 테스트(`App/UITests/TravelPlannerSmokeUITests.swift`)가 "Apple로 시작하기", 탭 "홈"/"마이", `my.placeholder`,
    홈 "새 여행 만들기", 딥링크 `home/trips/gangneung-sea` 뒤 "반응 현황" 탭 라벨, 여행 만들기 push 뒤 내비 제목 "여행 만들기"를 확인한다.
  - `HomeViewStateSampleTests`는 Home 샘플 id 중복과 딥링크 왕복을 본다.

### 쓰기로 한 API (모두 iOS 17 이하 도입, 폴백 없음)
| API | 도입 | 용도 |
|---|---|---|
| `presentationDetents`, `presentationCornerRadius`, `presentationBackground` | 16.0 / 16.4 | `AppFittedSheet`가 이미 사용한다 |
| `fullScreenCover(item:)` | 14 | `RootView`가 이미 사용한다 |
| `contextMenu` | 13 | 후보 행 삭제 진입 |
| `ScrollView(.horizontal)` + `contentMargins(_:_:for:)` | 17 | 필터 칩 |
| `onChange(of:initial:_:)` | 17 | `onChange(of:perform:)`는 deprecated라 쓰지 않는다 |
| `sensoryFeedback(_:trigger:)` | 17 | 복사 햅틱 |
| `UIPasteboard.general.string` | 3 | 초대코드·링크 복사. Swift 6에서 MainActor 제약이 없다(SDK 헤더 `NS_SWIFT_SENDABLE`). 쓰기는 붙여넣기 허용 알림을 띄우지 않는다 |

### 알려진 함정
- **모달 교체:** sheet → fullScreenCover(5.3 → 5.4)나 sheet → 다른 sheet(3.x → 9.1)를 한 번의 상태 변경으로 바꾸면
  SwiftUI가 두 번째 표시를 무시할 수 있다(앞 모달이 내려가는 중). 단계 7에서 확인하고, 깨지면 결정 D7의 대응을 적용한다.
- **라우터 시트와 내비 막대:** 라우터 시트는 `NavigationStack`으로 감싸진다. 시트 루트에 `.toolbar(.hidden, for: .navigationBar)`를 걸어
  빈 내비 막대가 높이를 먹지 않게 한다. `AppFittedSheet`의 detent가 `NavigationStack` 안에서도 적용되는지 단계 3에서 확인한다.
- **입력 시트와 키보드:** 높이가 고정된 detent 시트는 키보드에 통째로 밀린다. 후보 추가 시트는 단계 3에서 실기로 확인하고,
  위가 잘리면 그 시트만 `.presentationDetents([.large])`로 바꾼다.
- **GeometryReader:** 시트 안에서 화면 높이를 `GeometryReader`로 읽지 않는다(`AppFittedSheet` 문서 주석의 경고).
- **onChange:** `onChange`는 iOS 17 시그니처만 쓴다.

## 결정 사항
| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| D1 | 이번 계획 범위 | 묶음 1(DS 보강 + Trip 계획자 12화면) | 사용자 선택. 묶음 2·3은 각각 다음 계획으로 넘긴다 |
| D2 | 시트·완료 화면 표시 | **Router 경유.** `TripRoute`에 표시용 case를 더하고 `router.present(_:style:)`/`dismiss()`를 쓴다 | 사용자 선택. 딥링크가 오면 라우터가 모달을 닫는다. 앱의 모달 한 단계 원칙과 맞다 |
| D3 | 시트 높이 | 시트 화면 루트를 DS `AppFittedSheet`로 감싼다. 플랫폼 조사의 `onGeometryChange` 안은 쓰지 않는다 | **충돌:** 플랫폼 조사는 `onGeometryChange`를 권했지만 DS에 같은 일을 하는 검증된 `AppFittedSheet`(+`FittedSheetDetentTests`)가 이미 있다 |
| D4 | 확인류 팝업 | 커스텀 시트. `AppDialog`(시스템 alert)는 쓰지 않는다 | **충돌:** DS의 `AppDialog`는 시스템 alert라 시안(회색 카드, 분홍 삭제 버튼)을 그릴 수 없다 |
| D5 | 공용 패턴 위치 | 두 화면 이상에서 쓰는 것만 DS로 올린다. 대상은 회색·파괴 채움 버튼, `AppSummaryCard`, `AppKeyValueRow`, `AppConfirmSheetLayout`, `AppCompletionLayout`, `AppInlineNotice`. 반응 막대와 필터 집계는 Trip 안에 둔다 | 사용자 선택. 완료 틀은 2.2·5.4·(7.4)에서, 정보 배너는 5.5·(7.5)에서 쓴다 |
| D6 | Route가 싣는 값 | 식별자만 싣는다(`TripID`, 후보 id `String`, 날짜 id `String`). 화면은 샘플 상태에서 id로 찾는다 | `Route`는 `Hashable & Sendable`이라 클로저를 실을 수 없다. 서버 연동 때 id로 조회하는 구조와 같다 |
| D7 | 모달 교체 대응 | 먼저 `present` 한 번으로 교체해 본다. 두 번째가 뜨지 않으면 `AppRouter`에 대기 모달(`pendingPresented`)을 두고 `RootView`의 `sheet(item:onDismiss:)`에서 꺼내 띄운다 | 앱 모달 규칙(교체)을 유지하면서 SwiftUI 표시 타이밍 문제만 흡수한다. `AppRouterTests`로 고정한다 |
| D8 | 2/2 단계 진입 | 여행 만들기 "다음 단계로"는 초대 화면을 **push** 한다(`.invite(id:, isNewlyCreated: true)`). X나 "나중에 하기"는 `popToRoot()`다. 상세의 "동행자 초대"는 같은 Route를 `isNewlyCreated: false`로 **fullScreenCover** 띄우고 X는 `dismiss()`다 | 2/2는 생성 흐름의 한 단계라 탭 스택에 쌓고, 상세에서는 독립 모달이다. 제목("여행을 만들었어요")과 닫기 동작이 이 값으로 갈린다 |
| D9 | 후보 삭제 진입 | 후보 행 `contextMenu`의 "삭제" | 시안에 진입 지점이 없다. 행을 건드리지 않는 가장 작은 진입이다. 시안이 정해지면 바꾼다 |
| D10 | 확정 상태 상세 진입 | `TripDetailViewState.sample(for: TripID)`가 Home의 확정 여행 id(`gyeongju-1n2d`)에는 `.confirmedSample`을, 그 밖에는 `.sample`을 준다. id 상수는 Trip 샘플 쪽에 둔다 | 서버 없이 5.5를 앱에서 열 수 있는 유일한 경로다. 제목은 시안대로 강릉이다(지금도 모든 상세가 강릉 샘플이다) |
| D11 | 반응 분류 규칙 | 멤버 수를 m, 좋아요를 l, 별로를 d라 할 때 판정 순서는 이렇다. `l == m && d == 0`이면 모두 좋아요, `d > l`이면 별로 많음, `l > 0 && d > 0 && l == d`이면 의견 갈림, `l * 2 > m`이면 과반, 나머지는 분류 없음(전체에만 센다) | 시안 수치(5개 중 각 1개)와 맞는 최소 규칙이다. 서버 연동 때 서버 값으로 바꾼다. 순수 함수로 두고 테스트한다 |
| D12 | 같은 이름 판정 | 앞뒤 공백을 자른 장소명이 기존 후보명과 같으면(대소문자 무시) 중복이다 | 시안 9.1의 조건을 가장 단순하게 옮긴다. 순수 함수로 테스트한다 |
| D13 | 동작 없는 버튼 | 카카오톡 초대/공유, 일정 공유하기, 다시 보내기는 `Button {}`에 둔다. 링크·코드 복사는 실제로 `UIPasteboard`에 쓰고 `appToast`로 "복사했어요"를 띄운다 | 공유는 SDK·URL이 정해지지 않았다. 복사는 외부 의존 없이 바로 된다 |

## 변경 계획

각 단계는 빌드와 기존 테스트가 통과해야 하고, 커밋 하나 분량이다. 문자열은 `String(localized:bundle: .module)`로 쓰고 각 모듈의 `Localizable.xcstrings`에 넣는다.
UI 수치는 파일 하단 `private enum Layout`에 모은다(`.claude/rules/swift.md`).

### 1. DS: 회색·파괴 채움 버튼, 요약 카드, 키-값 행
- 파일:
  - `Modules/Core/DesignSystem/Sources/Styles/AppButtonStyles.swift`
  - `Sources/Views/AppSummaryCard.swift`(신규), `Sources/Views/AppKeyValueRow.swift`(신규)
  - `Demo/Sources/Catalog/Pages/ControlsCatalog.swift`, `DisplayCatalog.swift`
  - `Tests/ComponentSnapshotTests.swift`
- 변경:
  - 버튼 스타일 2개를 더한다. `MutedButtonStyle`은 `surfaceMuted` 계열 채움에 `textPrimary` Bold 글자다(회색 정확값은 캡처 86-1622와 비교해 `surfacePressed`와 견준다).
    `DestructiveButtonStyle`은 `dangerSubtle` 채움에 `danger` 글자다. 둘 다 `size`와 `isFullWidth`를 `PrimaryButtonStyle`과 같은 방식으로 받는다.
    접근자는 `.appMuted(size:)`, `.appDestructive(size:)`다.
  - `AppSummaryCard`는 `@ViewBuilder content`를 `surfaceMuted` 배경, `radius.md` 정도, 내부 패딩으로 감싼다.
  - `AppKeyValueRow(title:value:)`는 좌측 `textSecondary`, 우측 `textPrimary` Bold다.
  - 새 색 대비 쌍(`danger` on `dangerSubtle`, `textPrimary` on muted 채움)이 `ColorTokenContrastPairs`에 없으면 추가한다.
- 검증: build. 카탈로그에서 두 버튼, 카드, 행이 보인다. 새 스냅샷 기준 이미지를 기록한 뒤 다시 돌리면 통과한다. `DesignTokenTests`가 통과한다.

### 2. DS: 확인 시트 틀, 완료 화면 틀, 정보 배너
- 파일:
  - `Sources/Overlays/AppConfirmSheetLayout.swift`(신규), `Sources/Views/AppCompletionLayout.swift`(신규), `Sources/Views/AppInlineNotice.swift`(신규)
  - `Demo/Sources/Catalog/Pages/OverlayCatalog.swift`, `FlowCatalog.swift`
  - `Tests/FlowComponentSnapshotTests.swift`
- 변경:
  - `AppConfirmSheetLayout`은 9.1, 3.4, 5.3, 5.6, 1명 불가 시트가 공유하는 틀이다.
    - 인자: `title`, `message: String?`, `@ViewBuilder detail`(카드·경고 문구 자리, 비어도 된다), `@ViewBuilder actions`
    - 제목은 `titleSmall` 계열 Bold이고 `.isHeader`를 단다. 본문은 `bodyMedium`·`textSecondary`, 버튼 영역은 `HStack(spacing: sm)` 균등 폭이다.
    - `AppFittedSheet`는 감싸지 않는다. 호출부가 `AppFittedSheet { AppConfirmSheetLayout(...) }`로 쓴다.
  - `AppCompletionLayout`은 2.2와 5.4의 틀이다.
    - 인자: `onClose`, `@ViewBuilder illustration`, `title`, `subtitle`, `@ViewBuilder content`, `@ViewBuilder actions`
    - 우상단 X 버튼(`AppIcon.close`, 접근성 라벨 "닫기"는 DS 문자열), 중앙 정렬 제목·부제, 아래 `safeAreaInset(edge: .bottom)` 버튼 스택이다.
  - `AppInlineNotice(text:)`는 `accentSubtle` 배경, `accentText` 글자 `caption`, `radius.sm`이다.
- 검증: build, 카탈로그 확인, 스냅샷 기록 후 통과.

### 3. Trip에 라우터 주입 + 후보 추가·같은 이름 안내 시트
- 파일:
  - `Modules/Features/Trip/Project.swift`: `dependencies`에 `.module(.navigation)`을 추가한다. Home과 같고, Interface가 이미 Navigation에 의존하므로 규칙 위반이 아니다.
  - `Modules/Features/Trip/Interface/Sources/TripRoute.swift`: `.addCandidate(tripID: TripID)`, `.duplicateCandidate(tripID: TripID, candidateID: String)` 추가
  - `Modules/Features/Trip/Sources/TripDetailView.swift`: `init(state:router: any Routing)`. 후보 탭 CTA에서 `router.present(TripRoute.addCandidate(tripID:), style: .sheet)`를 부른다
  - `Sources/TripCandidateAddSheet.swift`(신규), `Sources/TripCandidateDuplicateSheet.swift`(신규), `Sources/TripCandidateDuplicateFinder.swift`(신규, 순수 함수)
  - `Sources/TripDetailViewState+Sample.swift`: `static func sample(for: TripID)`(이번엔 `.sample`만 돌려준다)
  - `App/Sources/DI/AppContainer+Navigation.swift`(Trip에 `router`를 넘긴다), `App/Sources/DI/AppContainer+Trip.swift`(`makeView(for:router:)`, 새 case)
  - `Modules/Features/Trip/Demo/Sources/TripDemoApp.swift`: Navigation `Router`로 바꾼다.
    `presented`를 `Binding`으로 만드는 작은 헬퍼(데모 파일 안 `private`)로 `.sheet`/`.fullScreenCover`를 띄운다. Home 데모(`Modules/Features/Home/Demo/Sources/`)를 참고한다.
  - `Modules/Features/Trip/Resources/Localizable.xcstrings`
- 변경:
  - 추가 시트: `AppFittedSheet` 안에 제목, 안내, 필드 3개(장소명 필수 표시 `*`, 주소, 메모)와 CTA를 둔다.
    필드 모양은 캡처가 없으니 여행 만들기와 같은 `AppUnderlineTextField`로 통일한다(한도가 풀리면 86:1554로 확인).
    CTA는 장소명이 비면 비활성이다. 누르면 `TripCandidateDuplicateFinder.match(name:in:)`가 후보를 찾는다.
    찾으면 `router.present(.duplicateCandidate(...), style: .sheet)`, 아니면 `router.dismiss()`다.
    장소명은 샘플 안내를 위해 "강릉 중앙시장"으로 채워 둔다(시안 값).
  - 같은 이름 시트: `AppConfirmSheetLayout` + `AppSummaryCard`(이름, "주소 · 제안자 제안")에 취소(`.appMuted`)와 추가하기(`.appPrimary`)를 둔다. 둘 다 `dismiss()`다.
  - 시트 루트에 `.toolbar(.hidden, for: .navigationBar)`를 건다.
- 검증:
  - build, 앱에서 후보 탭 → 추가 시트 → "여행지 추가" → 같은 이름 시트로 교체되는지 본다. 함정의 "모달 교체"를 여기서 처음 확인한다.
    sheet → sheet 교체가 실패하면 결정 D7을 이 단계에서 적용하고 `AppRouterTests`에 대기 모달 테스트를 더한다.
  - 키보드를 올렸을 때 시트 위가 잘리지 않는지 본다.
  - `TripCandidateDuplicateFinderTests` 통과.

### 4. 후보 삭제 시트
- 파일:
  - `TripRoute.swift`: `.deleteCandidate(tripID:, candidateID:)`
  - `Sources/TripCandidateRow.swift` 또는 `TripCandidateList.swift`: `contextMenu`에 "삭제"(`AppIcon.delete`, `role: .destructive`)를 넣는다.
    목록이 라우터를 모르므로 `onDelete: (TripCandidate) -> Void` 클로저를 받고, `TripDetailView`가 present 한다.
  - `Sources/TripCandidateDeleteSheet.swift`(신규), `AppContainer+Trip.swift`, 데모, 문자열
- 변경: `AppConfirmSheetLayout`에 제목("\(name)를 삭제할까요?"), 설명, `AppSummaryCard`를 넣는다.
  카드에는 `AppKeyValueRow` 2개를 둔다: 포함된 일정 "DAY \(dayNumber)", 받은 반응 "\(like + dislike)개". 버튼은 취소(`.appMuted`)와 삭제(`.appDestructive`)이고 둘 다 `dismiss()`다.
  조사로 "를/을" 조사 처리가 필요하면 String Catalog의 문법 일치 대신 시안 문구를 그대로 쓴다(구현 중 확인).
- 검증: build, 앱에서 행 길게 누르기 → 삭제 → 시트. VoiceOver에서 contextMenu 동작이 보이는지 확인한다.

### 5. 반응 현황 탭
- 파일:
  - `Sources/TripMember.swift`(신규: `id`, `nickname`, `hasResponded`)
  - `Sources/TripDetailViewState.swift`: `members: [TripMember]`, `capacity: Int`(4) 추가. `+Sample`도 갱신한다.
    멤버 3명: 여행가는구름·노을구름 응답 완료, 바다구름 미응답. 후보 5개의 like/dislike를 시안(3/0, 2/0, 1/1, 0/2, 1/0)과 맞춘다.
  - `Sources/TripReactionCategory.swift`(신규 enum + D11 분류 함수 `static func classify(likes:dislikes:memberCount:) -> Self?`)
  - `Sources/TripReactionSummaryView.swift`(신규, 탭 내용), `Sources/TripReactionRow.swift`(신규)
  - `TripDetailView.swift:68-72` 자리표시자를 교체한다. 반응 탭 CTA는 지금처럼 `nil`이다.
- 변경:
  - 응답 진행 행은 "응답 진행" 뒤에 큰 숫자 응답 수와 "/ n명"을 둔다.
  - 멤버 행은 닉네임 + "응답 완료"(`textTertiary`) 또는 "다시 보내기"(`.appCapsule`, 동작 없음)다. 그 아래 "초대하기"(`.appTextButton`)는 `present(.invite(..., isNewlyCreated: false), .fullScreenCover)`다.
    `.invite`는 단계 6에서 생기므로 이 단계에서는 버튼 동작을 비워 두고 단계 6에서 연결한다.
  - 필터 칩은 가로 `ScrollView` + `AppChip`이다. 선택은 로컬 `@State TripReactionCategory?`(nil = 전체)로 목록을 거른다.
  - 행은 이름, DAY, 주소, "좋아요 n · 별로 n"이다. 좋아요 비율 막대(`accent` 채움 / `surfaceMuted` 트랙)는 구현 중 시안 확인이 되면 맞추고, 아니면 이 단순형으로 둔다.
- 검증:
  - build, 앱에서 "반응 현황" 탭 확인, 칩을 누르면 목록이 바뀐다.
  - `TripReactionCategoryTests`(D11 각 분기 + 시안 샘플에서 각 1개씩 나오는지) 통과.
  - UI 스모크 테스트의 "반응 현황" 라벨 검사가 통과한다.

### 6. 생성 완료·동행자 초대 화면(2/2 단계)
- 파일:
  - `TripRoute.swift`: `.invite(id: TripID, isNewlyCreated: Bool)`
  - `Sources/TripInviteView.swift`(신규), `Sources/TripInviteViewState.swift` + `+Sample.swift`(신규: 요약 문구, 인원 "1/4명 · 3자리 남음", 초대코드 "K7Q2MX", 초대 링크 문자열)
  - `Sources/TripCreateView.swift`: `onNext` 대신 `router`를 받는다. "다음 단계로"에서 `router.push(TripRoute.invite(id: state.id, isNewlyCreated: true))`를 부른다.
    `TripCreateViewState`에 id가 없으면 샘플 상수를 쓴다(구현 중 확인).
  - `TripDetailView.swift`: 툴바 "동행자 초대"와 반응 탭 "초대하기"에서 `present(.invite(id:, isNewlyCreated: false), style: .fullScreenCover)`
  - `AppContainer+Trip.swift`(주석 "2단계 없음" 삭제), 데모, 문자열
- 변경:
  - `AppCompletionLayout`을 쓴다. 제목은 `isNewlyCreated`면 "여행을 만들었어요", 아니면 "동행자 초대"다(후자는 시안 없음, D8).
  - 초대 카드는 흰 바탕에 `border`, 코드 박스는 `accentSubtle` 배경에 자간 넓은 `titleMedium` `accentText`, "복사"는 `.appCapsule`이다.
  - 버튼은 카카오톡(`.appPrimary` + `AppBrandImage.kakaoSymbol`, 동작 없음), 링크 복사(`.appSecondary`), 나중에 하기(`.appTextButton`, `isNewlyCreated`일 때만)다.
  - 복사는 `UIPasteboard.general.string = …` + `appToast` + `sensoryFeedback(.success, trigger:)`다.
  - 닫기는 `isNewlyCreated ? router.popToRoot() : router.dismiss()`다. push 됐을 때는 `.navigationBarBackButtonHidden()`을 건다.
- 검증:
  - build, 앱에서 여행 만들기 → 다음 단계로 → 초대 화면, X → 홈. 상세 → 동행자 초대 → 전체 화면, X → 닫힘. 복사 후 토스트가 뜬다.
  - UI 스모크의 "여행 만들기" 내비 제목 검사가 통과한다(만들기 화면은 그대로다).

### 7. 확정 상태 상세(5.5) + 확정 취소 확인 시트(5.6)
- 파일:
  - `TripRoute.swift`: `.cancelConfirmation(id:)`
  - `TripDetailViewState+Sample.swift`: `.confirmedSample`(status `.confirmed`, 일정 3·2·0곳), `sample(for:)`가 확정 id에 이것을 준다(D10)
  - `TripDetailView.swift`:
    - `.confirmed`일 때 일정 탭 위에 `AppInlineNotice`를 보인다.
    - CTA를 2버튼으로 바꾼다: 일정 공유하기(`.appSecondary`, 동작 없음), 확정 취소(`.appMuted`). 확정 취소는 `present(.cancelConfirmation, .sheet)`다.
    - 후보 탭 CTA는 확정이면 숨긴다.
  - `TripScheduleList.swift`/`TripScheduleRow.swift`: `isEditable: Bool`을 받는다. false면 손잡이, "+ 여행지 추가", 힌트 문구를 숨긴다.
  - `Sources/TripCancelConfirmationSheet.swift`(신규), `AppContainer+Trip.swift`(`.detail(id)` → `TripDetailViewState.sample(for: id)`), 데모, 문자열
  - Home 샘플 id 상수와 Trip의 확정 id 상수가 같은 값(`gyeongju-1n2d`)인지 맞춘다. Home은 Trip 구현을 import 하지 못하므로 값만 같게 둔다.
- 변경: 확정 취소 시트는 `AppConfirmSheetLayout` + 닫기(`.appMuted`)·확정 취소(`.appDestructive`)이고 둘 다 `dismiss()`다.
- 검증: build, 앱에서 홈 → 확정된 여행 행 → 5.5 모양 → 확정 취소 → 시트. `TripDetailViewStateSampleTests`(`sample(for:)` 분기 2개) 통과.

### 8. 후보 선택 시트(5.1)
- 파일:
  - `TripRoute.swift`: `.pickCandidates(tripID:, dayID: String)`
  - `TripScheduleList.swift`: "+ 여행지 추가"에 `onAddPlace: (TripScheduleDay) -> Void`를 단다. `TripDetailView`가 present 한다.
  - `Sources/TripCandidatePickerSheet.swift`(신규), `Sources/TripCandidatePickerOrdering.swift`(신규 순수 함수: 좋아요 내림차순, 같으면 별로 오름차순, 같으면 원래 순서)
  - `AppContainer+Trip.swift`, 데모, 문자열
- 변경:
  - 제목은 "\(day.title) 일정", 부제는 "반응 좋은 순이에요."다.
  - 행은 이름과 "주소 · 좋아요 n"(별로 > 좋아요면 "별로 n")에 체크 표시를 둔다. 그날 일정에 이미 있는 후보는 "이 날 일정에 있어요"를 보이고 비활성이다.
    후보와 일정 장소는 이름으로 대응한다(샘플은 id 체계가 달라서다. 구현 중 확인).
  - 다중 선택은 로컬 `@State Set<String>`이다. CTA "\(n)곳 추가"(`.appPrimary`)는 0이면 비활성이고, 누르면 `dismiss()`다.
- 검증: build, 앱 확인, `TripCandidatePickerOrderingTests` 통과.

### 9. 확정 확인(5.3), 1명 확정 불가, 확정 완료(5.4)
- 파일:
  - `TripRoute.swift`: `.confirmSchedule(id:)`, `.confirmUnavailable(id:)`, `.confirmed(id:)`
  - `Sources/TripConfirmSheet.swift`, `Sources/TripConfirmUnavailableSheet.swift`, `Sources/TripConfirmedView.swift`(신규)
  - `TripDetailView.swift`: 일정 탭 CTA "일정 확정하기"는 `state.members.count < 2`면 `.confirmUnavailable`, 아니면 `.confirmSchedule`을 sheet로 띄운다
  - `TripDetailViewState+Sample.swift`: 데모용 `.soloSample`(멤버 1명)
  - `AppContainer+Trip.swift`, 데모(1인 샘플 진입 버튼 추가), 문자열
  - D7이 필요하면 `App/Sources/Navigation/AppRouter.swift`, `RootView.swift`, `App/Tests/AppRouterTests.swift`
- 변경:
  - 확정 확인 시트:
    - 카드에 날짜별 `AppKeyValueRow`("\(title) \(dateText)" · "\(places.count)곳")를 둔다.
    - 미응답 멤버가 있으면 `accentText` caption으로 "아직 반응하지 않은 동행자가 \(n)명 있어요"를 보인다.
    - 버튼은 취소와 확정하기다. 확정하기는 `router.present(.confirmed(id:), style: .fullScreenCover)`다.
  - 1명 불가 시트: 닫기(`.appMuted`, `dismiss`)와 초대하기(`.appPrimary`)다. 초대하기는 `present(.invite(..., false), .fullScreenCover)`다.
  - 확정 완료:
    - `AppCompletionLayout`에 요약 카드(제목, "강원 강릉 · 12.27 - 12.29 · 장소 \(n)곳", "멤버 3/4명 · 자리가 남아 있어 더 초대할 수 있어요")를 넣는다.
    - 버튼은 카카오톡 공유(동작 없음), 링크 복사(단계 6과 같은 복사), 확정 일정 보기(`dismiss()`)다.
- 검증:
  - build, 앱에서 일정 탭 → 확정하기 → 시트 → 확정하기 → 전체 화면 완료(sheet → fullScreenCover 교체 확인). 데모 1인 샘플 → 불가 시트.
  - D7을 적용했다면 `AppRouterTests`에 "시트가 떠 있을 때 다른 방식 present → 대기 후 표시" 테스트를 둔다.

### 10. UI 스모크 테스트 보강과 정리
- 파일: `App/UITests/TravelPlannerSmokeUITests.swift`, `docs/plans/2026-12-05-core-flow-views.md`는 건드리지 않는다.
- 변경: 딥링크 `home/trips/gangneung-sea` 뒤 "반응 현황" 탭을 눌러 "응답 진행" 텍스트가 보이는지 확인하는 케이스를 하나 더한다.
  시트를 여는 UI 테스트는 넣지 않는다(시트 애니메이션 대기로 느려진다).
- 검증: `./.claude/scripts/xcbuild.sh test` 전체 통과.

## 테스트 전략

새 테스트는 모두 Swift Testing으로 쓴다.

| 테스트 | 위치 | 검증하는 분기 |
|---|---|---|
| `TripCandidateDuplicateFinderTests` | Trip/Tests | 같은 이름이면 일치, 공백·대소문자 차이 무시, 다른 이름이면 nil, 빈 문자열이면 nil |
| `TripReactionCategoryTests` | Trip/Tests | D11의 다섯 결과(모두 좋아요, 별로 많음, 의견 갈림, 과반, 분류 없음) 각각, 그리고 `.sample`에서 각 분류가 1개씩 나온다 |
| `TripCandidatePickerOrderingTests` | Trip/Tests | 좋아요 내림차순, 동률이면 별로 오름차순, 완전 동률이면 원래 순서 유지 |
| `TripDetailViewStateSampleTests` | Trip/Tests | `sample(for:)`가 확정 id에는 `.confirmed`, 그 밖에는 `.collectingOpinions`다. 샘플 후보·멤버 id 중복 없음 |
| DS 스냅샷 | DesignSystem/Tests | 새 버튼 2종, `AppSummaryCard`+`AppKeyValueRow`, `AppConfirmSheetLayout`, `AppCompletionLayout`, `AppInlineNotice`. 기존 light/dark/a11y 조건 배열을 따른다 |
| `AppRouterTests` (D7 적용 시만) | App/Tests | sheet가 떠 있을 때 fullScreenCover를 present하면 바로 바뀌지 않고 대기했다가 dismiss 뒤 표시된다 |
| UI 스모크 1건 | App/UITests | 반응 현황 탭 내용이 렌더된다 |

수정이 필요한 기존 테스트:
- `TripRoutePathComponentsTests`: 새 case는 딥링크 대상이 아니므로 바뀌지 않아야 한다. 그대로 통과하는지만 본다.
- `HomeViewStateSampleTests`: Home 샘플 id 값은 바꾸지 않는다(D10은 Trip 쪽 상수를 Home 값에 맞춘다).
- DS 스냅샷 기준 이미지는 새 컴포넌트만 추가하고 기존 이미지는 바뀌지 않아야 한다. 바뀌면 의도치 않은 회귀다.

## 위험 요소
| 위험 | 가능성 | 대응 |
|---|---|---|
| 모달 교체(sheet → sheet, sheet → fullScreenCover)가 한 번의 상태 변경으로 뜨지 않는다 | 중 | 단계 3에서 먼저 확인하고, 실패하면 D7(대기 모달)을 적용해 테스트로 고정한다 |
| 라우터 시트를 감싼 `NavigationStack` 때문에 `AppFittedSheet` 높이가 어긋나거나 빈 내비 막대가 보인다 | 중 | 시트 루트에 `.toolbar(.hidden, for: .navigationBar)`를 건다. 그래도 어긋나면 `RootView.modal`이 `.sheet` 스타일일 때 내용을 측정하는지 확인하고, 시트 Route만 `NavigationStack` 없이 그리는 분기를 검토한다(App 변경, 리뷰 대상으로 기록) |
| 후보 추가 시트에서 키보드가 시트 위를 밀어 올려 제목이 잘린다 | 중 | 그 시트만 `[.large]` detent로 바꾼다 |
| 캡처가 없는 화면(반응 현황, 후보 추가, 후보 선택, 1명 불가, 확정 취소, 5.5)의 세부가 시안과 다르다 | 높음 | 텍스트·좌표는 노트에 있으니 구조는 맞춘다. 한도가 풀리면 86:1746, 86:1554만 조회한다. 차이는 리뷰 문서에 "시안 대조 필요"로 남긴다 |
| Figma 한도 때문에 회색 버튼·분홍 정확 색을 못 맞춘다 | 중 | 기존 토큰(`surfaceMuted`/`surfacePressed`, `danger`/`dangerSubtle`)을 쓰고 새 팔레트 값은 더하지 않는다 |
| `TripDetailView` init 시그니처 변경으로 데모·앱 호출부가 깨진다 | 낮음 | 단계 3에서 앱과 데모를 같은 커밋에서 고친다 |
| 확정 샘플 id가 Home과 Trip에서 따로 놀아 5.5가 안 열린다 | 낮음 | 단계 7 검증에서 앱으로 직접 열어 본다. `TripDetailViewStateSampleTests`는 Trip 상수만 본다 |

## 롤백

- 단계별 커밋이라 문제 단계만 `git revert` 한다.
- DS(단계 1-2)는 추가만 하므로 되돌려도 다른 코드에 영향이 없다. 단, 3단계 이후가 의존하므로 역순으로 되돌린다.
- D7을 적용했다면 그 커밋은 App 내비게이션 동작을 바꾸므로 따로 되돌릴 수 있게 독립 커밋으로 둔다.
- 전체 롤백은 PR을 머지하지 않거나 머지 커밋을 revert 한다. 서버·데이터 변경이 없어 데이터 롤백은 없다.
