//
//  FakePasteboard.swift
//  TripTests
//

@testable import Trip

/// 쓴 문자열을 기록만 하는 클립보드.
@MainActor
final class FakePasteboard: TripPasteboard {
    private(set) var copied: [String] = []

    func copy(_ text: String) {
        copied.append(text)
    }
}
