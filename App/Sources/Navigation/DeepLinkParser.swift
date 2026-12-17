//
//  DeepLinkParser.swift
//  TravelPlanner
//

import Foundation
import TripInterface

/// URL 을 `DeepLink` 로 바꾼다.
///
/// 커스텀 스킴(`travelplanner://home/trips/42`)과 웹 URL(`https://example.com/home/trips/42`)이
/// 같은 세그먼트 배열(`["home", "trips", "42"]`)이 되므로 스킴과 무관하게 동작한다.
/// 첫 세그먼트로 탭을 고르고, 나머지는 그 피처 Interface 의 `init?(pathComponents:)` 에 맡긴다.
///
/// 첫 세그먼트가 탭이 아니면 최상위 링크로 본다. 지금은 초대 링크(`travelplanner://invite/K7Q2MX`)뿐이고,
/// 홈 탭 루트 위에 전체 화면 모달로 띄운다. 형식(`invite/<코드>`)은 Trip 이 소유한다.
///
/// 카카오톡 공유 메시지에서 돌아온 URL(`kakao<앱 키>://kakaolink?link=…`)은 실어 보낸 링크를 꺼내 같은 방식으로 해석한다
/// (`KakaoShareLink`). 한 겹만 푼다.
///
/// URL 은 외부 입력이다. 해석할 수 없으면 `nil` 을 돌려주고 호출부는 무시한다.
struct DeepLinkParser {
    func parse(_ url: URL) -> DeepLink? {
        guard let sharedLink = KakaoShareLink.appLink(from: url) else {
            return Self.parseAppLink(url)
        }
        // 안의 링크가 다시 카카오 공유 URL 이면 형식이 틀린 링크다.
        guard KakaoShareLink.appLink(from: sharedLink) == nil else { return nil }
        return Self.parseAppLink(sharedLink)
    }

    private static func parseAppLink(_ url: URL) -> DeepLink? {
        let segments = segments(of: url)
        guard let tabSegment = segments.first else { return nil }
        let rest = Array(segments.dropFirst())

        // 탭·최상위 세그먼트(`home`, `invite`)는 대소문자를 무시한다. 나머지(식별자·코드)는 피처가 그대로 받는다.
        switch tabSegment.lowercased() {
        case TabSegment.home:
            if rest.isEmpty {
                return DeepLink(tab: .home, path: [])
            }
            // 홈 탭 스택에 쌓이는 화면은 여행 화면뿐이다(`home/trips/<id>`).
            guard let route = TripRoute(pathComponents: rest) else { return nil }
            return DeepLink(tab: .home, path: [.trip(route)])
        default:
            return topLevelLink(segments)
        }
    }

    /// 탭 아래가 아닌 최상위 링크. 탭 세그먼트를 떼지 않은 전체 세그먼트를 피처에 넘긴다.
    private static func topLevelLink(_ segments: [String]) -> DeepLink? {
        guard let route = TripRoute(invitationPathComponents: segments) else { return nil }
        return DeepLink(
            tab: .home,
            path: [],
            modal: DeepLink.Modal(route: .trip(route), style: .fullScreenCover)
        )
    }

    /// 커스텀 스킴은 host 가 첫 세그먼트이고, 웹 URL 은 host 가 도메인이므로 경로만 쓴다.
    /// 쿼리와 프래그먼트는 쓰지 않는다.
    private static func segments(of url: URL) -> [String] {
        let path = url.pathComponents.filter { $0 != PathSeparator.root }
        let isWeb = url.scheme.map { WebScheme.all.contains($0.lowercased()) } ?? false
        if isWeb {
            return path
        }
        guard let host = url.host(), !host.isEmpty else { return path }
        return [host] + path
    }
}

private enum TabSegment {
    static let home = "home"
}

private enum WebScheme {
    static let all: Set<String> = ["http", "https"]
}

private enum PathSeparator {
    static let root = "/"
}
