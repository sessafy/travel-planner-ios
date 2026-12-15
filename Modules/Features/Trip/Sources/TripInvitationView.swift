//
//  TripInvitationView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 초대 링크로 들어온 동행자가 처음 보는 화면. 초대를 조회해 진입(29_7.2)이나 오류(9.x)를 보이고, 참여한다.
///
/// 삭제된 여행이면 이 모달을 닫고 홈 위에 삭제 안내 팝업(40_9.2, `TripRoute.deletedTripNotice`)을 띄운다.
///
/// 앱은 이 화면을 홈 탭 위 전체 화면 모달의 루트로 띄운다. 의견 받는 중인 여행에 참여하면 같은 모달 스택에
/// 후보 반응 화면을 push 하고, 확정된 여행에 참여하면 이 화면이 읽기 전용 일정(7.5)으로 바뀐다(결정 I3).
public struct TripInvitationView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TripInvitationViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripInvitationViewModel
    private let router: any Routing

    public var body: some View {
        content
            .task { await viewModel.load() }
            .onChange(of: viewModel.state) { _, state in
                // 라우터의 모달 자리는 하나라 팝업을 띄우면 이 모달은 닫힌다.
                if case .failed(.tripDeleted) = state {
                    router.present(TripRoute.deletedTripNotice, style: .popup)
                }
            }
            .alert(
                String(localized: "참여하지 못했어요", bundle: .module),
                isPresented: isShowingFailure,
                presenting: viewModel.failure
            ) { _ in
                Button(String(localized: "확인", bundle: .module), role: .cancel) {}
            } message: { failure in
                Text(failure.message)
            }
            .alert(
                String(localized: "일정을 불러오지 못했어요", bundle: .module),
                isPresented: isShowingScheduleFailure,
                presenting: viewModel.scheduleFailure
            ) { _ in
                Button(String(localized: "확인", bundle: .module), role: .cancel) {}
            } message: { failure in
                Text(failure.message)
            }
    }

    private var isShowingScheduleFailure: Binding<Bool> {
        Binding {
            viewModel.scheduleFailure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.scheduleFailure = nil
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            TripModalLoadingView(onClose: router.dismiss)
                .toolbar(.hidden, for: .navigationBar)
        case let .entry(state):
            TripInvitationEntryView(
                state: state,
                isJoining: viewModel.isJoining,
                onJoin: join,
                onClose: router.dismiss
            )
        case .failed(.tripDeleted):
            // 곧 삭제 안내 팝업으로 바뀐다(`onChange`). 그 사이에는 빈 배경만 둔다.
            Color.clear
                .appScreenBackground()
                .toolbar(.hidden, for: .navigationBar)
        case let .failed(error):
            TripInvitationErrorView(
                error: error,
                router: router,
                onRetry: error == .network ? { Task { await viewModel.load() } } : nil
            )
        case let .joinedConfirmed(state):
            TripCompanionScheduleView(state: state, router: router, isPresentedAsRoot: true)
        }
    }

    /// 버튼이 부르는 변경이라 화면 수명과 분리된 Task 에서 돈다.
    private func join() {
        Task {
            guard let result = await viewModel.join() else { return }
            switch result {
            case let .reactions(tripID):
                router.push(TripRoute.candidateReactions(tripID: tripID))
            case .confirmed:
                // 화면이 이미 일정으로 바뀌었다.
                break
            }
        }
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
            }
        }
    }
}

#Preview("초대 진입") {
    NavigationStack {
        TripInvitationView(
            viewModel: TripInvitationViewModel(
                code: "",
                invitationRepository: PreviewInvitationRepository(),
                scheduleRepository: PreviewTripRepository()
            ),
            router: Router()
        )
    }
    .theme(.standard)
}

#Preview("인원 초과") {
    NavigationStack {
        TripInvitationView(
            viewModel: TripInvitationViewModel(
                code: "",
                invitationRepository: PreviewInvitationRepository(error: .tripFull),
                scheduleRepository: PreviewTripRepository()
            ),
            router: Router()
        )
    }
    .theme(.standard)
}

#Preview("연결 오류") {
    NavigationStack {
        TripInvitationView(
            viewModel: TripInvitationViewModel(
                code: "",
                invitationRepository: PreviewInvitationRepository(error: .unavailable),
                scheduleRepository: PreviewTripRepository()
            ),
            router: Router()
        )
    }
    .theme(.standard)
}
