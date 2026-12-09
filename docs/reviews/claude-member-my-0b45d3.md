# claude/member-my-0b45d3 결정 기록

계획 문서: `docs/plans/2026-12-09-member-my.md`. 계획의 "결정 사항" 표(D1~D14)는 아래에서 바꾼 것을 빼고 그대로 유효하다.
아래는 구현·리뷰 반영 중에 더하거나 구체화한 결정이다. 계획과 번호가 겹치지 않도록 `M` 을 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| M1 | 탈퇴 전 `fetchMe()` 가 `.termsNotAgreed`(403)면 가입 경로를 모르는 채 `withdraw(naverAccessToken: nil)` 을 부른다. 그 밖의 `fetchMe()` 실패는 계속 실패 알림이다. 네이버 회원이면 서버의 네이버 연결 해제가 빠질 수 있다 | 계획 D5·D6 을 바꾼 점(사용자 확인: 리뷰 전부 반영). D5+D6 그대로면 약관이 바뀐 회원은 탈퇴를 영구히 못 해 App Review 5.1.1(v) 와 서버 명세("약관 동의 전이어도 부를 수 있다")에 어긋난다. 네이버 연결이 남는 문제는 약관 재동의 후속 작업에서 가입 경로를 얻는 방법과 함께 다룬다 (R1-2) |
| M2 | 프로필 변경 "저장"은 아바타가 불러온 값 그대로면 서버 프로필(`MemberProfile`)을 그대로 보낸다. 바꿨을 때만 임시 대응표(D3)로 만든다 | 명세 "바꾸지 않은 값도 지금 값 그대로". 대응표에 없는 서버 값(예: `MINT`)을 임시 이름표로 바꾸면 닉네임만 바꾸는 저장도 400 이 나거나 아이콘이 바뀐다 (R1-1) |
| M3 | 마이 루트의 불러오기는 요청을 보낸 뒤 마케팅 저장이 시작됐으면(진행 중이든 끝났든) 응답의 동의 값을 쓰지 않고 화면 값을 유지한다. 저장 시작마다 `marketingRevision` 을 늘려 판단한다 | 늦게 도착한 GET 이 먼저 끝난 PUT 의 값을 덮어 서버와 스위치가 어긋난다. `isSavingMarketing` 만으로는 "저장이 이미 끝난" 경우를 못 막는다 (R1-3) |
| M4 | 마이 루트·프로필 변경의 불러오기가 `.task` 취소로 실패하면 `.failed` 로 바꾸지 않는다 | 화면이 사라진 것은 실패가 아니고 다시 나타나면 다시 불러온다. 네트워크 진단은 이미 취소를 실패로 보고하지 않는다(`NetworkFailure.isCancellation`) (R1-7) |
| M5 | `SpyMemberRepository`(저장·`fetchMe`)와 `SpyAuthRepository`(탈퇴)는 `hold()`/`release()` 로 응답을 멈춰 둘 수 있다 | 진행 중 연타 무시, 늦은 응답 같은 순서 의존 동작을 `sleep` 없이 결정적으로 테스트한다. 메인 액터 큐 순서에 기대는 방식은 실제로 흔들렸다 |
| M6 | UI 테스트 스텁 묶음은 튜플 대신 `AppContainer.UITestStubs` 구조체다 | 계획에서 바꾼 점. 항목이 넷이 되어 SwiftLint `large_tuple`(최대 3)에 걸린다. 멤버 이름은 튜플과 같아 기존 테스트가 그대로 돈다 |
| M7 | 프리뷰용 `PreviewMemberRepository` 는 `My/Sources/PreviewMemberRepository.swift` 에 둔다 | 여러 화면 프리뷰가 함께 쓰고, 타입당 한 파일 규약 (R1-6) |
| M8 | 데모는 받은 값을 보관하는 `DemoMemberRepository`(데모 파일 안 `private actor`)를 쓴다 | `StubMemberRepository` 는 저장 후 항상 `Member.sample` 을 돌려줘 스위치가 되돌아가고 닉네임이 바뀌지 않는다 (R1-4) |
| M9 | `UITestMemberRepository` 의 닉네임은 `MyViewState.sample.nickname` 을 쓴다. 카탈로그의 "여행가는구름" 은 `shouldTranslate: false` 로 둬 로케일과 상관없이 같은 값이다 | 두 값이 따로 하드코딩되면 조용히 어긋난다. 번역되면 UI 테스트의 "서버 회원" 닉네임이 로케일 따라 바뀐다 (R1-9, R2-3) |
| M10 | 스파이를 `hold()` 한 테스트는 `release()` 전에 `#require` 를 쓰지 않고 `#expect` 를 쓴다 | `#require` 가 실패하면 `release()` 에 닿지 못해 멈춘 Task·continuation 이 남는다 (R2-2) |
| M11 | 스파이를 멈춰 두고 기다리는 테스트가 있는 스위트는 `.timeLimit(.minutes(1))` 을 단다. 대기 루프는 헬퍼로 모으지 않는다 | 대기 조건이 끝내 충족되지 않으면 테스트가 멈추지 않고 실패해야 한다. 스위트 트레이트 한 줄이면 7곳을 모두 덮고, 헬퍼는 실패 기록을 위해 DomainTesting 이 Testing 에 의존해야 한다 (R3-1) |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `dbcff68f035e40a9759d738b0d9f907c876d5f60`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | 아바타 그대로면 서버 프로필 그대로 전송 (M2). `save_avatarUnchanged_sendsCurrentProfileAsIs` 추가 |
| R1-2 | 반영 | 약관 미동의면 토큰 없이 탈퇴 (M1, 계획 D5·D6 변경 — 사용자 결정). `withdraw_termsNotAgreed_sendsNilTokenWithoutFailure` 추가, 기존 `withdraw_fetchMeFailure_setsFailure` 는 `.unavailable` 로 바꿈 |
| R1-3 | 반영 | `marketingRevision` (M3). `load_responseOlderThanFinishedSave_keepsSavedValue` 추가 |
| R1-4 | 반영 | 데모 회원 저장소 (M8) |
| R1-5 | 반영 | `load_whileSavingMarketing_keepsUserChoice`, `load_afterFailedRetrySuccess_isLoaded`, `load_afterLoadedAndEdited_keepsInput` 추가 |
| R1-6 | 반영 | 파일 분리 (M7) |
| R1-7 | 반영 | 저장소는 취소를 실패로 보고하지 않음을 확인. 화면도 취소면 `.failed` 로 바꾸지 않게 함 (M4). 테스트는 2라운드 R2-1 에서 추가 |
| R1-8 | 반영 | `SpyAuthRepository.hold()` 추가 (M5). `withdraw_whileWithdrawing_isIgnored`, `save_whileSaving_isIgnored` 추가 |
| R1-9 | 반영 | 샘플 닉네임 공유 (M9) |

### 2라운드

- 리뷰 기준 스냅샷: `8a7ff8c48a1f98806e8a7ae32dfe20cfbe2ad660`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 두 ViewModel 에 `load_cancelled_staysLoading` 추가(`holdFetchMe()` 로 결정적). 취소 검사를 지우면 실패하는 것을 확인 |
| R2-2 | 반영 | hold 와 release 사이 `#require` 4곳을 `#expect` 로 (M10) |
| R2-3 | 반영 | 상수 분리 대신 카탈로그 `shouldTranslate: false`. 샘플·UI 테스트 저장소가 지금 구조 그대로 같은 값을 쓴다 (M9) |

### 3라운드

- 리뷰 기준 스냅샷: `d67058ab6a11d752ea6e3460b17a484791bef62e`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | 세 ViewModel 테스트 스위트에 `.timeLimit(.minutes(1))` (M11) |
