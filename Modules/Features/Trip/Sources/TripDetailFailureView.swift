//
//  TripDetailFailureView.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 여행 상세를 처음 읽지 못했을 때. 없는 여행이면 다시 시도해도 같아 버튼을 숨긴다.
struct TripDetailFailureView: View {
    let error: TripError
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: Layout.spacing) {
            Text(error.message)
                .appText(\.bodyMedium, color: \.textPrimary)
                .multilineTextAlignment(.center)
            if error != .notFound {
                Button(String(localized: "다시 시도", bundle: .module), action: onRetry)
                    .buttonStyle(.appPrimary(size: .large))
            }
        }
        .padding(.horizontal, Layout.horizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private enum Layout {
        static let spacing: CGFloat = 16
        static let horizontalPadding: CGFloat = 20
    }
}
