//
//  MyProfileEditViewState.swift
//  My
//

import DesignSystem

/// 프로필 변경 화면(시안 86:2248)이 처음 그리는 값. 화면은 이 값으로 선택·입력을 시작한다.
public struct MyProfileEditViewState: Hashable, Sendable {
    public init(nickname: String, avatar: AppAvatar) {
        self.nickname = nickname
        self.avatar = avatar
    }

    public let nickname: String
    public let avatar: AppAvatar
}
