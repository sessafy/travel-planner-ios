//
//  TripCandidateDuplicateContent.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 같은 이름의 후보가 이미 있을 때 그래도 추가할지 묻는 내용(시안 86:1622).
///
/// 후보 추가 팝업은 같은 팝업 안에서 이 내용으로 바꾸고, 장소 제안 화면은 팝업으로 띄운다.
struct TripCandidateDuplicateContent: View {
    /// 이미 있는 후보.
    let candidate: TripCandidate
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        AppConfirmPopupLayout(
            title: String(localized: "같은 이름의 후보가 이미 있어요", bundle: .module),
            message: String(localized: "그래도 추가할까요?", bundle: .module)
        ) {
            AppSummaryCard {
                Text(candidate.name)
                    .appText(\.bodyMediumStrong, color: \.textPrimary)
                Text(candidate.addressAndProposer)
                    .appText(\.bodySmall, color: \.textBody)
            }
            .accessibilityElement(children: .combine)
        } actions: {
            Button(String(localized: "취소", bundle: .module), action: onCancel)
                .buttonStyle(.appMuted)
            Button(String(localized: "추가하기", bundle: .module), action: onConfirm)
                .buttonStyle(.appPrimary(size: .sheet))
        }
    }
}
