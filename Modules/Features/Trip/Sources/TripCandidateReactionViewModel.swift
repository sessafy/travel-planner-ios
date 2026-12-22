//
//  TripCandidateReactionViewModel.swift
//  Trip
//

import Domain
import Observation

/// 동행자가 후보 카드에 차례로 반응하는 화면의 상태와 동작(결정 C10).
///
/// 열 때 여행 이름과 후보(추가한 순)를 읽어 `TripReactionSession` 을 만든다. 후보가 없으면 바로 완료 모드다.
/// 카드 반응은 먼저 남기고 넘긴 뒤 저장한다(`react(_:)`). 실패하면 반응을 되돌려 그 카드를 다시 보이고 알림을 띄운다.
/// 다시 해도 안 되는 실패는 다르다. 지워진 후보는 카드에서 빼고, 확정된 여행이면 알림 뒤에 화면을 끝낸다(`isTripConfirmed`).
/// 완료 모드의 멤버 응답 인원은 `loadStatus()` 로 서버 반응 현황에서 읽는다.
@MainActor
@Observable
public final class TripCandidateReactionViewModel {
    public init(tripID: TripID, tripRepository: any TripRepository, candidateRepository: any CandidateRepository) {
        self.tripID = tripID
        self.tripRepository = tripRepository
        self.candidateRepository = candidateRepository
    }

    /// 여행 상세가 이미 읽은 값으로 시작한다. 다시 읽지 않고 바로 카드를 보인다.
    init(
        tripID: TripID,
        title: String,
        candidates: [TripCandidate],
        tripRepository: any TripRepository,
        candidateRepository: any CandidateRepository
    ) {
        self.tripID = tripID
        self.title = title
        self.tripRepository = tripRepository
        self.candidateRepository = candidateRepository
        start(with: candidates)
    }

    public let tripID: TripID
    public private(set) var state: TripCandidateReactionLoadState = .loading
    /// 카드 상단에 보일 여행 이름. 읽기 전에는 비어 있다.
    public private(set) var title = ""
    /// 알림으로 보여 줄 반응 저장 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?
    /// 닫기를 눌러 저장이 끝나기를 기다리는 중이다. 그동안에는 반응을 받지 않는다.
    private(set) var isClosing = false
    /// 반응하는 동안 여행이 확정됐다. 더 반응할 수 없어 알림을 닫으면 화면을 끝낸다.
    private(set) var isTripConfirmed = false
    private(set) var session = TripReactionSession(candidates: [])
    /// 완료 모드의 서버 반응 현황. 읽기 전이거나 못 읽었으면 `nil` 이다.
    private(set) var status: ReactionStatus?

    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let candidateRepository: any CandidateRepository
    /// 서버에 저장된 내 반응. 저장이 실패하면 이 값으로 되돌린다.
    @ObservationIgnored private var savedReactions: [PlaceCandidateID: TripReaction] = [:]
    /// 후보별로 가장 나중에 시작한 저장. 끝나면 빠진다.
    @ObservationIgnored private var saves: [PlaceCandidateID: Save] = [:]
    @ObservationIgnored private var lastSaveNumber = 0
    @ObservationIgnored private var failedSaveCount = 0

    /// 닫은 뒤 여행 상세를 보여도 되는지. 반응할 후보가 남았으면 `false` 다.
    var canShowTrip: Bool {
        isTripConfirmed || session.hasReactedToAll
    }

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
            start(with: candidates.candidates.map { TripCandidate($0, group: nil) })
        } catch {
            // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 와 실패 화면을 그리면 안 된다.
            guard !Task.isCancelled else { return }
            state = .failed(error as? TripError ?? .unavailable)
        }
    }

    private func start(with candidates: [TripCandidate]) {
        session = TripReactionSession(candidates: candidates)
        savedReactions = session.reactions
        state = .loaded
    }

    /// 지금 카드에 반응을 남기고 곧바로 다음 카드로 넘긴다. 저장은 화면 수명과 분리된 Task 에서 한다.
    /// 화면이 애니메이션 안에서 부른다. 돌려주는 Task 는 테스트가 저장 끝을 기다리는 데 쓴다.
    @discardableResult
    func react(_ reaction: TripReaction) -> Task<Void, Never>? {
        guard !isClosing, let candidateID = session.current?.id else { return nil }
        session.react(reaction)
        lastSaveNumber += 1
        let number = lastSaveNumber
        // 같은 후보를 다시 바꾸면 앞 저장이 끝난 뒤에 보낸다. 순서가 뒤집히면 옛 반응이 서버에 남는다.
        let previous = saves[candidateID]?.task
        let task = Task {
            await previous?.value
            await save(reaction, candidateID: candidateID, number: number)
        }
        saves[candidateID] = Save(number: number, task: task)
        return task
    }

    /// 실패해도 같은 후보에 더 나중 반응이 있으면 되돌리지 않는다. 그 저장이 결과를 정한다.
    private func save(_ reaction: TripReaction, candidateID: PlaceCandidateID, number: Int) async {
        do {
            _ = try await candidateRepository.setReaction(
                tripID: tripID,
                candidateID: candidateID,
                reaction.placeReaction
            )
            savedReactions[candidateID] = reaction
        } catch .candidateNotFound {
            // 계획자가 지운 후보다. 다시 물어도 저장할 수 없어 알리지 않고 뺀다.
            savedReactions[candidateID] = nil
            session.remove(candidateID)
        } catch {
            if saves[candidateID]?.number == number {
                session.restore(candidateID, to: savedReactions[candidateID])
                if error == .alreadyConfirmed {
                    isTripConfirmed = true
                }
                failedSaveCount += 1
                failure = error
            }
        }
        if saves[candidateID]?.number == number {
            saves[candidateID] = nil
        }
    }

    /// 닫기 전에 부른다. 저장 중인 반응이 있으면 끝날 때까지 기다린다.
    ///
    /// - Returns: 닫아도 되면 `true`. 이미 기다리는 중이거나, 기다리는 동안 저장이 실패해 알림을 띄웠으면 `false` 다.
    func prepareToClose() async -> Bool {
        guard !isClosing else { return false }
        guard !saves.isEmpty else { return true }
        isClosing = true
        defer { isClosing = false }
        let failedBefore = failedSaveCount
        await waitForSaves()
        return failedSaveCount == failedBefore
    }

    /// 진행 중인 저장이 모두 끝날 때까지 기다린다.
    private func waitForSaves() async {
        while let save = saves.values.first {
            await save.task.value
        }
    }

    /// "반응 수정하기". 모든 후보를 첫 카드부터 다시 보인다. 남긴 반응은 그대로 둔다.
    func restart() {
        session.restart()
    }

    /// 완료 모드가 나타날 때 멤버 응답 인원을 읽는다. 못 읽으면 응답 칸을 비운 채 둔다.
    /// 방금 남긴 반응이 인원에 들어가도록 저장이 끝난 뒤에 읽는다.
    func loadStatus() async {
        await waitForSaves()
        // 기다리는 동안 저장이 실패해 카드로 돌아갔거나 화면이 닫혔다.
        guard !Task.isCancelled else { return }
        do {
            status = try await candidateRepository.fetchReactionStatus(tripID: tripID)
        } catch {
            // 통계의 한 칸이라 실패를 알리지 않는다. 나머지 숫자와 닫기·제안은 그대로 쓸 수 있다.
            status = nil
        }
    }

    private struct Save {
        let number: Int
        let task: Task<Void, Never>
    }
}
