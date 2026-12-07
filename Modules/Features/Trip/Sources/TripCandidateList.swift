//
//  TripCandidateList.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 후보 탭 내용. "여행지 N" 머리줄과 후보 행 목록.
///
/// 행을 길게 누르면 "삭제"가 나온다. 시안에 삭제 진입 지점이 없어 행 모양을 바꾸지 않는 메뉴로 둔다.
/// 확정된 여행(`isEditable == false`)은 후보와 반응을 바꿀 수 없어 메뉴와 반응 칩을 막는다.
struct TripCandidateList: View {
    let candidates: [TripCandidate]
    /// 후보 id 별 내 반응. 반응이 없는 후보는 키가 없다.
    @Binding var reactions: [TripCandidate.ID: TripReaction]
    /// 삭제를 고른 후보. 목록은 라우터를 모르므로 시트는 상세가 띄운다.
    let onDelete: (TripCandidate) -> Void
    /// 확정된 여행이면 `false`.
    var isEditable = true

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
                TripCandidateRow(candidate: candidate, myReaction: $reactions[candidate.id], isEditable: isEditable)
                    .contextMenu {
                        // 메뉴 내용이 비면 길게 눌러도 메뉴가 뜨지 않는다.
                        if isEditable {
                            Button(role: .destructive) {
                                onDelete(candidate)
                            } label: {
                                Label {
                                    Text(String(localized: "삭제", bundle: .module))
                                } icon: {
                                    Image(.delete)
                                }
                            }
                        }
                    }
            }
        }
    }
}
