//
//  TripDetailViewModel.swift
//  Trip
//

import Domain
import Foundation
import Observation

/// 여행 상세의 상태와 동작. 여행·후보·반응 현황·일정을 읽고, 역할에 맞는 "더보기" 항목을 정하고, 삭제·나가기와
/// 후보 반응 저장을 한다.
///
/// 시트·화면 이동은 지금처럼 `TripDetailView` 가 `router` 로 한다. 삭제·나가기가 성공해 상세를 닫는 일만
/// 생성할 때 받은 `onClosed` 로 띄운 쪽(App)에 맡긴다(모달 문맥의 라우터는 탭 스택을 pop 할 수 없다).
@MainActor
@Observable
public final class TripDetailViewModel {
    /// - Parameter onClosed: 삭제·나가기가 성공해 이 여행을 더 볼 수 없을 때.
    public convenience init(
        id: TripID,
        tripRepository: any TripRepository,
        candidateRepository: any CandidateRepository,
        scheduleRepository: any ScheduleRepository,
        onClosed: @escaping () -> Void
    ) {
        let calendar = TripCalendar.seoul
        self.init(
            id: id,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository,
            scheduleRepository: scheduleRepository,
            calendar: calendar,
            today: { LocalDate(date: Date(), in: calendar) },
            onClosed: onClosed
        )
    }

    /// 테스트가 오늘 날짜를 고정할 때 쓴다. 오늘은 여행을 읽을 때마다 다시 묻는다. 상세를 연 채 자정을 넘기면 다음 읽기 전까지 메뉴가 옛 판정을 보이지만, 수정 화면이 저장 전에 다시 판정한다.
    init(
        id: TripID,
        tripRepository: any TripRepository,
        candidateRepository: any CandidateRepository,
        scheduleRepository: any ScheduleRepository,
        calendar: Calendar,
        today: @escaping () -> LocalDate,
        onClosed: @escaping () -> Void
    ) {
        self.id = id
        self.tripRepository = tripRepository
        self.candidateRepository = candidateRepository
        self.scheduleRepository = scheduleRepository
        self.calendar = calendar
        self.today = today
        self.onClosed = onClosed
    }

    public let id: TripID
    public private(set) var state: TripDetailLoadState = .loading
    /// 상세보다 먼저 보일 후보 반응. 동행자가 의견 받는 중인 여행을 열 때 반응하지 않은 후보가 있으면 있다.
    /// 처음 읽을 때 한 번만 정한다. 상세를 보는 동안 후보가 늘어도 화면을 바꾸지 않는다.
    private(set) var pendingReaction: TripCandidateReactionViewModel?
    /// 보이는 "더보기" 항목. 읽기 전에는 비어 있다.
    public private(set) var menuItems: [TripDetailMenuItem] = []
    /// 삭제·나가기 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isClosing = false
    /// 알림으로 보여 줄 실패(새로고침·삭제·나가기·반응). 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?
    /// 반응 저장이 진행 중인 후보. 같은 후보의 다음 탭은 끝날 때까지 무시한다(결정 C6).
    public private(set) var reactingCandidateIDs: Set<PlaceCandidateID> = []
    /// 반응 저장이 실패할 때마다 1 씩 는다. 화면은 이 값이 바뀌면 칩 선택을 읽은 값으로 되돌린다.
    /// 다시 읽은 값이 이전과 같으면 `state` 가 바뀌지 않아 화면이 되돌릴 계기가 없기 때문이다.
    public private(set) var reactionRollbackCount = 0
    /// 일정 순서 저장이 진행 중이다. 끝날 때까지 다음 순서 바꾸기를 받지 않는다(결정 D8).
    public private(set) var isReorderingSchedule = false

    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let candidateRepository: any CandidateRepository
    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let onClosed: () -> Void
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let today: () -> LocalDate
    /// 겹친 다시 읽기 중 최신 요청의 결과만 반영한다(결정 T2).
    @ObservationIgnored private let requests = LatestRequestGate()
    /// 마지막으로 반영한 서버 값. 일부만 다시 읽을 때 나머지를 채운다.
    @ObservationIgnored private var latest: LoadedTrip?
    /// 다시 읽기로 했지만 아직 반영하지 못한 부분. 밀리거나 실패한 읽기의 몫을 다음 읽기가 이어받는다.
    @ObservationIgnored private var outstandingParts: TripDetailPart = []
    /// 마지막으로 바꾼 일정 순서. 읽는 동안 바꿨으면 읽은 값에 이 순서를 덮는다.
    @ObservationIgnored private var lastReorder: (day: Int, itemIDs: [ScheduleItemID])?
    /// 일정 순서를 바꿀 때마다 1 씩 는다. 읽는 동안 바꿨는지 가린다.
    @ObservationIgnored private var reorderCount = 0

