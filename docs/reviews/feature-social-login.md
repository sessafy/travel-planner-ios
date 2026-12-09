# feature/social-login 결정 기록

계획 문서: `docs/plans/2026-12-08-social-login.md`. 계획의 "결정 사항" 표(D1~D11)는 그대로 유효하며,
아래는 구현·리뷰 반영 중에 더하거나 구체화한 결정이다. 계획과 번호가 겹치지 않도록 `S` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| S1 | 다른 앱으로 나갔다 오는 SDK 로그인(카카오톡·네이버 앱)만 `ExternalLoginWaiter` 로 감싼다. 앱이 백그라운드로 갔다가 다시 활성화된 뒤 0.5초 안에 **콜백 URL** 이 오지 않으면 `.cancelled` 로 끝내고, 결과는 한 번만 넘긴다. 어댑터의 `handle(_:)` 이 SDK 콜백을 처리하면 `callbackDidArrive()` 를 불러 이후로는 SDK 결과를 기다린다. 앱 안 웹 로그인(카카오계정, 네이버 앱이 없을 때)은 `wait(watchesAppReturn: false)` 로 받아 취소 판정 없이 한 번만 넘기는 보호만 받는다. 네이버 SDK 에 refresh token 이 남아 있으면 앱 경로에서도 네이버 앱을 열지 않고 네트워크로 갱신만 해 콜백이 없다. 이때 다른 앱에 다녀오면 취소로 끝나지만 드물고 다시 누르면 되므로 받아들인다 | 앱 로그인은 콜백 URL 이 와야 completion 이 불려, 콜백 없이 돌아오면 로그인 화면이 영구히 잠긴다. 판정 기준을 "결과"에서 "콜백"으로 바꿨다: 콜백 뒤 SDK 가 네트워크로 토큰을 교환하므로(카카오 `AuthController` 0.1초 지연 + `token(code:)`, 네이버 `PerformAppLogin.requestAccessToken`) 결과 기준이면 느린 망에서 성공을 버린다. 웹 로그인 중 사용자가 인증번호를 보러 다른 앱에 다녀오는 것은 정상이라 끊으면 안 된다. 네이버 앱 사용 여부는 SDK 와 같은 기준(`naversearchthirdlogin://` 을 열 수 있는지)으로 판단한다 (R1-1, R2 번복 S1 — 사용자 결정, R2-1, R2-2, R3-2, R3-5) |
| S2 | 약관 화면은 제출 중 뒤로 가기(버튼·스와이프)를 막고, `leave()` 도 제출 중이면 로그아웃하지 않는다 | 제출 중에 떠나면 재동의 로그아웃과 진행 중인 동의·가입이 엇갈려 로그아웃된 채 탭이 뜨거나 사라진 화면에 알림이 걸린다 (R1-2) |
| S3 | 마이의 로그아웃·탈퇴 콜백은 `() async -> Void` 다. 뷰가 응답까지 버튼을 잠그고 진행 표시를 하며, 화면이 사라져도 작업을 취소하지 않는다. 화면 전환은 계속 세션 상태 구독(D6)이 한다 | `feature-swagger-networking.md` D6 의 "로그아웃 화면을 붙일 때 로딩 표시". 화면을 먼저 바꾸면 늦게 끝난 로컬 삭제가 새 로그인 토큰을 지울 수 있다. `AsyncButton` 은 사라질 때 취소하므로 쓰지 않는다 (R1-3) |
| S4 | UI 테스트 스텁 인증으로 실행하면 소셜 SDK 를 초기화하지 않고 콜백 URL 처리기도 등록하지 않는다 | 로컬 `ClientKeys.xcconfig` 유무와 상관없이 UI 테스트가 같은 조건으로 돈다 (R1-8) |
| S5 | 카카오 키가 비면 URL 스킴은 `kakao-unconfigured` 로 등록한다(`$(KAKAO_NATIVE_APP_KEY:default=-unconfigured)`) | bare `kakao` 스킴은 다른 앱의 링크를 가로챌 수 있다. 빌드 설정 연산자로 항목을 빼지 않고 무해한 값으로 바꾼다 (R1-7) |
| S6 | 카카오는 `isKakaoTalkLoginAvailable()` 분기 대신 카카오톡 로그인을 먼저 시도하고 `ClientFailed(.NotSupported)` 면 카카오계정 로그인으로 넘어간다 | 계획에서 바꾼 점. SDK 2.30 에서 해당 API 가 deprecated 이고 SDK 가 권하는 방식이다 (R1-10) |
| S7 | 세션 상태 구독(D6)은 컨테이너 Task 가 아니라 `RootView` 의 `.task` 가 시작한다 | 계획에서 바꾼 점. 컨테이너는 라우터를 모른다. `RootView` 는 앱 수명 동안 사라지지 않는다 |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `dcb0d5fcaca4dc307143f6d8bab8c17cb6345d68`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | `ExternalLoginWaiter` 추가, 카카오·네이버 어댑터가 사용. `ExternalLoginWaiterTests` 4개 (S1) |
| R1-2 | 반영 | `navigationBarBackButtonHidden(isSubmitting)`, `leave()` 제출 중 무시. `leave_재동의제출중_로그아웃하지않음` 추가 (S2) |
| R1-3 | 반영 | `MyView`·`MyWithdrawView` 콜백 async, 진행 표시·잠금 (S3) |
| R1-4 | 반영 | `signIn_취소아닌실패_다시시도실패`(인자 5개), `submit_재동의실패_다시시도안내만` 추가 |
| R1-5 | 반영 | `AppContainerSocialLoginTests` 에 키 없음 → `.notConfigured`·처리기 없음 테스트 |
| R1-6 | 반영 | Xcode 자동 추출로 생긴 의도하지 않은 변경이라 `develop` 으로 되돌림(사용자 확인) |
| R1-7 | 반영 | 빈 키일 때 `kakao-unconfigured` (S5). 빌드된 Info.plist 로 확인 |
| R1-8 | 반영 | 스텁이면 SDK 초기화 생략 (S4), 테스트 추가 |
| R1-9 | 반영 | `makeUITestAuth` 우선순위 테스트 3개 |
| R1-10 | 반영 | 결정 기록에 남김 (S6) |

