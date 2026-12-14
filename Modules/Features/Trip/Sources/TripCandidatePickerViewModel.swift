//
//  TripCandidatePickerViewModel.swift
//  Trip
//

import Domain
import Observation

/// 그날 일정에 넣을 후보 선택 시트의 상태와 동작(결정 S5).
///
/// 열 때 후보(반응 좋은 순, 서버 정렬)와 일정(그날 날짜)을 함께 읽는다. 제목은 DAY 번호로 정한다.
/// 후보 읽기가 실패하면 실패 화면이고, 일정 읽기만 실패하면 날짜 없이 목록을 그린다.
/// 그날 이미 있는 후보는 고를 수 없다.
/// 넣은 뒤 시트를 닫는 일은 생성할 때 받은 `onAdded` 로 띄운 쪽(App)에 맡긴다. 상세는 변경 알림으로 다시 읽는다.
@MainActor
@Observable
public final class TripCandidatePickerViewModel {
    /// - Parameters:
    ///   - day: DAY 번호(1부터).
    ///   - onAdded: 일정에 넣었을 때.
    public init(
        tripID: TripID,
        day: Int,
        candidateRepository: any CandidateRepository,
        scheduleRepository: any ScheduleRepository,
        onAdded: @escaping () -> Void
    ) {
        self.tripID = tripID
        self.day = day
        self.candidateRepository = candidateRepository
        self.scheduleRepository = scheduleRepository
        self.onAdded = onAdded
        title = TripScheduleDay.title(forDay: day)
    }

    public let tripID: TripID
    public let day: Int
    public private(set) var state: TripScheduleLoadState = .loading
    /// "첫째 날". DAY 번호로 정해진다.
    public let title: String
    /// "12.27". 일정에서 그날을 찾았을 때만 있다. 일정을 읽는 이유가 이 값이다(R1-1).
    private(set) var dateText: String?
    /// 반응 좋은 순(서버 정렬) 후보.
    public private(set) var candidates: [TripCandidate] = []
    /// 고른 후보. 그날 이미 있는 후보는 들어가지 않는다.
    public private(set) var selectedIDs: Set<PlaceCandidateID> = []
    /// 넣는 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isAdding = false
    /// 알림으로 보여 줄 추가 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let candidateRepository: any CandidateRepository
    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let onAdded: () -> Void

    /// 화면이 나타날 때와 "다시 시도" 에서 부른다. 후보를 읽어야 목록을 그린다. 일정 실패는 날짜만 뺀다.
    public func load() async {
        state = .loading
        let tripID = tripID
        let candidateRepository = candidateRepository
        let scheduleRepository = scheduleRepository
        async let list = TripResult.of { () async throws(TripError) in
            try await candidateRepository.fetchCandidates(tripID: tripID, sort: .reaction)
        }
        async let schedule = TripResult.of { () async throws(TripError) in
            try await scheduleRepository.fetchSchedule(tripID: tripID)
        }
        let results = await (list, schedule)
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 실패 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        do {
            let loaded = try results.0.get()
            candidates = loaded.candidates.map { TripCandidate($0, group: nil) }
            // 일정은 제목 옆 날짜에만 쓴다. 읽기에 실패해도 장소는 넣을 수 있어야 하므로 날짜만 빼고 그린다(결정 Q21).
            let days = (try? results.1.get())?.days ?? []
            dateText = days.first { $0.day == day }.map { TripScheduleDay($0).dateText }
            state = .loaded
        } catch {
            state = .failed(error)
        }
    }

    /// 그날 일정에 아직 없는 후보만 고를 수 있다.
    public func isSelectable(_ candidate: TripCandidate) -> Bool {
        !TripCandidatePickerRule.isScheduled(candidate, onDay: day)
    }

    /// 체크를 켜고 끈다. 고를 수 없는 후보와 넣는 중의 탭은 무시한다.
    public func setSelected(_ isSelected: Bool, candidateID: PlaceCandidateID) {
        guard !isAdding, let candidate = candidates.first(where: { $0.id == candidateID }), isSelectable(candidate)
        else { return }
        if isSelected {
            selectedIDs.insert(candidateID)
        } else {
            selectedIDs.remove(candidateID)
        }
    }

    /// "n곳 추가". 고른 후보를 목록 순서대로 그날 맨 뒤에 넣는다. 성공하면 `onAdded` 를 부른다.
    public func add() async {
        guard !isAdding, !selectedIDs.isEmpty else { return }
        isAdding = true
        defer { isAdding = false }
        let ids = candidates.map(\.id).filter(selectedIDs.contains)
        do {
            _ = try await scheduleRepository.addScheduleItems(tripID: tripID, day: day, candidateIDs: ids)
        } catch {
            failure = error
            return
        }
        onAdded()
    }
}
