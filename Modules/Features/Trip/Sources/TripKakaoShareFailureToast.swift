//
//  TripKakaoShareFailureToast.swift
//  Trip
//

import DesignSystem
import SwiftUI

extension View {
    /// 전체 화면에서 카카오톡 공유 실패를 토스트로 알린다.
    ///
    /// 토스트 표시기를 따로 두면 복사 토스트와 겹쳐 그려진다. 그래서 복사 동작(`copyFeedback(_:)`)의 토스트 자리에
    /// 써서 표시기를 하나로 둔다. 새 토스트가 앞의 것을 바꾼다.
    func kakaoShareFailureToast(_ share: TripKakaoShare, clipboard: TripClipboard) -> some View {
        onChange(of: share.failureCount) {
            guard let message = share.failureMessage else { return }
            clipboard.toast = .error(message)
        }
    }
}
