//
//  TripCandidateDeleteSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 후보 삭제 확인 시트(시안 86:1683). 포함된 일정과 받은 반응 수를 보여 준다.
///
/// 서버 연동 전이라 두 버튼 모두 시트를 닫기만 한다.
public struct TripCandidateDeleteSheet: View {
    public init(state: TripDetailViewState, candidateID: TripCandidate.ID, router: any Routing) {
        candidate = state.candidates.first { $0.id == candidateID }
        self.router = router
    }

    private let candidate: TripCandidate?
    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: Self.title(for: candidate),
                message: String(localized: "삭제하면 일정에서도 빠지고, 받은 반응도 함께 지워져요.", bundle: .module)
            ) {
                if let candidate {
                    AppSummaryCard {
                        AppKeyValueRow(
                            title: String(localized: "포함된 일정", bundle: .module),
                            value: String(localized: "DAY \(candidate.dayNumber)", bundle: .module)
                        )
                        AppKeyValueRow(
                            title: String(localized: "받은 반응", bundle: .module),
                            value: String(
                                localized: "\(candidate.likeCount + candidate.dislikeCount)개",
                                bundle: .module
                            )
                        )
                    }
                }
            } actions: {
                Button(String(localized: "취소", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appMuted)
                Button(String(localized: "삭제", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appDestructive)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    /// 후보를 찾지 못하면(이미 지워졌거나 목록이 갱신된 경우) 이름 없이 묻는다.
    /// 요약 카드도 함께 숨긴다. 같은 이름 안내 시트와 같은 처리다.
    static func title(for candidate: TripCandidate?) -> String {
        guard let candidate else {
            return String(localized: "이 후보를 삭제할까요?", bundle: .module)
        }
        // 같은 이름 검사(`TripCandidateDuplicateFinder`)처럼 앞뒤 공백을 빼고 본다. 공백 뒤에 조사가 붙지 않게 한다.
        let name = candidate.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let particle = KoreanParticle.object(for: name)
        return String(localized: "\(name)\(particle) 삭제할까요?", bundle: .module)
    }
}
