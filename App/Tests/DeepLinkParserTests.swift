//
//  DeepLinkParserTests.swift
//  TravelPlannerTests
//

import Domain
import Foundation
import Testing
@testable import TravelPlanner
import TripInterface

@Suite("DeepLinkParser")
struct DeepLinkParserTests {
    private let parser = DeepLinkParser()
    private let detailLink = DeepLink(tab: .home, path: [.trip(.detail(id: TripID(1)))])

    @Test("커스텀 스킴 상세 URL 은 Home 탭에 여행 상세가 쌓인다")
    func parse_customSchemeDetail_returnsHomeDetail() throws {
        let url = try #require(URL(string: "travelplanner://home/trips/1"))

        #expect(parser.parse(url) == detailLink)
    }

    @Test("웹 URL 도 스킴과 무관하게 같은 결과가 된다")
    func parse_webURLDetail_returnsHomeDetail() throws {
        let url = try #require(URL(string: "https://example.com/home/trips/1"))

        #expect(parser.parse(url) == detailLink)
    }

    @Test("탭 세그먼트만 있으면 탭 루트가 된다")
    func parse_tabOnly_returnsEmptyPath() throws {
        let url = try #require(URL(string: "travelplanner://home"))

        #expect(parser.parse(url) == DeepLink(tab: .home, path: []))
    }

    @Test("알 수 없는 탭이면 nil 이다")
    func parse_unknownTab_returnsNil() throws {
        let url = try #require(URL(string: "travelplanner://nope"))

        #expect(parser.parse(url) == nil)
    }

    @Test("탭은 맞지만 하위 경로를 해석할 수 없으면 nil 이다")
    func parse_invalidSubpath_returnsNil() throws {
        let url = try #require(URL(string: "travelplanner://home/unknown/1"))

        #expect(parser.parse(url) == nil)
    }

    @Test("쿼리와 프래그먼트는 무시한다")
    func parse_queryAndFragment_ignored() throws {
        let url = try #require(URL(string: "travelplanner://home/trips/1?source=push#top"))

        #expect(parser.parse(url) == detailLink)
    }

    @Test("host 가 빈 커스텀 스킴은 경로만으로 해석한다")
    func parse_customSchemeWithoutHost_usesPath() throws {
        let url = try #require(URL(string: "travelplanner:///home/trips/1"))

        #expect(parser.parse(url) == detailLink)
    }

    @Test("대문자 웹 스킴도 웹 URL 로 판정한다")
    func parse_uppercaseWebScheme_returnsHomeDetail() throws {
        let url = try #require(URL(string: "HTTPS://example.com/home/trips/1"))

        #expect(parser.parse(url) == detailLink)
    }

    @Test("탭 세그먼트는 대소문자를 무시한다")
    func parse_uppercaseTabSegment_returnsHomeDetail() throws {
        let url = try #require(URL(string: "travelplanner://Home/trips/1"))

        #expect(parser.parse(url) == detailLink)
    }

    @Test("여행 식별자가 숫자가 아니면 nil 이다")
    func parse_nonNumericTripID_returnsNil() throws {
        let url = try #require(URL(string: "travelplanner://home/trips/AbC"))

        #expect(parser.parse(url) == nil)
    }

    @Test("세그먼트가 없으면 nil 이다")
    func parse_noSegments_returnsNil() throws {
        let url = try #require(URL(string: "https://example.com"))

        #expect(parser.parse(url) == nil)
    }

    // MARK: 초대 링크

    private let invitationLink = DeepLink(
        tab: .home,
        path: [],
        modal: DeepLink.Modal(route: .trip(.invitation(code: "K7Q2MX")), style: .fullScreenCover)
    )

    @Test("커스텀 스킴 초대 링크는 홈 탭 위 전체 화면 모달이 된다")
    func parse_customSchemeInvitation_returnsHomeWithModal() throws {
        let url = try #require(URL(string: "travelplanner://invite/K7Q2MX"))

        #expect(parser.parse(url) == invitationLink)
    }

    @Test("웹 초대 링크도 같은 결과가 된다")
    func parse_webInvitation_returnsHomeWithModal() throws {
        let url = try #require(URL(string: "https://travelplanner.example/invite/K7Q2MX"))

        #expect(parser.parse(url) == invitationLink)
    }

    @Test("초대 링크의 쿼리는 무시한다")
    func parse_invitationWithQuery_ignoresQuery() throws {
        let url = try #require(URL(string: "travelplanner://invite/K7Q2MX?from=kakao"))

        #expect(parser.parse(url) == invitationLink)
    }

    @Test("초대 세그먼트는 대소문자를 무시하고 코드는 그대로 둔다")
    func parse_uppercaseInviteSegment_returnsHomeWithModal() throws {
        let url = try #require(URL(string: "travelplanner://Invite/K7Q2MX"))

        #expect(parser.parse(url) == invitationLink)
    }

    @Test("홈 탭 아래 초대 경로는 해석하지 않는다")
    func parse_invitationUnderHome_returnsNil() throws {
        let url = try #require(URL(string: "travelplanner://home/invite/K7Q2MX"))

        #expect(parser.parse(url) == nil)
    }

    @Test("코드 없는 초대 링크는 nil 이다")
    func parse_invitationWithoutCode_returnsNil() throws {
        let url = try #require(URL(string: "travelplanner://invite"))

        #expect(parser.parse(url) == nil)
    }

    // MARK: 카카오톡 공유 메시지

    @Test("카카오톡 공유 URL 은 실어 보낸 초대 링크로 해석한다")
    func parse_kakaoShareWithInviteLink_returnsHomeWithModal() throws {
        let url = try #require(URL(string: "kakaoabc123://kakaolink?link=travelplanner%3A%2F%2Finvite%2FK7Q2MX"))

        #expect(parser.parse(url) == invitationLink)
    }

    @Test("카카오톡 공유 URL 안에 다시 카카오톡 공유 URL 이 있으면 nil 이다")
    func parse_nestedKakaoShare_returnsNil() throws {
        let inner = "kakaoabc123://kakaolink?link=travelplanner%3A%2F%2Finvite%2FK7Q2MX"
        let encoded = try #require(inner.addingPercentEncoding(withAllowedCharacters: .alphanumerics))
        let url = try #require(URL(string: "kakaoabc123://kakaolink?link=\(encoded)"))

        #expect(parser.parse(url) == nil)
    }
}
