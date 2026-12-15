# feat/terms-reagreement 결정 기록

계획 문서: `docs/plans/2026-12-15-terms-reagreement.md`. 계획의 "결정 사항" 표(R1~R11)와 "구현 중 바뀐 점" 표는 그대로 유효하다.
리뷰 지적 번호(`R<라운드>-<n>`)와 헷갈리지 않도록, 구현·리뷰 반영 중 더한 결정은 `T` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| T1 | 가입 경로를 저장하지 못하면 남은 값을 지워 "모름(`nil`)"으로 둔다 | 만료(`.expired`)로 끝난 세션은 `signOut`·`withdraw` 를 거치지 않아 이전 값이 남는다. 다른 제공자로 다시 로그인하며 저장이 실패하면 탈퇴가 틀린 제공자(예: 카카오 회원에게 네이버 로그인)를 요구한다. 모르면 지금처럼 토큰 없이 탈퇴할 뿐이라 `nil` 이 더 안전하다 (R1-1) |
| T2 | ~~리뷰의 Consider(R1-2~R1-5)는 사용자가 요청할 때만 반영한다~~ → 사용자 요청으로 모두 반영했다(3라운드 전) | 저장소 규칙(`/ios-implement` "리뷰 결과를 반영할 때")대로 요청을 받고 반영 |
| T3 | Keychain 저장소 실패는 `reportKeychainFailure(_:)`(Data, `reportPersistenceFailure` 와 같은 형식)로 보고한다. `KeychainError` 면 `KeychainError.<case>` 와 OSStatus(`errorCode`), 아니면 `KeychainStore.<타입 이름>`(R3-1) | 실패가 로그인·로그아웃을 막지 않아 조용히 지나가면 원인을 알 수 없다. `reportPersistenceFailure` 는 `PersistenceError` 만 받아 Keychain 실패에 쓸 수 없다 (R1-2) |
| T4 | 회원 저장소는 `MemberRepositories`(App) 하나로 든다: `signaling`(화면용), `unsignaled`(탈퇴 전용), `reagreementRequests`. 탈퇴 뷰모델은 `AppContainer.makeWithdrawViewModel(memberRepositories:...)` 가 `unsignaled` 를 고른다 | 계획의 `AppContainer.makeMemberRepositories`·`unsignaledMemberRepository` 를 바꿨다. 탈퇴가 어느 저장소를 받는지를 실제 팩토리로 테스트하려면 고르는 일이 팩토리 안에 있어야 한다. 팩토리를 화면용으로 바꾸면 `AppContainerWithdrawWiringTests` 가 실패하는 것을 확인했다. App 테스트 의존에 `My` 를 더했다(`@testable import My`, `withdraw()` 가 internal) (R1-3) |
| T5 | 재동의 신호 스트림은 하나를 앱 수명 동안 공유하고 `RootView` 의 `.task` 에서만 구독한다는 제약을 `MemberRepositories`·`followTermsReagreementRequests`·`RootView` 주석에 적는다 | 순회하던 Task 가 취소되면 `AsyncStream` 이 끝나 이후 신호가 사라진다. 지금은 루트가 다시 시작되지 않아 결함은 아니다 (R1-4) |
| T6 | Keychain 리팩터 확인: 시뮬레이터에서 앱을 호스트로 한 임시 테스트로 실제 Keychain 에 `KeychainTokenStore`(저장·덮어쓰기·읽기·삭제)와 `KeychainSignInProviderStore`(저장·읽기·삭제, 토큰 항목과 섞이지 않음)를 확인했다(통과, 커밋하지 않음). **실제 소셜 로그인 → 앱 재시작 → 세션 복원은 계정이 필요해 사람이 확인한다.** PR 설명에 이 두 줄을 옮긴다 | 테스트 규약상 디스크(Keychain)에 의존하는 테스트는 저장소에 남기지 않는다 (R1-5) |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `02f98518cec0231fd1f03ea6645150f6054ba843`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | `saveProvider` 실패 시 `clearProvider()`. `InMemorySignInProviderStore(failsSave:)` 와 `signIn_saveFailure_clearsStaleProvider` 추가 (T1) |
| R1-2 | 반영(2라운드 뒤, 사용자 요청) | `reportKeychainFailure(_:)` 를 세 catch 에서. 보고 형식·저장/읽기/삭제 실패 보고 테스트 추가 (T3) |
| R1-3 | 반영(2라운드 뒤, 사용자 요청) | `MemberRepositories` + `makeWithdrawViewModel`, `AppContainerWithdrawWiringTests` (T4) |
| R1-4 | 반영(2라운드 뒤, 사용자 요청) | 단일 구독 제약 주석 (T5) |
| R1-5 | 반영(2라운드 뒤, 사용자 요청) | 실제 Keychain 왕복 확인, 실제 로그인 복원은 사람 확인 항목 (T6) |

### 2라운드

- 리뷰 기준 스냅샷: `d52056eb2ce0fd9742b6e1288a7cef1adf3533c4`

Blocker·Should fix·Consider 없음. R1-1 반영(T1)과 새 테스트를 확인했다.

### 3라운드

- 리뷰 기준 스냅샷: `a9c2a6b9bb7de3c4e7d3e905b6006a9c61b0584d`

Blocker·Should fix 없음. Consider 2건은 사용자 요청("Consider 도 모두 수정")에 따라 반영했다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | `KeychainError` 가 아닌 에러는 `KeychainStore.<타입>` 접두어로 보고. `InMemorySignInProviderStore` 가 실제 저장소처럼 `KeychainError.unexpectedStatus(errSecInteractionNotAllowed)` 로 실패해 저장소 테스트가 실제 보고 형식(errorType + errorCode)을 검증 (T3 구체화) |
| R3-2 | 반영 | `MemberRepositories` 주석의 "버퍼 없는" → "버퍼 제한이 없는(`.unbounded`)" |

### 4라운드

- 리뷰 기준 스냅샷: `6ebcac641c5b5ba65f4ca8390dda04028cf59100`

Blocker·Should fix 없음.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R4-1 | 반영 | 테스트 저장소의 실패 OSStatus 를 숫자 대신 `errSecInteractionNotAllowed` 상수로 |
