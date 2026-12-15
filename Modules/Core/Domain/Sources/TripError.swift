//
//  TripError.swift
//  Domain
//

/// 여행을 다룰 때 도메인이 구분하는 실패.
///
/// 네트워크·디코딩 같은 구현 세부는 Data 가 이 값으로 변환해서 올린다.
/// Feature 는 이 타입만 보고 화면 상태를 정한다.
public enum TripError: Error, Equatable, Sendable {
    /// 없거나 볼 수 없는 여행이다. (삭제됐거나 멤버가 아님)
    case notFound
    /// 계획자만 할 수 있는 일이다.
    case notPlanner
    /// 계획자는 여행에서 나갈 수 없다.
    case plannerCannotLeave
    /// 확정된 여행은 수정할 수 없다.
    case alreadyConfirmed
    /// 기간이 맞지 않는다. (시작일이 오늘보다 앞, 종료일이 시작일보다 앞, 99일 초과)
    case invalidPeriod
    /// 없는 지역이다.
    case regionNotFound
    /// 없는 장소 후보다. (이미 지워짐)
    case candidateNotFound
    /// 서버가 받지 않는 입력이다. (이름 길이 등)
    case invalidInput
    /// 일정이 모두 비어 확정할 수 없다.
    case scheduleEmpty
    /// 계획자 혼자라 확정할 수 없다.
    case notEnoughMembers
    /// 확정되지 않은 여행이라 확정을 취소할 수 없다.
    case notConfirmed
    /// 여행 기간에 없는 DAY 다.
    case invalidScheduleDay
    /// 보낸 순서가 서버가 가진 그날 항목과 다르다. (그사이 항목이 빠지거나 늘었음) 일정을 다시 읽으면 된다.
    case scheduleOrderMismatch
    /// 없는 일정 항목이다. (이미 일정에서 빠짐)
    case scheduleItemNotFound
    /// 지금은 처리할 수 없다. (연결 실패, 서버 오류, 인증 만료 등) 다시 시도하면 된다.
    case unavailable
}
