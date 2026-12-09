//
//  LoginOptionTests.swift
//  LoginTests
//

import Domain
@testable import Login
import Testing

@Suite("로그인 선택지")
struct LoginOptionTests {
    /// 화면은 `allCases` 순서대로 버튼을 그린다. 시안 순서(카카오 → 네이버 → Apple)가 바뀌면 안 된다.
    @Test
    func allCases_표시순서_카카오네이버애플() {
        #expect(LoginOption.allCases == [.kakao, .naver, .apple])
    }

    /// 문구가 번역 카탈로그에서 빠지거나 복붙으로 겹치면 버튼을 구분할 수 없다.
    @Test
    @MainActor
    func title_모든선택지_서로다른문구() {
        let titles = LoginOption.allCases.map(\.title)

        #expect(Set(titles).count == titles.count)
    }

    /// 버튼과 다른 제공자로 로그인하면 사용자가 고른 계정이 아닌 계정으로 들어간다.
    @Test
    func provider_각선택지_같은이름의제공자() {
        let providers = LoginOption.allCases.map(\.provider)

        #expect(providers == [SocialProvider.kakao, .naver, .apple])
    }
}
