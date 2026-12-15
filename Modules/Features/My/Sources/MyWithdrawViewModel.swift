//
//  MyWithdrawViewModel.swift
//  My
//

import Domain
import Observation

/// 회원 탈퇴. 가입 경로를 확인하고, 네이버 회원이면 네이버 SDK 의 현재 access token 을 함께 보낸다.
///
/// 성공하면 이 기기의 소셜 SDK 토큰을 지운다. 서버가 연결을 끊은 토큰이 남아 다음 로그인을 막지 않게 하기 위해서다.
/// 화면 전환은 하지 않는다. 세션이 끝나 App 의 세션 상태 구독이 로그인 화면으로 보낸다.
@MainActor
@Observable
public final class MyWithdrawViewModel {
    public init(
        memberRepository: any MemberRepository,
        authRepository: any AuthRepository,
        credentialProvider: any SocialCredentialProviding
    ) {
        self.memberRepository = memberRepository
        self.authRepository = authRepository
        self.credentialProvider = credentialProvider
    }

    /// 탈퇴 중. 이 동안 "탈퇴하기"와 뒤로 가기를 잠근다.
    private(set) var isWithdrawing = false
    /// 알림으로 보여 줄 실패. 알림을 닫으면 `nil` 로 돌린다.
    var failure: MyWithdrawFailure?

    @ObservationIgnored private let memberRepository: any MemberRepository
    @ObservationIgnored private let authRepository: any AuthRepository
    @ObservationIgnored private let credentialProvider: any SocialCredentialProviding

    /// 탈퇴한다. 네이버 재로그인을 사용자가 그만두면 안내 없이 끝난다. 그 밖의 실패는 알림으로 보인다.
    func withdraw() async {
        guard !isWithdrawing else { return }
        isWithdrawing = true
        defer { isWithdrawing = false }

        let provider: SocialProvider?
        do {
            // 마이 루트가 불러오지 못했어도 탈퇴할 수 있게 여기서 가입 경로를 확인한다.
            provider = try await memberRepository.fetchMe().provider
        } catch .termsNotAgreed {
            // 약관 미동의 회원은 내 정보를 받을 수 없지만 서버는 약관 전 탈퇴를 허용한다.
            // 로그인 때 기기에 보관한 가입 경로를 쓴다. 보관한 값이 없으면(보관 전 세션) 토큰 없이 탈퇴한다(결정 기록 M1).
            provider = await authRepository.signedInProvider()
        } catch {
            failure = .retryable
            return
        }

        let naverAccessToken: String?
        switch await fetchNaverAccessToken(for: provider) {
        case let .success(token):
            naverAccessToken = token
        case .cancelled:
            return
        case .failed:
            failure = .retryable
            return
        }

        do {
            try await authRepository.withdraw(naverAccessToken: naverAccessToken)
        } catch {
            failure = .retryable
            return
        }
        // 가입 경로를 모를 수 있어(약관 미동의) 설정된 모든 제공자의 토큰을 지운다.
        await credentialProvider.clearLocalTokens()
    }

    /// 네이버 토큰을 얻은 결과.
    private enum NaverTokenResult {
        case success(String?)
        case cancelled
        case failed
    }

    /// 네이버 회원이면 SDK 에서 현재 access token 을 받는다. 카카오·Apple 은 보낼 토큰이 없다.
    ///
    /// 저장된 refresh token 이 있으면 화면 없이 갱신되고, 없으면 네이버 로그인이 떠 재인증 역할을 한다.
    /// 토큰 없이 서버를 부르면 서버가 네이버 연결을 끊지 못하므로 실패면 서버를 부르지 않는다.
    private func fetchNaverAccessToken(for provider: SocialProvider?) async -> NaverTokenResult {
        guard provider == .naver else { return .success(nil) }
        let credential: SocialCredential
        do {
            credential = try await credentialProvider.credential(for: .naver)
        } catch {
            switch error {
            case .cancelled:
                return .cancelled
            case .notConfigured, .failed:
                return .failed
            }
        }
        // 어댑터가 다른 종류를 주면 계약 위반이다. 사용자는 다시 시도할 수 있게 실패로 알린다.
        guard case let .naver(accessToken) = credential else { return .failed }
        return .success(accessToken)
    }
}
