//
//  TripClipboard.swift
//  Trip
//

import DesignSystem
import Observation
import SwiftUI

/// 초대 화면과 확정 완료 화면이 함께 쓰는 복사 동작. 클립보드에 쓰고 "복사했어요" 토스트와 햅틱을 낸다.
///
/// 화면은 `@State` 로 들고 `copyFeedback(_:)` 으로 토스트·햅틱을 붙인다.
@MainActor @Observable
final class TripClipboard {
    init(pasteboard: any TripPasteboard) {
        self.pasteboard = pasteboard
    }

    /// 복사할 때마다 1씩 는다. 햅틱 트리거로 쓴다.
    private(set) var copyCount = 0
    /// 화면의 토스트. 표시기를 하나로 두려고 카카오톡 공유 실패도 여기에 쓴다(`kakaoShareFailureToast(_:clipboard:)`).
    var toast: AppToast?

    private let pasteboard: any TripPasteboard

    /// - Parameter showsToast: 팝업 안처럼 토스트가 잘리는 곳은 `false` 를 넘기고 버튼 문구로 알린다
    ///   (`TripPopupCopyLinkButton`). 햅틱은 그대로 낸다.
    func copy(_ text: String, showsToast: Bool = true) {
        pasteboard.copy(text)
        copyCount += 1
        if showsToast {
            toast = .success(String(localized: "복사했어요", bundle: .module))
        }
    }
}

extension View {
    /// `TripClipboard.copy(_:)` 결과를 토스트와 성공 햅틱으로 보인다.
    func copyFeedback(_ clipboard: TripClipboard) -> some View {
        appToast(Bindable(clipboard).toast)
            .sensoryFeedback(.success, trigger: clipboard.copyCount)
    }
}
