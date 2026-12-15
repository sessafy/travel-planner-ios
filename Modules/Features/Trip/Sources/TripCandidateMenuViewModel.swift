//
//  TripCandidateMenuViewModel.swift
//  Trip
//

import Domain
import Observation

/// 후보 행 "…" 팝업(디자인 최종 3.4)의 값. 제목에 쓸 장소명만 읽는다.
///
/// 라우트에는 식별자만 실으므로(`TripRoute`) 이름은 열 때 후보 목록에서 찾는다.
/// 못 읽거나 못 찾으면 이름 없이 묻는다. 수정·삭제는 각자 팝업이 다시 읽으므로 막지 않는다.
@MainActor
@Observable
public final class TripCandidateMenuViewModel {
    public init(tripID: TripID, candidateID: PlaceCandidateID, candidateRepository: any CandidateRepository) {
        self.tripID = tripID
        self.candidateID = candidateID
        self.candidateRepository = candidateRepository
    }

    public let tripID: TripID
    public let candidateID: PlaceCandidateID
    /// 장소명. 읽기 전이거나 찾지 못했으면 `nil` 이다.
    public private(set) var name: String?

    @ObservationIgnored private let candidateRepository: any CandidateRepository

    /// 팝업 제목. 이름을 모르면 "이 여행지".
    public var title: String {
        name ?? String(localized: "이 여행지", bundle: .module)
    }

    public func load() async {
        do {
            let list = try await candidateRepository.fetchCandidates(tripID: tripID, sort: .added)
            // 화면이 사라져 취소됐으면 결과를 버린다.
            guard !Task.isCancelled else { return }
            name = list.candidates.first { $0.id == candidateID }?.name
        } catch {
            // 제목은 안내일 뿐이라 못 읽어도 수정·삭제로 넘어갈 수 있게 둔다.
            name = nil
        }
    }
}
