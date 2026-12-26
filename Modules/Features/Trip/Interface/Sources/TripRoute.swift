//
//  TripRoute.swift
//  TripInterface
//

import Domain
import Navigation

/// Trip 이 제공하는 화면들.
///
/// 다른 피처(Home 등)는 이 값을 `Routing.push` 해 여행 화면으로 간다. 값을 화면으로 바꾸는 것은 App 이다.
/// 연관값에는 식별자만 담는다. 딥링크로도 만들 수 있고, 이동한 화면이 최신 데이터를 다시 읽게 된다.
/// 상세가 띄우는 팝업은 예외로 제목(`placeName`)과 자리를 잡을 개수를 함께 싣는다. 다시 읽는 동안 팝업 크기를 고정하는 데 쓴다.
public enum TripRoute: Route {
    /// 여행 만들기.
    case create
    /// 여행 상세(후보·반응 현황·일정). 동행자가 반응하지 않은 후보가 있으면 후보 반응을 먼저 보인다.
    case detail(id: TripID)
    /// 동행자 초대. 여행 만들기 2/2 단계로 push 되면 `isNewlyCreated` 가 `true` 이고 전체 화면이다.
    /// 상세 등에서 가운데 팝업(`PresentationStyle.popup`, 친구 초대)으로 띄우면 `false` 다.
    case invite(id: TripID, isNewlyCreated: Bool)
    /// 초대 링크로 들어온 동행자의 진입 화면. 계획자가 동행자를 부르는 `invite(id:isNewlyCreated:)` 와 다르다.
    ///
    /// 딥링크 대상이다(`init?(invitationPathComponents:)`). 코드는 외부 입력이라 화면이 조회 결과로
    /// 초대 진입·확정 일정·오류 중 하나를 고른다. 이미 참여한 여행이면 모달을 닫고 `detail(id:)` 로 간다.
    case invitation(code: String)
    /// 초대 링크의 여행이 삭제됐다는 가운데 팝업(`PresentationStyle.popup`). 확인을 누르면 닫힌다.
    case deletedTripNotice
    /// 초대받은 동행자가 후보 카드에 차례로 반응하는 화면. 다 반응하면 같은 화면이 완료 상태로 바뀐다.
    case candidateReactions(tripID: TripID)
    /// 동행자가 가고 싶은 장소를 후보로 제안하는 화면.
    case suggestPlace(tripID: TripID)

    // MARK: 상세에서 띄우는 화면

    // 아래는 딥링크 대상이 아니다(`TripRoute+PathComponents` 가 만들지 않는다).
    // 후보·날짜는 여행 안에서만 유일하므로 여행 식별자와 함께 싣는다.

    /// 여행 수정(이름·기간). 상세의 "더보기" 에서 push 한다. 계획자만, 확정 전에만 보인다.
    case edit(id: TripID)
    /// 후보 직접 추가 팝업.
    case addCandidate(tripID: TripID)
    /// 후보 행 "…" 팝업(수정·삭제 고르기). 계획자만, 확정 전에만 보인다.
    /// `placeName` 은 제목에 쓴다(이름 하나를 보이려고 후보 목록을 다시 읽지 않는다).
    case candidateMenu(tripID: TripID, candidateID: PlaceCandidateID, placeName: String)
    /// 후보 수정 팝업.
    case editCandidate(tripID: TripID, candidateID: PlaceCandidateID)
    /// 후보 삭제 확인 팝업. `placeName` 은 제목에 쓴다.
    case deleteCandidate(tripID: TripID, candidateID: PlaceCandidateID, placeName: String)
    /// 확정 취소 확인 팝업.
    case cancelConfirmation(id: TripID)
    /// 그날 일정에 넣을 후보 선택 팝업. `day` 는 DAY 번호(1부터)다.
    /// `candidateCount` 는 후보를 읽는 동안 비워 둘 줄 수다.
    case pickCandidates(tripID: TripID, day: Int, candidateCount: Int)
    /// 일정 항목 빼기 확인 팝업. `placeName` 은 제목에 쓴다(일정 항목 하나를 읽는 API 가 없다).
    case removeScheduleItem(tripID: TripID, itemID: ScheduleItemID, placeName: String)
    /// 일정 확정 확인 팝업. `dayCount` 와 `hasUnresponded`(반응하지 않은 멤버가 있는지)는 일정을 읽는 동안 비워 둘 자리다.
    case confirmSchedule(id: TripID, dayCount: Int, hasUnresponded: Bool)
    /// 동행자가 1명이라 확정할 수 없다는 팝업.
    case confirmUnavailable(id: TripID)
    /// 확정된 일정 공유 팝업.
    case shareSchedule(id: TripID)
    /// 확정 완료 화면.
    case confirmed(id: TripID)
}
