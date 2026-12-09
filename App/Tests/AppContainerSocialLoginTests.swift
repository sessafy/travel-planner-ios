//
//  AppContainerSocialLoginTests.swift
//  TravelPlannerTests
//

import Domain
import Foundation
import Testing
@testable import TravelPlanner

@MainActor
@Suite("AppContainer 소셜 로그인 조립")
struct AppContainerSocialLoginTests {
    /// 키가 비어 있으면 SDK 를 초기화하지 않고 그 버튼만 "준비 중" 안내를 받아야 한다.
    @Test("키가 없는 제공자는 설정되지 않음으로 실패한다", arguments: [SocialProvider.kakao, .naver])
    func makeSocialLogin_noKeys_providerNotConfigured(provider: SocialProvider) async {
        let socialLogin = AppContainer.makeSocialLogin(Self.configurationWithoutKeys(), stub: nil)

        await #expect(throws: SocialLoginError.notConfigured) {
            try await socialLogin.provider.credential(for: provider)
        }
    }

    @Test("키가 없으면 콜백 URL 처리기를 등록하지 않는다")
    func makeSocialLogin_noKeys_registersNoURLHandlers() {
        let socialLogin = AppContainer.makeSocialLogin(Self.configurationWithoutKeys(), stub: nil)

        #expect(socialLogin.urlHandlers.isEmpty)
    }

    /// UI 테스트는 로컬 키 유무와 상관없이 같은 조건으로 돌아야 한다.
    @Test("스텁이 있으면 스텁으로 받고 콜백 URL 처리기를 등록하지 않는다")
    func makeSocialLogin_stub_usesStubWithoutURLHandlers() async throws {
        let socialLogin = AppContainer.makeSocialLogin(
            Self.configurationWithoutKeys(),
            stub: UITestSocialCredentialProvider()
        )

        let credential = try await socialLogin.provider.credential(for: .kakao)

        #expect(credential == UITestSocialCredentialProvider().stubCredential(for: .kakao))
        #expect(socialLogin.urlHandlers.isEmpty)
    }

    @Test("로그인 결과 인자가 없으면 스텁 인증을 쓰지 않는다")
    func makeUITestAuth_noArguments_isNil() {
        let isStubbed = AppContainer.makeUITestAuth(arguments: []).map { _ in true } ?? false

        #expect(!isStubbed)
    }

    /// 인자를 섞어 실행해도 탈퇴 계정이 가장 먼저다.
    @Test("탈퇴 계정 인자가 가장 우선한다")
    func makeUITestAuth_allArguments_prefersWithdrawn() async throws {
        let stub = try #require(AppContainer.makeUITestAuth(arguments: [
            UITestLaunchArgument.skipOnboarding,
            UITestLaunchArgument.signupRequired,
            UITestLaunchArgument.sampleWithdrawnAccount,
        ]))

        await #expect(throws: AuthError.withdrawnMember) {
            try await stub.auth.signIn(with: .kakao(accessToken: "token"))
        }
    }

    @Test("가입 필요 인자가 바로 로그인보다 우선한다")
    func makeUITestAuth_signupAndSkip_prefersSignup() async throws {
        let stub = try #require(AppContainer.makeUITestAuth(arguments: [
            UITestLaunchArgument.skipOnboarding,
            UITestLaunchArgument.signupRequired,
        ]))

        let result = try await stub.auth.signIn(with: .kakao(accessToken: "token"))

        #expect(result == .signupRequired(SignupToken(UITestAuthRepository.signupToken)))
    }

    @Test("건너뛰기 인자만 있으면 바로 로그인을 마친다")
    func makeUITestAuth_skipOnly_completes() async throws {
        let stub = try #require(AppContainer.makeUITestAuth(arguments: [UITestLaunchArgument.skipOnboarding]))

        let result = try await stub.auth.signIn(with: .kakao(accessToken: "token"))

        #expect(result == .completed)
    }

    private static func configurationWithoutKeys() -> AppConfiguration {
        guard let url = URL(string: "https://example.invalid") else {
            preconditionFailure("고정 문자열이라 URL 이 된다.")
        }
        return AppConfiguration(apiBaseURL: url, kakaoNativeAppKey: nil, naverLogin: nil)
    }
}
