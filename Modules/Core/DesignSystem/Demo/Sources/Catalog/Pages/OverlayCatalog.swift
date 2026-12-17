//
//  OverlayCatalog.swift
//  DesignSystemDemo
//
//  토스트·배너·시트·다이얼로그·햅틱.
//

import DesignSystem
import SwiftUI

struct OverlayCatalog: View {
    private enum Layout {
        static let sheetOptionCount = 6
        static let hapticButtonMinWidth: CGFloat = 90
    }

    @Environment(\.theme) private var theme
    @Environment(\.hapticPlayer) private var hapticPlayer

    @State private var toast: AppToast?
    @State private var dialog: AppDialog?
    @State private var centeredDialog: AppDialog?
    @State private var error: AppAlertError?
    @State private var isSheetPresented = false
    @State private var isConfirmPopupPresented = false
    @State private var isInputPopupPresented = false
    @State private var isNestedAlertPopupPresented = false
    @State private var isOffline = false
    @State private var isBannerVisible = true

    var body: some View {
        CatalogScroll {
            CatalogSection(title: "Toast") {
                VStack(spacing: theme.metrics.spacing.sm) {
                    Button("성공 토스트") {
                        toast = .success("저장했습니다")
                    }
                    .buttonStyle(.appSecondary)

                    Button("오류 토스트 (재시도)") {
                        toast = .error(
                            "저장에 실패했습니다",
                            message: "네트워크 연결을 확인해 주세요.",
                            retry: { toast = .success("다시 시도했습니다") }
                        )
                    }
                    .buttonStyle(.appSecondary)

                    Button("안내 토스트") {
                        toast = .info("링크를 복사했습니다")
                    }
                    .buttonStyle(.appSecondary)
                }
            }

            CatalogSection(title: "Banner") {
                VStack(spacing: theme.metrics.spacing.md) {
                    ForEach(AppMessageKind.allCases, id: \.self) { kind in
                        AppBanner(
                            kind: kind,
                            title: "\(kind.accessibilityPrefix) 배너",
                            message: "조건이 유지되는 동안 계속 표시됩니다."
                        )
                    }

                    if isBannerVisible {
                        AppBanner(
                            kind: .info,
                            title: "닫을 수 있는 배너",
                            action: AppMessageAction(title: "자세히 보기") {},
                            onDismiss: { isBannerVisible = false }
                        )
                    }
                }
            }

            CatalogSection(title: "Status Banner (아래 배치)") {
                Toggle("배너 표시", isOn: $isOffline)
                    .toggleStyle(.appSwitch)
            }

            CatalogSection(title: "Sheet") {
                VStack(spacing: theme.metrics.spacing.sm) {
                    Button("바텀시트 열기 (detent 지정)") { isSheetPresented = true }
                        .buttonStyle(.appPrimary)
                }
            }

            CatalogSection(title: "Confirm Popup") {
                Button("확인 팝업 열기") { isConfirmPopupPresented = true }
                    .buttonStyle(.appSecondary)
                    .appPopup(isPresented: $isConfirmPopupPresented) {
                        AppConfirmPopupLayout(
                            title: "안목해변 카페거리를 삭제할까요?",
                            message: "삭제하면 일정에서도 빠지고, 받은 반응도 함께 지워져요."
                        ) {
                            AppSummaryCard {
                                AppKeyValueRow(title: "포함된 일정", value: "DAY 1")
                                AppKeyValueRow(title: "받은 반응", value: "2개")
                            }
                        } actions: {
                            Button("취소") { isConfirmPopupPresented = false }
                                .buttonStyle(.appMuted)
                            Button("삭제") { isConfirmPopupPresented = false }
                                .buttonStyle(.appDestructive)
                        }
                    }
            }

            CatalogSection(title: "Input Popup") {
                Button("입력 팝업 열기") { isInputPopupPresented = true }
                    .buttonStyle(.appSecondary)
                    .appPopup(isPresented: $isInputPopupPresented) {
                        CatalogInputPopup { isInputPopupPresented = false }
                    }
            }

            CatalogSection(title: "Dialog") {
                VStack(spacing: theme.metrics.spacing.sm) {
                    Button("삭제 확인") {
                        dialog = .delete(itemName: "샘플 항목") {
                            toast = .success("삭제했습니다")
                        }
                    }
                    .buttonStyle(.appSecondary)
                    .appDialog($dialog)

                    Button("변경 사항 취소") {
                        centeredDialog = .discardChanges {}
                    }
                    .buttonStyle(.appSecondary)
                    .appDialog($centeredDialog)

                    Button("오류 알럿") {
                        error = AppAlertError(
                            message: "서버에 연결할 수 없습니다.",
                            retry: {}
                        )
                    }
                    .buttonStyle(.appSecondary)

                    // 팝업 안에서 요청이 실패한 경우. 알럿이 팝업 위에 쌓이고, 닫으면 팝업이 남아 있어야 한다.
                    Button("팝업 안에서 알럿") {
                        isNestedAlertPopupPresented = true
                    }
                    .buttonStyle(.appSecondary)
                    .appPopup(isPresented: $isNestedAlertPopupPresented) {
                        NestedAlertPopupContent { isNestedAlertPopupPresented = false }
                    }
                }
            }

            CatalogSection(title: "Haptic") {
                LazyVGrid(
                    columns: [
                        GridItem(.adaptive(minimum: Layout.hapticButtonMinWidth), spacing: theme.metrics.spacing.sm),
                    ],
                    spacing: theme.metrics.spacing.sm
                ) {
                    ForEach(AppHaptic.allCases, id: \.self) { haptic in
                        Button(String(describing: haptic)) {
                            hapticPlayer.playIfEnabled(haptic)
                        }
                        .buttonStyle(.appSecondary(size: .small))
                    }
                }
            }
        }
        // 화면 콘텐츠에 붙였으므로 내비게이션 바 아래에 표시된다.
        .appStatusBanner(
            isPresented: isOffline,
            title: "이 화면에만 표시되는 배너",
            placement: .belowNavigationBar
        )
        .appToast($toast)
        .appErrorAlert($error)
        .appSheet(isPresented: $isSheetPresented, detents: [.medium, .large]) {
            AppSheetContainer {
                AppSheetHeader(
                    title: "필터",
                    subtitle: "조건을 선택하세요",
                    onClose: { isSheetPresented = false }
                )

                ForEach(0 ..< Layout.sheetOptionCount, id: \.self) { index in
                    AppListRow(icon: .filter, title: "옵션 \(index + 1)")
                    AppDivider()
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("Overlay") {
    OverlayCatalog()
        .theme(.standard)
}

#Preview("Overlay / Dark") {
    OverlayCatalog()
        .theme(.standard)
        .preferredColorScheme(.dark)
}

/// 팝업 안에서 알럿을 띄우는 예. 호스트에 맡긴 팝업 내용은 띄우는 순간의 모습이라 알럿 상태를 스스로 든다.
private struct NestedAlertPopupContent: View {
    let onClose: () -> Void

    @State private var isAlertPresented = false

    var body: some View {
        AppConfirmPopupLayout(title: "후보를 삭제할까요?", message: "삭제 요청이 실패하는 경우를 흉내 냅니다.") {
            Button("닫기", action: onClose)
                .buttonStyle(.appMuted)
            Button("삭제") { isAlertPresented = true }
                .buttonStyle(.appDestructive)
        }
        .appAlert("요청을 처리하지 못했어요", isPresented: $isAlertPresented, message: "잠시 후 다시 시도해주세요.")
    }
}
