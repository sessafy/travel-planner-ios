//
//  TripCandidateList.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 후보 탭 내용. "여행지 N" 머리줄과 후보 행 목록.
struct TripCandidateList: View {
    let candidates: [TripCandidate]
    /// 후보 id 별 내 반응. 반응이 없는 후보는 키가 없다.
    @Binding var reactions: [TripCandidate.ID: TripReaction]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "여행지 \(candidates.count)", bundle: .module))
                    .appText(\.label, color: \.textPrimary)
                Spacer()
                Text(String(localized: "추가한 순", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            ForEach(candidates) { candidate in
                TripCandidateRow(candidate: candidate, myReaction: $reactions[candidate.id])
            }
        }
    }
}
