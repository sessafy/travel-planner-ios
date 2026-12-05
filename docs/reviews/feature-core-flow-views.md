# feature/core-flow-views 결정 기록

계획 문서: `docs/plans/2026-12-05-core-flow-views.md`. 계획의 "결정 사항" 표는 그대로 유효하며,
아래는 리뷰를 반영하면서 더하거나 구체화한 결정이다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| D1 | `textTertiary`(약 2.8:1)는 플레이스홀더와 장식 아이콘(배너 닫기, 상태 화면 아이콘)에만 쓴다. 읽어야 하는 글자(`AppTextField` 안내 메시지, 진행률 숫자)는 `textSecondary` | 시안 값을 유지하려고 대비 검사에서 뺀 토큰이다. 아이콘은 접근성 라벨이나 옆 제목이 뜻을 전한다 (R1-1) |
| D2 | 여행 상세에서 화면 수명 동안 남아야 하는 선택(반응, 일정 날짜)은 `TripDetailView` 가 `@State` 로 들고 하위 뷰에는 바인딩으로 넘긴다 | 탭 내용은 `switch` 로 갈아 끼워 탭을 바꿀 때마다 하위 뷰가 새로 만들어진다 (R1-2) |
| D3 | 탭 막대 표시 여부(`isTabBarVisible`)와 가운데 액션(`startTripCreation()`)은 `AppRouter` 가 판단하고 `RootView` 는 바인딩만 한다 | 뷰 본문의 분기는 유닛 테스트로 검증할 수 없다. 기존 "라우팅 상태는 모두 `AppRouter`" 원칙과 맞춘다 (R1-3) |
| D4 | 탭 막대는 push 때 지우되, 안전 영역 변화를 애니메이션으로 묶는다(`move(edge: .bottom)` + `opacity`). `opacity`/`offset` 으로 남겨 두지 않는다 | 남겨 두면 안전 영역이 그대로라 push 된 화면의 하단 CTA 아래에 빈 공간이 생긴다 (R1-9) |
| D5 | `CustomFontProvider.lineHeight` 는 글꼴 이름·크기별로 캐시한다. 글꼴을 찾지 못한 경우(등록 전)는 캐시하지 않는다. 캐시는 모듈 기본 격리(`MainActor`)를 따르고 잠금을 두지 않는다. 공급자는 앱 수명 동안 한 번 만들어 테마에 고정한다 | `appText` 가 붙은 모든 `Text` 가 `body` 마다 `UIFont(name:size:)` 를 부르지 않게 한다. 등록 전 값을 캐시하면 등록 뒤에도 시스템 행 높이가 남는다. 부르는 곳이 뷰 `body` 뿐이라 잠금은 지키는 것이 없다. 공급자를 매번 새로 만들면 캐시가 늘 빈다 (R1-8, R2-1, R2-2) |
| D6 | `TripDetailView` 의 선택 상태는 지금 `init` 에서 한 번만 채운다. 서버 연동 때 뷰모델로 옮기거나 `state` 변화에 맞춰 다시 채운다 | 지금은 `.sample` 고정이라 `state` 가 바뀌지 않는다. 계획 문서 "범위 밖"에 적었다 (R2-3) |

## 라운드 이력

### 라운드 1

- 리뷰 기준 스냅샷: `8b11278b2e7ba2509fe6112a240b5deb025f3c21`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | 안내 메시지·진행률 숫자를 `textSecondary` 로, 토큰·대비 목록 주석을 실제 용도에 맞춤 (D1) |
| R1-2 | 반영 | 반응·선택 날짜를 `TripDetailView` 로 올리고 바인딩으로 넘김 (D2) |
| R1-3 | 반영 | `AppRouter.isTabBarVisible`/`startTripCreation()` 추가, `AppRouterTests` 5개 추가 (D3) |
| R1-4 | 반영 | UI 스모크 `testNewTrip_pushesCreateScreenAndHidesTabBar` 추가 |
| R1-5 | 반영 | "둘째 날" 미포함과 규칙 문구 접미 단언 추가 |
| R1-6 | 반영 | `RootView`·UI 테스트 주석을 `AppRouter` 의 보류(`markReady()`)로 고침 |
| R1-7 | 반영 | 계획 문서 "범위 밖"에 배포 전 앱 이름 교체 항목 기록 |
| R1-8 | 반영 | `FontLineHeightCache` 추가, 캐시 테스트 2개 (D5) |
| R1-9 | 반영 | 탭 막대 삽입·제거를 애니메이션으로 묶음 (D4) |
| R1-10 | 반영 | 계획 문서 "범위 밖"의 Item 정리 항목에 `stubItems` 정리를 함께 기록 |

### 라운드 2

- 리뷰 기준 스냅샷: `0c3d27b8986cd28164b6602429052adc883fc361`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 부르는 곳이 뷰 `body` 뿐이라 잠금을 빼고 메인 액터 전용 딕셔너리로 바꿈. 테스트 스위트에 `@MainActor` (D5) |
| R2-2 | 반영 | `CustomFontProvider` 문서 주석에 "한 번 만들어 테마에 고정" 을 적음 (D5) |
| R2-3 | 반영 | 계획 문서 "범위 밖" 서버 연동 항목에 한 줄 기록 (D6) |
