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
    /// 서버 연동 전이라 화면은 식별자로 샘플 상태를 고른다(`TripDetailViewState.sample(for:)`).
    ///
    /// - Parameter router: 이 화면이 놓일 문맥의 `Routing`. 시트를 띄우고 닫는 데 쓴다.
    @ViewBuilder
    func makeView(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case .create:
            TripCreateView(state: .sample, router: router)
        case let .detail(id):
            TripDetailView(state: .sample(for: id), router: router)
        case let .invite(id, isNewlyCreated):
            TripInviteView(state: .sample(for: id), isNewlyCreated: isNewlyCreated, router: router)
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
