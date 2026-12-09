//
//  AppContainer+Trip.swift
//  TravelPlanner
//

import Navigation
import SwiftUI
import Trip
import TripInterface

extension AppContainer {
    /// `TripRoute` 를 화면으로 바꾼다. 탭 스택의 push 든 모달이든 여기를 거친다.
    ///
    /// 상세는 `tripRepository` 로 서버 값을 읽는다. 아직 서버와 잇지 않은 화면(초대·후보·확정)은
    /// 식별자로 샘플 상태를 고른다(`TripDetailViewState.sample(for:)`).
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
            TripDetailView(
                viewModel: TripDetailViewModel(id: id, tripRepository: tripRepository, onClosed: { router.pop() }),
                router: router
            )
        case let .edit(id):
            TripEditView(
                viewModel: TripEditViewModel(id: id, tripRepository: tripRepository, onSaved: { router.pop() })
            )
        case let .invite(id, isNewlyCreated):
            TripInviteView(
                state: isNewlyCreated ? .newlyCreatedSample(for: id) : .sample(for: id),
                isNewlyCreated: isNewlyCreated,
                router: router
            )
        case let .invitation(code):
            TripInvitationView(code: code, router: router)
        case let .candidateReactions(tripID):
            TripCandidateReactionView(state: .sample(for: tripID), router: router)
        case let .suggestPlace(tripID):
            TripPlaceSuggestView(state: .sample(for: tripID), router: router)
        case let .addCandidate(tripID):
            TripCandidateAddSheet(state: .sample(for: tripID), router: router)
        case let .duplicateCandidate(tripID, candidateID):
            TripCandidateDuplicateSheet(state: .sample(for: tripID), candidateID: candidateID, router: router)
        case let .deleteCandidate(tripID, candidateID):
            TripCandidateDeleteSheet(state: .sample(for: tripID), candidateID: candidateID, router: router)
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
}
