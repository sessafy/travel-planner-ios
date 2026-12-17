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
/// 내용이 화면보다 길면 카드 안에서 스크롤된다. 확인류 내용은 `AppConfirmPopupLayout` 을 그대로 넣는다.
///
/// ```swift
/// AppPopup {
///     AppConfirmPopupLayout(title: "탈퇴 처리된 계정이에요", message: "…") {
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
    @Environment(\.popupScrollsOverflow) private var scrollsOverflow
    /// 카드 내용의 높이. 재기 전에는 0 이라 첫 프레임은 비어 보인다(나타나는 전환 중이라 보이지 않는다).
    @State private var contentHeight: CGFloat = 0

    public var body: some View {
        Group {
            // 내용은 늘 같은 자리(ScrollView 안)에 둔다. 들어가는지에 따라 갈래를 바꾸면 키보드가 올라와
            // 높이가 줄 때 입력 칸이 새로 만들어져 포커스를 잃는다. 높이는 내용에 맞추고 넘치면 스크롤한다.
            if scrollsOverflow {
                ScrollView {
                    card
                        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height in
                            // 높이를 맞추는 건 전환이 아니다. 나타나는 애니메이션에 섞여 카드가 자라 보이지 않게 한다.
                            var transaction = Transaction()
                            transaction.disablesAnimations = true
                            withTransaction(transaction) { contentHeight = height }
                        }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: contentHeight)
            } else {
                card
            }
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

extension EnvironmentValues {
    /// 팝업 카드를 스크롤 뷰에 담을지. 스냅샷 테스트만 끈다.
    /// `ImageRenderer` 는 `ScrollView` 안을 그리지 못해, 켜 두면 빈 카드만 찍힌다. 앱에서는 늘 켜 둔다.
    @Entry var popupScrollsOverflow = true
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
    /// 팝업 카드의 접근성 식별자. UI 테스트(`TravelPlannerSessionUITests`)가 같은 값을 쓴다.
    static let cardIdentifier = "AppPopupCard"
}

// MARK: - 닫기 잠금

/// 팝업 내용이 딤 닫기를 막는지. 여럿이 올리면 하나라도 막으면 막는다.
private struct PopupDismissDisabledKey: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

public extension View {
    /// 팝업이 딤을 누르거나 VoiceOver 닫기 제스처로 닫히지 않게 한다. 시트의 `interactiveDismissDisabled` 에 해당한다.
    ///
    /// 요청이 오가는 동안 켠다. 그 사이 닫히면 결과(완료 화면 열기, 실패 안내)를 보일 곳이 사라진다.
    /// 버튼으로 닫는 건 막지 않는다.
    ///
    /// ```swift
    /// AppConfirmPopupLayout(title: "확정할까요?") { … }
    ///     .popupDismissDisabled(viewModel.isConfirming)
    /// ```
    func popupDismissDisabled(_ isDisabled: Bool = true) -> some View {
        preference(key: PopupDismissDisabledKey.self, value: isDisabled)
    }
}

// MARK: - 딤과 카드

/// 딤 배경 위에 팝업 카드를 띄운다. 딤을 누르면(허용하고 잠기지 않았을 때) 닫는다.
///
/// 화면에 붙인 팝업(호스트가 없을 때)과 `AppPopupHost` 가 같이 쓴다.
struct PopupOverlay<Card: View>: View {
    /// 띄운 팝업을 가리킨다. `nil` 이면 아무것도 그리지 않는다. 바뀌면 다른 팝업으로 보고 잠금을 푼다.
    let presentationID: AnyHashable?
    let dismissesOnBackgroundTap: Bool
    /// 맨 위 팝업인지. 위에 다른 팝업(팝업 안에서 띄운 알럿 등)이 쌓이면 `false` 가 되어,
    /// 그려지고 살아 있지만 VoiceOver 와 터치에서 빠진다.
    var isActive = true
    /// VoiceOver 닫기 제스처(두 손가락 Z)에 할 일. `nil` 이면 딤을 누른 것과 같다.
    /// 버튼으로만 닫는 알럿도 이 제스처로는 닫히게, 취소에 해당하는 버튼 동작을 넣는다.
    var escape: (() -> Void)?
    let dismiss: () -> Void
    @ViewBuilder let card: () -> Card

    @State private var isLocked = false
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if presentationID != nil {
                theme.colors.overlay
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture(perform: dismissFromBackground)
                    .accessibilityHidden(true)
                    .transition(.opacity)

                AppPopup { card() }
                    // UI 테스트가 팝업 안의 버튼을 뒤 화면의 같은 이름 버튼과 가려 찾는다.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(PopupLayout.cardIdentifier)
                    .id(presentationID)
                    .onPreferenceChange(PopupDismissDisabledKey.self) { isLocked = $0 }
                    .accessibilityAddTraits(.isModal)
                    .accessibilityAction(.escape, performEscape)
                    .transition(cardTransition)
            }
        }
        .allowsHitTesting(isActive)
        .accessibilityHidden(!isActive)
        .animation(.appSpring(), value: presentationID)
        .onChange(of: presentationID) { isLocked = false }
    }

    private var cardTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: PopupLayout.appearScale))
    }

    private func dismissFromBackground() {
        guard dismissesOnBackgroundTap, !isLocked else { return }
        dismiss()
    }

    private func performEscape() {
        guard let escape else {
            dismissFromBackground()
            return
        }
        guard !isLocked else { return }
        escape()
    }
}

