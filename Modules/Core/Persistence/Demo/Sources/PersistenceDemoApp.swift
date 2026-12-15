//
//  PersistenceDemoApp.swift
//  PersistenceDemo
//
//  실제 디스크(`UserDefaults`)에 쓴 값이 재실행 뒤에도 남는지 보는 데모 앱.
//

import Persistence
import SwiftUI

@main
struct PersistenceDemoApp: App {
    @State private var model = Self.makeModel()

    var body: some Scene {
        WindowGroup {
            PersistenceDemoView(model: model)
        }
    }

    /// 모델을 조립한다. 실행 횟수는 여기서 한 번만 올린다.
    private static func makeModel() -> PersistenceDemoModel {
        let model = PersistenceDemoModel(settings: UserDefaultsKeyValueStore())
        model.incrementLaunchCount()
        return model
    }
}
