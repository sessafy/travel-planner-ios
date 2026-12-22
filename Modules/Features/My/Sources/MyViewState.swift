//
//  MyViewState.swift
//  My
//

import DesignSystem

/// 마이 화면(시안 86:2209)이 그리는 값.
///
/// Domain 엔티티가 생기기 전까지 화면은 이 표시용 값만 받는다. 문자열은 이미 사람이 읽는 형태다.
public struct MyViewState: Hashable, Sendable {
    public init(nickname: String, avatar: AppAvatar) {
        self.nickname = nickname
        self.avatar = avatar
    }

    public let nickname: String
    public let avatar: AppAvatar
}
