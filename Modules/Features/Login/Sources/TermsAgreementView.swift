//
//  TermsAgreementView.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 로그인 뒤 push 되는 약관 동의 화면(시안 86:1442).
///
/// "전체 동의"는 네 항목을 함께 켜고 끈다. 필수 항목이 모두 켜져야 "동의하고 시작"이 켜지고,
/// 누르면 `onAgree`로 알린다. 동의 저장은 서버 연동 때 한다. "보기"는 목적지가 없어 동작이 비어 있다.
/// 뒤로 가기는 시스템 내비게이션 막대의 버튼을 쓴다.
public struct TermsAgreementView: View {
    public init(state: TermsAgreementViewState, onAgree: @escaping () -> Void) {
        self.onAgree = onAgree
        _selection = State(initialValue: TermsAgreementSelection(items: state.items))
    }

    private let onAgree: () -> Void

    @State private var selection: TermsAgreementSelection
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                allAgreement
                    .padding(.top, Layout.allAgreementTopSpacing)
                VStack(spacing: 0) {
                    ForEach(selection.items) { item in
                        row(for: item)
                    }
                }
                .padding(.horizontal, Layout.rowHorizontalPadding)
                .padding(.top, Layout.rowsTopSpacing)
                Text(String(localized: "마케팅 수신은 마이에서 언제든 바꿀 수 있어요", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
                    .padding(.horizontal, Layout.rowHorizontalPadding)
                    .padding(.top, Layout.noticeTopSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Layout.subtitleSpacing) {
            Text(String(localized: "서비스 이용을 위해\n약관에 동의해주세요", bundle: .module))
                .appText(\.titleMedium, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(String(localized: "닉네임은 가입하면 자동으로 만들어져요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
        }
    }

    private var allAgreement: some View {
        Toggle(isOn: Binding(
            get: { selection.isAllSelected },
            set: { _ in selection.toggleAll() }
        )) {
            Text(String(localized: "전체 동의", bundle: .module))
                .appText(\.headline, color: \.textPrimary)
        }
        .toggleStyle(.appCheckbox)
        .padding(.horizontal, Layout.allAgreementHorizontalPadding)
        .frame(minHeight: Layout.allAgreementHeight)
        .overlay {
            RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
                .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
        }
    }

    private func row(for item: TermsAgreementItem) -> some View {
        HStack(spacing: theme.metrics.spacing.sm) {
            Toggle(isOn: Binding(
                get: { selection.isSelected(item.id) },
                set: { selection.setSelected($0, for: item.id) }
            )) {
                Text(title(for: item))
                    .appText(\.bodyMedium, color: \.textPrimary)
            }
            .toggleStyle(.appCheckbox)

            if item.hasDetail {
                // 최소 터치 영역은 라벨 안에 둔다. 버튼 바깥의 frame 은 hit 영역을 넓히지 않는다.
                Button {} label: {
                    Text(String(localized: "보기", bundle: .module))
                        .appText(\.caption, color: \.textSecondary)
                        .frame(minWidth: theme.metrics.minimumHitTarget, minHeight: theme.metrics.minimumHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "\(item.title) 보기", bundle: .module))
            }
        }
    }

    private func title(for item: TermsAgreementItem) -> String {
        item.isRequired
            ? String(localized: "[필수] \(item.title)", bundle: .module)
            : String(localized: "[선택] \(item.title)", bundle: .module)
    }

    private var footer: some View {
        Button(String(localized: "동의하고 시작", bundle: .module), action: onAgree)
            .buttonStyle(.appPrimary(size: .large))
            .disabled(!selection.canSubmit)
            .padding(.horizontal, Layout.footerHorizontalPadding)
            .padding(.vertical, Layout.footerVerticalPadding)
            .background(theme.colors.background)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 12
        static let bottomPadding: CGFloat = 16
        static let subtitleSpacing: CGFloat = 8
        static let allAgreementTopSpacing: CGFloat = 28
        static let allAgreementHeight: CGFloat = 54
        static let allAgreementHorizontalPadding: CGFloat = 14
        static let rowsTopSpacing: CGFloat = 10
        static let rowHorizontalPadding: CGFloat = 14
        static let noticeTopSpacing: CGFloat = 12
        static let footerHorizontalPadding: CGFloat = 20
        static let footerVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TermsAgreementView(state: .sample) {}
    }
    .theme(.standard)
}
