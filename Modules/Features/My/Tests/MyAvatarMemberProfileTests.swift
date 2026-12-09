//
//  MyAvatarMemberProfileTests.swift
//  MyTests
//

import Domain
@testable import My
import Testing

@Suite("아바타 ↔ 서버 프로필")
struct MyAvatarMemberProfileTests {
    @Test(arguments: MyAvatar.allChoices)
    func roundTrip_allChoices_sameAvatar(avatar: MyAvatar) {
        let profile = avatar.memberProfile(keepingColorOf: Fixture.current)

        #expect(MyAvatar(profile: profile) == avatar)
    }

    @Test(arguments: MyAvatar.Character.allCases)
    func memberProfile_character_keepsCurrentColor(character: MyAvatar.Character) {
        let profile = MyAvatar.character(character).memberProfile(keepingColorOf: Fixture.current)

        #expect(profile.color == Fixture.current.color)
        #expect(profile.character != nil)
    }

    @Test(arguments: MyAvatar.Palette.allCases)
    func memberProfile_color_sendsNilCharacter(palette: MyAvatar.Palette) {
        let profile = MyAvatar.color(palette).memberProfile(keepingColorOf: Fixture.currentWithCharacter)

        #expect(profile.character == nil)
    }

    @Test
    func init_unknownColor_isPurple() {
        #expect(MyAvatar(profile: MemberProfile(color: Fixture.unknown, character: nil)) == .color(.purple))
    }

    @Test
    func init_unknownCharacter_isColorOfProfile() {
        let profile = MemberProfile(color: Fixture.current.color, character: Fixture.unknown)

        #expect(MyAvatar(profile: profile) == .color(.blue))
    }
}

private enum Fixture {
    static let current = MemberProfile(color: "BLUE", character: nil)
    static let currentWithCharacter = MemberProfile(color: "BLUE", character: "CAP")
    static let unknown = "UNKNOWN"
}
