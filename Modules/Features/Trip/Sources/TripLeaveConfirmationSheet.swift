//
//  TripLeaveConfirmationSheet.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 나가기 확인 시트. `TripCancelConfirmationSheet` 와 같은 모양이다.
///
/// 라우터 모달이 아니라 상세가 직접 띄운다(계획 D7). 이유는 `TripDeleteConfirmationSheet` 와 같다.
struct TripLeaveConfirmationSheet: View {
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "여행에서 나갈까요?", bundle: .module),
                message: String(
                    localized: "이 여행이 내 목록에서 사라져요. 다시 참여하려면 초대를 다시 받아야 해요.",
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
}