    /// 화면이 나타날 때 부른다. 이미 읽었으면(수정 화면에서 돌아옴) 화면을 둔 채 다시 읽는다.
    /// 후보 반응이 먼저 보이는 동안(장소 제안에서 돌아옴)에는 상세가 가려져 있어 읽지 않는다. 닫을 때 다시 읽는다.
    public func load() async {
        if case .loaded = state {
            guard pendingReaction == nil else { return }
            await reload(showsFailure: false)
            return
        }
        state = .loading
        let request = requests.begin()
        outstandingParts = .all
        let result = await fetch(.all)
        // 더 최근 읽기가 시작됐으면 그쪽이 상태를 정한다.
        guard requests.isLatest(request) else { return }
        defer { requests.finish(request) }
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 실패 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        switch result {
        case let .success(loaded):
            apply(loaded)
            pendingReaction = makePendingReaction(for: loaded.detail)
        case let .failure(error):
            state = .failed(error)
        }
    }

    /// 당겨서 새로고침. 실패하면 화면을 두고 `failure` 알림만 띄운다.
    public func refresh() async {
        await reload(showsFailure: true)
    }

    /// 이 여행이 수정·확정됐거나 후보·반응·일정이 바뀌었다는 알림이 오면 바뀐 부분만 다시 읽는다.
    /// 화면의 `.task` 가 취소하면 끝난다.
    ///
    /// 읽는 동안 온 알림은 모아서 그 뒤에 한 번만 읽는다. 후보 반응이 먼저 보이는 동안의 알림은 버린다.
    /// 상세가 가려져 있고, 닫을 때 `finishReactions()` 가 모두 다시 읽는다.
    public func observeChanges() async {
        let changes = await tripRepository.tripChanges()
        let queue = TripDetailChangeQueue()
        await withDiscardingTaskGroup { group in
            for await change in changes {
                let stale = TripDetailPart.stale(after: change, in: id)
                guard !stale.isEmpty, pendingReaction == nil, queue.add(stale) else { continue }
                group.addTask {
                    await queue.drain { await self.reload($0, showsFailure: false) }
                }
            }
        }
    }

    /// 칩 탭에서 부른다. 저장 중 표시를 곧바로 올리고 저장은 화면 수명과 분리된 Task 에서 한다.
    ///
    /// 표시를 Task 안에서 올리면 칩이 바뀐 뒤 Task 가 돌기 전에 끝난 다시 읽기가 이 후보를 저장 중으로 모르고
    /// 칩을 되돌린다. 같은 후보의 요청이 진행 중이면 무시하고 `nil` 을 돌려준다.
    /// 돌려주는 Task 는 테스트가 저장 끝을 기다리는 데 쓴다.
    @discardableResult
    public func startReaction(candidateID: PlaceCandidateID, reaction: TripReaction?) -> Task<Void, Never>? {
        guard reactingCandidateIDs.insert(candidateID).inserted else { return nil }
        return Task { await saveReaction(candidateID: candidateID, reaction: reaction) }
    }

    /// 후보에 내 반응을 남긴다. `reaction` 이 `nil` 이면 반응을 지운다.
    ///
    /// 칩은 화면이 먼저 바꿔 보인다. 성공하면 변경 알림으로 다시 읽어 수가 맞춰지고, 실패하면 알림을 띄우고
    /// 칩을 되돌린 뒤 다시 읽어 서버 값으로 맞춘다. 같은 후보의 요청이 진행 중이면 무시한다.
    public func react(candidateID: PlaceCandidateID, reaction: TripReaction?) async {
        guard reactingCandidateIDs.insert(candidateID).inserted else { return }
        await saveReaction(candidateID: candidateID, reaction: reaction)
    }

