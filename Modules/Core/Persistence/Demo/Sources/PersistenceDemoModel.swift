//
//  PersistenceDemoModel.swift
//  PersistenceDemo
//

import Observation
import Persistence

/// 실행 횟수를 읽고 쓰는 데모 화면 상태.
///
/// 실패는 삼키지 않고 `lastError` 에 남겨 화면에 보여 준다. 동작을 시작할 때 비우므로 화면의 에러는 마지막 동작의 것이다.
@MainActor
@Observable
final class PersistenceDemoModel {
    private(set) var launchCount = Keys.launchCount.defaultValue
    private(set) var lastError: PersistenceError?

    private let settings: any KeyValueStore

    init(settings: any KeyValueStore) {
        self.settings = settings
    }

    func incrementLaunchCount() {
        lastError = nil
        do {
            let next = try settings.value(for: Keys.launchCount) + 1
            try settings.setValue(next, for: Keys.launchCount)
            launchCount = next
        } catch {
            lastError = error
        }
    }

    /// 저장된 값을 지운 뒤 다시 읽어 기본값으로 돌아왔는지 보여 준다.
    func resetLaunchCount() {
        lastError = nil
        settings.removeValue(forKey: Keys.launchCount.name)
        do {
            launchCount = try settings.value(for: Keys.launchCount)
        } catch {
            lastError = error
        }
    }
}

private enum Keys {
    static let launchCount = SettingKey(name: "demo.launchCount", defaultValue: 0)
}
