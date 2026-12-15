//
//  TripKakaoButton.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 카카오 심볼이 붙은 노란 버튼. 초대 화면(08_2.4), 친구 초대 팝업(33_7.6), 일정 공유 팝업(5.8)이 함께 쓴다.
///
/// 카카오 SDK 가 아직 없어 누르면 아무 일도 하지 않는다. SDK 연동 때 공유 동작을 붙인다.
struct TripKakaoButton: View {
    var title = String(localized: "카카오톡으로 초대하기", bundle: .module)
    var size: AppButtonSize = .large

    var body: some View {
        Button {} label: {
            Label {
                Text(title)
            } icon: {
                Image(AppBrandImage.kakaoSymbol)
            }
        }
        .buttonStyle(.appPrimary(size: size))
    }
}
