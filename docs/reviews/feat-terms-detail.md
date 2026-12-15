# feat/terms-detail 결정 기록

계획 문서가 없다. 약관 동의 화면의 "보기"(서버 `contentURL`)를 앱 안 웹뷰 시트로 연다.
`2026-12-08-social-login.md` 의 범위 밖 항목 "약관 보기(contentURL 열기)"를 마무리한다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| T1 | 약관 본문은 `SFSafariViewController` 나 외부 브라우저가 아니라 `WKWebView` 를 감싼 `TermsWebView` 로, 제목·닫기 버튼이 있는 시트(`TermsDetailView`)에 띄운다 | 사용자 결정. 가입 도중에 앱을 떠나지 않게 한다. 최소 지원(iOS 17)에 SwiftUI `WebView`(iOS 26+)가 없다 |
| T2 | 웹뷰는 `nonPersistent` 데이터 저장소를 쓴다 | 약관은 읽기만 한다. 쿠키·캐시를 남길 이유가 없다 |
| T3 | 읽기 시작(`.loading`) 전환은 띄우는 쪽(초기값, "다시 시도" 버튼)이 하고, 웹뷰 Coordinator 는 결과(`.loaded`/`.failed`)만 쓴다 | `updateUIView` 안에서 `@State` 를 바꾸면 뷰 갱신 중 상태 변경이 된다 (R1-2) |
| T4 | 메인 프레임 응답이 200..<400 이 아니면 정책으로 취소해 실패 화면을 보인다. 취소(`NSURLErrorCancelled`)는 실패로 보지 않는다. 응답을 거절한 직후의 실패는 서버 실패(`.failed(.server)`, "잠시 후 다시 시도해주세요.", 아이콘 `.warning`)로, 그 밖은 연결 실패(`.failed(.connection)`, "연결을 확인하고…", 아이콘 `.offline`)로 안내한다. 서버 실패 아이콘은 시안이 없어 DesignSystem 기본 오류 상태와 같은 `.warning` 을 쓴다 | 서버 오류 페이지를 약관 본문처럼 보이지 않게 한다. 정책 취소는 WebKit 오류(`WebKitErrorDomain` 102)로 오므로 Coordinator 가 거절 여부를 기억해 원인을 고른다 (R1-3, R2-2, R2-3, R3-1) |
| T5 | **현재 떠 있는 페이지**(`webView.url`, 없으면 처음 연 주소)와 다른 호스트나 http(s) 가 아닌 주소로 가는 사용자 링크·새 창은 `openURL` 로 시스템에 넘긴다. 같은 호스트의 새 창은 이 웹뷰에서 연다. 새 창은 `target="_blank"`(`decidePolicyFor`, targetFrame nil)와 JS `window.open`(`createWebViewWith`) 두 경로 모두 같은 판정을 탄다. 사용자가 시작하지 않은 다른 호스트 이동(리다이렉트 등)은 막지 않는다 | 시트 안에서 외부 사이트를 돌아다니지 않게 하되, 리다이렉트(`www.` 등)로 들어간 페이지의 앵커·목차 링크가 외부로 튕기지 않게 한다 (R1-5, R2-1, 라운드 2 번복: 기준을 처음 주소에서 현재 페이지로 바꿈. 사용자 승인) |
| T6 | 판정 로직(`Phase.afterFailure`, `Phase.acceptsResponse`, `LinkHandling.decide`, `loadTarget`)은 정적 함수로 두고 Swift Testing 으로 검증한다. `WKWebView` 자체는 단위 테스트하지 않는다. Coordinator 의 상태(`lastRequestedURL`, `didRejectResponse`)를 다루는 지점은 문서 주석에 모아 적는다 | 웹뷰 콜백은 단위 테스트로 재현하기 어렵다 (R1-4, R3-2, R3-4) |
| T7 | 시트 상태는 주소가 있는 항목에서만 만들어지는 `TermsDetail`(실패 가능 init)로 둔다 | 시트 안 옵셔널 분기로 빈 시트가 뜰 여지를 없앤다 (R1-7) |
| T8 | "다시 시도"는 처음 주소가 아니라 메인 프레임에서 마지막으로 읽으려던 주소를 다시 읽는다. 그 주소는 메인 프레임 이동을 허용하는 `decidePolicyFor navigationAction` 한 곳에서만 기록한다 | 본문 안에서 다른 페이지로 가다 실패했을 때 처음 화면으로 돌아가지 않게 한다 (R2-3) |

## 라운드 이력

### 라운드 1

- 리뷰 기준 스냅샷: `6512410d806948b1caf3e86ff12dbdba2469ef9e` (R1-1 정리 뒤 `review-snapshot.sh` 로 다시 뽑아도 같은 값)

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 일부 반영 | push 허용은 사용자의 의도된 임시 변경이라 유지하되, JSON 을 깨는 `//` 주석 대신 deny 줄을 지웠다. 커밋에는 넣지 않고 사용자가 나중에 되돌린다 |
| R1-2 | 반영 | `Coordinator.load` 에서 phase 대입을 빼고 "다시 시도"가 `.loading` 으로 바꿈 (T3) |
| R1-3 | 반영 | `decidePolicyFor navigationResponse` 로 4xx·5xx 취소 (T4) |
| R1-4 | 반영 | `TermsWebViewTests`(취소·오프라인, 상태 코드) 추가 (T6) |
| R1-5 | 반영 | `decidePolicyFor navigationAction` 과 `WKUIDelegate` 로 링크 처리, `TermsWebViewLinkHandlingTests` 추가 (T5) |
| R1-6 | 반영 | 선택 테스트 픽스처에 `detailURL` 상수를 둠 |
| R1-7 | 반영 | `TermsDetail` 로 시트 상태를 바꾸고 `TermsDetailTests` 추가 (T7) |

### 라운드 2

- 리뷰 기준 스냅샷: `8aa6c6984905f9be340ad7a347a16cd9b5ceca3f`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | `createWebViewWith` 도 `openNewWindow` 로 같은 판정을 탐 (T5) |
| R2-2 | 반영 | `WebKitErrorDomain` 102 가 무시되지 않는지, 거절 직후면 서버 실패인지 테스트 2개 추가 (T4) |
| R2-3 | 반영 | 실패 원인별 문구, 다시 시도는 마지막 요청 주소 (T4, T8) |
| T5 번복 | 반영 | 링크 판정 기준을 `webView.url ?? origin` 으로. 사용자가 "전부 수정"으로 승인 (T5) |

### 라운드 3

- 리뷰 기준 스냅샷: `7ea5ecc7e3118f43a69337b267ad145fb80392b6`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | 서버 실패는 `.warning` 아이콘 (T4) |
| R3-2 | 반영 | `TermsWebView.loadTarget` 으로 빼고 테스트 3개 추가 (T6, T8) |
| R3-3 | 반영 | `openNewWindow` 의 중복 대입 삭제. 기록은 `decidePolicyFor navigationAction` 한 곳 (T8) |
| R3-4 | 반영 | `didRejectResponse`·`lastRequestedURL` 을 켜고 끄는 지점을 문서 주석으로 정리 (T6) |
