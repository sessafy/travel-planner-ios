//
//  TripCandidateList.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 후보 탭 내용. "여행지 N" 머리줄과 후보 행 목록.
///
/// 행의 "…"(디자인 최종 3.1)를 누르면 수정·삭제 팝업(3.4)이 뜬다. 수정·삭제는 계획자만 할 수 있어
/// `canEdit` 일 때만 "…"를 보인다. 확정된 여행(`isEditable == false`)은 후보와 반응을 바꿀 수 없어
/// "…"를 숨기고 반응 칩을 막는다.
///
/// 칩을 누르면 `reactions` 를 먼저 바꿔 보이고 `onReact` 로 저장을 맡긴다. 저장 중인 후보(`reactingIDs`)의
/// 칩은 저장이 끝날 때까지 탭을 무시한다.
struct TripCandidateList: View {
    let candidates: [TripCandidate]
    /// 후보 id 별 내 반응. 반응이 없는 후보는 키가 없다.
    @Binding var reactions: [TripCandidate.ID: TripReaction]
    /// 반응 저장이 진행 중인 후보.
    var reactingIDs: Set<TripCandidate.ID> = []
    /// 칩으로 바꾼 내 반응. `nil` 이면 반응을 지웠다.
    let onReact: (TripCandidate, TripReaction?) -> Void
    /// "…"를 누른 후보. 목록은 라우터를 모르므로 팝업은 상세가 띄운다.
    let onMore: (TripCandidate) -> Void
    /// 확정된 여행이면 `false`.
    var isEditable = true
    /// 내가 계획자면 `true`. "…"를 보인다.
    var canEdit = false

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
                TripCandidateRow(
                    candidate: candidate,
                    myReaction: reaction(for: candidate),
                    isEditable: isEditable,
                    onMore: isEditable && canEdit ? { onMore(candidate) } : nil
                )
            }
        }
    }

    /// 행의 칩 바인딩. 바뀌면 화면 값을 먼저 바꾸고 저장을 맡긴다. 저장 중인 후보면 바꾸지 않는다.
    private func reaction(for candidate: TripCandidate) -> Binding<TripReaction?> {
        Binding {
            reactions[candidate.id]
        } set: { reaction in
            guard !reactingIDs.contains(candidate.id) else { return }
            reactions[candidate.id] = reaction
            onReact(candidate, reaction)
        }
    }
}
