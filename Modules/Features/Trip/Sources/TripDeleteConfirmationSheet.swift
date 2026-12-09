//
//  TripDeleteConfirmationSheet.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 삭제 확인 시트. `TripCancelConfirmationSheet` 와 같은 모양이다.
///
/// 라우터 모달이 아니라 상세가 직접 띄운다(계획 D7). 삭제 결과를 상세가 받아 실패 알림을 띄우고,
/// 성공하면 탭 스택에서 상세를 닫아야 하기 때문이다.
struct TripDeleteConfirmationSheet: View {
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "여행을 삭제할까요?", bundle: .module),
                message: String(
                    localized: "후보·반응·일정이 모두 지워지고 동행자도 더 이상 볼 수 없어요. 되돌릴 수 없어요.",
                    bundle: .module
                )
            ) {
                Button(String(localized: "닫기", bundle: .module), action: onCancel)
                    .buttonStyle(.appMuted)
                Button(String(localized: "삭제", bundle: .module), action: onConfirm)
                    .buttonStyle(.appDestructive)
            }
        }
    }
}
