//
//  TripInviteLinkTests.swift
//  TripTests
//

import Foundation
import Testing
@testable import Trip
import TripInterface

@Suite("TripInviteLink")
struct TripInviteLinkTests {
    @Test
    func make_스킴과코드_커스텀스킴초대링크() {
        #expect(TripInviteLink.make(code: "K7Q2MX", scheme: "travelplanner") == "travelplanner://invite/K7Q2MX")
    }

    /// 커스텀 스킴 URL 은 host 가 첫 세그먼트다. 앱의 딥링크 해석이 같은 코드를 꺼내는지 본다.
    @Test
    func make_딥링크해석_같은초대로돌아온다() throws {
        let url = try #require(URL(string: TripInviteLink.make(code: "K7Q2MX", scheme: "travelplanner")))
        let components = [url.host() ?? ""] + url.pathComponents.filter { $0 != "/" }

        #expect(TripRoute(invitationPathComponents: components) == .invitation(code: "K7Q2MX"))
    }
}
