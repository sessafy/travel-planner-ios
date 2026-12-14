# claude/trip-server-research-d0d3e0 결정 기록

계획 문서: `docs/plans/2026-12-14-trip-invitation.md`(3부작 1/3). 계획의 "결정 사항" 표(I1~I10)는 아래에서 바꾸거나
구체화한 것을 빼고 그대로 유효하다. 아래는 구현·리뷰 반영 중에 더하거나 구체화한 결정이다. 계획과 번호가 겹치지 않도록 `V` 를 붙인다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| V1 | 초대 링크 스킴은 Info.plist 키 `APP_URL_SCHEME`(`App/Project.swift`, 값 `AppConstants.urlScheme`)을 `AppConfiguration.appURLScheme`(static, 처음 읽을 때 한 번)으로 읽어 `TripInviteViewModel` 에 넘긴다. 키가 없으면 `preconditionFailure` | 계획 I5 를 구체화. `AppContainer` 에 저장 프로퍼티로 두면 생성자가 SwiftLint `function_body_length`(50줄)를 넘는다. 매니페스트가 항상 넣는 값이라 없으면 서버 주소처럼 설정이 깨진 것이다 |
| V2 | 여행·초대 저장소 조립은 `AppContainer.makeTripRepositories(_:_:stub:)`(`AppContainer+Trip.swift`)가 같은 인스턴스를 두 프로토콜로 돌려준다. UI 테스트 스텁 묶음(`UITestStubs`)에 `invitation` 을 더했고, 스텁도 같은 `UITestTripRepository` 다 | 계획 I1·I10. 같은 인스턴스여야 참여 알림(`.joined`)이 홈으로 간다. 생성자 줄 수 제한 때문에 헬퍼로 뺐다 |
| V3 | 참여(`joinTrip`)의 410 은 생성 출력에 `.gone` 이 없어 `.undocumented(statusCode: 410, _)` 를 `.tripDeleted` 로 바꾼다 | 계획 위험 요소에서 예고한 경우가 실제로 그랬다 |
| V4 | 계획자 초대 화면의 상태 타입은 `TripInviteLoadState { loading, loaded, failed(TripError) }` 이다. 실패 화면은 `.notFound` 가 아니면 "다시 시도", 항상 "닫기" 를 보인다 | 계획 I9 가 "로딩·실패(다시 시도)·본문" 만 적었다. 타입당 한 파일 규약 |
| V5 | 초대 화면(`TripInvitationViewModel.load()`)은 `.joinedConfirmed` 면 다시 조회하지 않는다. `.entry` 면 화면을 둔 채(`.loading` 으로 바꾸지 않고) 다시 조회해 성공하고 여전히 `.entry` 일 때만 값을 바꾼다. 실패는 알리지 않는다. `.loading`·`.failed` 는 진행 표시부터 읽는다 | 후보 반응 화면에서 돌아와 `.task` 가 다시 돌 때 연결이 끊겼다고 방금 참여한 여행에 오류 화면이 뜨면 안 된다(R1-1). 다시 조회하지 않으면 참여 뒤 인원이 옛 값(2/4명)으로 남는다(R2 번복 제안, 사용자 결정으로 수정). 그사이 참여가 화면을 바꿨으면 결과를 버린다 |
| V6 | 전체 화면 모달의 처음 읽기(초대 진입·계획자 초대)는 `TripModalLoadingView` 로 그린다. 진행 표시와 함께 `AppCompletionLayout` 과 같은 자리(오른쪽 위)에 닫기를 둔다 | 오프라인이면 타임아웃과 재시도가 끝날 때까지 스피너에 갇혀 모달을 닫을 수 없다 (R1-3) |
| V7 | 초대 인원 요약 규칙(`TripInviteViewState.memberSummary(memberCount:capacity:)`)은 `+Domain` 에 둔다. 샘플이 같은 함수를 부른다 | 실제 서버 경로가 쓰는 규칙이다. `+Sample` 에 두면 3/3 에서 샘플 파일을 정리할 때 함께 지워질 수 있다 (R1-4) |
| V8 | 빈 홈 "초대코드로 참여하기" 는 알림 버튼의 action 에서 바로 `router.present(..., .fullScreenCover)` 를 부른다. `onDismiss` 뒤로 미루지 않는다 | 알림 닫힘과 모달 표시가 겹치지만 UI 테스트(`testEmptyHome_enteringInviteCode_showsInvitation`)에서 정상 동작을 확인했다. 깨지면 그때 미룬다 (R1-6) |
| V9 | 막 만든 여행용 `TripInviteViewState.newlyCreatedSample(for:)` 과 그 테스트를 지웠다. `TripInvitationViewState+Sample` 은 쓰는 곳이 없지만 계획에 없는 파일이라 남겼다 | trip-core T7 이 "초대 세션에서 지운다" 고 정했다. 초대 화면이 서버 값을 쓰게 됐다 |
| V10 | `UITestTripRepository` 는 초대 참여 결과를 동행자(`myRole: .companion`)로 돌려준다. 목록·상세는 계획자 그대로다 | 동행자 흐름 UI 테스트가 계획자 상세로 통과하면, 화면이 역할로 갈릴 때 엉뚱한 이유로 깨지거나 통과한다 (R2-1) |
| V11 | 초대 UI 테스트는 `setUp` 에서 앱을 띄우지 않고, 테스트마다 `launch(extraArguments:)` 로 띄운다 | 빈 홈 테스트가 `setUp` 의 실행을 끄고 다시 띄워 한 번이 낭비됐다. `TravelPlannerSessionUITests` 와 같은 모양 (R2-2) |
| V12 | 로딩 중 닫기(V6)는 UI 테스트용 지연 코드 `SL0W00`(미리보기가 `StubTrip.slowPreviewSeconds` 초 뒤 실패, 모달이 닫히면 취소로 끝남)로 확인한다. 지연 값은 정수 상수 하나로 두고 호출부에서 `.seconds(_:)` 로 감싼다 | 클로저만 넘기는 코드라 유닛 테스트로 볼 것이 없고, 실제 회귀는 화면 단위에서 난다 (R2-3) |
| V13 | 겹친 요청 순서를 재현하는 테스트는 `StubInvitationRepository` 의 `holdNextPreview()`·`releaseHeldPreviews()`(참여는 `holdNextJoin()`)로 한다. V5 의 "결과 버림" 분기는 다시 조회 중 참여 실패와 취소 두 경우를 테스트하고, guard 를 빼면 둘 다 실패하는 것을 확인했다 | 조회가 곧바로 끝나는 스텁으로는 이 분기를 지나가지 않는다. `StubTripRepository.holdNextRead()` 와 같은 모양 (R3-1) |