// MARK: - 표시

/// 팝업 하나를 띄운다. 위에 `AppPopupHost` 가 있으면 그 층(화면 전체)에 맡기고, 없으면 이 화면 위에 덮는다.
/// 알럿 모디파이어(`AppDialog.swift`)도 이걸로 띄운다.
struct PopupModifier<Item, PopupContent: View>: ViewModifier {
    @Binding var item: Item?
    /// 띄운 항목을 가리킨다. 바뀌면 다른 팝업이다.
    let key: (Item) -> AnyHashable
    let dismissesOnBackgroundTap: Bool
    let popupContent: (Item) -> PopupContent
    /// VoiceOver 닫기 제스처에 할 일(`PopupOverlay.escape`). `nil` 이면 딤을 누른 것과 같다.
    var escape: (() -> Void)?

    @Environment(\.appPopupHost) private var host
    /// 호스트에 올린 이 팝업의 자리.
    @State private var entryID = UUID()

    func body(content: Content) -> some View {
        if let host {
            content
                .onChange(of: presentationID, initial: true) { register(in: host) }
                // 띄운 채로 화면이 사라지면(뒤로 가기, 탭 이동, 모달 닫힘) 팝업도 내린다. 화면 쪽 상태도 함께 비워야
                // 돌아왔을 때 다시 띄울 수 있다. 남겨 두면 같은 값을 다시 써도 `onChange` 가 불리지 않는다.
                .onDisappear {
                    host.remove(id: entryID)
                    // 떠 있을 때만 비운다. 직접 만든 바인딩의 setter 를 화면이 사라질 때마다 부르지 않는다.
                    if item != nil {
                        item = nil
                    }
                }
        } else {
            content
                .overlay {
                    PopupOverlay(
                        presentationID: presentationID,
                        dismissesOnBackgroundTap: dismissesOnBackgroundTap,
                        escape: escape,
                        dismiss: { item = nil }
                    ) {
                        if let item {
                            popupContent(item)
                        }
                    }
                }
        }
    }

    private var presentationID: AnyHashable? {
        item.map(key)
    }

    private func register(in host: AppPopupHost) {
        guard let item, let presentationID else {
            host.remove(id: entryID)
            return
        }
        let binding = $item
        host.show(AppPopupHost.Entry(
            id: entryID,
            presentationID: presentationID,
            content: AnyView(popupContent(item)),
            dismissesOnBackgroundTap: dismissesOnBackgroundTap,
            escape: escape,
            dismiss: { binding.wrappedValue = nil }
        ))
    }
}

public extension View {
    /// 화면 가운데 팝업을 띄운다. 뒤는 `overlay` 색으로 어둡게 덮는다.
    ///
    /// 앱 루트(그리고 시트·전체 화면 모달의 루트)에 `appPopupHost()` 를 붙여 두면, push 된 화면에서 띄워도
    /// 내비게이션 바와 탭 바까지 덮는다. 호스트가 없으면(프리뷰 등) 붙인 뷰 위만 덮는다.
    /// 호스트에 맡긴 내용은 띄우는 순간의 모습이라, 바뀌는 값은 내용 뷰가 스스로 관찰해야 한다.
    ///
    /// ```swift
    /// content.appPopup(isPresented: $isShowing) {
    ///     AppConfirmPopupLayout(title: "삭제할까요?") { … }
    /// }
    /// ```
    ///
    /// - Parameter dismissesOnBackgroundTap: 딤을 누르거나 VoiceOver 닫기 제스처로 닫을지.
    ///   버튼으로만 닫아야 하는 확인이면 `false`. 요청 중에만 막으려면 내용에 `popupDismissDisabled(_:)` 를 붙인다.
    ///   호스트에 맡긴 팝업은 띄우는 순간의 값을 쓰므로, 띄운 뒤 바꿔도 반영되지 않는다.
    ///
    /// 팝업이 떠 있는 채로 이 화면이 사라지면(뒤로 가기, 탭 이동, 모달 닫힘) 팝업을 내리고 바인딩에 `nil`(`false`)을 쓴다.
    /// 떠 있지 않으면 쓰지 않는다.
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
            key: { AnyHashable($0) },
            dismissesOnBackgroundTap: dismissesOnBackgroundTap,
            popupContent: { _ in content() }
        ))
    }

    /// 항목 기반 버전. 표시할 데이터와 표시 여부를 하나로 묶는다. `nil` 이 되면 닫히고, 다른 항목으로 바뀌면 바꿔 띄운다.
    /// `dismissesOnBackgroundTap` 과 내용은 `appPopup(isPresented:)` 처럼 띄우는 순간의 값을 쓴다.
    func appPopup<Item: Identifiable>(
        item: Binding<Item?>,
        dismissesOnBackgroundTap: Bool = true,
        @ViewBuilder content: @escaping (Item) -> some View
    ) -> some View {
        modifier(PopupModifier(
            item: item,
            key: { AnyHashable($0.id) },
            dismissesOnBackgroundTap: dismissesOnBackgroundTap,
            popupContent: content
        ))
    }
}
