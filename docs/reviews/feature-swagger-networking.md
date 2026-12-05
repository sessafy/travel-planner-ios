# feature/swagger-networking 결정 기록

계획 문서: `docs/plans/2026-12-05-swagger-networking-models.md`. 계획의 "결정 사항" 표는 그대로 유효하며,
아래는 리뷰를 반영하면서 더하거나 구체화한 결정이다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| D1 | 탈퇴에서 서버가 204 를 준 뒤 로컬 토큰 삭제가 실패해도 탈퇴는 성공으로 돌려준다 | 서버 계정은 이미 지워졌고 `.signedOut` 도 방송됐다. 남은 토큰은 이 프로세스에서 다시 읽지 않고 재시작 뒤 서버 거절로 만료 처리된다. 실패로 알리면 재시도가 영원히 `.unavailable` 이 되어 사용자가 탈퇴 여부를 알 수 없다 (R1-1) |
| D2 | 로그아웃 때 refresh token 읽기가 실패하면 서버 호출만 건너뛰고 로컬 삭제는 한다. 읽기 실패 로그는 `AuthSession.currentRefreshToken()` 이 남긴다 | 사용자가 누른 로그아웃은 막히면 안 된다. 로그는 토큰 저장소를 가진 쪽이 남기는 기존 규칙(저장·삭제 실패)과 맞춘다 (R1-2, R1-3) |
| D3 | 약관 `contentUrl` 은 http(s) 스킴과 host 가 있는 절대 주소만 받고, 아니면 `.invalidData` | iOS 17 의 `URL(string:)` 은 잘못된 문자를 퍼센트 인코딩해 받아들여 상대 경로·스킴 없는 값도 통과한다. 약관 화면이 웹 페이지로 연다 (R1-5) |
| D4 | 200 인데 본문이 JSON 이 아닌 경우(지금은 도달 불가)는 모든 Repository 에서 `.unavailable` | Member·Auth 와 맞춘다. Terms 의 `.invalidData` 는 받은 약관을 해석하지 못한 경우(D3)만 뜻한다 (R1-8) |
| D5 | `SocialCredential` 에 `provider` 같은 편의 API 를 미리 두지 않는다 | 쓰는 곳이 없다. 쓸 Feature 가 생길 때 추가한다 (R1-9) |
| D6 | 로그아웃은 서버 응답(최대 요청 타임아웃 + 갱신 왕복)을 기다린 뒤 로컬 세션을 지운다. 코드로 시간을 줄이지 않는다 | 로그아웃은 보호된 operation 이라 로컬 세션을 먼저 지우면 토큰이 없어 호출이 실패한다. 로그아웃 화면을 붙일 때 로딩 표시를 둔다 (R1-6, 사용자 결정) |
| D7 | 탈퇴(DELETE)는 `RetryMiddleware` 재시도 대상에 그대로 둔다. 서버가 두 번째 DELETE 에 무엇을 주는지 확인한 뒤 결정한다 | 서버의 "이미 탈퇴됨" 응답을 모른다. 확인되면 그 status 를 성공으로 받거나 withdraw 를 재시도에서 뺀다 (R1-7, 사용자 결정) |
| D8 | 직접 로그아웃 중 갱신까지 거절되면 `.expired` 뒤에 `.signedOut` 이 온다. 이 순서는 그대로 두고, "세션 만료" 안내를 붙이는 화면이 직접 로그아웃의 `.expired` 를 보여 주지 않게 한다 | 지금은 `.expired` 를 쓰는 화면이 없다. `RemoteAuthRepository.signOut()` 문서 주석에 남겼다 (R1-10) |
| D9 | 로그아웃에서 로컬 토큰 삭제가 실패하면 `.signedOut` 을 알린 뒤 `.unavailable` 을 던진다(탈퇴 D1 과 다르게 둔다). 화면은 이동을 이 에러가 아니라 `sessionStatuses()` 로 정하고, 이 에러는 막는 안내 없이 넘기거나 가볍게만 알린다 | 같은 프로세스에서 다시 로그아웃하면 `clear()` 를 다시 시도할 수 있다. 상태는 이미 로그아웃이므로 사용자를 로그인 화면에 붙잡을 이유가 없다. 탈퇴는 재시도가 서버 401 로 끝나 의미가 없으므로 성공으로 처리한다 (R2-2) |

## 확인할 것

- 서버가 같은 회원의 두 번째 `DELETE /members/me` 에 무엇을 돌려주는지 (D7).
- 임시 서버가 지금은 목업이라(토큰 없이 `getMe` 200, 가짜 토큰 발급) 4xx 분기(401·403·409)는 실제 서버로 확인하지 못했다.

## 라운드 이력

### 라운드 1

- 리뷰 기준 스냅샷: `1fb908c8c5b6cd0b9a907a02736486d95a5edd75`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | 삭제 실패를 성공으로 처리, `withdraw_noContentButStoreFails_succeedsAndEmitsSignedOut` 추가 (D1) |
| R1-2 | 반영 | `currentRefreshToken()` 이 읽기 실패를 로그로 남기고 다시 던진다 (D2) |
| R1-3 | 반영 | `FailingTokenStore(failsLoad:)` 추가, `signOut_refreshTokenReadFails_skipsServerAndClearsSession` 추가 |
| R1-4 | 반영 | `updateNickname_forbidden_throwsTermsNotAgreed` 추가 |
| R1-5 | 반영 | 스킴·host 검사, 상대 경로 등 5개 인자로 테스트 확장 (D3) |
| R1-6 | 보류 | 순서를 바꿀 수 없고 타임아웃은 복잡도 대비 이득이 작다. 화면 단계에서 로딩 표시 (D6, 사용자 결정) |
| R1-7 | 보류 | 서버 동작 확인 후 결정 (D7, 사용자 결정) |
| R1-8 | 반영 | Terms 의 JSON 아님 분기를 `.unavailable` 로 통일 (D4) |
| R1-9 | 반영 | `SocialCredential.provider` 삭제 (D5) |
| R1-10 | 반영 | 문서 주석으로 남김 (D8) |
| R1-11 | 반영 | 앱 호스트 테스트에서 임시로 `http://3.106.197.202:8080/terms` 를 실제 요청해 ATS 차단 없이 성공함을 확인했다. 임시 테스트는 지웠다 |

### 라운드 2

- 리뷰 기준 스냅샷: `10a7f9e5fc5d88b2a03dbd615d7dd76263eba12b`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 계획 문서 6단계 매핑에 "http(s) 절대 주소만, D3 참고" 를 반영했다 |
| R2-2 | 반영 | 동작은 유지하고 D9 로 결정을 남겼다. 두 `catch` 주석이 남은 토큰의 행방을 같은 말로 설명하도록 맞췄다 |
| R2-3 | 반영 | 탈퇴 뒤 `signOut()` 을 다시 불러 logout 이 호출되지 않음(남은 토큰을 다시 읽지 않음)을 확인한다 |

### 라운드 3

- 리뷰 기준 스냅샷: `753443ddd0f99266bbec2c58ff7ca48dffaf8891`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | `StubAPI` 의 `Issue.record` 부수 효과에 기대지 않고 `recorder.logoutInputs.isEmpty` 로 직접 확인한다 |
