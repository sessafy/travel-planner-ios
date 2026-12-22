//
//  TripMember.swift
//  Trip
//

import DesignSystem

/// 여행에 참여한 동행자 한 명. 표시용 값이다.
public struct TripMember: Identifiable, Hashable, Sendable {
    public init(id: String, nickname: String, hasResponded: Bool, avatar: AppAvatar = .color(.purple)) {
        self.id = id
        self.nickname = nickname
        self.hasResponded = hasResponded
        self.avatar = avatar
    }

    public let id: String
    public let nickname: String
    /// 후보 반응을 모두 남겼는지.
    public let hasResponded: Bool
    /// 반응 현황 아바타. 단색 또는 캐릭터다.
    public let avatar: AppAvatar
}
