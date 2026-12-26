//
//  ReviewLoginViewModel.swift
//  Login
//

import Domain
import Foundation
import Observation

/// 심사용 로그인 화면의 입력과 동작. 로그인을 마치면 `onSignedIn` 으로 알리고 이동은 띄운 쪽(App)에 맡긴다.
@MainActor
@Observable
public final class ReviewLoginViewModel {
    public init(repository: any ReviewAuthRepository, onSignedIn: @escaping () -> Void) {
        self.repository = repository
        self.onSignedIn = onSignedIn
    }

    public var loginID = ""
    public var password = ""
    public private(set) var isSigningIn = false
    /// 알림으로 보여 줄 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: ReviewLoginFailure?

    @ObservationIgnored private let repository: any ReviewAuthRepository
    @ObservationIgnored private let onSignedIn: () -> Void

    /// 두 값을 모두 넣었고 로그인 중이 아니다.
    public var canSubmit: Bool {
        !trimmedLoginID.isEmpty && !password.isEmpty && !isSigningIn
    }

    /// 로그인한다. 값이 비었거나 이미 로그인 중이면 무시한다.
    public func signIn() async {
        guard canSubmit else { return }
        isSigningIn = true
        defer { isSigningIn = false }

        do {
            try await repository.signInForReview(loginID: trimmedLoginID, password: password)
            onSignedIn()
        } catch {
            switch error {
            case .rejected: failure = .rejected
            case .unavailable: failure = .retryable
            }
        }
    }

    /// 붙여 넣을 때 딸려 온 앞뒤 공백을 뺀다. 비밀번호는 공백도 값일 수 있어 그대로 보낸다.
    private var trimmedLoginID: String {
        loginID.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
