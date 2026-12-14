//
//  TripReactionSession.swift
//  Trip
//

import Domain

/// 후보 카드에 차례로 반응하는 진행 상태(7.2·7.4, 계획 D6).
///
/// 화면이 `@State` 로 들고, 끝나면 같은 화면이 완료 모드로 바뀐다.
/// 반응은 후보 식별자로 기억하므로 처음으로 돌아가도 이미 남긴 반응이 남는다.
struct TripReactionSession: Equatable, Sendable {
    /// 후보에 이미 남긴 반응(`myReaction`)으로 시작한다. 후보가 없으면 처음부터 끝난 상태다.
    init(candidates: [TripCandidate]) {
        self.candidates = candidates
        index = 0
        reactions = candidates.reduce(into: [:]) { result, candidate in
            result[candidate.id] = candidate.myReaction
        }
        isFinished = candidates.isEmpty
    }

    let candidates: [TripCandidate]
    /// 후보 식별자별 내 반응.
    private(set) var reactions: [PlaceCandidateID: TripReaction]
    private(set) var isFinished: Bool
    private var index: Int

    /// 지금 보여 줄 후보. 끝났으면 `nil`.
    var current: TripCandidate? {
        guard !isFinished, candidates.indices.contains(index) else { return nil }
        return candidates[index]
    }

    /// 지금 후보에 이미 남긴 반응. 끝났거나 반응이 없으면 `nil`. 버튼의 선택 표시에 쓴다.
    var currentReaction: TripReaction? {
        current.flatMap { reactions[$0.id] }
    }

    /// 지금 몇 번째 후보인지. 1부터 센다. 끝났으면 전체 개수다.
    var position: Int {
        isFinished ? candidates.count : index + 1
    }

    var total: Int {
        candidates.count
    }

    /// 지금 후보에 반응을 남기고 다음으로 간다. 마지막 후보였으면 끝난다.
    mutating func react(_ reaction: TripReaction) {
        guard let current else { return }
        reactions[current.id] = reaction
        if index + 1 < candidates.count {
            index += 1
        } else {
            isFinished = true
        }
    }

    /// 첫 후보로 돌아간다. 남긴 반응은 그대로 둔다.
    mutating func restart() {
        index = 0
        isFinished = candidates.isEmpty
    }
}
