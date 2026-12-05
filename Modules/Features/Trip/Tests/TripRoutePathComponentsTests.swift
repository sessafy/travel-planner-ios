//
//  TripRoutePathComponentsTests.swift
//  TripTests
//

import Testing
import TripInterface

@Suite("TripRoute+PathComponents")
struct TripRoutePathComponentsTests {
    @Test
    func init_trips와식별자_상세Route() {
        #expect(TripRoute(pathComponents: ["trips", "42"]) == .detail(id: TripID("42")))
    }

    @Test
    func init_tripsNew_만들기Route() {
        #expect(TripRoute(pathComponents: ["trips", "new"]) == .create)
    }

    @Test
    func init_식별자없음_nil() {
        #expect(TripRoute(pathComponents: ["trips"]) == nil)
    }

    @Test
    func init_빈식별자_nil() {
        #expect(TripRoute(pathComponents: ["trips", ""]) == nil)
    }

    @Test
    func init_알수없는세그먼트_nil() {
        #expect(TripRoute(pathComponents: ["items", "1"]) == nil)
    }

    @Test
    func init_빈경로_nil() {
        #expect(TripRoute(pathComponents: []) == nil)
    }

    @Test
    func init_남는세그먼트_nil() {
        #expect(TripRoute(pathComponents: ["trips", "1", "x"]) == nil)
    }
}
