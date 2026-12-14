//
//  TripEditViewModel.swift
//  Trip
//

import Domain
import Foundation
import Observation

/// 여행 수정 화면의 상태와 동작. 지금 값을 읽어 채우고, 이름·기간을 바꿔 저장한다. 지역은 바꿀 수 없다.
///
/// 기간을 줄이면 지워질 일정이 있는지 보려고 여행과 함께 일정을 읽는다(결정 S7).
/// 저장한 뒤의 이동(상세로 pop)은 생성할 때 받은 `onSaved` 로 띄운 쪽(App)에 맡긴다.
/// 상세와 홈은 저장소의 변경 알림(`.updated`)으로 다시 읽는다.
@MainActor
@Observable
public final class TripEditViewModel {
    /// - Parameter onSaved: 저장이 성공했을 때.
    public convenience init(
        id: TripID,
        tripRepository: any TripRepository,
        scheduleRepository: any ScheduleRepository,
        onSaved: @escaping () -> Void
    ) {
        let calendar = TripCalendar.seoul
        self.init(
            id: id,
            tripRepository: tripRepository,
            scheduleRepository: scheduleRepository,
            calendar: calendar,
            today: { LocalDate(date: Date(), in: calendar) },
            onSaved: onSaved
        )
    }

    /// 테스트가 오늘 날짜를 고정할 때 쓴다. 오늘은 쓸 때마다 다시 묻는다(화면을 연 채 자정을 넘길 수 있다).
    init(
        id: TripID,
        tripRepository: any TripRepository,
        scheduleRepository: any ScheduleRepository,
        calendar: Calendar,
        today: @escaping () -> LocalDate,
        onSaved: @escaping () -> Void
    ) {
        self.id = id
        self.tripRepository = tripRepository
        self.scheduleRepository = scheduleRepository
        self.calendar = calendar
        todayProvider = today
        self.onSaved = onSaved
        let start = today()
        startDate = start
        endDate = start
    }

    public let id: TripID
    /// 읽어 온 지금 여행. 읽기 전이면 `nil` 이다.
    public private(set) var original: TripDetail?
    /// 처음 읽기가 실패했다.
    public private(set) var loadFailure: TripError?
    /// 여행과 함께 읽은 일정. 읽지 못했으면 `nil` 이고, 그러면 기간만으로 경고한다.
    /// 화면은 읽지 않는다. `requiresShrinkWarning`·`removedDays` 만 쓴다(R1-6).
    private var schedule: TripSchedule?
    /// 여행 이름. 비우면 서버가 "시도 시군구 N박 M일" 로 짓는다.
    ///
    /// 15자를 넘겨도 자르지 않고 저장을 막는다. 입력 중에 값을 바꾸면 한글 조합이 깨진다.
    public var name = ""

    public private(set) var startDate: LocalDate
    public private(set) var endDate: LocalDate
    public private(set) var isSaving = false
    /// 알림으로 보여 줄 저장 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripEditFailure?

    let calendar: Calendar

    @ObservationIgnored private let todayProvider: () -> LocalDate
    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let onSaved: () -> Void

    /// 시작일 하한(한국 시간 오늘). 화면의 달력이 쓴다.
    var today: LocalDate {
        todayProvider()
    }

    /// 확정된 여행은 수정할 수 없다. 화면은 안내를 보이고 저장을 막는다.
    public var isConfirmed: Bool {
        original?.phase == .confirmed
    }

    /// 이미 시작한 여행은 수정할 수 없다(서버가 시작일이 오늘보다 앞인 기간을 거절한다). 상세 메뉴는 수정을 숨긴다.
    public var hasStarted: Bool {
        original.map { $0.startDate < today } ?? false
    }

    /// 이름이 15자를 넘는다. 화면이 안내를 보이고 저장을 막는다.
    public var isNameTooLong: Bool {
        name.count > TripNameRule.maximumLength
    }

