//
//  TripCandidateDeleteSheetTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("후보 삭제 시트 제목")
@MainActor
struct TripCandidateDeleteSheetTests {
    @Test
    func title_후보있음_이름을넣어물음() {
        let candidate = TripCandidate(
            id: "beach",
            name: "해변",
            dayNumber: 1,
            address: "",
            proposer: "",
            memo: nil,
            likeCount: 0,
            dislikeCount: 0,
            myReaction: nil
        )

        #expect(TripCandidateDeleteSheet.title(for: candidate) == "해변을 삭제할까요?")
    }

    @Test
    func title_후보없음_이름없이물음() {
        #expect(TripCandidateDeleteSheet.title(for: nil) == "이 후보를 삭제할까요?")
    }

    @Test(arguments: ["해변 ", "  해변", "\n해변\t"])
    func title_이름앞뒤공백_공백을빼고조사를붙임(name: String) {
        let candidate = TripCandidate(
            id: "beach",
            name: name,
            dayNumber: 1,
            address: "",
            proposer: "",
            memo: nil,
            likeCount: 0,
            dislikeCount: 0,
            myReaction: nil
        )

        #expect(TripCandidateDeleteSheet.title(for: candidate) == "해변을 삭제할까요?")
    }
}
