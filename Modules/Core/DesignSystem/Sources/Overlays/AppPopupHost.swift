//
//  AppPopupHost.swift
//  DesignSystem
//
//  안쪽 화면이 띄운 팝업을 화면 전체 위에 그리는 층.
//

import SwiftUI

/// 안쪽 화면이 `appPopup` 으로 띄운 팝업을 받아 루트에서 그린다.
///
/// push 된 화면에 팝업을 붙이면 딤이 내비게이션 바를 덮지 못해, 팝업이 떠 있는 동안 뒤로 가기를 누를 수 있다.
/// 루트에 이 층을 두면 어디서 띄우든 화면 전체를 덮는다. 직접 만들지 않고 `appPopupHost()` 로 붙인다.
@MainActor
@Observable
final class AppPopupHost {
    struct Entry: Identifiable {
        /// 띄운 쪽(`appPopup`)의 자리. 같은 자리에서 다시 올리면 바꿔 띄운다.
        let id: UUID
        /// 띄운 항목. 바뀌면 다른 팝업으로 보고 전환한다.
        let presentationID: AnyHashable
        let content: AnyView
        let dismissesOnBackgroundTap: Bool
        let dismiss: () -> Void
    }

    /// 나중에 올린 팝업이 위다. 맨 위 하나만 그린다.
    private(set) var entries: [Entry] = []

    var top: Entry? {
        entries.last
    }

    func show(_ entry: Entry) {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
    }

    func remove(id: UUID) {
        entries.removeAll { $0.id == id }
    }
}

extension EnvironmentValues {
    @Entry var appPopupHost: AppPopupHost?
}

private struct PopupHostModifier: ViewModifier {
    @State private var host = AppPopupHost()

    func body(content: Content) -> some View {
        content
            .environment(\.appPopupHost, host)
            .overlay {
                PopupOverlay(
                    presentationID: host.top.map { AnyHashable([AnyHashable($0.id), $0.presentationID]) },
                    dismissesOnBackgroundTap: host.top?.dismissesOnBackgroundTap ?? true,
                    dismiss: { host.top?.dismiss() }
                ) {
                    host.top?.content
                }
            }
    }
}

public extension View {
    /// 안쪽 화면이 띄운 `appPopup` 을 이 뷰 전체 위에 그린다.
    ///
    /// 앱 루트에 붙이고, 시트·전체 화면 모달은 그 위에 따로 뜨므로 모달의 루트에도 붙인다.
    /// 붙이지 않은 모달 안에서 띄운 팝업은 모달 아래 루트 층에 그려져 보이지 않는다.
    func appPopupHost() -> some View {
        modifier(PopupHostModifier())
    }
}
