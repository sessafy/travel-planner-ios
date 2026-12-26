//
//  TripPopupStableHeightTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Navigation
import SwiftUI
import Testing
@testable import Trip
import UIKit

/// 팝업은 띄운 뒤 데이터를 읽는다. 다 읽어도 높이가 그대로여야 한다.
@MainActor
@Suite("읽기 전후 팝업 높이")
struct TripPopupStableHeightTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let candidateID = PlaceCandidateID(TripFixtureValue.candidate)

    @Test
    func edit_읽기전후같음() async {
        let viewModel = TripCandidateEditViewModel(
            tripID: tripID,
            candidateID: candidateID,
            candidateRepository: StubCandidateRepository(),
            onSaved: {}
        )
        let popup = TripCandidateEditPopup(viewModel: viewModel, router: Router())

        await expectSameHeight(popup) { await viewModel.load() }
        #expect(viewModel.state == .loaded)
    }

    @Test
    func delete_읽기전후같음() async {
        let viewModel = TripCandidateDeleteViewModel(
            tripID: tripID,
            candidateID: candidateID,
            candidateRepository: StubCandidateRepository(),
            onDeleted: {}
        )
        let popup = TripCandidateDeletePopup(viewModel: viewModel, placeName: "강릉 중앙시장", router: Router())

        await expectSameHeight(popup) { await viewModel.load() }
        #expect(viewModel.candidate != nil)
    }

    /// 후보 수가 띄울 때와 같을 때, 그사이 늘거나 줄었을 때, 주소가 길 때, 비었을 때.
    @Test(arguments: [(2, 2), (2, 5), (5, 2), (0, 0)])
    func picker_읽기전후같음(expected: Int, loaded: Int) async {
        let candidates = (0 ..< loaded).map { index in
            PlaceCandidate.fixture(
                id: PlaceCandidateID(test: "candidate\(index)"),
                address: "강원특별자치도 강릉시 창해로14번길 20-1 안목해변 카페거리 공영주차장 옆 건물 2층",
                scheduledDays: index == 0 ? [1] : []
            )
        }
        let viewModel = TripCandidatePickerViewModel(
            tripID: tripID,
            day: 1,
            candidateRepository: StubCandidateRepository(
                fetchCandidatesResult: .success(.fixture(candidates: candidates))
            ),
            scheduleRepository: StubScheduleRepository(),
            onAdded: {}
        )
        let popup = TripCandidatePickerPopup(viewModel: viewModel, expectedCount: expected, router: Router())

        await expectSameHeight(popup) { await viewModel.load() }
        #expect(viewModel.candidates.count == loaded)
    }

    /// 미응답 안내 자리를 비워 뒀을 때와 아닐 때.
    @Test(arguments: [true, false])
    func confirm_읽기전후같음(expectsUnresponded: Bool) async {
        let viewModel = TripConfirmViewModel(
            tripID: tripID,
            scheduleRepository: StubScheduleRepository(),
            candidateRepository: StubCandidateRepository(),
            onConfirmed: {}
        )
        let popup = TripConfirmPopup(
            viewModel: viewModel,
            expectedDayCount: TripSchedule.fixture().days.count,
            expectsUnresponded: expectsUnresponded,
            router: Router()
        )

        await expectSameHeight(popup) { await viewModel.load() }
        #expect(viewModel.state == .loaded)
    }

    @Test
    func share_읽기전후같음() async {
        let viewModel = TripConfirmedViewModel(
            tripID: tripID,
            tripRepository: StubTripRepository(),
            scheduleRepository: StubScheduleRepository(),
            inviteLinkScheme: "travelplanner"
        )
        let popup = TripScheduleSharePopup(viewModel: viewModel, router: Router(), sharer: SpyKakaoSharer())

        await expectSameHeight(popup) { await viewModel.load() }
        #expect(viewModel.state == .loaded)
    }

    @Test
    func invite_읽기전후같음() async {
        let viewModel = TripInviteViewModel(
            id: tripID,
            tripRepository: StubTripRepository(),
            inviteLinkScheme: "travelplanner"
        )
        let popup = TripInviteView(
            viewModel: viewModel,
            isNewlyCreated: false,
            router: Router(),
            sharer: SpyKakaoSharer()
        )

        await expectSameHeight(popup) { await viewModel.load() }
        #expect(viewModel.state != .loading)
    }

    /// 창에 올리지 않아 `.task` 는 돌지 않는다. 읽기는 `load` 로만 일어난다.
    private func expectSameHeight(
        _ popup: some View,
        after load: () async -> Void,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async {
        let before = height(of: popup)
        await load()
        let after = height(of: popup)

        #expect(before > 0, sourceLocation: sourceLocation)
        #expect(before == after, sourceLocation: sourceLocation)
    }

    private func height(of popup: some View) -> CGFloat {
        let proposal = CGSize(width: Layout.contentWidth, height: UIView.layoutFittingExpandedSize.height)
        // 실제 팝업 카드(`AppPopup`)는 내용을 스크롤 뷰에 담아 이상적인 높이로 그린다.
        return UIHostingController(rootView: popup.fixedSize(horizontal: false, vertical: true))
            .sizeThatFits(in: proposal).height
    }

    private enum Layout {
        /// 375pt 화면에서 카드 바깥·안쪽 여백(20씩)을 뺀 폭.
        static let contentWidth: CGFloat = 295
    }
}
