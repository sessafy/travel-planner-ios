//
//  ServiceTermsView.swift
//  Login
//

import DesignSystem
import Navigation
import SwiftUI

/// 서비스 이용약관 본문 시트(`LoginRoute.serviceTerms`). 마이의 "약관 및 정책"이 연다.
///
/// 약관 동의 화면의 "보기"와 같은 화면(`TermsDocumentScreen`·`TermsDocumentContent`)이다.
/// 라우터 시트라 내비게이션 스택은 `RootView` 가 주고, 닫기는 `router` 로 한다.
public struct ServiceTermsView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: ServiceTermsViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: ServiceTermsViewModel
    private let router: any Routing

    public var body: some View {
        TermsDocumentScreen(title: title, onClose: router.dismiss) {
            content
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .loading:
            AppLoadingView()
        case let .loaded(_, url):
            TermsDocumentContent(url: url)
        case .failed:
            AppStatusView(
                icon: .offline,
                title: String(localized: "약관을 불러오지 못했어요", bundle: .module),
                message: String(localized: "연결을 확인하고 다시 시도해주세요.", bundle: .module),
                primaryAction: AppStatusAction(title: String(localized: "다시 시도", bundle: .module)) {
                    Task { await viewModel.load() }
                }
            )
        }
    }

    /// 불러오기 전에는 서버 제목을 모르므로 마이의 행 이름과 같은 이름을 쓴다.
    private var title: String {
        if case let .loaded(title, _) = viewModel.phase {
            return title
        }
        return String(localized: "서비스 이용약관", bundle: .module)
    }
}
