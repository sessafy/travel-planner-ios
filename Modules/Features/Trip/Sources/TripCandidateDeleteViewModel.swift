//
//  TripCandidateDeleteViewModel.swift
//  Trip
//

import Domain
import Observation

/// 후보 삭제 확인 시트의 상태와 동작(결정 C11).
///
/// 열 때 후보를 읽어 요약(포함 일정·받은 반응)을 보인다. 못 찾거나 못 읽으면 요약 값 없이 묻는다.
/// 지운 뒤 시트를 닫는 일은 생성할 때 받은 `onDeleted` 로 띄운 쪽(App)에 맡긴다. 상세는 변경 알림으로 다시 읽는다.
@MainActor
@Observable
public final class TripCandidateDeleteViewModel {
    /// - Parameter onDeleted: 후보를 지웠을 때.
    public init(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        candidateRepository: any CandidateRepository,
        onDeleted: @escaping () -> Void
    ) {
        self.tripID = tripID
        self.candidateID = candidateID
        self.candidateRepository = candidateRepository
        self.onDeleted = onDeleted
    }

    public let tripID: TripID
    public let candidateID: PlaceCandidateID
    /// 지울 후보. 읽기 전이거나 찾지 못했으면 `nil` 이다.
    public private(set) var candidate: TripCandidate?
    /// 지우는 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isDeleting = false
    /// 알림으로 보여 줄 삭제 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let candidateRepository: any CandidateRepository
    @ObservationIgnored private let onDeleted: () -> Void

    /// 화면이 나타날 때 후보를 읽는다.
    public func load() async {
        do {
            let list = try await candidateRepository.fetchCandidates(tripID: tripID, sort: .added)
            candidate = list.candidates.first { $0.id == candidateID }.map { TripCandidate($0, group: nil) }
        } catch {
            // 요약은 안내일 뿐이라 못 읽어도 요약 값 없이 물어 삭제는 할 수 있게 둔다.
            candidate = nil
        }
    }

    /// "삭제". 성공하면 `onDeleted` 를 부른다.
    public func delete() async {
        guard !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await candidateRepository.deleteCandidate(tripID: tripID, candidateID: candidateID)
        } catch {
            failure = error
            return
        }
        onDeleted()
    }
}
