//
//  LoginViewModel.swift
//  Login
//

import Domain
import LoginInterface
import Observation

/// 로그인 화면의 상태와 동작. 소셜 SDK 로 자격 증명을 받아 서버에 로그인하고 결과에 따라 다음 화면을 알린다.
///
/// 화면 이동(push·present·세션 전환)은 하지 않는다. 생성할 때 받은 클로저로 띄운 쪽(App)에 맡긴다.
/// 그래서 Feature 는 App 의 세션 제어를 모른다.
@MainActor
@Observable
public final class LoginViewModel {
    /// - Parameters:
    ///   - onSignedIn: 바로 앱을 쓸 수 있을 때.
    ///   - onTermsRequired: 가입 또는 바뀐 약관 재동의가 필요할 때.
    ///   - onWithdrawnMember: 탈퇴한 지 30일이 안 된 계정일 때.
    public init(
        authRepository: any AuthRepository,
        credentialProvider: any SocialCredentialProviding,
        onSignedIn: @escaping () -> Void,
        onTermsRequired: @escaping (TermsAgreementPurpose) -> Void,
        onWithdrawnMember: @escaping () -> Void
    ) {
        self.authRepository = authRepository
        self.credentialProvider = credentialProvider
        self.onSignedIn = onSignedIn
        self.onTermsRequired = onTermsRequired
        self.onWithdrawnMember = onWithdrawnMember
    }

    /// 로그인 중인 선택지. `nil` 이 아니면 모든 버튼을 잠그고 이 버튼에 진행 표시를 한다.
    public private(set) var signingInOption: LoginOption?
    /// 알림으로 보여 줄 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: LoginFailure?

    @ObservationIgnored private let authRepository: any AuthRepository
    @ObservationIgnored private let credentialProvider: any SocialCredentialProviding
    @ObservationIgnored private let onSignedIn: () -> Void
    @ObservationIgnored private let onTermsRequired: (TermsAgreementPurpose) -> Void
    @ObservationIgnored private let onWithdrawnMember: () -> Void

    /// `option` 으로 로그인한다. 이미 로그인 중이면 무시해 요청이 두 번 나가지 않게 한다.
    public func signIn(with option: LoginOption) async {
        guard signingInOption == nil else { return }
        signingInOption = option
        defer { signingInOption = nil }

        let credential: SocialCredential
        do {
            credential = try await credentialProvider.credential(for: option.provider)
        } catch {
            handle(error)
            return
        }

        do {
            let result = try await authRepository.signIn(with: credential)
            handle(result)
        } catch {
            handle(error)
        }
    }

    private func handle(_ result: SignInResult) {
        switch result {
        case .completed:
            onSignedIn()
        case let .signupRequired(token):
            onTermsRequired(.signUp(signupToken: token.rawValue))
        case .termsAgreementRequired:
            onTermsRequired(.reagreement)
        }
    }

    private func handle(_ error: SocialLoginError) {
        switch error {
        case .cancelled:
            // 사용자가 직접 그만둔 것이라 안내 없이 로그인 화면에 머문다.
            return
        case .notConfigured:
            failure = .notConfigured
        case .failed:
            failure = .retryable
        }
    }

    private func handle(_ error: AuthError) {
        switch error {
        case .withdrawnMember:
            onWithdrawnMember()
        case .socialAuthenticationFailed, .unavailable:
            failure = .retryable
        case .signupTokenExpired, .alreadySignedUp, .requiredTermsNotAgreed:
            // 로그인 응답으로는 오지 않는 가입·약관 단계의 에러다. 오면 처음부터 다시 하게 한다.
            failure = .retryable
        }
    }
}
