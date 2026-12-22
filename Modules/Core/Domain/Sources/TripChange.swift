//
//  TripChange.swift
//  Domain
//

/// 여행 목록·상세를 다시 읽어야 하는 변경. `TripRepository.tripChanges()` 가 보낸다.
public enum TripChange: Equatable, Sendable {
    case created(TripID)
    case updated(TripID)
    case deleted(TripID)
    /// 내가 여행에서 나갔다.
    case left(TripID)
    /// 내가 초대로 참여했다. (이미 멤버였어도 온다)
    case joined(TripID)
    /// 장소 후보가 더해지거나 고쳐지거나 지워졌다.
    case candidatesChanged(TripID)
    /// 후보에 남긴 내 반응이 바뀌었다. 후보 목록 자체와 일정은 그대로다.
    case reactionChanged(TripID)
    /// 일정에 장소가 더해졌다. (확정·확정 취소는 `.updated` 다)
    case scheduleChanged(TripID)
}
