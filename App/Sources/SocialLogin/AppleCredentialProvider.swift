//
//  AppleCredentialProvider.swift
//  TravelPlanner
//

import AuthenticationServices
import Domain
import UIKit

/// Sign in with Apple 로 identity token 과 authorization code 를 받는다.
///
/// 이름·이메일은 요청하지 않는다. 서버가 identity token 으로 계정을 식별한다.
/// 한 번에 한 요청만 처리한다. 진행 중에 다시 부르면 `.failed` 다(로그인 화면이 버튼을 잠가 오지 않는다).
@MainActor
final class AppleCredentialProvider: NSObject, SocialCredentialProviding {
    private var continuation: CheckedContinuation<Result<SocialCredential, SocialLoginError>, Never>?
    /// 요청이 끝날 때까지 컨트롤러와 표시할 창을 붙잡아 둔다.
    private var controller: ASAuthorizationController?
    private var anchor: ASPresentationAnchor?

    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        guard continuation == nil else { throw .failed }
        guard let anchor = Self.keyWindow() else { throw .failed }

        let request = ASAuthorizationAppleIDProvider().createRequest()
        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        self.controller = controller
        self.anchor = anchor

        let result = await withCheckedContinuation { continuation in
            self.continuation = continuation
            controller.performRequests()
        }
        return try result.get()
    }

    func clearLocalTokens() async {
        // 클라이언트에 보관하는 토큰이 없다. 토큰 revoke 는 서버 책임이다.
    }

    private func finish(_ result: Result<SocialCredential, SocialLoginError>) {
        continuation?.resume(returning: result)
        continuation = nil
        controller = nil
        anchor = nil
    }

    /// 앞에 떠 있는 장면의 key window. 로그인 화면이 보이는 동안에만 부르므로 보통 있다.
    private static func keyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
    }

    /// 서버에 보낼 자격 증명. 토큰이나 코드가 없거나 UTF-8 이 아니면 `nil` 이다.
    private static func socialCredential(from credential: ASAuthorizationAppleIDCredential) -> SocialCredential? {
        guard
            let identityTokenData = credential.identityToken,
            let identityToken = String(data: identityTokenData, encoding: .utf8),
            let codeData = credential.authorizationCode,
            let authorizationCode = String(data: codeData, encoding: .utf8)
        else { return nil }
        return .apple(identityToken: identityToken, authorizationCode: authorizationCode)
    }
}

extension AppleCredentialProvider: @MainActor ASAuthorizationControllerDelegate {
    func authorizationController(
        controller _: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard
            let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
            let credential = Self.socialCredential(from: appleIDCredential)
        else {
            finish(.failure(.failed))
            return
        }
        finish(.success(credential))
    }

    func authorizationController(controller _: ASAuthorizationController, didCompleteWithError error: any Error) {
        let isCancelled = (error as? ASAuthorizationError)?.code == .canceled
        finish(.failure(isCancelled ? .cancelled : .failed))
    }
}

extension AppleCredentialProvider: @MainActor ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for _: ASAuthorizationController) -> ASPresentationAnchor {
        guard let anchor else {
            preconditionFailure("요청 전에 표시할 창을 정해 둡니다(credential(for:)). 요청 밖에서 불렸습니다.")
        }
        return anchor
    }
}
