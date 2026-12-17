//
//  TripShareFailureText.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 팝업 버튼 아래의 공유 실패 안내. 팝업 안에서는 토스트 대신 이것을 쓴다(`TripKakaoShare`).
///
/// 나타나는 텍스트는 VoiceOver 가 읽지 않으므로 실패할 때마다 직접 알린다(`TripPopupCopyLinkButton` 과 같다).
struct TripShareFailureText: View {
    let share: TripKakaoShare

    var body: some View {
        // 실패 문구가 없어도 `onChange` 가 붙어 있도록 늘 있는 컨테이너에 단다.
        VStack(spacing: 0) {
            if let message = share.failureMessage {
                Text(message)
                    .appText(\.caption, color: \.danger)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: share.failureCount) {
            guard let message = share.failureMessage else { return }
            AppAccessibility.announce(message)
        }
    }
}
