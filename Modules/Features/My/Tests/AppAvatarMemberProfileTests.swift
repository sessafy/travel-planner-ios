//
//  AppAvatarMemberProfileTests.swift
//  MyTests
//

import DesignSystem
import Domain
@testable import My
import Testing

@Suite("아바타 ↔ 서버 프로필")
struct AppAvatarMemberProfileTests {
    @Test(arguments: AppAvatar.allChoices)
    func roundTrip_allChoices_sameAvatar(avatar: AppAvatar) {
        #expect(AppAvatar(profile: avatar.memberProfile) == avatar)
    }

    @Test(arguments: MemberProfile.allCases)
    func roundTrip_allProfiles_sameProfile(profile: MemberProfile) {
        #expect(AppAvatar(profile: profile).memberProfile == profile)
    }

    /// 시안 순서(단색 6가지 다음 캐릭터 6가지)가 서버 아이콘 순서와 같다.
    @Test
    func allChoices_order_matchesServerIcons() {
        #expect(AppAvatar.allChoices.map(\.memberProfile) == MemberProfile.allCases)
    }
}
