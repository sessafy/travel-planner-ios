//
//  MyWithdrawView.swift
//  My
//

import DesignSystem
import SwiftUI

/// 회원 탈퇴(시안 86:2283). 안내를 보여 주고 "위 내용을 확인했어요"를 켜야 "탈퇴하기"가 켜진다.
///
/// "탈퇴하기"는 확인 팝업 없이 `onWithdraw`로 알린다(시안에 팝업이 없다). 탈퇴 호출은 서버 연동 때 붙인다.
/// 앱 안에서 탈퇴를 시작할 수 있어야 한다는 App Review 5.1.1(v)를 위해 마이에서 두 번 만에 닿게 둔다.
public struct MyWithdrawView: View {
    public init(state: MyWithdrawViewState, onWithdraw: @escaping () async -> Void) {
        self.state = state
        self.onWithdraw = onWithdraw
    }

    private let state: MyWithdrawViewState
    private let onWithdraw: () async -> Void

    @State private var isConfirmed = false
    @State private var isWithdrawing = false
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                notices
                    .padding(.top, Layout.noticesTopSpacing)
                Toggle(String(localized: "위 내용을 확인했어요", bundle: .module), isOn: $isConfirmed)
                    .toggleStyle(.appCheckbox)
                    .padding(.top, Layout.confirmTopSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "회원 탈퇴", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isWithdrawing)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            Text(String(localized: "탈퇴하기 전에\n확인해주세요", bundle: .module))
                .appText(\.titleMedium, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: theme.metrics.spacing.md)
            AppIllustrationPlaceholder()
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        }
    }

    private var notices: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppDivider()
            ForEach(state.notices, id: \.self) { notice in
                HStack(alignment: .firstTextBaseline, spacing: Layout.bulletSpacing) {
                    Text(String(localized: "·", bundle: .module))
                        .appText(\.bodyMedium, color: \.textSecondary)
                        .accessibilityHidden(true)
                    Text(notice)
                        .appText(\.bodyMedium, color: \.textPrimary)
                }
                .frame(maxWidth: .infinity, minHeight: Layout.noticeRowHeight, alignment: .leading)
                AppDivider()
            }
        }
    }

    private var footer: some View {
        Button(action: withdraw) {
            if isWithdrawing {
                ProgressView()
                    .tint(theme.colors.onAccent)
                    .accessibilityLabel(String(localized: "탈퇴 처리 중", bundle: .module))
            } else {
                Text(String(localized: "탈퇴하기", bundle: .module))
            }
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(!isConfirmed || isWithdrawing)
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.vertical, Layout.footerVerticalPadding)
        .background(theme.colors.background)
    }

    /// 응답을 기다리는 동안 다시 누를 수 없다. 화면이 사라져도 끝까지 기다리도록 취소하지 않는다.
    private func withdraw() {
        guard !isWithdrawing else { return }
        isWithdrawing = true
        Task {
            await onWithdraw()
            isWithdrawing = false
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 12
        static let bottomPadding: CGFloat = 16
        static let illustrationWidth: CGFloat = 96
        static let illustrationHeight: CGFloat = 54
        static let noticesTopSpacing: CGFloat = 20
        static let noticeRowHeight: CGFloat = 42
        static let bulletSpacing: CGFloat = 8
        static let confirmTopSpacing: CGFloat = 20
        static let footerHorizontalPadding: CGFloat = 20
        static let footerVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        MyWithdrawView(state: .sample) {}
    }
    .theme(.standard)
}