    public var canSave: Bool {
        guard let original else { return false }
        return original.isEditable(today: today) && !isNameTooLong && !isSaving
    }

    /// 저장하면 지워질 일정이 있어 저장 전에 경고해야 하는지(결정 S7).
    ///
    /// 일정을 읽었으면 지워질 DAY(`removedDays`)에 장소가 있을 때만 경고한다. 일정을 못 읽었으면 데이터를 잃지 않도록
    /// 새 기간이 지금 기간을 다 품지 못할 때(줄이거나 옮김) 경고한다.
    public var requiresShrinkWarning: Bool {
        guard let original else { return false }
        guard schedule != nil else {
            return startDate > original.startDate || endDate < original.endDate
        }
        return !removedDays.isEmpty
    }

    /// 지금 고른 기간으로 저장하면 지워질, 장소가 있는 DAY 번호들. 일정을 못 읽었으면 비어 있다(무엇이 지워질지 모른다).
    var removedDays: [Int] {
        guard let schedule else { return [] }
        return TripScheduleShrink.removedDays(in: schedule, newStart: startDate, newEnd: endDate, calendar: calendar)
    }

    /// 지금 값을 읽어 칸을 채운다. 일정도 함께 읽는다.
    public func load() async {
        guard original == nil else { return }
        loadFailure = nil
        let id = id
        let tripRepository = tripRepository
        let scheduleRepository = scheduleRepository
        async let detailResult = TripResult.of { () async throws(TripError) in
            try await tripRepository.fetchTrip(id: id)
        }
        async let scheduleResult = TripResult.of { () async throws(TripError) in
            try await scheduleRepository.fetchSchedule(tripID: id)
        }
        let results = await (detailResult, scheduleResult)
        switch results.0 {
        case let .success(detail):
            original = detail
            name = detail.title
            startDate = detail.startDate
            endDate = detail.endDate
            // 일정 읽기 실패는 화면 실패로 만들지 않는다. `nil` 이면 경고가 기간만 보고 더 자주 뜰 뿐이다.
            schedule = try? results.1.get()
        case let .failure(error):
            // 화면이 사라져 취소됐으면 실패를 그리지 않는다. 취소도 `.unavailable` 로 온다.
            guard !Task.isCancelled else { return }
            loadFailure = error
        }
    }

    /// 시작일을 바꾸고 종료일을 범위 안으로 맞춘다.
    public func setStartDate(_ date: LocalDate) {
        startDate = max(date, today)
        endDate = TripDateBounds.clampedEnd(endDate, start: startDate, calendar: calendar)
    }

    public func setEndDate(_ date: LocalDate) {
        endDate = TripDateBounds.clampedEnd(date, start: startDate, calendar: calendar)
    }

    /// 저장한다. 버튼이 부르는 변경이라 화면 수명과 분리된 Task 에서 돈다.
    ///
    /// 오늘은 관찰 대상이 아니라 자정을 넘겨도 화면이 다시 그려지지 않아 저장 버튼이 켜진 채 남는다.
    /// 그래서 잠금 판정을 먼저 하고, 걸리면 알림을 넣어 화면이 잠금 안내와 함께 다시 그려지게 한다.
    public func save() async {
        guard let original else { return }
        guard original.isEditable(today: today) else {
            failure = original.phase == .confirmed ? .request(.alreadyConfirmed) : .started
            return
        }
        guard canSave else { return }
        // 화면을 연 채 자정을 넘겨 시작일이 어제가 됐으면 보내지 않고 오늘로 당겨 다시 고르게 한다.
        guard startDate >= today else {
            setStartDate(today)
            failure = .request(.invalidPeriod)
            return
        }
        isSaving = true
        defer { isSaving = false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let revision = TripRevision(title: trimmed.isEmpty ? nil : trimmed, startDate: startDate, endDate: endDate)
        do {
            _ = try await tripRepository.updateTrip(id: id, revision)
            onSaved()
        } catch {
            failure = .request(error)
        }
    }
}
