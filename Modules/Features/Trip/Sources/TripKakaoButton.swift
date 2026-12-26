//
//  TripKakaoButton.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 카카오 심볼이 붙은 노란 버튼. 초대 화면(08_2.4), 친구 초대 팝업(33_7.6), 확정 완료 화면, 일정 공유 팝업(5.8)이 함께 쓴다.
///
/// 누르면 `share` 의 `message` 를 카카오톡으로 보낸다. 메시지를 검증하는 서버 호출이 끝날 때까지
/// 심볼 자리에 진행 표시를 두고 버튼을 막는다. 메시지를 만들 여행을 아직 읽는 중(`message` 가 `nil`)일 때도 같다. 느린 네트워크에서 멈춘 것처럼 보이지 않게 하기 위해서다.
struct TripKakaoButton: View {
    var title = String(localized: "카카오톡으로 초대하기", bundle: .module)
    var size: AppButtonSize = .large
    let share: TripKakaoShare
    let message: TripShareMessage?

    var body: some View {
        Button {
            guard let message else { return }
            Task { await share.share(message) }
        } label: {
            Label {
                Text(title)
            } icon: {
                if share.isSharing {
                    ProgressView()
                        .accessibilityLabel(String(localized: "카카오톡 여는 중", bundle: .module))
                } else if message == nil {
                    ProgressView()
                        .accessibilityLabel(String(localized: "진행 중", bundle: .module))
                } else {
                    Image(AppBrandImage.kakaoSymbol)
                }
            }
        }
        .buttonStyle(.appPrimary(size: size))
        .disabled(share.isSharing || message == nil)
    }
}
