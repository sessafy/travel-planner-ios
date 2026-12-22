//
//  TripDetailChangeQueue.swift
//  Trip
//

/// 겹쳐 온 변경 알림을 모은다. 읽는 동안 온 알림은 그 읽기가 끝난 뒤 한 번에 처리한다.
@MainActor
final class TripDetailChangeQueue {
    private var parts: TripDetailPart = []
    private var isDraining = false

    /// 다시 읽을 부분을 더한다.
    /// - Returns: 처리하는 쪽이 없어 새로 시작해야 하면 `true`.
    func add(_ stale: TripDetailPart) -> Bool {
        parts.formUnion(stale)
        guard !isDraining else { return false }
        isDraining = true
        return true
    }

    /// 모인 부분이 없을 때까지 `reload` 를 부른다. 취소되면 멈춘다.
    func drain(_ reload: (TripDetailPart) async -> Void) async {
        defer { isDraining = false }
        while !parts.isEmpty, !Task.isCancelled {
            let stale = parts
            parts = []
            await reload(stale)
        }
    }
}
