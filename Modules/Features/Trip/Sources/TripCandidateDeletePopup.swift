//
//  TripCandidateDeletePopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 후보 삭제 확인 팝업(디자인 최종 3.6). 포함된 일정과 받은 반응 수를 보여 준다. 가운데 팝업으로 뜬다.
///
/// "삭제"는 지운 뒤에 팝업을 닫는다(`onDeleted`). 실패하면 알림을 띄운다. 지우는 중에는 버튼을 막는다.
public struct TripCandidateDeletePopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateDeleteViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCandidateDeleteViewModel
    private let router: any Routing

    public var body: some View {
        AppConfirmPopupLayout(
            title: Self.title(for: viewModel.candidate),
            message: String(localized: "삭제하면 일정에서도 빠지고, 받은 반응도 함께 지워져요.", bundle: .module)
        ) {
            if let candidate = viewModel.candidate {
                AppSummaryCard {
                    AppKeyValueRow(
                        title: String(localized: "포함된 일정", bundle: .module),
                        value: TripCandidateDayText.text(for: candidate.scheduledDays)
                            ?? String(localized: "없음", bundle: .module)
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
            Button(String(localized: "삭제", bundle: .module)) {
                Task { await viewModel.delete() }
            }
            .buttonStyle(.appDestructive)
        }
        .disabled(viewModel.isDeleting)
        .task { await viewModel.load() }
        .alert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
        // 후보 삭제 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isDeleting)
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
            }
        }
    }

    /// 후보를 찾지 못하면(이미 지워졌거나 목록이 갱신된 경우) 이름 없이 묻는다.
    /// 요약 카드도 함께 숨긴다.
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
