//
//  AppPopup.swift
//  DesignSystem
//
//  화면 가운데 뜨는 팝업(탈퇴 계정 안내, 후보 삭제·확정 확인 등).
//

import SwiftUI

// MARK: - 카드

/// 팝업 카드 하나. 둥근 흰 카드에 내용을 담고, 화면 폭에서 좌우 여백을 뺀 폭을 쓴다.
///
/// 뒤 배경(딤)과 표시·닫기는 `appPopup(isPresented:)` / `appPopup(item:)` 가 맡는다.
/// 내용이 화면보다 길면 카드 안에서 스크롤된다. 확인류 내용은 `AppConfirmSheetLayout` 을 그대로 넣는다.
///
/// ```swift
/// AppPopup {
///     AppConfirmSheetLayout(title: "탈퇴 처리된 계정이에요", message: "…") {
///         Button("확인") {}.buttonStyle(.appMuted)
///         Button("고객센터 문의") {}.buttonStyle(.appPrimary(size: .sheet))
///     }
/// }
/// ```
public struct AppPopup<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    private let content: Content

    @Environment(\.theme) private var theme

    public var body: some View {
        // 다 들어가면 스크롤 없이 내용 높이에 맞추고, 넘치면 남은 높이 안에서 스크롤한다.
        ViewThatFits(in: .vertical) {
            card
            ScrollView {
                card
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(
            theme.colors.backgroundElevated,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.lg, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: theme.metrics.radius.lg, style: .continuous))
        .padding(.horizontal, PopupLayout.horizontalMargin)
        .padding(.vertical, PopupLayout.verticalMargin)
    }

    private var card: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(PopupLayout.contentPadding)
    }
}

/// `AppPopup` 은 제네릭이라 안에 static 저장 프로퍼티를 둘 수 없어 밖에 둔다.
private enum PopupLayout {
    /// Figma「디자인 최종」04_1.4: 카드 좌우 여백 20, 카드 안 여백 20.
    static let horizontalMargin: CGFloat = 20
    static let contentPadding: CGFloat = 20
    /// 카드가 길어져도 위아래에 딤이 보이게 남기는 최소 여백.
    static let verticalMargin: CGFloat = 24
    /// 나타날 때 카드가 이 비율에서 커진다.
    static let appearScale: CGFloat = 0.94
}

// MARK: - 표시

/// 딤 배경 위에 팝업 카드를 띄운다. 딤을 누르면(허용할 때) 닫는다.
private struct PopupModifier<Item, PopupContent: View>: ViewModifier {
    @Binding var item: Item?
    let dismissesOnBackgroundTap: Bool
    let popupContent: (Item) -> PopupContent

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay {
                ZStack {
                    if let item {
                        theme.colors.overlay
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture(perform: dismissFromBackground)
                            .accessibilityHidden(true)
                            .transition(.opacity)

                        AppPopup { popupContent(item) }
                            .accessibilityAddTraits(.isModal)
                            .accessibilityAction(.escape, dismissFromBackground)
                            .transition(cardTransition)
                    }
                }
                .animation(.appSpring(), value: item != nil)
            }
    }

    private var cardTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: PopupLayout.appearScale))
    }

    private func dismissFromBackground() {
        guard dismissesOnBackgroundTap else { return }
        item = nil
    }
}

public extension View {
    /// 화면 가운데 팝업을 띄운다. 뒤는 `overlay` 색으로 어둡게 덮는다.
    ///
    /// 화면 전체를 덮어야 하므로 화면(또는 앱) 루트에 붙인다. 시트 안에서 띄우면 그 시트 안만 덮는다.
    ///
    /// ```swift
    /// content.appPopup(isPresented: $isShowing) {
    ///     AppConfirmSheetLayout(title: "삭제할까요?") { … }
    /// }
    /// ```
    ///
    /// - Parameter dismissesOnBackgroundTap: 딤을 누르거나 VoiceOver 닫기 제스처로 닫을지.
    ///   버튼으로만 닫아야 하는 확인이면 `false`.
    func appPopup(
        isPresented: Binding<Bool>,
        dismissesOnBackgroundTap: Bool = true,
        @ViewBuilder content: @escaping () -> some View
    ) -> some View {
        modifier(PopupModifier(
            item: Binding(
                get: { isPresented.wrappedValue ? true : nil },
                set: { isPresented.wrappedValue = $0 ?? false }
            ),
            dismissesOnBackgroundTap: dismissesOnBackgroundTap,
            popupContent: { _ in content() }
        ))
    }

    /// 항목 기반 버전. 표시할 데이터와 표시 여부를 하나로 묶는다. `nil` 이 되면 닫힌다.
    func appPopup<Item>(
        item: Binding<Item?>,
        dismissesOnBackgroundTap: Bool = true,
        @ViewBuilder content: @escaping (Item) -> some View
    ) -> some View {
        modifier(PopupModifier(
            item: item,
            dismissesOnBackgroundTap: dismissesOnBackgroundTap,
            popupContent: content
        ))
    }
}
