//
//  WithdrawnAccountPopup.swift
//  Login
//

import DesignSystem
import Navigation
import SwiftUI

/// 탈퇴 처리된 계정으로 로그인하면 로그인 화면 위 가운데 뜨는 팝업(디자인 최종 04_1.4).
///
/// 카드와 딤 배경은 띄우는 쪽이 `appPopup` 으로 그린다(`PresentationStyle.popup`). 이 뷰는 카드 내용만 그린다.
/// "확인"과 딤 누르기는 같은 결과(닫기)라 딤으로 닫는 것을 막지 않는다.
/// "고객센터 문의"는 목적지가 정해지지 않아 동작이 비어 있다.
public struct WithdrawnAccountPopup: View {
    public init(router: any Routing) {
        self.router = router
    }

    private let router: any Routing

    public var body: some View {
        AppConfirmSheetLayout(
            title: String(localized: "탈퇴 처리된 계정이에요", bundle: .module),
            message: String(
                localized: "복구는 고객센터로 문의해주세요. 탈퇴 후 30일까지 복구할 수 있고, 닉네임과 프로필이 돌아와요.",
                bundle: .module
            )
        ) {
            Button(String(localized: "확인", bundle: .module)) { router.dismiss() }
                .buttonStyle(.appMuted)
            Button(String(localized: "고객센터 문의", bundle: .module)) {}
                .buttonStyle(.appPrimary(size: .sheet))
        }
    }
}
