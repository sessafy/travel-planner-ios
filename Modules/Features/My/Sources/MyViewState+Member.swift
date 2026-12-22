//
//  MyViewState+Member.swift
//  My
//

import DesignSystem
import Domain

extension MyViewState {
    /// 서버의 내 정보로 화면 값을 만든다.
    init(member: Member) {
        self.init(
            nickname: member.nickname,
            avatar: AppAvatar(profile: member.profile)
        )
    }
}
