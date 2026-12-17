//
//  TripKakaoShare.swift
//  Trip
//

import Observation

/// 초대 화면·확정 완료 화면·두 팝업이 함께 쓰는 카카오톡 공유 동작. 보내는 동안 버튼을 막고, 실패를 알린다.
///
/// 토스트는 직접 들지 않는다. 전체 화면은 `kakaoShareFailureToast(_:clipboard:)` 로 복사 토스트와 같은 자리에 띄우고,
/// 팝업은 `TripShareFailureText` 로 버튼 아래에 쓴다. 팝업 안에서는 토스트가 카드 안쪽에서 잘리기 때문이다.
@MainActor @Observable
final class TripKakaoShare {
    /// - Parameter offersLinkCopy: 같은 화면에 링크 복사가 있는지. 없으면(여행 만든 직후 화면) 실패 안내가
    ///   링크 복사를 권하지 않는다.
    init(sharer: any TripKakaoSharing, offersLinkCopy: Bool = true) {
        self.sharer = sharer
        self.offersLinkCopy = offersLinkCopy
    }

    /// 메시지를 검증하고 카카오톡을 여는 동안 `true`. 버튼을 막아 두 번 보내지 않게 한다.
    private(set) var isSharing = false
    /// 마지막 실패의 안내 문구. 다시 누르면 지운다.
    private(set) var failureMessage: String?
    /// 실패할 때마다 1씩 는다. 같은 문구로 다시 실패해도 토스트·음성 안내를 다시 내도록 트리거로 쓴다.
    private(set) var failureCount = 0

    @ObservationIgnored private let sharer: any TripKakaoSharing
    @ObservationIgnored private let offersLinkCopy: Bool

    func share(_ message: TripShareMessage) async {
        guard !isSharing else { return }
        isSharing = true
        failureMessage = nil
        defer { isSharing = false }
        do {
            try await sharer.share(message)
        } catch {
            failureMessage = Self.message(for: error, offersLinkCopy: offersLinkCopy)
            failureCount += 1
        }
    }

    private static func message(for error: TripShareError, offersLinkCopy: Bool) -> String {
        switch (error, offersLinkCopy) {
        case (.unavailable, true):
            String(localized: "카카오톡 공유를 준비 중이에요. 링크 복사를 이용해 주세요.", bundle: .module)
        case (.unavailable, false):
            String(localized: "카카오톡 공유를 준비 중이에요. 여행 상세의 동행자 초대에서 다시 시도해 주세요.", bundle: .module)
        case (.failed, true):
            String(localized: "카카오톡으로 공유하지 못했어요. 링크 복사를 이용해 주세요.", bundle: .module)
        case (.failed, false):
            String(localized: "카카오톡으로 공유하지 못했어요. 잠시 후 다시 시도해 주세요.", bundle: .module)
        }
    }
}
