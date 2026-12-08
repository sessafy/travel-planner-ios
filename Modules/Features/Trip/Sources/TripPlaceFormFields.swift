//
//  TripPlaceFormFields.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 장소명·주소·메모 입력 3개. 계획자의 후보 추가 시트와 동행자의 장소 제안(7.6)이 함께 쓴다(계획 D12).
///
/// 플레이스홀더는 화면마다 문구가 달라 받는다.
struct TripPlaceFormFields: View {
    @Binding var name: String
    @Binding var address: String
    @Binding var memo: String
    var addressPlaceholder = ""
    let memoPlaceholder: String

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.fieldSpacing) {
            AppUnderlineTextField(label: String(localized: "장소명 *", bundle: .module), text: $name)
            AppUnderlineTextField(
                label: String(localized: "주소", bundle: .module),
                text: $address,
                placeholder: addressPlaceholder
            )
            AppUnderlineTextField(
                label: String(localized: "메모", bundle: .module),
                text: $memo,
                placeholder: memoPlaceholder
            )
        }
    }

    /// 장소명이 비었는지. 공백만 있어도 빈 값으로 본다. 비었으면 제출 버튼을 끈다.
    static func isNameEmpty(_ name: String) -> Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private enum Layout {
        /// 후보 추가 시트의 섹션 간격과 같다. 시트가 입력 사이 간격을 그대로 유지한다.
        static let fieldSpacing: CGFloat = 24
    }
}
