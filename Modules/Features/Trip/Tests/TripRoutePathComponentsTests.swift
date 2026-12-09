//
//  TripRoutePathComponentsTests.swift
//  TripTests
//

import Domain
import Testing
import TripInterface

@Suite("TripRoute+PathComponents")
struct TripRoutePathComponentsTests {
    @Test
    func init_trips와식별자_상세Route() {
        #expect(TripRoute(pathComponents: ["trips", "42"]) == .detail(id: TripID(42)))
    }

    @Test
    func init_숫자가아닌식별자_nil() {
        #expect(TripRoute(pathComponents: ["trips", "abc"]) == nil)
    }

    @Test(arguments: ["-1", "+1", "0", " 1"])
    func init_부호나0인식별자_nil(segment: String) {
        #expect(TripRoute(pathComponents: ["trips", segment]) == nil)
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

    // MARK: 초대 링크

    @Test
    func initInvitation_invite와코드_초대Route() {
        #expect(TripRoute(invitationPathComponents: ["invite", "K7Q2MX"]) == .invitation(code: "K7Q2MX"))
    }

    @Test
    func initInvitation_소문자코드_그대로둠() {
        #expect(TripRoute(invitationPathComponents: ["invite", "k7q2mx"]) == .invitation(code: "k7q2mx"))
    }

    @Test
    func initInvitation_대문자invite_초대Route() {
        #expect(TripRoute(invitationPathComponents: ["Invite", "K7Q2MX"]) == .invitation(code: "K7Q2MX"))
    }

    @Test(arguments: [["invite"], ["invite", ""], ["invite", "A", "B"], ["trips", "1"], []])
    func initInvitation_형식이다름_nil(components: [String]) {
        #expect(TripRoute(invitationPathComponents: components) == nil)
    }

    @Test
    func init_초대세그먼트_nil() {
        #expect(TripRoute(pathComponents: ["invite", "K7Q2MX"]) == nil)
    }
}
