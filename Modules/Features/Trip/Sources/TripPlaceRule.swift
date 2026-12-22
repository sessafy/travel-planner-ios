//
//  TripPlaceRule.swift
//  Trip
//

import Foundation

/// 장소 입력 규칙. 서버 명세(장소명 30자, 주소 60자, 메모 100자)와 같다. 후보 추가·제안·수정이 함께 쓴다.
///
/// 서버에는 앞뒤 공백을 지운 값을 보내므로 길이도 그 기준으로 잰다.
enum TripPlaceRule {
    static let maximumNameLength = 30
    static let maximumAddressLength = 60
    static let maximumMemoLength = 100

    /// 세 값이 모두 최대 길이 안인지. 아니면 제출 버튼을 끈다.
    static func isWithinLimits(name: String, address: String, memo: String) -> Bool {
        !exceeds(name, maximumNameLength)
            && !exceeds(address, maximumAddressLength)
            && !exceeds(memo, maximumMemoLength)
    }

    /// 장소명이 길 때의 안내. 길지 않으면 `nil`.
    static func nameError(for name: String) -> String? {
        guard exceeds(name, maximumNameLength) else { return nil }
        return String(localized: "장소명은 \(maximumNameLength)자까지 쓸 수 있어요", bundle: .module)
    }

    /// 주소가 길 때의 안내. 길지 않으면 `nil`.
    static func addressError(for address: String) -> String? {
        guard exceeds(address, maximumAddressLength) else { return nil }
        return String(localized: "주소는 \(maximumAddressLength)자까지 쓸 수 있어요", bundle: .module)
    }

    /// 메모가 길 때의 안내. 길지 않으면 `nil`.
    static func memoError(for memo: String) -> String? {
        guard exceeds(memo, maximumMemoLength) else { return nil }
        return String(localized: "메모는 \(maximumMemoLength)자까지 쓸 수 있어요", bundle: .module)
    }

    private static func exceeds(_ text: String, _ maximumLength: Int) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).count > maximumLength
    }
}
