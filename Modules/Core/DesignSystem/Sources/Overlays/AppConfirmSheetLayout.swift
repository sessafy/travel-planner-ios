//
//  AppConfirmSheetLayout.swift
//  DesignSystem
//
//  확인류 바텀시트(같은 이름 안내·삭제·확정·확정 취소·확정 불가)의 공통 틀.
//

import SwiftUI

/// 제목·설명·상세(카드나 안내 문구)·가로 버튼 두 개로 된 확인 시트 내용.
///
/// 시스템 alert(`AppDialog`)로는 시안의 회색 카드와 채움 버튼을 그릴 수 없어 시트로 띄운다.
/// 높이 맞춤은 하지 않는다. 호출부가 `AppFittedSheet { AppConfirmSheetLayout(...) }`로 감싼다.
///
/// ```swift
/// AppFittedSheet {
///     AppConfirmSheetLayout(title: "삭제할까요?", message: "되돌릴 수 없어요.") {
///         AppSummaryCard { AppKeyValueRow(title: "받은 반응", value: "2개") }
///     } actions: {
///         Button("취소") {}.buttonStyle(.appMuted)
///         Button("삭제") {}.buttonStyle(.appDestructive)
///     }
/// }
/// ```
public struct AppConfirmSheetLayout<Detail: View, Actions: View>: View {
    public init(
        title: String,
        message: String? = nil,
        @ViewBuilder detail: () -> Detail = { EmptyView() },
        @ViewBuilder actions: () -> Actions
    ) {
        self.title = title
        self.message = message
        self.detail = detail()
        self.actions = actions()
    }

    public let title: String
    public var message: String?
    private let detail: Detail
    private let actions: Actions

    @Environment(\.theme) private var theme

    public var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
            VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
                Text(title)
                    .appText(\.titleMedium, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let message {
                    Text(message)
                        .appText(\.bodyRelaxed, color: \.textSecondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            detail

            // 두 버튼이 폭을 반씩 나눈다. 각 버튼 스타일이 `isFullWidth`로 남은 폭을 채운다.
            HStack(spacing: theme.metrics.spacing.sm) {
                actions
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
