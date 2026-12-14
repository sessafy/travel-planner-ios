//
//  TripCandidateSubmitButton.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 후보 추가·장소 제안의 제출 버튼.
///
/// 기존 후보를 읽는 동안(`isLoading`)은 같은 이름 확인을 건너뛰지 않으려고 막는다. 그 이유를 보이려고 문구를 가리고
/// 그 자리에 진행 표시를 두며, VoiceOver 에는 "진행 중" 을 읽힌다. `AsyncButton` 의 `.replacesLabel` 과 같은 모양이다.
struct TripCandidateSubmitButton: View {
    let title: String
    let isLoading: Bool
    let isEnabled: Bool
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            Text(title)
                .opacity(isLoading ? 0 : 1)
                .overlay {
                    if isLoading {
                        ProgressView()
                            .tint(theme.colors.onAccent)
                    }
                }
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(!isEnabled)
        .accessibilityValue(isLoading ? String(localized: "진행 중", bundle: .module) : "")
    }
}
