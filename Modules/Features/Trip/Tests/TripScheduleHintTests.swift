//
//  TripScheduleHintTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

@Suite("일정 안내 문구")
@MainActor
struct TripScheduleHintTests {
    private static let rule = "확정하면 순서를 바꿀 수 없어요"

    private func day(_ title: String, placeCount: Int) -> TripScheduleDay {
        TripScheduleDay(
            id: title.count,
            title: title,
            dateText: "",
            places: (0 ..< placeCount).map { TripSchedulePlace(id: ScheduleItemID(Int64($0)), name: "", address: nil) }
        )
    }

    @Test
    func text_빈날없음_확정규칙만() {
        let days = [day("첫째 날", placeCount: 1), day("둘째 날", placeCount: 2)]

        #expect(TripScheduleHint.text(for: days) == Self.rule)
    }

    @Test
    func text_하루비어있음_그날안내후규칙() {
        let days = [day("첫째 날", placeCount: 3), day("셋째 날", placeCount: 0)]

        #expect(TripScheduleHint.text(for: days) == "셋째 날 일정이 비어 있어요 · \(Self.rule)")
    }

    @Test
    func text_여러날비어있음_모두나열() {
        let days = [day("첫째 날", placeCount: 0), day("둘째 날", placeCount: 1), day("셋째 날", placeCount: 0)]
        let text = TripScheduleHint.text(for: days)

        #expect(text.hasPrefix("첫째 날"))
        #expect(text.contains("셋째 날 일정이 비어 있어요"))
        #expect(!text.contains("둘째 날"))
        #expect(text.hasSuffix(Self.rule))
    }

    @Test
    func text_일정없음_확정규칙만() {
        #expect(TripScheduleHint.text(for: []) == Self.rule)
    }

    @Test
    func isScheduleEmpty_모든날비어있음_true() {
        let days = [day("첫째 날", placeCount: 0), day("둘째 날", placeCount: 0)]

        #expect(TripScheduleHint.isScheduleEmpty(days))
    }

    @Test
    func isScheduleEmpty_한곳이라도있음_false() {
        let days = [day("첫째 날", placeCount: 0), day("둘째 날", placeCount: 1)]

        #expect(!TripScheduleHint.isScheduleEmpty(days))
    }
}
