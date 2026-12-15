//
//  TripLeaveConfirmationPopup.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 나가기 확인 팝업(Figma「디자인 최종」35_7.8).
///
/// 카드와 딤은 띄우는 쪽이 `appPopup(item:)` 으로 그린다. 상세가 직접 띄우는 이유는 `TripDeleteConfirmationPopup` 과 같다.
struct TripLeaveConfirmationPopup: View {
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        AppConfirmPopupLayout(
            title: String(localized: "여행에서 나갈까요?", bundle: .module),
            message: String(
                localized: "내 반응은 지워지고 제안한 후보는 남아요. 자리가 있으면 같은 링크로 다시 참여할 수 있어요.",
                bundle: .module
            )
        ) {
            Button(String(localized: "닫기", bundle: .module), action: onCancel)
                .buttonStyle(.appMuted)
            Button(String(localized: "나가기", bundle: .module), action: onConfirm)
                .buttonStyle(.appDestructive)
        }
    }
}

#Preview {
    Color.clear
        .appPopup(isPresented: .constant(true)) {
            TripLeaveConfirmationPopup(onConfirm: {}, onCancel: {})
        }
        .theme(.standard)
}
