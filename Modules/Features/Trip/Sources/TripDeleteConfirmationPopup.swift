//
//  TripDeleteConfirmationPopup.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 삭제 확인 팝업(Figma「디자인 최종」27_6.3). 지워질 후보 수와 멤버 수를 요약해 보인다.
///
/// 카드와 딤은 띄우는 쪽이 `appPopup(item:)` 으로 그린다. 라우터 팝업이 아니라 상세가 직접 띄운다(계획 D7).
/// 삭제 결과를 상세가 받아 실패 알림을 띄우고, 성공하면 탭 스택에서 상세를 닫아야 하기 때문이다.
struct TripDeleteConfirmationPopup: View {
    let candidateCount: Int
    let memberCount: Int
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        AppConfirmSheetLayout(
            title: String(localized: "여행을 삭제할까요?", bundle: .module),
            message: String(
                localized: "후보·반응·일정이 모두 지워지고, 동행자도 이 여행을 볼 수 없어요. 초대 링크도 더 이상 열리지 않아요.",
                bundle: .module
            ),
            detail: {
                AppSummaryCard {
                    AppKeyValueRow(
                        title: String(localized: "후보", bundle: .module),
                        value: String(localized: "\(candidateCount)곳", bundle: .module)
                    )
                    AppKeyValueRow(
                        title: String(localized: "멤버", bundle: .module),
                        value: String(localized: "\(memberCount)명", bundle: .module)
                    )
                }
            },
            actions: {
                Button(String(localized: "취소", bundle: .module), action: onCancel)
                    .buttonStyle(.appMuted)
                Button(String(localized: "삭제", bundle: .module), action: onConfirm)
                    .buttonStyle(.appDestructive)
            }
        )
    }
}

#Preview {
    Color.clear
        .appPopup(isPresented: .constant(true)) {
            TripDeleteConfirmationPopup(candidateCount: 5, memberCount: 3, onConfirm: {}, onCancel: {})
        }
        .theme(.standard)
}
