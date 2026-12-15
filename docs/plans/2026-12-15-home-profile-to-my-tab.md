# 홈 프로필 버튼 → 마이 탭

## 목표
홈 앱바 오른쪽 위 프로필 버튼(접근성 라벨 "프로필")을 누르면 선택 탭이 마이로 바뀌고 `MyView` 가 보인다.
홈 탭의 스택·모달은 건드리지 않는다.

## 범위 밖
- 빈 상태 홈(`HomeEmptyContent`)의 앱바. 시안상 앱 이름만 있어 프로필 버튼이 없다.
- 딥링크로 마이 탭 열기(이미 `DeepLinkParser` 가 맡는다).
- 피처가 보는 `Routing`(Navigation 모듈)에 탭 개념을 넣는 일.

## 전제
- 변경 지점: `Modules/Features/Home/Sources/HomeView.swift` 앱바의 `Button {}`(접근성 라벨 "프로필"은 이미 있다).
- 탭 상태는 App 의 `AppRouter.selectedTab`(`App/Sources/Navigation/AppRouter.swift`)이 갖는다. `AppTab` 은 App 타깃 타입이라
  Home 이 알 수 없다(Home → App 의존은 `mayDepend` 위반).
- 기존 패턴: 세션 전환(`SessionControlling`)은 App 이 화면을 만들 때 피처에 클로저(`onSignOut` 등)로만 넘긴다.
- Home 데모 앱(`Modules/Features/Home/Demo/Sources/HomeDemoApp.swift`)도 `HomeView(viewModel:router:)` 를 부른다.

## 결정 사항
| 결정 | 선택 | 이유 |
|---|---|---|
| Home 이 탭 전환을 요청하는 창구 | `HomeView.init` 의 `onProfile: @MainActor () -> Void` 클로저 | `SessionControlling` 과 같은 기준. `Routing` 에 탭 개념을 넣지 않고, Home Interface 에 새 타입을 만들 필요도 없다 |
| 연결 지점 | `TabRootView` → `AppContainer.makeHomeView(router:onProfile:)` | 탭 라우터를 넘기는 곳과 같은 조립 지점 |
| 라우터 API | `AppRouter.selectTab(_:)` | 탭 전환을 테스트 가능한 한 입구로. 스택·모달은 그대로 둔다(탭 막대로 바꾸는 것과 같다) |
| 데모 | `onProfile: {}` | 데모에는 탭이 없다 |

## 변경 계획
### 1. 라우터 + Home 클로저 + 조립
- `AppRouter.selectTab(_:)` 추가.
- `HomeView` 에 `onProfile` 을 받아 `HomeContent` 앱바 버튼에서 부른다. 문서 주석 갱신.
- `AppContainer+Home.makeHomeView(router:onProfile:)`, `TabRootView` 에서 `{ router.selectTab(.my) }`.
- 데모 앱 호출부 갱신.
- 검증: 빌드.

### 2. 테스트
- `AppRouterTests`: `selectTab(.my)` 가 선택 탭을 바꾸고 홈 스택·모달을 그대로 둔다.
- `TravelPlannerSmokeUITests`: 로그인 → "프로필" 버튼 → 마이 루트가 보인다. 기본 UI 테스트 홈은 샘플(여행 있음) 상태라 앱바에 버튼이 있다.

## 위험 요소
| 위험 | 가능성 | 대응 |
|---|---|---|
| 라벨 "프로필"이 다른 버튼과 겹침 | 낮음 | UI 테스트에서 `firstMatch` 가 아닌 단일 요소로 찾아 겹치면 실패로 드러나게 한다 |

## 롤백
커밋 되돌리기. 데이터·마이그레이션 없음.
