//
//  TripDetailViewStateSampleTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip
import TripInterface

@Suite("상세 샘플")
struct TripDetailViewStateSampleTests {
    @Test
    func sampleFor_확정여행식별자_확정상태() {
        #expect(TripDetailViewState.sample(for: TripDetailViewState.confirmedSampleID).status == .confirmed)
    }

    @Test
    func sampleFor_1인여행식별자_멤버한명() {
        #expect(TripDetailViewState.sample(for: TripDetailViewState.soloSampleID).members.count == 1)
    }

    @Test
    func sampleFor_그밖의식별자_의견받는중() {
        #expect(TripDetailViewState.sample(for: TripID(999)).status == .collectingOpinions)
    }

    @Test
    func sample_후보식별자_중복없음() {
        let ids = TripDetailViewState.sample.candidates.map(\.id)

        #expect(Set(ids).count == ids.count)
    }

    @Test
    func sample_멤버식별자_중복없음() {
        let ids = TripDetailViewState.sample.members.map(\.id)

        #expect(Set(ids).count == ids.count)
    }
}
