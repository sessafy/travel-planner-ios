//
//  TripCompanionScheduleView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 동행자가 보는 확정 일정(시안 86:2157). 보기만 할 수 있다(계획 D5).
///
/// 계획자 상세(`TripDetailView`)와 달리 상단 탭·초대·더보기가 없고, 일정은 손잡이 없이 보인다.
/// 하단 "여행에서 나가기" 는 상세처럼 이 화면이 직접 확인 팝업(35_7.8)을 띄우고, 확인하면 `onLeave` 를 부른다.
/// 나간 뒤 화면을 닫는 일과 실패 알림은 띄운 쪽이 한다.
public struct TripCompanionScheduleView: View {
    /// - Parameters:
    ///   - isPresentedAsRoot: 모달의 루트로 떴으면 `true`. 시스템 뒤로 버튼이 없어 뒤로 버튼이 모달을 닫는다.
    ///   - isLeaving: 나가는 중이다. 나가기·뒤로 버튼을 막는다.
    ///   - onLeave: 나가기 확인 팝업에서 "나가기" 를 눌렀을 때.
    public init(
        state: TripCompanionScheduleViewState,
        router: any Routing,
        isPresentedAsRoot: Bool,
        isLeaving: Bool,
        onLeave: @escaping () -> Void
    ) {
        self.state = state
        self.router = router
        self.isPresentedAsRoot = isPresentedAsRoot
        self.isLeaving = isLeaving
        self.onLeave = onLeave
        _selectedDayID = State(initialValue: state.trip.scheduleDays.first?.id)
    }

    private let state: TripCompanionScheduleViewState
    private let router: any Routing
    private let isPresentedAsRoot: Bool
    private let isLeaving: Bool
    private let onLeave: () -> Void

    @State private var selectedDayID: TripScheduleDay.ID?
    /// 나가기 확인 팝업을 띄웠다.
    @State private var isConfirmingLeave = false
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TripDetailHeader(
                    state: state.trip,
                    subtitle: TripCompanionSummary.headerText(
                        plannerNickname: state.plannerNickname,
                        memberCount: state.trip.members.count,
                        capacity: state.trip.capacity
                    )
                )
                .padding(.top, Layout.headerTopPadding)
                AppInlineNotice(text: String(localized: "계획자가 확정한 일정이에요. 보기만 할 수 있어요", bundle: .module))
                    .padding(.top, Layout.noticeTopPadding)
                TripScheduleList(days: state.trip.scheduleDays, selectedDayID: $selectedDayID, isEditable: false)
                    .padding(.top, Layout.scheduleTopPadding)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .background(theme.colors.background.ignoresSafeArea())
        // 참여 직후 빈 일정으로 먼저 그린 뒤 일정이 채워진다(결정 Q17). init 에서 한 번 정한 선택을 맞춘다.
        .onChange(of: state.trip.scheduleDays.map(\.id)) { _, dayIDs in
            if selectedDayID.map(dayIDs.contains) != true {
                selectedDayID = dayIDs.first
            }
        }
        .toolbar {
            if isPresentedAsRoot {
                // 툴바 안에서는 시스템이 버튼 모양을 입히므로 `TripDetailView` 의 더보기처럼 아이콘만 둔다.
                // `.toolbarRole(.editor)` 를 걸면 모달 루트에도 시스템 뒤로 버튼이 하나 더 생겨 걸지 않는다.
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: router.dismiss) {
                        Image(.back)
                            .appIcon(\.md)
                            .foregroundStyle(theme.colors.textPrimary)
                    }
                    .accessibilityLabel(String(localized: "뒤로", bundle: .module))
                    // 나가는 중에 모달을 닫으면 늦게 온 결과가 갈 곳이 없다. 상세가 뒤로 버튼을 숨기는 것과 같은 이유다.
                    .disabled(isLeaving)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                isConfirmingLeave = true
            } label: {
                Text(String(localized: "여행에서 나가기", bundle: .module))
                    .appText(\.bodySmall, color: \.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: Layout.leaveButtonHeight)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isLeaving)
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.vertical, Layout.leaveButtonVerticalPadding)
            .background(theme.colors.background)
        }
        // 가운데 팝업(35_7.8)은 시스템 모달이 아니라 덮개라, 닫자마자 나가기를 시작해도 실패 알림과 겹치지 않는다.
        .appPopup(isPresented: $isConfirmingLeave) {
            TripLeaveConfirmationPopup(
                onConfirm: {
                    isConfirmingLeave = false
                    onLeave()
                },
                onCancel: { isConfirmingLeave = false }
            )
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let headerTopPadding: CGFloat = 8
        static let noticeTopPadding: CGFloat = 16
        static let scheduleTopPadding: CGFloat = 16
        static let bottomPadding: CGFloat = 16
        static let leaveButtonHeight: CGFloat = 44
        static let leaveButtonVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TripCompanionScheduleView(
            state: .sample,
            router: Router(),
            isPresentedAsRoot: true,
            isLeaving: false,
            onLeave: {}
        )
    }
    .theme(.standard)
}
