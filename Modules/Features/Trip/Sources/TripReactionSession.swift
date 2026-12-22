//
//  TripReactionSession.swift
//  Trip
//

import Domain

/// 후보 카드에 차례로 반응하는 진행 상태(7.2·7.4, 계획 D6).
///
/// 처음에는 아직 반응하지 않은 후보만 보인다. "반응 수정하기"(`restart()`)부터는 모든 후보를 보인다.
/// 반응은 후보 식별자로 기억하므로 처음으로 돌아가도 이미 남긴 반응이 남는다.
struct TripReactionSession: Equatable, Sendable {
    /// 후보에 이미 남긴 반응(`myReaction`)으로 시작한다. 반응할 후보가 없으면 처음부터 끝난 상태다.
    init(candidates: [TripCandidate]) {
        self.candidates = candidates
        queue = candidates.filter { $0.myReaction == nil }
        index = 0
        reactions = candidates.reduce(into: [:]) { result, candidate in
            result[candidate.id] = candidate.myReaction
        }
    }

    private(set) var candidates: [TripCandidate]
    /// 후보 식별자별 내 반응.
    private(set) var reactions: [PlaceCandidateID: TripReaction]
    /// 이번에 차례로 보일 후보.
    private var queue: [TripCandidate]
    /// `queue` 에서 지금 보이는 위치. 끝났으면 `queue.count` 다.
    private var index: Int

    var isFinished: Bool {
        index >= queue.count
    }

    /// 모든 후보에 반응을 남겼는지. 카드를 끝까지 넘겼는지(`isFinished`)와 달리 다시 처음부터 볼 때도 `true` 다.
    var hasReactedToAll: Bool {
        candidates.allSatisfy { reactions[$0.id] != nil }
    }

    /// 지금 보여 줄 후보. 끝났으면 `nil`.
    var current: TripCandidate? {
        isFinished ? nil : queue[index]
    }

    /// 지금 후보에 이미 남긴 반응. 끝났거나 반응이 없으면 `nil`. 버튼의 선택 표시에 쓴다.
    var currentReaction: TripReaction? {
        current.flatMap { reactions[$0.id] }
    }

    /// 지금 몇 번째 후보인지. 1부터 센다. 끝났으면 전체 개수다.
    var position: Int {
        min(index + 1, queue.count)
    }

    /// 이번에 보일 후보 수.
    var total: Int {
        queue.count
    }

    /// 지금 후보에 반응을 남기고 다음으로 간다. 마지막 후보였으면 끝난다.
    mutating func react(_ reaction: TripReaction) {
        guard let current else { return }
        reactions[current.id] = reaction
        index += 1
    }

    /// 저장에 실패한 후보의 반응을 되돌린다. 이미 지나간 카드면 맨 뒤로 옮겨 다시 보인다.
    /// 끝난 뒤였으면 그 카드로 돌아간다.
    mutating func restore(_ candidateID: PlaceCandidateID, to reaction: TripReaction?) {
        reactions[candidateID] = reaction
        guard let passed = queue.firstIndex(where: { $0.id == candidateID }), passed < index else { return }
        queue.append(queue.remove(at: passed))
        index -= 1
    }

    /// 그사이 지워진 후보를 뺀다. 지금 보이는 카드였으면 다음 카드가 보인다.
    mutating func remove(_ candidateID: PlaceCandidateID) {
        candidates.removeAll { $0.id == candidateID }
        reactions[candidateID] = nil
        guard let removed = queue.firstIndex(where: { $0.id == candidateID }) else { return }
        queue.remove(at: removed)
        if removed < index {
            index -= 1
        }
    }

    /// 모든 후보를 처음부터 다시 보인다. 남긴 반응은 그대로 둔다.
    mutating func restart() {
        queue = candidates
        index = 0
    }
}
