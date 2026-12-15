# feat/terms-reagreement 결정 기록

계획 문서: `docs/plans/2026-12-15-terms-reagreement.md`. 계획의 "결정 사항" 표(R1~R11)와 "구현 중 바뀐 점" 표는 그대로 유효하다.
리뷰 지적 번호(`R<라운드>-<n>`)와 헷갈리지 않도록, 구현·리뷰 반영 중 더한 결정은 `T` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| T1 | 가입 경로를 저장하지 못하면 남은 값을 지워 "모름(`nil`)"으로 둔다 | 만료(`.expired`)로 끝난 세션은 `signOut`·`withdraw` 를 거치지 않아 이전 값이 남는다. 다른 제공자로 다시 로그인하며 저장이 실패하면 탈퇴가 틀린 제공자(예: 카카오 회원에게 네이버 로그인)를 요구한다. 모르면 지금처럼 토큰 없이 탈퇴할 뿐이라 `nil` 이 더 안전하다 (R1-1) |
| T2 | 리뷰의 Consider(R1-2~R1-5)는 사용자가 요청할 때만 반영한다 | 저장소 규칙(`/ios-implement` "리뷰 결과를 반영할 때"). Keychain 실패 보고·주석 보강·수동 확인 기록은 동작 결함이 아니다 |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `02f98518cec0231fd1f03ea6645150f6054ba843`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | `saveProvider` 실패 시 `clearProvider()`. `InMemorySignInProviderStore(failsSave:)` 와 `signIn_saveFailure_clearsStaleProvider` 추가 (T1) |
| R1-2 | 보류 | Consider. Keychain 실패를 `reportPersistenceFailure` 로 보고 — 사용자 요청 시 (T2) |
| R1-3 | 보류 | Consider. 탈퇴가 신호 없는 저장소를 받는다는 배선의 회귀 테스트 — 사용자 요청 시 (T2) |
| R1-4 | 보류 | Consider. 단일 스트림 구독의 주석 보강 — 사용자 요청 시 (T2) |
| R1-5 | 보류 | Consider. Keychain 리팩터 수동 확인(실제 로그인 → 재시작 → 복원)을 PR 설명에 — PR 때 (T2) |

### 2라운드

- 리뷰 기준 스냅샷: `d52056eb2ce0fd9742b6e1288a7cef1adf3533c4`

Blocker·Should fix·Consider 없음. R1-1 반영(T1)과 새 테스트를 확인했다.
