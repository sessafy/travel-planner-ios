//
//  TripPlaceFormFields.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 장소명·주소·메모 입력 3개. 계획자의 후보 추가·수정 팝업과 동행자의 장소 제안이 함께 쓴다(계획 D12).
///
/// 팝업(3.2 추가, 3.5 수정)은 테두리 상자 입력칸(`.boxed`), 장소 제안(7.5)은 밑줄 입력칸(`.underline`)이다.
/// 플레이스홀더는 화면마다 문구가 달라 받는다.
/// 최대 길이(`TripPlaceRule`)를 넘기면 입력을 자르지 않고 칸 아래에 안내한다. 자르면 한글 조합이 깨진다.
struct TripPlaceFormFields: View {
    enum Style {
        case underline
        case boxed
    }

    @Binding var name: String
    @Binding var address: String
    @Binding var memo: String
    var addressPlaceholder = ""
    let memoPlaceholder: String
    var style = Style.boxed

    var body: some View {
        switch style {
        case .underline:
            VStack(alignment: .leading, spacing: Layout.underlineFieldSpacing) {
                underlineField(Self.nameLabel, text: $name, error: nameError)
                underlineField(Self.addressLabel, text: $address, placeholder: addressPlaceholder, error: addressError)
                underlineField(Self.memoLabel, text: $memo, placeholder: memoPlaceholder, error: memoError)
            }
        case .boxed:
            VStack(alignment: .leading, spacing: Layout.boxedFieldSpacing) {
                AppTextField(
                    title: Self.nameLabel,
                    placeholder: "",
                    text: $name,
                    state: nameError.map(AppFieldState.error) ?? .normal
                )
                AppTextField(
                    title: Self.addressLabel,
                    placeholder: addressPlaceholder,
                    text: $address,
                    state: addressError.map(AppFieldState.error) ?? .normal
                )
                TripMemoField(
                    title: Self.memoLabel,
                    placeholder: memoPlaceholder,
                    text: $memo,
                    errorMessage: memoError
                )
            }
        }
    }

    private var nameError: String? {
        TripPlaceRule.nameError(for: name)
    }

    private var addressError: String? {
        TripPlaceRule.addressError(for: address)
    }

    private var memoError: String? {
        TripPlaceRule.memoError(for: memo)
    }

    private func underlineField(
        _ label: String,
        text: Binding<String>,
        placeholder: String = "",
        error: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: Layout.errorSpacing) {
            AppUnderlineTextField(label: label, text: text, placeholder: placeholder)
            if let error {
                Text(error)
                    .appText(\.caption, color: \.danger)
            }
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
        /// 장소 제안 화면(7.5)의 섹션 간격과 같다.
        static let underlineFieldSpacing: CGFloat = 24
        /// 팝업 시안(3.2·3.5): 입력칸 사이 16.
        static let boxedFieldSpacing: CGFloat = 16
        /// 밑줄과 안내 사이. 여행 이름 칸(`TripNameField`)과 같다.
        static let errorSpacing: CGFloat = 6
    }
}
