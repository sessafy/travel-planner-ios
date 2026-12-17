//
//  HomeTrip.swift
//  Home
//

import Domain

/// 홈 "내 여행" 카드 하나. 표시용 값이다.
public struct HomeTrip: Identifiable, Hashable, Sendable {
    public init(id: TripID, title: String, summary: String, status: Status, memberCount: Int, maxMemberCount: Int) {
        self.id = id
        self.title = title
        self.summary = summary
        self.status = status
        self.memberCount = memberCount
        self.maxMemberCount = maxMemberCount
    }

    /// 카드 왼쪽 위 태그. 끝난 여행은 확정 여부와 상관없이 "끝난 여행"이다.
    public enum Status: Hashable, Sendable {
        /// "의견 받는 중".
        case collecting
        /// "확정".
        case confirmed
        /// "끝난 여행".
        case ended
    }

    public let id: TripID
    public let title: String
    /// "강원 강릉 · 12.27 - 12.29". 당일치기는 "강원 속초 · 11.15".
    public let summary: String
    public let status: Status
    /// 멤버 수(계획자 포함). 태그의 "3/4명"에서 3.
    public let memberCount: Int
    /// 최대 인원(계획자 포함). 태그의 "3/4명"에서 4.
    public let maxMemberCount: Int
}
