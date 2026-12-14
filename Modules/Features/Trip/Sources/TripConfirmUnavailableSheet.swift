//
//  TripConfirmUnavailableSheet.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI
import TripInterface

/// 동행자가 혼자라 확정할 수 없다는 시트(시안 86:2323). "초대하기"는 동행자 초대 화면으로 바꾼다.
public struct TripConfirmUnavailableSheet: View {
    public init(tripID: TripID, router: any Routing) {
        self.tripID = tripID
        self.router = router
    }

    private let tripID: TripID
    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "동행자를 초대해야 확정할 수 있어요", bundle: .module),
                message: String(
                    localized: "여행은 2명 이상일 때 확정돼요. 후보와 일정은 지금처럼 계속 준비할 수 있어요.",
                    bundle: .module
                )
            ) {
                Button(String(localized: "닫기", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appMuted)
                Button(String(localized: "초대하기", bundle: .module)) {
                    router.present(TripRoute.invite(id: tripID, isNewlyCreated: false), style: .fullScreenCover)
                }
                .buttonStyle(.appPrimary(size: .sheet))
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
