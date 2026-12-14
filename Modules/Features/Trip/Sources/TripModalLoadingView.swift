//
//  TripModalLoadingView.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 전체 화면 모달의 처음 읽는 중 화면. 진행 표시와, 완료 레이아웃(`AppCompletionLayout`)과 같은 자리의 닫기 버튼.
///
/// 오프라인이면 요청 타임아웃과 재시도가 끝날 때까지 기다려야 해서, 그동안에도 모달을 닫을 수 있게 한다.
struct TripModalLoadingView: View {
    let onClose: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ProgressView()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topTrailing) {
                AppIconButton(
                    icon: .close,
                    accessibilityLabel: String(localized: "닫기", bundle: .module),
                    action: onClose
                )
                .padding(.trailing, theme.metrics.spacing.sm)
            }
    }
}
