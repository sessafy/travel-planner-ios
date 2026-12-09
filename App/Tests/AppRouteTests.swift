//
//  AppRouteTests.swift
//  TravelPlannerTests
//

import Domain
import LoginInterface
import MyInterface
import Navigation
import Testing
@testable import TravelPlanner
import TripInterface

@Suite("AppRoute")
struct AppRouteTests {
    @Test("TripRoute 는 trip 으로 감싼다")
    func init_tripRoute_wrapsAsTrip() {
        #expect(AppRoute(TripRoute.detail(id: TripID(1))) == .trip(.detail(id: TripID(1))))
    }

    @Test("LoginRoute 는 login 으로 감싼다")
    func init_loginRoute_wrapsAsLogin() {
        #expect(AppRoute(LoginRoute.termsAgreement(.reagreement)) == .login(.termsAgreement(.reagreement)))
    }

    @Test("MyRoute 는 my 로 감싼다")
    func init_myRoute_wrapsAsMy() {
        #expect(AppRoute(MyRoute.profileEdit) == .my(.profileEdit))
    }

    @Test("앱이 모르는 Route 면 nil 이다")
    func init_unknownRoute_returnsNil() {
        #expect(AppRoute(UnknownRoute.somewhere) == nil)
    }
}

private enum UnknownRoute: Route {
    case somewhere
}
