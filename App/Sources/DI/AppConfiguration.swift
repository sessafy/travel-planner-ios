//
//  AppConfiguration.swift
//  TravelPlanner
//

import Foundation

/// 환경별 설정값. xcconfig → Info.plist 를 거쳐 들어온다.
struct AppConfiguration: Sendable {
    let apiBaseURL: URL
    /// 카카오 네이티브 앱 키. 비어 있으면 `nil` 이고 카카오 로그인을 쓰지 않는다.
    let kakaoNativeAppKey: String?
    /// 네이버 로그인 설정. 키가 하나라도 비어 있으면 `nil` 이고 네이버 로그인을 쓰지 않는다.
    let naverLogin: NaverLoginConfiguration?

    /// 앱 번들의 Info.plist 에서 읽는다.
    ///
    /// 서버 주소가 없으면 xcconfig 나 `InfoPlist.runnable` 설정이 깨진 것이므로 실행을 이어가지 않는다.
    /// 소셜 로그인 키는 개발 중 비어 있을 수 있어 없으면 그 로그인만 끈다.
    static func fromMainBundle() -> AppConfiguration {
        guard
            let value = Bundle.main.object(forInfoDictionaryKey: InfoKey.apiBaseURL) as? String,
            let url = URL(string: value)
        else {
            preconditionFailure("Info.plist 의 \(InfoKey.apiBaseURL) 이 비어 있거나 URL 이 아닙니다. Configurations/*.xcconfig 를 확인하세요.")
        }
        return AppConfiguration(
            apiBaseURL: url,
            kakaoNativeAppKey: nonEmptyValue(for: InfoKey.kakaoNativeAppKey),
            naverLogin: naverLoginConfiguration()
        )
    }

    private static func naverLoginConfiguration() -> NaverLoginConfiguration? {
        guard
            let clientID = nonEmptyValue(for: InfoKey.naverClientID),
            let clientSecret = nonEmptyValue(for: InfoKey.naverClientSecret),
            let urlScheme = nonEmptyValue(for: InfoKey.naverURLScheme),
            let appName = nonEmptyValue(for: InfoKey.displayName)
        else { return nil }
        return NaverLoginConfiguration(
            clientID: clientID,
            clientSecret: clientSecret,
            urlScheme: urlScheme,
            appName: appName
        )
    }

    /// 빈 문자열은 값이 없는 것으로 본다. `ClientKeys.xcconfig` 가 없거나 키가 비면 빈 문자열이 들어온다.
    private static func nonEmptyValue(for key: String) -> String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty else {
            return nil
        }
        return value
    }

    private enum InfoKey {
        static let apiBaseURL = "API_BASE_URL"
        static let kakaoNativeAppKey = "KAKAO_NATIVE_APP_KEY"
        static let naverClientID = "NAVER_CLIENT_ID"
        static let naverClientSecret = "NAVER_CLIENT_SECRET"
        static let naverURLScheme = "NAVER_LOGIN_URL_SCHEME"
        static let displayName = "CFBundleDisplayName"
    }
}