    /// 저장 중 표시가 이미 올라 있는 후보의 반응을 저장한다.
    private func saveReaction(candidateID: PlaceCandidateID, reaction: TripReaction?) async {
        do {
            _ = try await candidateRepository.setReaction(
                tripID: id,
                candidateID: candidateID,
                reaction?.placeReaction
            )
            reactingCandidateIDs.remove(candidateID)
        } catch {
            reactingCandidateIDs.remove(candidateID)
            failure = error
            reactionRollbackCount += 1
            await reload(showsFailure: false)
        }
    }

    /// 여행을 지운다(계획자). 성공하면 `onClosed` 를 부른다.
    public func delete() async {
        await close { [tripRepository, id] () async throws(TripError) in
            try await tripRepository.deleteTrip(id: id)
        }
    }

    /// 여행에서 나간다(동행자). 성공하면 `onClosed` 를 부른다.
    public func leave() async {
        await close { [tripRepository, id] () async throws(TripError) in
            try await tripRepository.leaveTrip(id: id)
        }
    }

    /// 버튼이 부르는 변경이라 화면 수명과 분리된 Task 에서 돈다. 진행 중이면 무시해 요청이 두 번 나가지 않게 한다.
    private func close(_ operation: @Sendable () async throws(TripError) -> Void) async {
        guard !isClosing else { return }
        isClosing = true
        defer { isClosing = false }
        do {
            try await operation()
        } catch {
            failure = error
            return
        }
        onClosed()
    }

    /// 화면이 있으면 둔 채 다시 읽고, 없으면 처음부터 읽는다.
    ///
    /// 읽기가 겹치면(새로고침과 변경 알림) 최신 요청의 결과만 반영한다. 밀린 읽기는 최신 읽기가 끝날 때까지
    /// 기다렸다 끝나고, 밀린 쪽이 직접 한 새로고침이었으면 최신 읽기가 실패를 대신 알린다. 실패·취소하면 그 시점의 화면을 두고
    /// 진행 표시만 끈다. 시작할 때의 화면으로 되돌리면 먼저 끝난 새 결과를 옛 값으로 덮기 때문이다.
    /// - Parameter parts: 다시 읽을 부분. 앞선 읽기가 반영하지 못한 부분이 있으면 함께 읽는다.
    private func reload(_ parts: TripDetailPart = .all, showsFailure: Bool) async {
        guard case let .loaded(current, _) = state else {
            await load()
            return
        }
        let request = requests.begin(alertsFailure: showsFailure)
        state = .loaded(current, isRefreshing: true)
        outstandingParts.formUnion(parts)
        // 이미 저장 중인 순서도 이 읽기와 겹친 것으로 센다.
        let settledReorderCount = isReorderingSchedule ? reorderCount - 1 : reorderCount
        let result = await fetch(outstandingParts)
        guard requests.isLatest(request) else {
            // 밀렸으면 최신 읽기가 끝날 때까지 기다린다. 당겨서 새로고침 표시가 결과보다 먼저 사라지지 않게 한다.
            await requests.waitForLatest()
            return
        }
        defer { requests.finish(request) }
        let alertsFailure = requests.consumeAlertsFailure()
        guard !Task.isCancelled else {
            stopRefreshing()
            return
        }
        switch result {
        case let .success(loaded):
            // 읽는 동안 순서를 바꿨으면 읽은 일정이 옛 순서일 수 있다. 저장이 실패하면 되돌린 뒤 새 읽기가 이 읽기를 밀어낸다.
            if reorderCount != settledReorderCount, let lastReorder {
                apply(loaded.reorderingSchedule(day: lastReorder.day, to: lastReorder.itemIDs))
            } else {
                apply(loaded)
            }
        case let .failure(error):
            stopRefreshing()
            if alertsFailure {
                failure = error
            }
        }
    }

    private func stopRefreshing() {
        if case let .loaded(shown, _) = state {
            state = .loaded(shown, isRefreshing: false)
        }
    }

