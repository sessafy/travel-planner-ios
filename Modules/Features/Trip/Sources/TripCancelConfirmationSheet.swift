//
//  TripCancelConfirmationSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 확정 취소 확인 시트(시안 86:2034).
///
/// 서버 연동 전이라 두 버튼 모두 시트를 닫기만 한다. 상태는 바뀌지 않는다.
public struct TripCancelConfirmationSheet: View {
    public init(router: any Routing) {
        self.router = router
    }

    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "확정을 취소할까요?", bundle: .module),
                // 시안 텍스트 노드가 잘려 있어 뒷부분은 계획에서 정한 문구로 끝맺는다.
                message: String(
                    localized: "'의견 받는 중'으로 돌아가요. 숨겨진 후보가 다시 보이고, 일정과 반응을 다시 수정할 수 있어요.",
                    bundle: .module
                )
            ) {
                Button(String(localized: "닫기", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appMuted)
                Button(String(localized: "확정 취소", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appDestructive)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
