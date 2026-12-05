//
//  AppRouteTests.swift
//  TravelPlannerTests
//

import Navigation
import Testing
@testable import TravelPlanner
import TripInterface

@Suite("AppRoute")
struct AppRouteTests {
    @Test("TripRoute 는 trip 으로 감싼다")
    func init_tripRoute_wrapsAsTrip() {
        #expect(AppRoute(TripRoute.detail(id: TripID("1"))) == .trip(.detail(id: TripID("1"))))
    }

    @Test("앱이 모르는 Route 면 nil 이다")
    func init_unknownRoute_returnsNil() {
        #expect(AppRoute(UnknownRoute.somewhere) == nil)
    }
}

private enum UnknownRoute: Route {
    case somewhere
}
