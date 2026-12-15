//
//  TripDeletedNoticePopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 삭제된 여행 안내 팝업(Figma「디자인 최종」40_9.2). 홈 위 가운데에 뜨고 "확인"으로 닫는다.
///
/// 초대 링크의 여행이 삭제됐을 때(`InvitationError.tripDeleted`) 초대 모달을 이 팝업으로 바꿔 띄운다.
/// 카드와 딤은 띄우는 쪽(RootView)이 그린다.
public struct TripDeletedNoticePopup: View {
    public init(router: any Routing) {
        self.router = router
    }

    private let router: any Routing

    public var body: some View {
        AppConfirmSheetLayout(
            title: TripInvitationError.tripDeleted.title,
            message: TripInvitationError.tripDeleted.message
        ) {
            Button(String(localized: "확인", bundle: .module), action: router.dismiss)
                .buttonStyle(.appPrimary(size: .sheet))
        }
    }
}

#Preview {
    Color.clear
        .appPopup(isPresented: .constant(true)) {
            TripDeletedNoticePopup(router: Router())
        }
        .theme(.standard)
}
