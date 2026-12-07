//
//  TripConfirmedSummaryTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("확정 완료 요약 문구")
struct TripConfirmedSummaryTests {
    @Test
    func memberText_정원미달_더초대안내를붙임() {
        #expect(TripConfirmedSummary.memberText(memberCount: 3, capacity: 4) == "멤버 3/4명 · 자리가 남아 있어 더 초대할 수 있어요")
    }

    @Test
    func memberText_정원참_인원만() {
        #expect(TripConfirmedSummary.memberText(memberCount: 4, capacity: 4) == "멤버 4/4명")
    }

    @Test
    func tripText_확정샘플_지역기간장소수() {
        #expect(TripConfirmedSummary.tripText(for: .confirmedSample) == "강원 강릉 · 12.27 - 12.29 · 장소 5곳")
    }
}
