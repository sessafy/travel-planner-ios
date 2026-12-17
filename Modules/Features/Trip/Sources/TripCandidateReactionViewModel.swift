//
//  TripCandidateReactionViewModel.swift
//  Trip
//

import Domain
import Observation

/// 동행자가 후보 카드에 차례로 반응하는 화면의 상태와 동작(결정 C10).
///
/// 열 때 여행 이름과 후보(추가한 순)를 읽어 `TripReactionSession` 을 만든다. 후보가 없으면 바로 완료 모드다.
/// 카드 반응은 저장이 성공한 뒤에만 넘긴다(`save(_:)` 뒤 화면이 `advance(_:)`). 실패하면 카드에 머물고 알림을 띄운다.
/// 완료 모드의 멤버 응답 인원은 `loadStatus()` 로 서버 반응 현황에서 읽는다.
@MainActor
@Observable
public final class TripCandidateReactionViewModel {
    public init(tripID: TripID, tripRepository: any TripRepository, candidateRepository: any CandidateRepository) {
        self.tripID = tripID
        self.tripRepository = tripRepository
        self.candidateRepository = candidateRepository
    }

    public let tripID: TripID
    public private(set) var state: TripCandidateReactionLoadState = .loading
    /// 카드 상단에 보일 여행 이름. 읽기 전에는 비어 있다.
    public private(set) var title = ""
    /// 알림으로 보여 줄 반응 저장 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?
    private(set) var session = TripReactionSession(candidates: [])
    /// 완료 모드의 서버 반응 현황. 읽기 전이거나 못 읽었으면 `nil` 이다.
    private(set) var status: ReactionStatus?

    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let candidateRepository: any CandidateRepository

    var tally: TripReactionTally {
        TripReactionTally(reactions: session.reactions, status: status)
    }

    /// 화면이 나타날 때 부른다. 이미 읽었으면(장소 제안에서 돌아옴) 진행을 둔다.
    public func load() async {
        if state == .loaded {
            return
        }
        state = .loading
        let tripID = tripID
        let tripRepository = tripRepository
        let candidateRepository = candidateRepository
        do {
            async let detail = tripRepository.fetchTrip(id: tripID)
            async let list = candidateRepository.fetchCandidates(tripID: tripID, sort: .added)
            let (trip, candidates) = try await (detail, list)
            title = trip.title
            session = TripReactionSession(candidates: candidates.candidates.map { TripCandidate($0, group: nil) })
            state = .loaded
        } catch {
            // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 와 실패 화면을 그리면 안 된다.
            guard !Task.isCancelled else { return }
            state = .failed(error as? TripError ?? .unavailable)
        }
    }

    /// 지금 카드에 반응을 저장한다. 성공하면 `true` 이고 화면이 `advance(_:)` 로 넘긴다. 실패하면 알림을 띄운다.
    func save(_ reaction: TripReaction) async -> Bool {
        guard let current = session.current else { return false }
        do {
            _ = try await candidateRepository.setReaction(
                tripID: tripID,
                candidateID: current.id,
                reaction.placeReaction
            )
            return true
        } catch {
            failure = error
            return false
        }
    }

    /// 저장한 반응을 남기고 다음 카드로 간다. 화면이 애니메이션 안에서 부른다.
    func advance(_ reaction: TripReaction) {
        session.react(reaction)
    }

    /// "반응 수정하기". 첫 카드로 돌아간다. 남긴 반응은 그대로 둔다.
    func restart() {
        session.restart()
    }

    /// 완료 모드가 나타날 때 멤버 응답 인원을 읽는다. 못 읽으면 응답 칸을 비운 채 둔다.
    func loadStatus() async {
        do {
            status = try await candidateRepository.fetchReactionStatus(tripID: tripID)
        } catch {
            // 통계의 한 칸이라 실패를 알리지 않는다. 나머지 숫자와 닫기·제안은 그대로 쓸 수 있다.
            status = nil
        }
    }
}
