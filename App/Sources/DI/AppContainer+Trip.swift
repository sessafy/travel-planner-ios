//
//  AppContainer+Trip.swift
//  TravelPlanner
//

import Data
import Diagnostics
import Domain
import Navigation
import Networking
import SwiftUI
import Trip
import TripInterface

extension AppContainer {
    /// 여행·초대·후보 저장소. 참여·후보 변경 알림을 홈·상세가 받도록 셋은 같은 인스턴스다
    /// (스텁이면 스텁 하나, 아니면 Remote 하나).
    static func makeTripRepositories(
        _ client: any APIProtocol,
        _ reporter: any DiagnosticReporting,
        stub: UITestStubs?
    ) -> (any TripRepository, any InvitationRepository, any CandidateRepository) {
        if let stub {
            return (stub.trip, stub.invitation, stub.candidate)
        }
        let remote = RemoteTripRepository(client: client, reporter: reporter)
        return (remote, remote, remote)
    }

    /// `TripRoute` 를 화면으로 바꾼다. 탭 스택의 push 든 모달이든 여기를 거친다.
    ///
    /// 상세·계획자 초대는 `tripRepository`, 초대 진입·참여는 `invitationRepository`, 상세의 후보·반응은
    /// `candidateRepository` 로 서버 값을 읽는다.
    /// 아직 서버와 잇지 않은 화면(일정·확정)은 식별자로 샘플 상태를 고른다(`TripDetailViewState.sample(for:)`).
    ///
    /// - Parameter router: 이 화면이 놓일 문맥의 `Routing`. 시트를 띄우고 닫는 데 쓴다.
    @ViewBuilder
    func makeView(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case .create:
            TripCreateView(viewModel: TripCreateViewModel(tripRepository: tripRepository, onCreated: { id in
                router.push(TripRoute.invite(id: id, isNewlyCreated: true))
            }))
        case let .detail(id):
            TripDetailView(viewModel: detailViewModel(id: id, onClosed: { router.pop() }), router: router)
        case let .edit(id):
            TripEditView(
                viewModel: TripEditViewModel(id: id, tripRepository: tripRepository, onSaved: { router.pop() })
            )
        case let .invite(id, isNewlyCreated):
            TripInviteView(
                viewModel: TripInviteViewModel(
                    id: id,
                    tripRepository: tripRepository,
                    inviteLinkScheme: AppConfiguration.appURLScheme
                ),
                isNewlyCreated: isNewlyCreated,
                router: router
            )
        case let .invitation(code):
            TripInvitationView(
                viewModel: TripInvitationViewModel(code: code, invitationRepository: invitationRepository),
                router: router
            )
        case let .candidateReactions(tripID):
            TripCandidateReactionView(viewModel: reactionViewModel(tripID: tripID), router: router)
        case let .suggestPlace(tripID):
            TripPlaceSuggestView(viewModel: candidateFormViewModel(tripID: tripID, onAdded: { router.pop() }))
        case let .addCandidate(tripID):
            TripCandidateAddSheet(viewModel: candidateFormViewModel(tripID: tripID, onAdded: { router.dismiss() }))
        case let .deleteCandidate(tripID, candidateID):
            TripCandidateDeleteSheet(
                viewModel: candidateDeleteViewModel(tripID: tripID, candidateID: candidateID, onDeleted: {
                    router.dismiss()
                }),
                router: router
            )
        case .cancelConfirmation:
            TripCancelConfirmationSheet(router: router)
        case let .pickCandidates(tripID, dayID):
            TripCandidatePickerSheet(state: .sample(for: tripID), dayID: dayID, router: router)
        case let .confirmSchedule(id):
            TripConfirmSheet(state: .sample(for: id), router: router)
        case let .confirmUnavailable(id):
            TripConfirmUnavailableSheet(tripID: id, router: router)
        case let .confirmed(id):
            TripConfirmedView(state: .sample(for: id), invite: .sample(for: id), router: router)
        }
    }

    // MARK: 화면별 ViewModel

    private func detailViewModel(id: TripID, onClosed: @escaping () -> Void) -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository,
            onClosed: onClosed
        )
    }

    private func reactionViewModel(tripID: TripID) -> TripCandidateReactionViewModel {
        TripCandidateReactionViewModel(
            tripID: tripID,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository
        )
    }

    /// 계획자의 후보 추가 시트와 동행자의 장소 제안이 함께 쓴다.
    private func candidateFormViewModel(tripID: TripID, onAdded: @escaping () -> Void) -> TripCandidateFormViewModel {
        TripCandidateFormViewModel(tripID: tripID, candidateRepository: candidateRepository, onAdded: onAdded)
    }

    private func candidateDeleteViewModel(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        onDeleted: @escaping () -> Void
    ) -> TripCandidateDeleteViewModel {
        TripCandidateDeleteViewModel(
            tripID: tripID,
            candidateID: candidateID,
            candidateRepository: candidateRepository,
            onDeleted: onDeleted
        )
    }
}