## 라운드 이력

### 1라운드

- 리뷰 기준 스냅샷: `c7b15ad1def5e363ba4db066e9cf0c09d4539462`
- 사용자 결정: Should fix 와 Consider 를 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | 이미 진입·참여 화면이면 다시 조회하지 않음 (V5). `load_이미진입_다시조회하지않음`, `load_확정참여뒤_다시조회하지않음` 추가 |
| R1-2 | 반영 | `joinTrip_okWithInvalidDate_throwsUnavailableWithoutChange` 추가(변경 없음 확인은 409 테스트와 같은 방식) |
| R1-3 | 반영 | 로딩 화면에 닫기 (V6). 초대 진입·계획자 초대 둘 다 |
| R1-4 | 반영 | `memberSummary` 를 `+Domain` 으로 옮기고 테스트도 `TripInviteViewStateDomainTests` 로 옮김 (V7) |
| R1-5 | 반영 | `testConfirmedInvitationLink_join_showsReadOnlySchedule_thenBackGoesHome` 추가 |
| R1-6 | 반영 | 시뮬레이터 수동 확인 대신 UI 테스트 `testEmptyHome_enteringInviteCode_showsInvitation` 으로 확인. 통과해 방식은 유지 (V8) |

### 2라운드

- 리뷰 기준 스냅샷: `400285921df219bfd26ad113b2e8c724003db3a1`
- 사용자 결정: Consider 와 번복 제안을 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 참여 스텁을 동행자 역할로 (V10) |
| R2-2 | 반영 | 테스트마다 `launch(extraArguments:)` (V11) |
| R2-3 | 반영 | `testSlowInvitationLink_closeWhileLoading_goesHome` 추가 (V12) |
| V5 번복 제안 | 반영 | 진입 화면에서도 조용히 다시 조회 (V5 수정). `load_이미진입_다시조회하지않음` 을 `load_이미진입_다시조회해최신값으로`, `load_이미진입_다시조회실패해도진입유지` 로 바꿈 |

### 3라운드

- 리뷰 기준 스냅샷: `3b001d91580383f3e80be8e10e2b2deb932aca1f`
- 사용자 결정: 모두 반영한다.

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | 스텁에 미리보기 붙잡기 추가, `load_진입다시조회중참여실패_오류화면을덮지않음`, `load_진입다시조회취소됨_화면을바꾸지않음` 추가 (V13) |
| R3-2 | 반영 | `slowPreviewDelay` 를 지우고 `slowPreviewSeconds` 하나만 둠. `Duration.seconds(60)` 으로 합치면 `no_magic_numbers` 경고가 나서 정수 상수 쪽을 남겼다 (V12) |
