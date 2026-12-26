//
//  TripCandidateDeletePopupTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("후보 삭제 팝업 제목")
@MainActor
struct TripCandidateDeletePopupTests {
    @Test(arguments: ["해변", "해변 ", "  해변", "\n해변\t"])
    func title_이름앞뒤공백_공백을빼고조사를붙임(name: String) {
        #expect(TripCandidateDeletePopup.title(for: name) == "해변을 삭제할까요?")
    }
}
