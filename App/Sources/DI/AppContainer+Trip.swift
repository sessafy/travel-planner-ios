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
    /// 여행·초대·후보·일정을 함께 맡는 저장소. 참여·후보·일정 변경 알림이 한 `tripChanges()` 로 가야 해서
    /// 네 역할을 한 인스턴스가 맡는다.
    typealias TripRepositories = CandidateRepository & InvitationRepository & ScheduleRepository & TripRepository

    /// 여행·초대·후보·일정 저장소. 스텁이면 스텁 하나, 아니면 Remote 하나다.
    static func makeTripRepositories(
        _ client: any APIProtocol,
        _ reporter: any DiagnosticReporting,
        stub: UITestStubs?
    ) -> any TripRepositories {
        stub?.trip ?? RemoteTripRepository(client: client, reporter: reporter)
    }

    /// `TripRoute` 를 화면으로 바꾼다. 탭 스택의 push 든 모달이든 여기를 거친다.
    ///
    /// 상세·계획자 초대·동행자 나가기는 `tripRepository`, 초대 진입·참여는 `invitationRepository`, 상세의 후보·반응은
    /// `candidateRepository`, 일정·확정은 `scheduleRepository` 로 서버 값을 읽는다. 샘플 상태는 쓰지 않는다.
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
                viewModel: TripEditViewModel(
                    id: id,
                    tripRepository: tripRepository,
                    scheduleRepository: scheduleRepository,
                    onSaved: { router.pop() }
                )
            )
        case let .invite(id, isNewlyCreated):
            TripInviteView(
                viewModel: TripInviteViewModel(
                    id: id,
                    tripRepository: tripRepository,
                    inviteLinkScheme: AppConfiguration.appURLScheme
                ),
                isNewlyCreated: isNewlyCreated,
                router: router,
                sharer: kakaoSharer
            )
        case let .invitation(code):
            TripInvitationView(viewModel: invitationViewModel(code: code), router: router)
        case .deletedTripNotice:
            TripDeletedNoticePopup(router: router)
        case let .candidateReactions(tripID):
            TripCandidateReactionView(
                viewModel: reactionViewModel(tripID: tripID),
                router: router,
                onClose: { router.dismiss() }
            )
        case let .suggestPlace(tripID):
            TripPlaceSuggestView(viewModel: candidateFormViewModel(tripID: tripID, onAdded: { router.pop() }))
        case .addCandidate, .candidateMenu, .editCandidate, .deleteCandidate:
            makeCandidateView(for: route, router: router)
        case .cancelConfirmation, .pickCandidates, .confirmSchedule, .confirmUnavailable, .confirmed, .shareSchedule,
             .removeScheduleItem:
            makeScheduleView(for: route, router: router)
        }
    }

    /// 후보 팝업(추가·메뉴·수정·삭제). `makeView(for:router:)` 가 후보 탭에서 띄우는 라우트만 넘긴다.
    @ViewBuilder
    private func makeCandidateView(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case let .addCandidate(tripID):
            TripCandidateAddPopup(
                viewModel: candidateFormViewModel(tripID: tripID, onAdded: { router.dismiss() }),
                onClose: { router.dismiss() }
            )
        case let .candidateMenu(tripID, candidateID, placeName):
            TripCandidateMenuPopup(
                tripID: tripID,
                candidateID: candidateID,
                placeName: placeName,
                router: router
            )
        case let .editCandidate(tripID, candidateID):
            TripCandidateEditPopup(
                viewModel: TripCandidateEditViewModel(
                    tripID: tripID,
                    candidateID: candidateID,
                    candidateRepository: candidateRepository,
                    onSaved: { router.dismiss() }
                ),
                router: router
            )
        case let .deleteCandidate(tripID, candidateID, placeName):
            TripCandidateDeletePopup(
                viewModel: candidateDeleteViewModel(tripID: tripID, candidateID: candidateID, onDeleted: {
                    router.dismiss()
                }),
                placeName: placeName,
                router: router
            )
        case .create, .detail, .edit, .invite, .invitation, .deletedTripNotice, .candidateReactions, .suggestPlace,
             .cancelConfirmation, .pickCandidates, .confirmSchedule, .confirmUnavailable, .confirmed, .shareSchedule,
             .removeScheduleItem:
            // `makeView(for:router:)` 가 직접 그리거나 일정 쪽으로 넘긴다. 여기로 오지 않는다.
            EmptyView()
        }
    }

    /// 일정·확정 화면. `makeView(for:router:)` 가 일정 탭에서 띄우는 라우트만 넘긴다.
    @ViewBuilder
    private func makeScheduleView(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case let .cancelConfirmation(id):
            TripCancelConfirmationPopup(
                viewModel: TripCancelConfirmationViewModel(
                    tripID: id,
                    scheduleRepository: scheduleRepository,
                    onCancelled: { router.dismiss() }
                ),
                router: router
            )
        case let .pickCandidates(tripID, day, candidateCount):
            TripCandidatePickerPopup(
                viewModel: candidatePickerViewModel(tripID: tripID, day: day, onAdded: { router.dismiss() }),
                expectedCount: candidateCount,
                router: router
            )
        case let .removeScheduleItem(tripID, itemID, placeName):
            TripScheduleItemRemovePopup(
                viewModel: TripScheduleItemRemoveViewModel(
                    tripID: tripID,
                    itemID: itemID,
                    scheduleRepository: scheduleRepository,
                    onRemoved: { router.dismiss() }
                ),
                placeName: placeName,
                router: router
            )
        case let .confirmSchedule(id, dayCount, hasUnresponded):
            TripConfirmPopup(
                viewModel: confirmViewModel(id: id, router: router),
                expectedDayCount: dayCount,
                expectsUnresponded: hasUnresponded,
                router: router
            )
        case let .confirmUnavailable(id):
            TripConfirmUnavailablePopup(tripID: id, router: router)
        case let .confirmed(id):
            TripConfirmedView(viewModel: confirmedViewModel(id: id), router: router, sharer: kakaoSharer)
        case let .shareSchedule(id):
            TripScheduleSharePopup(viewModel: confirmedViewModel(id: id), router: router, sharer: kakaoSharer)
        case .create, .detail, .edit, .invite, .invitation, .deletedTripNotice, .candidateReactions, .suggestPlace,
             .addCandidate, .candidateMenu, .editCandidate, .deleteCandidate:
            // `makeView(for:router:)` 가 직접 그린다. 여기로 오지 않는다.
            EmptyView()
        }
    }

    // MARK: 화면별 ViewModel

    /// 확정 완료 화면과 일정 공유 팝업이 함께 쓴다.
    private func confirmedViewModel(id: TripID) -> TripConfirmedViewModel {
        TripConfirmedViewModel(
            tripID: id,
            tripRepository: tripRepository,
            scheduleRepository: scheduleRepository,
            inviteLinkScheme: AppConfiguration.appURLScheme
        )
    }

    private func detailViewModel(id: TripID, onClosed: @escaping () -> Void) -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository,
            scheduleRepository: scheduleRepository,
            onClosed: onClosed
        )
    }

    private func invitationViewModel(code: String) -> TripInvitationViewModel {
        TripInvitationViewModel(
            code: code,
            invitationRepository: invitationRepository,
            tripRepository: tripRepository,
            scheduleRepository: scheduleRepository
        )
    }

    private func reactionViewModel(tripID: TripID) -> TripCandidateReactionViewModel {
        TripCandidateReactionViewModel(
            tripID: tripID,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository
        )
    }

    /// 계획자의 후보 추가 팝업과 동행자의 장소 제안이 함께 쓴다.
    private func candidateFormViewModel(tripID: TripID, onAdded: @escaping () -> Void) -> TripCandidateFormViewModel {
        TripCandidateFormViewModel(tripID: tripID, candidateRepository: candidateRepository, onAdded: onAdded)
    }

    /// 확정한 뒤에만 확정 팝업을 닫고 확정 완료 화면을 탭 스택에 push 한다(결정 S6). 팝업 라우터의 push 가 그렇게 동작한다.
    private func confirmViewModel(id: TripID, router: any Routing) -> TripConfirmViewModel {
        TripConfirmViewModel(
            tripID: id,
            scheduleRepository: scheduleRepository,
            candidateRepository: candidateRepository,
            onConfirmed: { router.push(TripRoute.confirmed(id: id)) }
        )
    }

    private func candidatePickerViewModel(
        tripID: TripID,
        day: Int,
        onAdded: @escaping () -> Void
    ) -> TripCandidatePickerViewModel {
        TripCandidatePickerViewModel(
            tripID: tripID,
            day: day,
            candidateRepository: candidateRepository,
            scheduleRepository: scheduleRepository,
            onAdded: onAdded
        )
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
