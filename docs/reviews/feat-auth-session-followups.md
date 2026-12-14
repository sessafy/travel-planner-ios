# feat/auth-session-followups 결정 기록

계획 문서: `docs/plans/2026-12-14-withdraw-sdk-tokens-session-expiry.md`. 계획의 "결정 사항" 표(A1~A9)는 그대로 유효하다.
아래는 구현·리뷰 반영 중에 더하거나 구체화한 결정이다. 계획과 번호가 겹치지 않도록 `F` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| F1 | 사용자 로그아웃 표시(A7)는 탭에서 처리하는 첫 세션 종료 이벤트가 소비하고, 처음 값이 아닌 `.signedIn`(새 세션)이 오면 `SessionNotices.sessionStarted()` 가 지운다 | 탭이 아닌 화면(만료 전환 중 등)에서 로그아웃이 눌리면 표시가 소비되지 않고 남아, 재로그인 뒤 첫 진짜 만료 안내를 삼킨다. 새 세션 시작은 이전 로그아웃 의도가 끝났다는 확실한 신호다 (R1-1) |
| F2 | UI 테스트의 만료 재현(`-UITestSessionExpiresOnMy`)은 마이 탭에서만 할 수 있는 마케팅 동의 저장(`updateMarketingAgreement`)이 일으킨다. 내 정보 조회(`fetchMe`) 순번에 묶지 않는다 | 계획은 `fetchMe` 로 적었지만 홈 인사말도 `fetchMe` 를 부른다. 순번에 묶으면 홈의 조회 횟수가 바뀔 때 만료가 홈에서 일어나 테스트가 엉뚱한 이유로 깨진다 (R1-2) |
| F3 | `makeMyView` 는 `let viewModel = ...; return MyView(...) { [authRepository, sessionNotices] in` 로 나눈다 | 한 줄 생성식에 캡처를 더하면 128자로 `line_length`(120) 경고, 캡처 목록만 줄바꿈하면 `closure_parameter_position` 경고가 난다. 린트를 지키는 가장 작은 diff다 (R1-4) |
| F4 | 탈퇴 뷰모델 테스트의 정리 스파이는 DomainTesting 이 아니라 테스트 파일 안 `private` 타입으로 둔다. 자격 증명은 `StubSocialCredentialProvider` 에 맡긴다 | 계획이 "구현 중 판단"으로 남긴 부분. 쓰는 곳이 한 테스트뿐이다 |
| F5 | 마이 화면에서 API 호출이 세션 만료로 실패해도 피처의 실패 알림(예: `marketingNotSaved`)은 이번 범위에서 건드리지 않는다 | 스텁 경로를 시뮬레이터 녹화로 프레임별 확인한 결과, 세션 구독이 먼저 탭을 내려 알림이 보이지 않았다. 실제 저장소에서 순서가 달라 깜빡인다면 "만료로 인한 실패를 피처 알림에서 빼기"는 별도 계획으로 한다 (R2-2) |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `586f3fac3baaa18d8066e53fa136e83cf981a49d`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | `SessionNotices.sessionStarted()` 를 추가하고 처음 값이 아닌 `.signedIn` 에서 부른다. `follow_laterSignedIn_clearsUnconsumedSignOutExpectation` 추가 (F1) |
| R1-2 | 반영 | 만료 신호를 `fetchMe` 순번에서 마케팅 동의 저장으로 옮겼다. UI 시나리오 (a)는 마이 탭에서 스위치를 누른다. 전체 실행에서 한 번 실패해, 저절로 사라지는 토스트를 로그인 화면보다 먼저 확인하도록 순서를 바꿨다(UI 타깃 3회 반복 통과) (F2) |
| R1-3 | 반영 | `clearLocalTokens_호출됨_SDK로그아웃한번`(카카오·네이버), `clearLocalTokens_어댑터둘_모두정리` 로 이름을 바꿨다 |
| R1-4 | 기각 | 제안대로 한 줄로 되돌리면 린트 경고가 난다. 지금 형태를 유지한다 (F3) |

### 2라운드

- 리뷰 기준 스냅샷: `67822b2e17857439b91f9a9b0ef8fbefe7d555f0`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 테스트를 결과 기준으로 바꿨다: 로그아웃 표시가 남은 채 `.signedOut`(스플래시) → `.signedIn` → `.expired` 면 토스트가 있다. `sessionStarted()` 호출을 빼면 실패하는 것을 확인 (F1) |
| R2-2 | 보류 | 계획 밖 파일(`MyViewModel`)이고, 시뮬레이터 녹화 프레임 밝기로 확인했을 때 알림 깜빡임이 없었다. 실제 서버 경로에서 보이면 별도 계획 (F5) |

### 3라운드

- 리뷰 기준 스냅샷: `e86cafe79398c2a37b0a90c8f3a5196c585e51ed`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | 스파이 시작값 `.signedIn` 이 재로그인 뒤 탭 상태를 미리 둔 것임을 주석으로 남겼다 |
