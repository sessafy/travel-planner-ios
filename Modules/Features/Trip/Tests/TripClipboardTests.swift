//
//  TripClipboardTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("복사 동작")
@MainActor
struct TripClipboardTests {
    @Test
    func copy_문자열_클립보드에씀() {
        let pasteboard = FakePasteboard()
        let clipboard = TripClipboard(pasteboard: pasteboard)

        clipboard.copy("K7Q2MX")

        #expect(pasteboard.copied == ["K7Q2MX"])
    }

    @Test
    func copy_두번_햅틱트리거가두번오름() {
        let clipboard = TripClipboard(pasteboard: FakePasteboard())

        clipboard.copy("a")
        clipboard.copy("b")

        #expect(clipboard.copyCount == 2)
    }

    @Test
    func copy_문자열_복사완료토스트() {
        let clipboard = TripClipboard(pasteboard: FakePasteboard())

        clipboard.copy("a")

        #expect(clipboard.toast?.title == "복사했어요")
    }

    @Test
    func copy_토스트끔_토스트없이복사() {
        let pasteboard = FakePasteboard()
        let clipboard = TripClipboard(pasteboard: pasteboard)

        clipboard.copy("a", showsToast: false)

        #expect(pasteboard.copied == ["a"])
        #expect(clipboard.toast == nil)
    }
}