### 2라운드

- 리뷰 기준 스냅샷: `3c21ebc68a49cade37ee4285da5dfbdc08029761`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| 번복 S1 | 반영 | 판정 기준을 "결과 없음"에서 "콜백 URL 없음"으로 바꿈. 사용자가 전부 반영을 요청해 번복을 확정 (S1) |
| R2-1 | 반영 | 카카오계정(웹) 로그인은 대기기 없이 `withCheckedContinuation` (S1) |
| R2-2 | 반영 | 네이버 앱을 열 수 없으면 대기기 없이 받는다 (S1) |
| R2-3 | 반영 | `waitForScheduledCancellationChecks()` 로 취소 판정이 끝난 뒤 결과를 줘 순서에 기대지 않는다. 가드 두 개를 지우면 3개 테스트가 실패하는 것을 확인 |
| R2-4 | 반영 | `KakaoCredentialProvider.outcome(fromWaiter:)` 를 `nonisolated static` 으로 빼고 `KakaoCredentialProviderTests` 추가 |

### 3라운드

- 리뷰 기준 스냅샷: `40ad8a2aee600c8a5530586960c9bb99e7f33768`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | 어댑터의 SDK 호출을 `KakaoCredentialProvider.SDK`·`NaverCredentialProvider.SDK` 로 주입하고 SDK 초기화는 `configureSDK` 로 뺐다(`makeSocialLogin` 이 부른다). 경로·`handle` 분기 테스트 8개 추가. 경로 선택과 `callbackDidArrive` 를 망가뜨리면 3개가 실패하는 것을 확인 |
| R3-2 | 반영 | 웹 로그인도 `waiter.wait(watchesAppReturn: false)` 로 받아 completion 이 두 번 와도 크래시하지 않는다 (S1) |
| R3-3 | 반영 | 대기가 끝날 때 자기 시도일 때만 `current` 를 지운다 |
| R3-4 | 반영 | 끝난 시도의 예약된 취소 판정을 취소하고 목록을 비운다. `waitForScheduledCancellationChecks()` 는 테스트 전용으로 문서화 |
| R3-5 | 반영 | 네이버 refresh token 갱신 경로는 콜백이 없어 취소될 수 있음을 어댑터 문서와 S1 에 적었다 (S1) |

### 4라운드

- 리뷰 기준 스냅샷: `f704532b4fba015605854e82fa160b4c23e257dc`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R4-1 | 반영 | 취소 판정을 시도별(`ObjectIdentifier`)로 두고 끝난 시도의 것만 취소한다. 지금은 시도가 겹치는 경로가 없어(로그인 중 버튼 잠금, 카카오 경로는 순차) 겹침 테스트는 두지 않았다 |
| R4-2 | 반영 | 대기기·카카오·네이버 테스트 스위트에 `.timeLimit(.minutes(1))` 을 걸어 회귀가 멈춤이 아니라 실패로 드러나게 했다 |
