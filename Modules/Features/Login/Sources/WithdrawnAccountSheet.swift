//
//  WithdrawnAccountSheet.swift
//  Login
//

import DesignSystem
import Navigation
import SwiftUI

/// 탈퇴 처리된 계정으로 로그인하면 로그인 화면 위에 뜨는 시트(디자인 최종 04_1.4).
///
/// "확인"과 드래그 닫기는 같은 결과(닫기)라 드래그를 막지 않는다.
/// "고객센터 문의"는 목적지가 정해지지 않아 동작이 비어 있다.
public struct WithdrawnAccountSheet: View {
    public init(router: any Routing) {
        self.router = router
    }

    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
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
        .toolbar(.hidden, for: .navigationBar)
    }
}
