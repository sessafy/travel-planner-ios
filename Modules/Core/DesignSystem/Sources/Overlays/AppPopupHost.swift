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
        /// VoiceOver 닫기 제스처에 할 일. `nil` 이면 딤을 누른 것과 같다.
        var escape: (() -> Void)?
        let dismiss: () -> Void
    }

    /// 나중에 올린 팝업이 위다. 모두 겹쳐 그리고 맨 위 하나만 터치와 VoiceOver 를 받는다.
    ///
    /// 아래 팝업도 그려 두는 건 팝업 안에서 띄운 팝업(요청 실패 알럿 등) 때문이다. 아래 팝업이 화면에서 빠지면
    /// 그 안의 `appPopup` 이 사라진 것으로 보고 위 팝업을 내려 버린다.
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
            .overlay {
                ZStack {
                    ForEach(host.entries) { entry in
                        PopupHostLayer(entry: entry, isTop: entry.id == host.top?.id)
                            // 내릴 때는 층 전체가 흐려진다. 나타날 때의 카드 전환은 층 안의 `PopupOverlay` 가 맡는다.
                            .transition(.opacity)
                    }
                }
                .animation(.appSpring(), value: host.entries.map(\.id))
            }
            // overlay 뒤에 넣어야 이 층이 그리는 팝업 안에도 닿는다. 앞에 두면 팝업 안에서 띄운 팝업(요청 실패 알럿)이
            // 호스트를 못 찾아 카드 안에 갇혀 그려지거나, 바깥 호스트에 올라가 모달 아래로 숨는다.
            .environment(\.appPopupHost, host)
    }
}

/// 호스트에 올린 팝업 하나의 층(딤과 카드). 층마다 딤이 있어 위에 쌓인 팝업 뒤는 한 번 더 어두워진다.
private struct PopupHostLayer: View {
    let entry: AppPopupHost.Entry
    let isTop: Bool

    /// 층이 생기는 프레임에는 비워 두었다가 바로 채워, `PopupOverlay` 가 나타나는 전환을 그리게 한다.
    @State private var isShown = false

    var body: some View {
        PopupOverlay(
            presentationID: isShown ? AnyHashable([AnyHashable(entry.id), entry.presentationID]) : nil,
            dismissesOnBackgroundTap: entry.dismissesOnBackgroundTap,
            isActive: isTop,
            escape: entry.escape,
            dismiss: entry.dismiss
        ) {
            entry.content
        }
        .onAppear { isShown = true }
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
