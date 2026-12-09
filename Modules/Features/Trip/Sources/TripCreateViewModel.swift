//
//  TripCreateViewModel.swift
//  Trip
//

import Domain
import Foundation
import Observation

/// 여행 만들기 1단계의 상태와 동작. 지역 선택지를 읽고, 이름·지역·기간을 받아 여행을 만든다.
///
/// 만든 뒤의 화면 이동(초대 2단계 push)은 생성할 때 받은 `onCreated` 로 띄운 쪽(App)에 맡긴다.
@MainActor
@Observable
public final class TripCreateViewModel {
    /// - Parameter onCreated: 여행을 만들었을 때. 서버가 준 여행 식별자를 넘긴다.
    public convenience init(tripRepository: any TripRepository, onCreated: @escaping (TripID) -> Void) {
        let calendar = TripCalendar.seoul
        self.init(
            tripRepository: tripRepository,
            calendar: calendar,
            today: { LocalDate(date: Date(), in: calendar) },
            onCreated: onCreated
        )
    }

    /// 테스트가 오늘 날짜를 고정할 때 쓴다. 오늘은 쓸 때마다 다시 묻는다(화면을 연 채 자정을 넘길 수 있다).
    init(
        tripRepository: any TripRepository,
        calendar: Calendar,
        today: @escaping () -> LocalDate,
        onCreated: @escaping (TripID) -> Void
    ) {
        self.tripRepository = tripRepository
        self.calendar = calendar
        todayProvider = today
        self.onCreated = onCreated
        let start = today()
        startDate = start
        endDate = start.adding(days: Default.nights, in: calendar)
    }

    /// 여행 이름. 비우면 서버가 "시도 시군구 N박 M일" 로 짓는다.
    ///
    /// 15자를 넘겨도 자르지 않고 만들기를 막는다. 입력 중에 값을 바꾸면 한글 조합이 깨진다.
    public var name = ""

    /// 시·도 선택지. 읽기 전·실패했으면 비어 있다.
    public private(set) var regionGroups: [RegionGroup] = []
    public private(set) var selectedGroup: RegionGroup?
    public private(set) var selectedRegion: Region?
    public private(set) var startDate: LocalDate
    public private(set) var endDate: LocalDate
    public private(set) var isSubmitting = false
    /// 알림으로 보여 줄 실패(지역 읽기·만들기). 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripCreateFailure?

    let calendar: Calendar

    @ObservationIgnored private let todayProvider: () -> LocalDate
    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let onCreated: (TripID) -> Void

    /// 시작일 하한(한국 시간 오늘). 화면의 달력이 쓴다.
    var today: LocalDate {
        todayProvider()
    }

    /// 이름이 15자를 넘는다. 화면이 안내를 보이고 만들기를 막는다.
    public var isNameTooLong: Bool {
        name.count > TripNameRule.maximumLength
    }

    /// 지역을 골라야 만들 수 있다. 이름이 너무 길거나 만드는 중에는 막는다.
    public var canSubmit: Bool {
        selectedRegion != nil && !isNameTooLong && !isSubmitting
    }

    /// 지역 선택지를 읽는다. 화면이 나타날 때와 실패 뒤 다시 시도할 때 부른다.
    public func loadRegions() async {
        do {
            regionGroups = try await tripRepository.fetchRegions()
        } catch {
            // 화면이 사라져 취소됐으면 알리지 않는다. 취소도 `.unavailable` 로 온다.
            guard !Task.isCancelled else { return }
            failure = .regions(error)
        }
    }

    /// 시·도를 고른다. 시·군이 하나뿐인 시·도(특별시·광역시)는 그 지역을 바로 고른다.
    public func select(_ group: RegionGroup) {
        selectedGroup = group
        selectedRegion = group.regions.count == 1 ? group.regions.first : nil
    }

    public func select(_ region: Region) {
        selectedRegion = region
    }

    /// 시작일을 바꾸고 종료일을 범위 안으로 맞춘다.
    public func setStartDate(_ date: LocalDate) {
        startDate = max(date, today)
        endDate = TripDateBounds.clampedEnd(endDate, start: startDate, calendar: calendar)
    }

    public func setEndDate(_ date: LocalDate) {
        endDate = TripDateBounds.clampedEnd(date, start: startDate, calendar: calendar)
    }

    /// 여행을 만든다. 버튼이 부르는 변경이라 화면 수명과 분리된 Task 에서 돈다.
    public func submit() async {
        guard canSubmit, let region = selectedRegion else { return }
        // 화면을 연 채 자정을 넘겨 시작일이 어제가 됐으면 보내지 않고 오늘로 당겨 다시 고르게 한다.
        guard startDate >= today else {
            setStartDate(today)
            failure = .creation(.invalidPeriod)
            return
        }
        isSubmitting = true
        defer { isSubmitting = false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let draft = TripDraft(
            title: trimmed.isEmpty ? nil : trimmed,
            regionCode: region.code,
            startDate: startDate,
            endDate: endDate
        )
        do {
            let detail = try await tripRepository.createTrip(draft)
            onCreated(detail.id)
        } catch {
            failure = .creation(error)
        }
    }

    private enum Default {
        /// 처음 기간은 오늘부터 2박 3일이다.
        static let nights = 2
    }
}
