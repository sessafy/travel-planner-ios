//
//  AppDialog.swift
//  DesignSystem
//

import SwiftUI

// MARK: - 모델

/// 확인 다이얼로그 구성.
///
/// 문구 구성과 버튼 순서를 한 타입으로 묶어 앱 전체의 어조를 통일한다.
/// `appDialog(_:)` 가 시스템 alert 대신 앱 팝업으로 그린다.
public struct AppDialog: Identifiable {
    public let id = UUID()
    public var title: String
    public var message: String?
    public var confirmTitle: String
    public var cancelTitle: String
    /// 되돌릴 수 없는 작업이면 확인 버튼을 빨간색으로 표시한다.
    public var isDestructive: Bool
    public var onConfirm: () -> Void

    /// 프리셋(`.delete`, `.discardChanges`)으로 부족할 때 직접 구성한다.
    ///
    /// - Parameters:
    ///   - confirmTitle: `nil` 이면 "확인".
    ///   - cancelTitle: `nil` 이면 "취소".
    public init(
        title: String,
        message: String? = nil,
        confirmTitle: String? = nil,
        cancelTitle: String? = nil,
        isDestructive: Bool = false,
        onConfirm: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle ?? DesignSystemStrings.confirm
        self.cancelTitle = cancelTitle ?? DesignSystemStrings.cancel
        self.isDestructive = isDestructive
        self.onConfirm = onConfirm
    }
}

public extension AppDialog {
    /// 삭제 확인. "이 작업은 되돌릴 수 없습니다." 안내가 함께 표시된다.
    /// 대상 이름을 넣으면 무엇을 지우는지 명확해진다.
    static func delete(
        itemName: String,
        onConfirm: @escaping () -> Void
    ) -> AppDialog {
        delete(itemName: itemName, message: DesignSystemStrings.irreversibleMessage, onConfirm: onConfirm)
    }

    /// 삭제 확인. 안내 문구를 바꾸거나(`nil` 이면 생략) 할 때 쓴다.
    static func delete(
        itemName: String,
        message: String?,
        onConfirm: @escaping () -> Void
    ) -> AppDialog {
        AppDialog(
            title: DesignSystemStrings.deleteTitle(itemName: itemName),
            message: message,
            confirmTitle: DesignSystemStrings.delete,
            isDestructive: true,
            onConfirm: onConfirm
        )
    }

    /// 편집 내용을 버리고 나갈 때.
    static func discardChanges(onConfirm: @escaping () -> Void) -> AppDialog {
        AppDialog(
            title: DesignSystemStrings.discardChangesTitle,
            message: DesignSystemStrings.discardChangesMessage,
            confirmTitle: DesignSystemStrings.leave,
            cancelTitle: DesignSystemStrings.keepEditing,
            isDestructive: true,
            onConfirm: onConfirm
        )
    }
}

// MARK: - 모디파이어

public extension View {
    /// 확인 다이얼로그를 화면 가운데 팝업(`appPopup` + `AppConfirmPopupLayout`)으로 띄운다.
    /// 시스템 alert 대신 앱 팝업과 같은 카드·버튼을 쓴다. 딤으로는 닫히지 않고 버튼으로 닫는다.
    /// VoiceOver 닫기 제스처는 취소 버튼과 같다.
    ///
    /// ```swift
    /// @State private var dialog: AppDialog?
    ///
    /// Button("삭제") {
    ///     dialog = .delete(itemName: item.title) { viewModel.delete(item) }
    /// }
    /// .appDialog($dialog)
    /// ```
    func appDialog(_ dialog: Binding<AppDialog?>) -> some View {
        modifier(PopupModifier(
            item: dialog,
            key: { AnyHashable($0.id) },
            dismissesOnBackgroundTap: false,
            popupContent: { current in dialogContent(current, dialog: dialog) },
            escape: { dialog.wrappedValue = nil }
        ))
    }

    private func dialogContent(_ current: AppDialog, dialog: Binding<AppDialog?>) -> some View {
        AppConfirmPopupLayout(title: current.title, message: current.message) {
            Button(current.cancelTitle) { dialog.wrappedValue = nil }
                .buttonStyle(.appMuted)
            if current.isDestructive {
                Button(current.confirmTitle) {
                    dialog.wrappedValue = nil
                    current.onConfirm()
                }
                .buttonStyle(.appDestructive)
            } else {
                Button(current.confirmTitle) {
                    dialog.wrappedValue = nil
                    current.onConfirm()
                }
                .buttonStyle(.appPrimary(size: .sheet))
            }
        }
    }

