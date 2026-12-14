//
//  SocialCredentialRouterTests.swift
//  TravelPlannerTests
//

import Domain
import Testing
@testable import TravelPlanner

/// 탈퇴 뒤 정리가 등록된 모든 어댑터에 가는지 고정한다. 가입 경로를 모를 수 있어서다.
@MainActor
@Suite("소셜 자격 증명 라우터")
struct SocialCredentialRouterTests {
    @Test
    func clearLocalTokens_어댑터둘_모두정리() async {
        let kakao = SpyCredentialAdapter()
        let naver = SpyCredentialAdapter()
        let router = SocialCredentialRouter(providers: [.kakao: kakao, .naver: naver])

        await router.clearLocalTokens()

        #expect(kakao.clearCount == 1)
        #expect(naver.clearCount == 1)
    }
}

/// 정리 호출 횟수만 기록하는 어댑터.
@MainActor
private final class SpyCredentialAdapter: SocialCredentialProviding {
    private(set) var clearCount = 0

    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        throw .notConfigured
    }

    func clearLocalTokens() async {
        clearCount += 1
    }
}
