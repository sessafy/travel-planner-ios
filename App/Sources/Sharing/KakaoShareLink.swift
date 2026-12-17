//
//  KakaoShareLink.swift
//  TravelPlanner
//

import Foundation

/// 카카오톡 공유 메시지에 앱 링크를 싣고, 메시지 버튼으로 돌아온 URL 에서 다시 꺼낸다.
///
/// 커스텀 스킴 링크(`travelplanner://invite/<코드>`)는 카카오 메시지의 웹 링크로 쓸 수 없다. 그래서 실행 파라미터에
/// 링크 전체를 담는다. 받은 사람이 버튼을 누르면 카카오톡이 `kakao<앱 키>://kakaolink?link=<링크>` 로 앱을 연다.
/// 꺼낸 링크는 다른 딥링크와 같이 `DeepLinkParser` 가 해석하므로 초대 링크 형식은 여기서 알 필요가 없다.
enum KakaoShareLink {
    /// 메시지의 iOS·Android 실행 파라미터. 값은 SDK 가 퍼센트 인코딩한다.
    static func executionParams(link: String) -> [String: String] {
        [Key.link: link]
    }

    /// 카카오톡 공유로 돌아온 URL 이면 실어 보낸 앱 링크, 아니면 `nil`.
    ///
    /// 스킴은 `kakao<앱 키>` 라 앞부분만 본다. URL 은 외부 입력이라 링크가 없거나 URL 이 아니면 `nil` 이다.
    static func appLink(from url: URL) -> URL? {
        guard
            let scheme = url.scheme?.lowercased(), scheme.hasPrefix(Scheme.prefix),
            url.host()?.lowercased() == Scheme.host,
            let value = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?
                .first(where: { $0.name == Key.link })?
                .value,
            !value.isEmpty
        else { return nil }
        return URL(string: value)
    }

    private enum Key {
        static let link = "link"
    }

    private enum Scheme {
        /// 카카오 SDK 의 앱 스킴은 `kakao` 뒤에 네이티브 앱 키가 붙는다(`AppConstants.socialLoginURLSchemes`).
        static let prefix = "kakao"
        /// 카카오톡 공유 메시지에서 돌아온 URL 의 host. 로그인 콜백(`oauth`)과 구분된다.
        static let host = "kakaolink"
    }
}
