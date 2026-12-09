//
//  TripCreateViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripCreateViewModel")
struct TripCreateViewModelTests {
    private let today = LocalDate.fixture(2026, 12, 9)

    @Test
    func loadRegions_성공_지역그룹이채워진다() async {
        let viewModel = makeViewModel()

        await viewModel.loadRegions()

        #expect(viewModel.regionGroups == RegionGroup.fixtures)
    }

    @Test
    func loadRegions_실패_failure() async {
        let viewModel = makeViewModel(StubTripRepository(fetchRegionsResult: .failure(.unavailable)))

        await viewModel.loadRegions()

        #expect(viewModel.failure == .regions(.unavailable))
    }

    @Test
    func selectGroup_특별시_시군이자동으로정해진다() throws {
        let viewModel = makeViewModel()
        let seoul = try #require(RegionGroup.fixtures.first)

        viewModel.select(seoul)

        #expect(viewModel.selectedRegion == .seoul)
    }

    @Test
    func selectGroup_시군여럿_시군은비어있다() throws {
        let viewModel = makeViewModel()
        let gangwon = try #require(RegionGroup.fixtures.last)

        viewModel.select(gangwon)

        #expect(viewModel.selectedRegion == nil)
    }

    @Test
    func canSubmit_지역고르기전_false() {
        #expect(!makeViewModel().canSubmit)
    }

    @Test
    func init_기본기간_오늘부터2박3일() {
        let viewModel = makeViewModel()

        #expect(viewModel.startDate == today)
        #expect(viewModel.endDate == .fixture(2026, 12, 11))
    }

    @Test
    func submit_빈이름_nil로보낸다() async throws {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        try viewModel.select(#require(RegionGroup.fixtures.first))
        viewModel.name = "   "

        await viewModel.submit()

        let expected = TripDraft(
            title: nil,
            regionCode: Region.seoul.code,
            startDate: today,
            endDate: .fixture(2026, 12, 11)
        )
        #expect(await trips.calls == [.createTrip(expected)])
    }

    @Test
    func submit_성공_onCreated에만든식별자() async throws {
        var createdID: TripID?
        let viewModel = makeViewModel { createdID = $0 }
        try viewModel.select(#require(RegionGroup.fixtures.first))

        await viewModel.submit()

        #expect(createdID == TripID(TripFixtureValue.trip))
    }

    @Test
    func submit_invalidPeriod_알림() async throws {
        var createdID: TripID?
        let viewModel = makeViewModel(StubTripRepository(createTripResult: .failure(.invalidPeriod))) { createdID = $0 }
        try viewModel.select(#require(RegionGroup.fixtures.first))

        await viewModel.submit()

        #expect(viewModel.failure == .creation(.invalidPeriod))
        #expect(createdID == nil)
    }

    @Test
    func name_15자초과_자르지않는다() {
        let viewModel = makeViewModel()
        let name = String(repeating: "가", count: 20)

        viewModel.name = name

        #expect(viewModel.name == name)
        #expect(viewModel.isNameTooLong)
    }

    @Test
    func canSubmit_이름15자초과_false() throws {
        let viewModel = makeViewModel()
        try viewModel.select(#require(RegionGroup.fixtures.first))

        viewModel.name = String(repeating: "가", count: TripNameRule.maximumLength + 1)

        #expect(!viewModel.canSubmit)
    }

    @Test
    func setStartDate_오늘이전_오늘로() {
        let viewModel = makeViewModel()

        viewModel.setStartDate(.fixture(2026, 12, 1))

        #expect(viewModel.startDate == today)
    }

    @Test
    func submit_화면을연채자정을넘김_보내지않고오늘로당긴다() async throws {
        let trips = StubTripRepository()
        var currentDay = today
        let viewModel = TripCreateViewModel(
            tripRepository: trips,
            calendar: TripCalendar.seoul,
            today: { currentDay },
            onCreated: { _ in }
        )
        try viewModel.select(#require(RegionGroup.fixtures.first))
        currentDay = .fixture(2026, 12, 10)

        await viewModel.submit()

        #expect(await trips.calls.isEmpty)
        #expect(viewModel.startDate == currentDay)
        #expect(viewModel.failure == .creation(.invalidPeriod))
    }

    @Test
    func setStartDate_종료일보다뒤_종료일을시작일로당긴다() {
        let viewModel = makeViewModel()

        viewModel.setStartDate(.fixture(2026, 12, 20))

        #expect(viewModel.endDate == .fixture(2026, 12, 20))
    }

    private func makeViewModel(
        _ trips: StubTripRepository = StubTripRepository(),
        onCreated: @escaping (TripID) -> Void = { _ in }
    ) -> TripCreateViewModel {
        TripCreateViewModel(
            tripRepository: trips,
            calendar: TripCalendar.seoul,
            today: { [today] in today },
            onCreated: onCreated
        )
    }
}
