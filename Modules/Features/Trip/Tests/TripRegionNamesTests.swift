//
//  TripRegionNamesTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripRegionNames")
struct TripRegionNamesTests {
    @Test
    func init_도지역_전체이름에서시도를뗀다() {
        let names = TripRegionNames(.gangneung)

        #expect(names == TripRegionNames(province: "강원", city: "강릉"))
    }

    @Test
    func init_특별시_두칸모두같은이름() {
        let names = TripRegionNames(.seoul)

        #expect(names == TripRegionNames(province: "서울", city: "서울"))
    }

    @Test
    func init_전체이름이시군으로끝나지않음_전체이름을시도로() {
        let names = TripRegionNames(Region(code: "0", name: "세종", fullName: "세종특별자치시"))

        #expect(names == TripRegionNames(province: "세종특별자치시", city: "세종"))
    }
}
