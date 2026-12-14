//
//  TripDetailViewState.swift
//  Trip
//

import Domain
import TripInterface

/// 여행 상세 화면이 그리는 값.
///
/// 화면 본문은 이 표시용 값만 받는다. 문자열은 이미 사람이 읽는 형태다.
/// 서버 상세에서 만드는 변환은 `TripDetailViewState+Domain` 에 있다.
public struct TripDetailViewState: Hashable, Sendable {
    public init(
        id: TripID,
        title: String,
        regionSummary: String,
        region: String,
        dateRange: String,
        status: TripStatus,
        periodSummary: String,
        candidates: [TripCandidate],
        scheduleDays: [TripScheduleDay],
        members: [TripMember],
        capacity: Int,
        isPlanner: Bool
    ) {
        self.id = id
        self.title = title
        self.regionSummary = regionSummary
        self.region = region
        self.dateRange = dateRange
        self.status = status
        self.periodSummary = periodSummary
        self.candidates = candidates
        self.scheduleDays = scheduleDays
        self.members = members
        self.capacity = capacity
        self.isPlanner = isPlanner
    }

    public let id: TripID
    public let title: String
    /// "강원 강릉 · 2박 3일".
    public let regionSummary: String
    /// "강원 강릉". 확정 완료·초대 화면의 요약에 쓴다.
    public let region: String
    /// "12.27 - 12.29". 연도와 요일이 없는 짧은 기간.
    public let dateRange: String
    public let status: TripStatus
    /// "2026.12.27 (일) - 12.29 (화) · 3/4명".
    public let periodSummary: String
    public let candidates: [TripCandidate]
    public let scheduleDays: [TripScheduleDay]
    /// 참여한 동행자. 계획자 자신도 포함한다.
    public let members: [TripMember]
    /// 최대 인원.
    public let capacity: Int
    /// 내가 이 여행의 계획자인지. 계획자만 할 수 있는 동작(후보 삭제 등)을 가린다.
    public let isPlanner: Bool
}
