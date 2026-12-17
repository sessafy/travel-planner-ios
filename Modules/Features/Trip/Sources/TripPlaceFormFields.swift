//
//  TripPlaceFormFields.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 장소명·주소·메모 입력 3개. 계획자의 후보 추가·수정 팝업(3.2·3.5)이 함께 쓴다(계획 D12).
/// 플레이스홀더는 화면마다 문구가 달라 받는다.
struct TripPlaceFormFields: View {
    @Binding var name: String
    @Binding var address: String
    @Binding var memo: String
    var addressPlaceholder = ""
    let memoPlaceholder: String

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.fieldSpacing) {
            AppTextField(title: Self.nameLabel, placeholder: "", text: $name)
            AppTextField(title: Self.addressLabel, placeholder: addressPlaceholder, text: $address)
            TripMemoField(title: Self.memoLabel, placeholder: memoPlaceholder, text: $memo)
        }
    }

    /// 장소명이 비었는지. 공백만 있어도 빈 값으로 본다. 비었으면 제출 버튼을 끈다.
    static func isNameEmpty(_ name: String) -> Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static var nameLabel: String {
        String(localized: "장소명 *", bundle: .module)
    }

    private static var addressLabel: String {
        String(localized: "주소", bundle: .module)
    }

    private static var memoLabel: String {
        String(localized: "메모", bundle: .module)
    }

    private enum Layout {
        /// 팝업 시안(3.2·3.5): 입력칸 사이 16.
        static let fieldSpacing: CGFloat = 16
    }
}
