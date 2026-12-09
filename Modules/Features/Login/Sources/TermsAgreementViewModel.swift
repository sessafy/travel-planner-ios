//
//  TermsAgreementViewModel.swift
//  Login
//

import Domain
import LoginInterface
import Observation

/// 약관 동의 화면의 상태와 동작. 서버 약관을 불러와 체크 상태를 들고, 가입 또는 재동의를 보낸다.
///
/// 화면 이동은 생성할 때 받은 클로저로 띄운 쪽(App)에 맡긴다.
@MainActor
@Observable
public final class TermsAgreementViewModel {
    /// 약관 목록을 불러온 상태.
    enum Phase: Equatable {
        case loading
        case loaded(TermsAgreementSelection)
        case failed
    }

    /// - Parameters:
    ///   - onCompleted: 가입 또는 재동의를 마쳐 앱을 쓸 수 있을 때.
    ///   - onRestartSignIn: 가입 토큰이 만료됐거나 이미 가입돼 로그인부터 다시 해야 할 때.
    public init(
        purpose: TermsAgreementPurpose,
        authRepository: any AuthRepository,
        termsRepository: any TermsRepository,
        onCompleted: @escaping () -> Void,
        onRestartSignIn: @escaping () -> Void
    ) {
        self.purpose = purpose
        self.authRepository = authRepository
        self.termsRepository = termsRepository
        self.onCompleted = onCompleted
        self.onRestartSignIn = onRestartSignIn
    }

    private(set) var phase: Phase = .loading
    /// 동의를 보내는 중. 이 동안 "동의하고 시작"을 잠근다.
    private(set) var isSubmitting = false
    /// 알림으로 보여 줄 실패. 확인을 누르면 `acknowledgeFailure()` 를 부른다.
    var failure: TermsAgreementFailure?

    @ObservationIgnored private let purpose: TermsAgreementPurpose
    @ObservationIgnored private let authRepository: any AuthRepository
    @ObservationIgnored private let termsRepository: any TermsRepository
    @ObservationIgnored private let onCompleted: () -> Void
    @ObservationIgnored private let onRestartSignIn: () -> Void
    @ObservationIgnored private var terms: [Terms] = []
    @ObservationIgnored private var didComplete = false

    /// "동의하고 시작"을 누를 수 있는지.
    var canSubmit: Bool {
        guard case let .loaded(selection) = phase else { return false }
        return selection.canSubmit && !isSubmitting
    }

    /// 서버 약관을 불러온다. 실패하면 다시 시도할 수 있는 상태가 된다.
    func load() async {
        phase = .loading
        do {
            terms = try await termsRepository.fetchTerms()
            phase = .loaded(TermsAgreementSelection(items: terms.map(\.agreementItem)))
        } catch {
            // 어떤 이유든 화면에서 할 수 있는 일은 다시 불러오기뿐이다.
            phase = .failed
        }
    }

    func toggleAll() {
        updateSelection { $0.toggleAll() }
    }

    func setSelected(_ isSelected: Bool, for id: TermsAgreementItem.ID) {
        updateSelection { $0.setSelected(isSelected, for: id) }
    }

    /// 모든 약관(선택 포함)에 대한 동의 여부를 보낸다. 가입이면 가입을, 재동의면 동의 저장을 부른다.
    func submit() async {
        guard canSubmit, case let .loaded(selection) = phase else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        let agreements = terms.map {
            TermsAgreement(termsID: $0.id, agreed: selection.isSelected(Terms.itemID(for: $0.id)))
        }
        switch purpose {
        case let .signUp(signupToken):
            do {
                try await authRepository.signUp(with: SignupToken(signupToken), agreements: agreements)
            } catch {
                failure = Self.failure(for: error)
                return
            }
        case .reagreement:
            do {
                try await termsRepository.agree(agreements)
            } catch {
                // 필수 누락·연결 실패 모두 화면에서는 다시 시도하는 것밖에 없다.
                failure = .retryable
                return
            }
        }
        didComplete = true
        onCompleted()
    }

    /// 실패 알림의 확인. 로그인부터 다시 해야 하는 실패면 로그인 화면으로 보낸다.
    func acknowledgeFailure() {
        guard let failure else { return }
        self.failure = nil
        if failure.restartsSignIn {
            onRestartSignIn()
        }
    }

    /// 동의를 마치지 않고 화면을 떠날 때 부른다.
    ///
    /// 재동의는 서버 로그인이 이미 세션을 만든 뒤라, 그대로 두면 앱을 다시 켤 때 동의 없이 세션이 복원된다.
    /// 그래서 세션을 끝낸다. 가입은 아직 세션이 없어 할 일이 없다.
    func leave() async {
        // 제출 중에는 화면이 뒤로 가기를 막는다. 그래도 불리면 제출 결과가 세션을 정하게 둔다.
        guard !didComplete, !isSubmitting, purpose == .reagreement else { return }
        do {
            try await authRepository.signOut()
        } catch {
            // 서버 호출이 실패해도 보관한 토큰은 지워진다(`AuthRepository.signOut()`). 남길 세션이 없다.
        }
    }

    private func updateSelection(_ change: (inout TermsAgreementSelection) -> Void) {
        guard case var .loaded(selection) = phase else { return }
        change(&selection)
        phase = .loaded(selection)
    }

    private static func failure(for error: AuthError) -> TermsAgreementFailure {
        switch error {
        case .signupTokenExpired:
            .signupExpired
        case .alreadySignedUp:
            .alreadySignedUp
        case .requiredTermsNotAgreed, .unavailable, .socialAuthenticationFailed, .withdrawnMember:
            .retryable
        }
    }
}
