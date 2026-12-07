//
//  TripConfirmSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 일정 확정 확인 시트(시안 86:1905). 날짜별 장소 수와 아직 반응하지 않은 동행자 수를 보여 준다.
///
/// "확정하기"는 시트를 확정 완료 전체 화면으로 바꾼다. 서버 연동 전이라 여행 상태는 바뀌지 않는다.
public struct TripConfirmSheet: View {
    public init(state: TripDetailViewState, router: any Routing) {
        self.state = state
        self.router = router
    }

    private let state: TripDetailViewState
    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "여행 계획을 확정할까요?", bundle: .module),
                message: String(
                    localized: "확정하면 일정·후보·반응을 수정할 수 없고, 일정에 없는 후보는 숨겨져요.",
                    bundle: .module
                )
            ) {
                AppSummaryCard {
                    ForEach(state.scheduleDays) { day in
                        AppKeyValueRow(
                            title: String(localized: "\(day.title) \(day.dateText)", bundle: .module),
                            value: String(localized: "\(day.places.count)곳", bundle: .module)
                        )
                    }
                }
                if unrespondedCount > 0 {
                    Text(String(localized: "아직 반응하지 않은 동행자가 \(unrespondedCount)명 있어요", bundle: .module))
                        .appText(\.caption, color: \.accentText)
                }
            } actions: {
                Button(String(localized: "취소", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appMuted)
                Button(String(localized: "확정하기", bundle: .module)) {
                    router.present(TripRoute.confirmed(id: state.id), style: .fullScreenCover)
                }
                .buttonStyle(.appPrimary)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var unrespondedCount: Int {
        state.members.count { !$0.hasResponded }
    }
}
