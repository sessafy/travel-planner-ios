//
//  TripCreateView.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 만들기 1단계. 이름·지역·날짜를 받는다.
///
/// 지역은 시·도 → 시·군 메뉴로, 날짜는 달력 시트로 고른다(`TripDateFields`). 시안이 없어 시스템 컨트롤이다(계획 D9).
/// "다음 단계로"를 누르면 `TripCreateViewModel` 이 여행을 만들고, 만든 뒤의 이동(초대 2단계 push)은 띄운 쪽이 한다.
public struct TripCreateView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TripCreateViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TripCreateViewModel
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                header
                TripNameField(name: $viewModel.name, isTooLong: viewModel.isNameTooLong)
                region
                TripDateFields(
                    startDate: viewModel.startDate,
                    endDate: viewModel.endDate,
                    today: viewModel.today,
                    calendar: viewModel.calendar,
                    onChangeStart: viewModel.setStartDate,
                    onChangeEnd: viewModel.setEndDate
                )
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "여행 만들기", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        // 만드는 중에 떠나면 늦게 온 성공이 그때 맨 위 화면에 초대를 push 한다. 버튼을 숨기면 스와이프도 꺼진다.
        .navigationBarBackButtonHidden(viewModel.isSubmitting)
        .safeAreaInset(edge: .bottom) {
            footer
        }
        .task { await viewModel.loadRegions() }
        .alert(
            viewModel.failure?.title ?? "",
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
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
            AppIllustrationImage(.camera)
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        }
    }

    private var region: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            fieldLabel(String(localized: "지역", bundle: .module))
            HStack(spacing: Layout.fieldGap) {
                provinceMenu
                cityMenu
            }
        }
    }

    /// 시·도 메뉴. 선택지를 읽지 못했으면 다시 읽기 항목만 있다.
    private var provinceMenu: some View {
        Menu {
            if viewModel.regionGroups.isEmpty {
                Button(String(localized: "지역 다시 불러오기", bundle: .module)) {
                    Task { await viewModel.loadRegions() }
                }
            }
            ForEach(viewModel.regionGroups, id: \.name) { group in
                Button(group.name) { viewModel.select(group) }
            }
        } label: {
            selectField(viewModel.selectedGroup?.name ?? String(localized: "시·도", bundle: .module))
        }
    }

    /// 시·군 메뉴. 시·도를 고르기 전에는 막는다.
    private var cityMenu: some View {
        Menu {
            ForEach(viewModel.selectedGroup?.regions ?? [], id: \.code) { region in
                Button(region.name) { viewModel.select(region) }
            }
        } label: {
            selectField(viewModel.selectedRegion?.name ?? String(localized: "시·군", bundle: .module))
        }
        .disabled(viewModel.selectedGroup == nil)
    }

    /// 메뉴 라벨. 탭은 메뉴가 받으므로 칸 자체의 동작은 비운다.
    private func selectField(_ value: String) -> some View {
        AppUnderlineSelectField(value: value, showsDisclosure: true) {}
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .appText(\.caption, color: \.textSecondary)
    }

    private var footer: some View {
        VStack(spacing: Layout.footerSpacing) {
            Text(String(localized: "나를 포함해 최대 4명까지 함께할 수 있어요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
            Button {
                // 화면 수명과 분리한다. 만드는 중에 화면이 사라져도 요청을 취소하지 않는다.
                Task { await viewModel.submit() }
            } label: {
                if viewModel.isSubmitting {
                    ProgressView()
                } else {
                    Text(String(localized: "다음 단계로", bundle: .module))
                }
            }
            .buttonStyle(.appPrimary(size: .large))
            .disabled(!viewModel.canSubmit)
        }
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.top, Layout.footerTopPadding)
        .padding(.bottom, Layout.footerBottomPadding)
        .background(theme.colors.background)
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
            }
        }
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
        static let footerSpacing: CGFloat = 10
        static let footerHorizontalPadding: CGFloat = 20
        static let footerTopPadding: CGFloat = 8
        /// 안전 영역 위 여백. 디자인 최종보다 조금 넉넉하게 둔다.
        static let footerBottomPadding: CGFloat = 16
    }
}

#Preview {
    NavigationStack {
        TripCreateView(viewModel: TripCreateViewModel(tripRepository: PreviewTripRepository(), onCreated: { _ in }))
    }
    .theme(.standard)
}
