//
//  CatalogInputPopup.swift
//  DesignSystemDemo
//

import DesignSystem
import SwiftUI

/// 입력 칸이 있는 팝업. `AppPopup` 이 실제로 쓰는 스크롤·높이 맞춤 갈래를 손으로 확인하는 용도다.
///
/// 스냅샷 테스트는 `ImageRenderer` 제약으로 스크롤을 끈 갈래만 찍는다. 확인 절차:
/// 1. 맨 아래 "메모" 칸을 누른다. 키보드가 올라와 카드가 줄고 카드 안에서 스크롤돼야 한다.
/// 2. 키보드가 올라온 뒤에도 포커스가 메모 칸에 남아 글자가 입력돼야 한다(키보드가 내려가면 안 된다).
/// 3. 큰 Dynamic Type(접근성 크기)에서 1~2 를 되풀이한다.
/// 4. 팝업이 떠 있는 채로 화면이 사라질 때 상태를 비우는지(결정 D8) 본다. 딤이 뒤로 가기와 탭 바를 덮으므로
///    카탈로그가 아니라 앱에서 딥링크로 화면을 닫는다. 홈 탭에서 여행 상세 → 더보기 → 여행 삭제로 팝업을 띄운 채
///    `xcrun simctl openurl booted travelplanner://home` 을 연다. 상세가 닫히며 팝업도 사라져야 하고,
///    다시 상세에서 여행 삭제를 고르면 팝업이 다시 떠야 한다.
struct CatalogInputPopup: View {
    let onClose: () -> Void

    @State private var name = ""
    @State private var address = ""
    @State private var memo = ""
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.lg) {
            Text("여행지 추가")
                .appText(\.titleMedium, color: \.textPrimary)
            AppTextField(title: "장소명", placeholder: "장소 이름", text: $name)
            AppTextField(title: "주소", placeholder: "주소", text: $address)
            AppTextField(title: "메모", placeholder: "같이 보고 싶은 이유", text: $memo)
            Button("닫기", action: onClose)
                .buttonStyle(.appPrimary(size: .sheet))
        }
    }
}
