//
//  MyViewState+Member.swift
//  My
//

import Domain

extension MyViewState {
    /// 서버의 내 정보로 화면 값을 만든다.
    init(member: Member) {
        self.init(
            nickname: member.nickname,
            avatar: MyAvatar(profile: member.profile)
        )
    }
}
