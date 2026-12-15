//
//  AppPopupHostTests.swift
//  DesignSystemTests
//

@testable import DesignSystem
import Foundation
import SwiftUI
import Testing

/// 루트 팝업 층이 띄운 팝업을 쌓고 바꾸고 내리는 규칙.
@MainActor
@Suite("AppPopupHost")
struct AppPopupHostTests {
    @Test
    func show_같은id_교체되어개수유지() {
        let host = AppPopupHost()
        let id = UUID()

        host.show(entry(id: id, presenting: "삭제"))
        host.show(entry(id: id, presenting: "나가기"))

        #expect(host.entries.count == 1)
        #expect(host.top?.presentationID == AnyHashable("나가기"))
    }

    @Test
    func show_다른id_뒤에쌓이고top은마지막() {
        let host = AppPopupHost()
        let first = UUID()
        let second = UUID()

        host.show(entry(id: first, presenting: "확정"))
        host.show(entry(id: second, presenting: "초대"))

        #expect(host.entries.map(\.id) == [first, second])
        #expect(host.top?.id == second)
    }

    @Test
    func remove_해당id만제거() {
        let host = AppPopupHost()
        let kept = UUID()
        let removed = UUID()
        host.show(entry(id: kept, presenting: "확정"))
        host.show(entry(id: removed, presenting: "초대"))

        host.remove(id: removed)

        #expect(host.entries.map(\.id) == [kept])
    }

    private func entry(id: UUID, presenting presentationID: String) -> AppPopupHost.Entry {
        AppPopupHost.Entry(
            id: id,
            presentationID: AnyHashable(presentationID),
            content: AnyView(EmptyView()),
            dismissesOnBackgroundTap: true,
            dismiss: {}
        )
    }
}
