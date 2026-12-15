//
//  TripScheduleItemRemovePopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 일정 항목 빼기 확인 팝업. 가운데 팝업으로 뜬다. 문구는 시안이 오기 전 임시다(결정 D11).
///
/// "삭제"는 뺀 뒤에 팝업을 닫는다(`onRemoved`). 실패하면 알림을 띄운다. 빼는 중에는 버튼을 막는다.
/// 이미 빠진 항목이었으면 알림을 닫을 때 팝업도 닫는다.
public struct TripScheduleItemRemovePopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    /// - Parameter placeName: 제목에 쓸 장소 이름. 상세가 이미 그리고 있는 값이다.
    public init(viewModel: TripScheduleItemRemoveViewModel, placeName: String, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.placeName = placeName
        self.router = router
    }

    @State private var viewModel: TripScheduleItemRemoveViewModel
    private let placeName: String
    private let router: any Routing

    public var body: some View {
        AppConfirmPopupLayout(
            title: Self.title(for: placeName),
            message: String(localized: "후보에는 그대로 남아요.", bundle: .module)
        ) {
            Button(String(localized: "취소", bundle: .module)) { router.dismiss() }
                .buttonStyle(.appMuted)
            Button(String(localized: "삭제", bundle: .module)) {
                Task { await viewModel.remove() }
            }
            .buttonStyle(.appDestructive)
        }
        .disabled(viewModel.isRemoving)
        .alert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
        // 빼는 요청 중에 닫히면 결과(실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isRemoving)
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.dismissFailure()
            }
        }
    }

    /// 이름이 비었으면 이름 없이 묻는다. 앞뒤 공백을 빼고 조사를 붙인다.
    static func title(for placeName: String) -> String {
        let name = placeName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return String(localized: "이 장소를 일정에서 뺄까요?", bundle: .module)
        }
        let particle = KoreanParticle.object(for: name)
        return String(localized: "\(name)\(particle) 일정에서 뺄까요?", bundle: .module)
    }
}
