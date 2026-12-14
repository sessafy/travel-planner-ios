//
//  TripKakaoInviteButton.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// "카카오톡으로 초대하기". 초대 화면(08_2.4)과 친구 초대 팝업(33_7.6)이 함께 쓴다.
///
/// 카카오 SDK 가 아직 없어 누르면 아무 일도 하지 않는다. SDK 연동 때 공유 동작을 붙인다.
struct TripKakaoInviteButton: View {
    var size: AppButtonSize = .large

    var body: some View {
        Button {} label: {
            Label {
                Text(String(localized: "카카오톡으로 초대하기", bundle: .module))
            } icon: {
                Image(AppBrandImage.kakaoSymbol)
            }
        }
        .buttonStyle(.appPrimary(size: size))
    }
}
