//
//  TripPopupCopyLinkButton.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 팝업 안의 "링크 복사" 버튼. 누르면 잠깐 "복사했어요"로 바뀐다.
///
/// 팝업 안에서는 토스트가 카드 안쪽 아래에 떠 버튼을 가리고 카드 모서리에서 잘린다. 그래서 복사 결과를
/// 토스트 대신 버튼 문구로 알린다. 친구 초대 팝업(33_7.6)과 일정 공유 팝업(5.8)이 함께 쓴다.
/// 복사는 `TripClipboard.copy(_:showsToast:)` 에 `false` 를 넘겨 부른다.
struct TripPopupCopyLinkButton: View {
    let copy: () -> Void

    /// 누를 때마다 1씩 는다. 문구를 되돌리는 타이머가 누를 때마다 다시 재도록 `task(id:)` 에 쓴다.
    @State private var copiedCount = 0
    @State private var isShowingCopied = false

    var body: some View {
        Button {
            copy()
            copiedCount += 1
            isShowingCopied = true
            // 포커스된 버튼의 문구가 바뀌어도 VoiceOver 는 다시 읽지 않는다. 토스트처럼 직접 알린다.
            AppAccessibility.announce(String(localized: "복사했어요", bundle: .module))
        } label: {
            Text(isShowingCopied
                ? String(localized: "복사했어요", bundle: .module)
                : String(localized: "링크 복사", bundle: .module))
                .contentTransition(.opacity)
        }
        .buttonStyle(.appSecondary(size: .sheet))
        .animation(.default, value: isShowingCopied)
        .task(id: copiedCount) {
            guard copiedCount > 0 else { return }
            // 취소는 다시 눌렀거나 팝업이 닫혔다는 뜻이다. 새 타이머가 맡거나 되돌릴 문구가 없다.
            guard await (try? Task.sleep(for: .seconds(Timing.copiedSeconds))) != nil else { return }
            isShowingCopied = false
        }
    }

    private enum Timing {
        /// "복사했어요"를 보이는 시간(초). 토스트가 떠 있는 시간과 비슷하게 둔다.
        static let copiedSeconds = 2
    }
}
