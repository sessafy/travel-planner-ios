//
//  TripNameField.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 이름 칸. 만들기와 수정이 함께 쓴다(Figma「디자인 최종」07_2.3, 26_6.2).
///
/// 라벨 줄 오른쪽에 글자 수("11/15")를 보인다. 15자를 넘겨도 입력을 자르지 않고 안내만 보인다.
/// 입력 중에 값을 바꾸면 한글 조합이 깨지기 때문이다. 만들기·저장 버튼은 ViewModel 이 막는다.
struct TripNameField: View {
    @Binding var name: String
    let isTooLong: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "여행 이름", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
                Spacer(minLength: Layout.labelSpacing)
                Text(TripNameRule.counter(for: name))
                    .appText(\.caption, color: isTooLong ? \.danger : \.textSecondary)
                    .monospacedDigit()
            }
            .accessibilityHidden(true)
            AppUnderlineTextField(text: $name)
                .accessibilityLabel(String(localized: "여행 이름", bundle: .module))
                .accessibilityValue(TripNameRule.counter(for: name))
            if isTooLong {
                Text(String(localized: "이름은 \(TripNameRule.maximumLength)자까지 쓸 수 있어요", bundle: .module))
                    .appText(\.caption, color: \.danger)
            }
        }
    }

    private enum Layout {
        /// `AppUnderlineTextField` 의 라벨 간격과 같다.
        static let labelSpacing: CGFloat = 6
    }
}
