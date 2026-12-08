//
//  TripPlaceSuggestView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 동행자의 장소 제안(시안 86:2187). 장소명·주소·메모를 받아 후보로 제안한다.
///
/// 서버 연동 전이라 실제로 제안하지는 않고 이전 화면으로 돌아간다.
public struct TripPlaceSuggestView: View {
    public init(state: TripDetailViewState, router: any Routing) {
        self.state = state
        self.router = router
    }

    // 서버 연동 때 제안을 보낼 여행이다.
    private let state: TripDetailViewState
    private let router: any Routing

    // 시안처럼 장소명을 미리 채워 "제안하기"가 켜진 상태를 바로 본다.
    @State private var name = String(localized: "주문진 수산시장", bundle: .module)
    @State private var address = ""
    @State private var memo = ""
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                header
                TripPlaceFormFields(
                    name: $name,
                    address: $address,
                    memo: $memo,
                    addressPlaceholder: String(localized: "주소를 입력해주세요", bundle: .module),
                    memoPlaceholder: String(localized: "같이 가고 싶은 이유를 적어주세요", bundle: .module)
                )
                Text(String(localized: "제안한 후보는 계획자만 수정·삭제할 수 있어요", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "장소 제안", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        .safeAreaInset(edge: .bottom) {
            // 제안 저장은 서버 연동 때 붙인다.
            Button(String(localized: "제안하기", bundle: .module), action: router.pop)
                .buttonStyle(.appPrimary(size: .large))
                .disabled(TripPlaceFormFields.isNameEmpty(name))
                .padding(.horizontal, Layout.horizontalPadding)
                .padding(.vertical, Layout.ctaVerticalPadding)
                .background(theme.colors.background)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: theme.metrics.spacing.md) {
            VStack(alignment: .leading, spacing: Layout.titleSpacing) {
                Text(String(localized: "가고 싶은 곳을\n제안해주세요", bundle: .module))
                    .appText(\.titleLarge, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(String(localized: "제안한 장소도 모두의 반응을 받아요", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            AppIllustrationPlaceholder()
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let topPadding: CGFloat = 16
        static let bottomPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 24
        static let titleSpacing: CGFloat = 8
        static let illustrationWidth: CGFloat = 84
        static let illustrationHeight: CGFloat = 68
        static let ctaVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TripPlaceSuggestView(state: .sample, router: Router())
    }
    .theme(.standard)
}
