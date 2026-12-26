//
//  RemoteAuthRepository+Review.swift
//  Data
//

import Auth
import Diagnostics
import Domain
import Networking

/// 심사용 로그인. 받은 토큰은 소셜 로그인과 같은 `AuthSession` 에 맡긴다.
extension RemoteAuthRepository: ReviewAuthRepository {
    public func signInForReview(loginID: String, password: String) async throws(ReviewSignInError) {
        let output: Operations.ReviewLogin.Output
        do {
            output = try await client.reviewLogin(body: .json(.init(loginId: loginID, password: password)))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            // 명세상 `signupRequired` 와 `termsAgreementRequired` 는 항상 false 이고 두 토큰이 있다.
            guard let response = try? ok.body.json,
                  let accessToken = response.accessToken,
                  let refreshToken = response.refreshToken
            else {
                throw .unavailable
            }
            // 만료로 끝난 이전 소셜 세션의 가입 경로가 남아 있으면 탈퇴가 틀린 제공자를 쓴다.
            await clearProvider()
            do {
                try await startSession(with: AuthTokens(accessToken: accessToken, refreshToken: refreshToken))
            } catch {
                // 토큰을 보관하지 못했다(AuthSession 이 로그를 남긴다). 로그인되지 않았으므로 다시 시도하면 된다.
                throw .unavailable
            }
        case .unauthorized:
            // REVIEW_LOGIN_FAILED.
            throw .rejected
        case .badRequest, .undocumented:
            throw .unavailable
        }
    }
}