    /// 여행·후보·반응 현황·일정 중 `parts` 를 함께 읽고 나머지는 마지막으로 읽은 값(`latest`)을 쓴다.
    /// 읽은 것이 모두 성공해야 화면을 그린다(결정 C7, S4). 실패는 여행, 후보, 현황, 일정 순으로 하나를 고른다.
    private func fetch(_ parts: TripDetailPart) async -> Result<LoadedTrip, TripError> {
        // 읽을 부분은 `nil` 로 두고, 나머지는 아는 값을 그대로 쓴다. 처음 읽을 때는 아는 값이 없어 모두 읽는다.
        let knownDetail = parts.contains(.trip) ? nil : latest?.detail
        let knownCandidates = parts.contains(.candidates) ? nil : latest?.candidates
        let knownStatus = parts.contains(.reactionStatus) ? nil : latest?.status
        let knownSchedule = parts.contains(.schedule) ? nil : latest?.schedule
        let id = id
        let tripRepository = tripRepository
        let candidateRepository = candidateRepository
        let scheduleRepository = scheduleRepository
        async let detail = Self.result(reusing: knownDetail) { () async throws(TripError) in
            try await tripRepository.fetchTrip(id: id)
        }
        async let candidates = Self.result(reusing: knownCandidates) { () async throws(TripError) in
            try await candidateRepository.fetchCandidates(tripID: id, sort: .added).candidates
        }
        async let status = Self.result(reusing: knownStatus) { () async throws(TripError) in
            try await candidateRepository.fetchReactionStatus(tripID: id)
        }
        async let schedule = Self.result(reusing: knownSchedule) { () async throws(TripError) in
            try await scheduleRepository.fetchSchedule(tripID: id)
        }
        let results = await (detail, candidates, status, schedule)
        do {
            return try .success(LoadedTrip(
                detail: results.0.get(),
                candidates: results.1.get(),
                status: results.2.get(),
                schedule: results.3.get()
            ))
        } catch {
            return .failure(error)
        }
    }

    /// `known` 이 있으면 읽지 않고 그 값을 쓴다.
    private nonisolated static func result<Value: Sendable>(
        reusing known: Value?,
        _ operation: @Sendable () async throws(TripError) -> Value
    ) async -> Result<Value, TripError> {
        if let known {
            return .success(known)
        }
        do {
            return try await .success(operation())
        } catch {
            return .failure(error)
        }
    }

    private func apply(_ loaded: LoadedTrip) {
        latest = loaded
        outstandingParts = []
        let viewState = TripDetailViewState(
            detail: loaded.detail,
            candidates: loaded.candidates,
            status: loaded.status,
            schedule: loaded.schedule,
            calendar: calendar
        )
        state = .loaded(viewState, isRefreshing: false)
        menuItems = Self.menuItems(for: loaded.detail, today: today())
    }

    /// 계획자는 수정·삭제, 동행자는 나가기. 수정은 확정 전이고 아직 시작하지 않은 여행만 보인다.
    ///
    /// 서버는 수정에도 만들기와 같은 기간 규칙(시작일이 오늘 이후)을 적용한다. 이미 시작한 여행은 이름만 바꿔도
    /// `INVALID_TRIP_PERIOD` 가 나므로 항목을 숨긴다.
    static func menuItems(for detail: TripDetail, today: LocalDate) -> [TripDetailMenuItem] {
        switch detail.myRole {
        case .planner:
            detail.isEditable(today: today) ? [.edit, .delete] : [.delete]
        case .companion:
            [.leave]
        }
    }
}

// MARK: - 먼저 보일 후보 반응

extension TripDetailViewModel {
    /// 후보 반응 화면을 닫고 상세를 보인다. 방금 남긴 반응을 먼저 넣어 보이고 서버 값으로 다시 읽는다.
    /// 저장은 이미 끝났다(`TripCandidateReactionViewModel.prepareToClose()`).
    /// 돌려주는 Task 는 테스트가 다시 읽기 끝을 기다리는 데 쓴다.
    @discardableResult
    func finishReactions() -> Task<Void, Never>? {
        guard let reaction = pendingReaction, case let .loaded(current, isRefreshing) = state else { return nil }
        state = .loaded(current.applyingMyReactions(reaction.session.reactions), isRefreshing: isRefreshing)
        pendingReaction = nil
        // 카드가 보이는 동안의 변경은 읽지 않았으므로 이 읽기가 실패하면 상세가 옛 값이다. 그래서 실패를 알린다.
        return Task { await reload(showsFailure: true) }
    }

