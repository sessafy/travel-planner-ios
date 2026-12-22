//
//  AppUnderlineTabs.swift
//  DesignSystem
//

import SwiftUI

/// 탭마다 아래에 밑줄을 긋는 세그먼트 탭. 선택된 탭은 Lilac 400, 나머지는 진한 글자색 밑줄이다(디자인 최종 09_3.1, 16_5.1).
///
/// - `fill`: 폭을 균등하게 나눠 밑줄이 한 줄로 이어진다. 여행 상세의 "후보 / 반응 현황 / 일정".
/// - `inline`: 글자 폭만큼만 차지하고 선택 글자를 강조색으로 칠한다. 일정의 "첫째 날 / 둘째 날".
///   화면 폭을 넘으면 가로로 스크롤하고, 고른 탭이 보이도록 옮긴다.
public struct AppUnderlineTabs<Value: Hashable>: View {
    public enum Style {
        case fill
        case inline
    }

    public init(
        tabs: [AppUnderlineTab<Value>],
        selection: Binding<Value>,
        style: Style = .fill
    ) {
        self.tabs = tabs
        _selection = selection
        self.style = style
    }

    public let tabs: [AppUnderlineTab<Value>]
    @Binding public var selection: Value
    public var style: Style = .fill

    @Environment(\.theme) private var theme

    public var body: some View {
        switch style {
        case .fill:
            HStack(spacing: 0) {
                ForEach(tabs) { tab in
                    tabButton(tab)
                        .frame(maxWidth: .infinity)
                }
            }
        case .inline:
            ViewThatFits(in: .horizontal) {
                inlineTabs
                scrollingInlineTabs
            }
        }
    }

    private var inlineTabs: some View {
        HStack(spacing: Layout.inlineSpacing) {
            ForEach(tabs) { tab in
                tabButton(tab)
            }
        }
    }

    /// 여행이 길어 탭이 화면 폭을 넘을 때. 화면 여백에서 잘려 보이지 않게 클립을 끈다.
    private var scrollingInlineTabs: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                inlineTabs
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
            .onChange(of: selection) { _, newValue in
                withAnimation(.app(theme.metrics.duration.fast)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    private func tabButton(_ tab: AppUnderlineTab<Value>) -> some View {
        let isSelected = tab.value == selection

        return Button {
            selection = tab.value
        } label: {
            Text(tab.title)
                .appText(isSelected ? \.bodyMediumStrong : \.bodyMedium, color: titleColor(isSelected: isSelected))
                .padding(.bottom, style == .fill ? 0 : Layout.inlineUnderlineGap)
                .frame(maxWidth: style == .fill ? .infinity : nil, minHeight: style == .fill ? Layout.fillHeight : nil)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(isSelected ? theme.colors.accentBorder : theme.colors.textPrimary)
                        .frame(height: theme.metrics.border.thick)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .animation(.app(theme.metrics.duration.fast), value: isSelected)
    }

    private func titleColor(isSelected: Bool) -> KeyPath<ColorTokens, Color> {
        guard isSelected else { return \.textSecondary }
        return style == .fill ? \.textPrimary : \.accentText
    }
}

/// 제네릭 타입 안에는 정적 저장 프로퍼티를 둘 수 없어 파일 범위에 둔다.
private enum Layout {
    /// 시안의 상단 탭 높이(구분선 제외).
    static let fillHeight: CGFloat = 48
    static let inlineSpacing: CGFloat = 20
    /// 글자와 밑줄 사이. 시안의 날짜 탭 높이 28(글자 20 + 8)에 맞춘다.
    static let inlineUnderlineGap: CGFloat = 6
}
