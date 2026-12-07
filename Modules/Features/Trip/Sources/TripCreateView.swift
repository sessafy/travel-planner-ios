//
//  TripCreateView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 여행 만들기 1단계. 이름·지역·날짜를 받는다.
///
/// 지역·날짜 피커는 아직 없어 선택 칸은 처음 값을 보여 주기만 한다.
/// "다음 단계로"를 누르면 2단계(동행자 초대)를 push 한다.
public struct TripCreateView: View {
    public init(state: TripCreateViewState, router: any Routing) {
        self.state = state
        self.router = router
        _name = State(initialValue: state.name)
    }

    private let state: TripCreateViewState
    private let router: any Routing

    @State private var name: String
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                header
                AppUnderlineTextField(label: String(localized: "여행 이름", bundle: .module), text: $name)
                region
                dates
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "여행 만들기", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: Layout.headerLineSpacing) {
                Text(String(localized: "함께 갈 여행을 만들어요", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
                HStack(alignment: .lastTextBaseline, spacing: Layout.stepSpacing) {
                    Text(String(localized: "여행 정보를\n입력해주세요", bundle: .module))
                        .appText(\.titleMedium, color: \.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(String(localized: "1/2", bundle: .module))
                        .appText(\.bodyMediumStrong, color: \.accentText)
                }
            }
            Spacer(minLength: theme.metrics.spacing.md)
            AppIllustrationPlaceholder()
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        }
    }

    private var region: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            fieldLabel(String(localized: "지역", bundle: .module))
            HStack(spacing: Layout.fieldGap) {
                AppUnderlineSelectField(value: state.province, showsDisclosure: true) {}
                AppUnderlineSelectField(value: state.city, showsDisclosure: true) {}
            }
        }
    }

    private var dates: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            fieldLabel(String(localized: "날짜", bundle: .module))
            HStack(spacing: Layout.fieldGap) {
                AppUnderlineSelectField(value: state.startDateText, leadingIcon: .calendar) {}
                AppUnderlineSelectField(value: state.endDateText, leadingIcon: .calendar) {}
            }
            Text(String(localized: "\(state.durationText) · 오늘 이전 날짜는 고를 수 없어요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
                .padding(.top, Layout.dateHintSpacing)
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .appText(\.caption, color: \.textSecondary)
    }

    private var footer: some View {
        VStack(spacing: Layout.footerSpacing) {
            Text(String(localized: "나를 포함해 최대 4명까지 함께할 수 있어요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
            Button(String(localized: "다음 단계로", bundle: .module), action: next)
                .buttonStyle(.appPrimary(size: .large))
        }
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.vertical, Layout.footerVerticalPadding)
        .background(theme.colors.background)
    }

    private func next() {
        // 서버 연동 전이라 만든 여행의 식별자가 없다. 막 만든 여행은 나 혼자이므로 1인 샘플로 이어 간다.
        router.push(TripRoute.invite(id: TripDetailViewState.soloSampleID, isNewlyCreated: true))
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 12
        static let bottomPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 28
        static let headerLineSpacing: CGFloat = 4
        static let stepSpacing: CGFloat = 6
        static let illustrationWidth: CGFloat = 84
        static let illustrationHeight: CGFloat = 75
        static let labelSpacing: CGFloat = 8
        static let fieldGap: CGFloat = 16
        static let dateHintSpacing: CGFloat = 4
        static let footerSpacing: CGFloat = 10
        static let footerHorizontalPadding: CGFloat = 20
        static let footerVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TripCreateView(state: .sample, router: Router())
    }
    .theme(.standard)
}