    /// 계획자와 확정된 여행은 바로 상세다. 확정되면 반응을 바꿀 수 없다.
    private func makePendingReaction(for detail: TripDetail) -> TripCandidateReactionViewModel? {
        guard detail.myRole == .companion, detail.phase == .collecting,
              case let .loaded(loaded, _) = state,
              loaded.candidates.contains(where: { $0.myReaction == nil })
        else { return nil }
        return TripCandidateReactionViewModel(
            tripID: id,
            title: loaded.title,
            candidates: loaded.candidates,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository
        )
    }
}

// MARK: - 일정 순서 바꾸기

/// 클래스 본문 길이 제한(type_body_length) 때문에 같은 파일의 extension 으로 나눈다. private 상태를 함께 쓴다.
public extension TripDetailViewModel {
    /// 끌어 놓기에서 부른다. 그날 순서를 곧바로 바꿔 보이고, 저장은 화면 수명과 분리된 Task 에서 한다(결정 D6).
    ///
    /// 화면이 아직 없거나, 순서 저장이 진행 중이거나, 순서가 지금과 같거나, 항목이 그날 것과 다르면 아무것도 하지 않고
    /// `nil` 을 돌려준다. 돌려주는 Task 는 테스트가 저장 끝을 기다리는 데 쓴다.
    @discardableResult
    func startReorder(day: Int, itemIDs: [ScheduleItemID]) -> Task<Void, Never>? {
        guard case let .loaded(current, isRefreshing) = state,
              !isReorderingSchedule,
              let previousIDs = current.scheduleDays.first(where: { $0.id == day })?.places.map(\.id),
              previousIDs != itemIDs,
              let reordered = current.reorderingPlaces(day: day, to: itemIDs)
        else { return nil }
        state = .loaded(reordered, isRefreshing: isRefreshing)
        isReorderingSchedule = true
        lastReorder = (day, itemIDs)
        reorderCount += 1
        return Task { await saveOrder(day: day, itemIDs: itemIDs, previousIDs: previousIDs) }
    }

    /// 접근성 동작(위로/아래로 옮기기)에서 부른다. 그날 안에서 `offset` 만큼 옮긴 순서로 `startReorder` 를 부른다.
    /// 범위를 벗어나면(첫 행을 위로, 마지막 행을 아래로) `nil` 이다.
    @discardableResult
    func moveScheduleItem(day: Int, itemID: ScheduleItemID, by offset: Int) -> Task<Void, Never>? {
        guard case let .loaded(current, _) = state,
              var itemIDs = current.scheduleDays.first(where: { $0.id == day })?.places.map(\.id),
              let from = itemIDs.firstIndex(of: itemID)
        else { return nil }
        let destination = from + offset
        guard itemIDs.indices.contains(destination) else { return nil }
        itemIDs.remove(at: from)
        itemIDs.insert(itemID, at: destination)
        return startReorder(day: day, itemIDs: itemIDs)
    }

    /// 새 순서가 이미 보이는 상태에서 저장한다. 성공하면 변경 알림의 다시 읽기가 맞추고,
    /// 실패하면 알림을 띄우고 그날 순서를 되돌린 뒤 다시 읽는다.
    private func saveOrder(day: Int, itemIDs: [ScheduleItemID], previousIDs: [ScheduleItemID]) async {
        do {
            _ = try await scheduleRepository.reorderScheduleItems(tripID: id, day: day, itemIDs: itemIDs)
            isReorderingSchedule = false
        } catch {
            failure = error
            restoreOrder(day: day, to: previousIDs)
            isReorderingSchedule = false
            await reload(showsFailure: false)
        }
    }

    /// 실패한 순서 저장 앞의 순서로 되돌린다. 그사이 다시 읽기로 항목이 바뀌었으면 되돌릴 수 없어 두고,
    /// 바로 뒤의 다시 읽기가 서버 값으로 맞춘다.
    private func restoreOrder(day: Int, to previousIDs: [ScheduleItemID]) {
        guard case let .loaded(current, isRefreshing) = state,
              let restored = current.reorderingPlaces(day: day, to: previousIDs)
        else { return }
        state = .loaded(restored, isRefreshing: isRefreshing)
    }
}
