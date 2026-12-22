//
//  MyViewStateSampleTests.swift
//  MyTests
//

import DesignSystem
@testable import My
import Testing

@Suite("MyViewState 샘플")
struct MyViewStateSampleTests {
    /// 샘플 아바타가 선택지 밖이면 프로필 변경 화면에서 아무것도 선택되지 않은 채 열린다.
    @Test
    func sample_avatar_선택지안에있음() {
        #expect(AppAvatar.allChoices.contains(MyViewState.sample.avatar))
    }

    @Test
    func allChoices_단색6개캐릭터6개() {
        #expect(AppAvatar.allChoices.count == AppAvatar.Palette.allCases.count + AppAvatar.Character.allCases.count)
        #expect(AppAvatar.Palette.allCases.count == ChoiceCount.perGroup)
        #expect(AppAvatar.Character.allCases.count == ChoiceCount.perGroup)
    }

    /// 선택 행은 아바타 값으로 칸을 구분한다. 겹치면 두 칸이 함께 선택돼 보인다.
    @Test
    func allChoices_중복없음() {
        #expect(Set(AppAvatar.allChoices).count == AppAvatar.allChoices.count)
    }
}

private enum ChoiceCount {
    /// 시안 86:2248 의 단색·캐릭터 각 6칸.
    static let perGroup = 6
}
