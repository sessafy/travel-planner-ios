//
//  TripCandidateDuplicateSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 같은 이름의 후보가 이미 있을 때 그래도 추가할지 묻는 시트(시안 86:1622).
///
/// 서버 연동 전이라 두 버튼 모두 시트를 닫기만 한다.
public struct TripCandidateDuplicateSheet: View {
    public init(state: TripDetailViewState, candidateID: TripCandidate.ID, router: any Routing) {
        candidate = state.candidates.first { $0.id == candidateID }
        self.router = router
    }

    private let candidate: TripCandidate?
    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "같은 이름의 후보가 이미 있어요", bundle: .module),
                message: String(localized: "그래도 추가할까요?", bundle: .module)
            ) {
                if let candidate {
                    AppSummaryCard {
                        Text(candidate.name)
                            .appText(\.bodyMediumStrong, color: \.textPrimary)
                        Text(String(localized: "\(candidate.address) · \(candidate.proposer) 제안", bundle: .module))
                            .appText(\.bodySmall, color: \.textBody)
                    }
                    .accessibilityElement(children: .combine)
                }
            } actions: {
                Button(String(localized: "취소", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appMuted)
                Button(String(localized: "추가하기", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appPrimary)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
