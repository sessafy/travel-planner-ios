# 동행자 일정 화면에서 여행 나가기

작은 작업이라 계획을 짧게 남긴다.

## 배경

확정 여행에 초대 링크로 참여한 동행자가 보는 읽기 전용 일정(`TripCompanionScheduleView`, 시안 86:2157)의
"여행에서 나가기" 버튼이 비어 있었다. 확인 팝업 시안이 없어서였는데(초대 계획 D14), 지금은 시안
(Figma「디자인 최종」35_7.8)과 `TripLeaveConfirmationPopup` 이 있고 계획자 상세가 쓰고 있다.

## 결정

| ID | 결정 | 이유 |
| --- | --- | --- |
| L1 | 나가기 상태(`isLeaving`, `leaveFailure`)와 `leave()` 를 `TripInvitationViewModel` 에 둔다 | 동행자 일정 화면은 따로 ViewModel 이 없고, 그 상태(`.joinedConfirmed`)를 초대 ViewModel 이 가진다. 일정이 나중에 채워지는 흐름(R1-7)을 둘로 나누지 않는다 |
| L2 | 상세와 같은 `TripRepository.leaveTrip(id:)` 를 부른다. 초대 ViewModel 이 `tripRepository` 를 새로 받는다(App·데모 DI 한 줄씩) | 같은 API(`DELETE /trips/{id}/members/me`)와 같은 변경 알림(`.left`)으로 홈 목록이 다시 읽힌다 |
| L3 | 확인 팝업은 상세처럼 화면이 직접 `appPopup` 으로 띄운다 | 상세 D7 과 같다. 팝업은 덮개라 닫자마자 나가기를 시작해도 실패 알림과 겹치지 않는다 |
| L4 | 성공하면 `leave()` 가 `true` 를 돌려주고 화면이 `router.dismiss()` 로 초대 모달을 닫는다 | 상세는 탭 스택을 pop 해야 해서 `onClosed` 를 App 에 맡기지만, 이 화면은 홈 위 모달의 루트라 모달 라우터로 닫으면 홈이다. `join()` 이 결과를 돌려주는 패턴과 맞춘다 |
| L5 | 실패하면 상세와 같은 문구("요청을 처리하지 못했어요" + `TripError.message`) 알림만 띄우고 일정에 남는다 | 상세의 `failure` 처리와 같다 |
| L6 | 나가는 중에는 나가기·뒤로 버튼을 막는다 | 상세가 닫는 중 뒤로 버튼을 숨기는 것과 같은 이유(늦게 온 결과가 갈 곳이 없다) |

## 테스트

`TripInvitationViewModelLeaveTests`: 성공 시 참여한 여행 id 로 `leaveTrip`, 실패 시 알림·일정 유지,
실패 뒤 재시도, 진행 중 중복 호출은 한 번만 요청, 일정 화면이 아니면 요청하지 않음.

## 리뷰 1라운드

- R1-1(중복 호출 테스트 없음): 반영.
- R1-4(성공 뒤 닫히는 동안 버튼이 다시 켜짐): 반영. 성공하면 `isLeaving` 을 그대로 둔다.
- R1-2(일정 읽기 실패·나가기 실패 알림이 겹칠 수 있음): 보류. 일정을 읽는 짧은 창에서 두 요청이 모두 실패해야 하고,
  빈 일정은 읽기 실패와도 구분되지 않아 버튼을 막을 기준이 없다.
- R1-3(요청 중 `isLeaving` 검증): 보류. `StubTripRepository` 에 나가기를 붙잡는 장치가 없다. 성공 뒤 `true` 유지는 검증한다.
