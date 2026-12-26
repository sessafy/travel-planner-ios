//
//  TripCandidateDeletePopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 후보 삭제 확인 팝업(디자인 최종 3.6). 포함된 일정과 받은 반응 수를 보여 준다. 가운데 팝업으로 뜬다.
///
/// 제목은 띄운 쪽이 넘긴 장소명으로 바로 그린다. 요약은 후보를 읽기 전이거나 못 읽었으면 값만 "–" 로 두어 팝업 크기를 지킨다.
/// "삭제"는 지운 뒤에 팝업을 닫는다(`onDeleted`). 실패하면 알림을 띄운다. 지우는 중에는 버튼을 막는다.
public struct TripCandidateDeletePopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    /// - Parameter placeName: 제목에 쓸 장소명. 띄운 상세가 이미 읽은 값이다.
    public init(viewModel: TripCandidateDeleteViewModel, placeName: String, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.placeName = placeName
        self.router = router
    }

    @State private var viewModel: TripCandidateDeleteViewModel
    private let placeName: String
    private let router: any Routing

    public var body: some View {
        AppConfirmPopupLayout(
            title: Self.title(for: placeName),
            message: String(localized: "삭제하면 일정에서도 빠지고, 받은 반응도 함께 지워져요.", bundle: .module)
        ) {
            AppSummaryCard {
                AppKeyValueRow(title: String(localized: "포함된 일정", bundle: .module), value: scheduleText)
                AppKeyValueRow(title: String(localized: "받은 반응", bundle: .module), value: reactionText)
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
        .appAlert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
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

    private var scheduleText: String {
        guard let candidate = viewModel.candidate else { return Placeholder.unknown }
        return TripCandidateDayText.text(for: candidate.scheduledDays) ?? String(localized: "없음", bundle: .module)
    }

    private var reactionText: String {
        guard let candidate = viewModel.candidate else { return Placeholder.unknown }
        return String(localized: "\(candidate.likeCount + candidate.dislikeCount)개", bundle: .module)
    }

    static func title(for placeName: String) -> String {
        // 같은 이름 검사(`TripCandidateDuplicateFinder`)처럼 앞뒤 공백을 빼고 본다. 공백 뒤에 조사가 붙지 않게 한다.
        let name = placeName.trimmingCharacters(in: .whitespacesAndNewlines)
        let particle = KoreanParticle.object(for: name)
        return String(localized: "\(name)\(particle) 삭제할까요?", bundle: .module)
    }

    private enum Placeholder {
        /// 아직 모르는 값.
        static let unknown = "–"
    }
}
