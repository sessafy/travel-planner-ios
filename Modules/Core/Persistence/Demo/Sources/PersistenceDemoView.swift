//
//  PersistenceDemoView.swift
//  PersistenceDemo
//

import Persistence
import SwiftUI

/// 실행 횟수와 마지막 에러를 보여 주고 조작하는 화면.
struct PersistenceDemoView: View {
    let model: PersistenceDemoModel

    var body: some View {
        NavigationStack {
            Form {
                Section("실행 횟수 (UserDefaults)") {
                    LabeledContent("launchCount", value: "\(model.launchCount)")
                    Button("실행 횟수 초기화", role: .destructive) {
                        model.resetLaunchCount()
                    }
                }
                Section("마지막 에러") {
                    Text(model.lastError.map { String(describing: $0) } ?? "없음")
                }
            }
            .navigationTitle("Persistence")
        }
    }
}