    /// 버튼 하나("확인")로 닫는 안내 알럿을 화면 가운데 팝업으로 띄운다. 시스템 `alert` 대신 쓴다.
    ///
    /// 팝업 안에서 띄워도 된다(`AppPopupHost` 가 그 팝업 위에 쌓는다). 딤으로는 닫히지 않고 버튼으로 닫는다.
    /// VoiceOver 닫기 제스처는 버튼을 누른 것과 같다. 떠 있는 동안 제목·설명이 바뀌면 새 내용으로 바꿔 띄운다.
    ///
    /// ```swift
    /// .appAlert(
    ///     String(localized: "저장하지 못했어요", bundle: .module),
    ///     isPresented: isShowingFailure,
    ///     message: viewModel.failure?.message
    /// )
    /// ```
    ///
    /// - Parameters:
    ///   - confirmTitle: `nil` 이면 "확인".
    ///   - onConfirm: 버튼을 눌러 닫은 뒤 부른다. 바인딩에는 먼저 `false` 를 쓴다.
    func appAlert(
        _ title: String,
        isPresented: Binding<Bool>,
        message: String? = nil,
        confirmTitle: String? = nil,
        onConfirm: @escaping () -> Void = {}
    ) -> some View {
        let close = {
            isPresented.wrappedValue = false
            onConfirm()
        }
        // 문구를 항목으로 삼아, 떠 있는 동안 실패가 다른 실패로 바뀌면 새 문구로 다시 올린다.
        return modifier(PopupModifier(
            item: Binding(
                get: { isPresented.wrappedValue ? AlertText(title: title, message: message) : nil },
                set: { isPresented.wrappedValue = $0 != nil }
            ),
            key: { AnyHashable($0) },
            dismissesOnBackgroundTap: false,
            popupContent: { text in
                AppConfirmPopupLayout(title: text.title, message: text.message) {
                    Button(confirmTitle ?? DesignSystemStrings.confirm, action: close)
                        .buttonStyle(.appPrimary(size: .sheet))
                }
            },
            escape: close
        ))
    }
}

/// `appAlert` 가 띄운 문구. 바뀌면 다른 알럿으로 본다.
private struct AlertText: Hashable {
    let title: String
    let message: String?
}

// MARK: - 오류 알럿

/// 사용자에게 보여 줄 수 있는 오류.
public struct AppAlertError: Identifiable {
    public let id = UUID()
    public var title: String
    public var message: String?
    public var retry: (() -> Void)?

    /// - Parameter title: `nil` 이면 "문제가 발생했습니다".
    public init(title: String? = nil, message: String?, retry: (() -> Void)? = nil) {
        self.title = title ?? DesignSystemStrings.genericErrorTitle
        self.message = message
        self.retry = retry
    }
}

public extension View {
    /// 오류 알럿을 화면 가운데 팝업으로 띄운다. 복구 가능한 오류라면 재시도 버튼이 함께 노출된다.
    /// 딤으로는 닫히지 않는다. VoiceOver 닫기 제스처는 닫기(확인)와 같다.
    func appErrorAlert(_ error: Binding<AppAlertError?>) -> some View {
        modifier(PopupModifier(
            item: error,
            key: { AnyHashable($0.id) },
            dismissesOnBackgroundTap: false,
            popupContent: { current in errorContent(current, error: error) },
            escape: { error.wrappedValue = nil }
        ))
    }

    private func errorContent(_ current: AppAlertError, error: Binding<AppAlertError?>) -> some View {
        AppConfirmPopupLayout(title: current.title, message: current.message) {
            if let retry = current.retry {
                Button(DesignSystemStrings.close) { error.wrappedValue = nil }
                    .buttonStyle(.appMuted)
                Button(DesignSystemStrings.retry) {
                    error.wrappedValue = nil
                    retry()
                }
                .buttonStyle(.appPrimary(size: .sheet))
            } else {
                Button(DesignSystemStrings.confirm) { error.wrappedValue = nil }
                    .buttonStyle(.appPrimary(size: .sheet))
            }
        }
    }
}
