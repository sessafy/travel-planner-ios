//
//  NaverLoginConfiguration.swift
//  TravelPlanner
//

/// 네이버 SDK 초기화에 넘기는 값.
struct NaverLoginConfiguration: Sendable {
    let clientID: String
    let clientSecret: String
    /// 네이버 앱이 로그인을 마치고 돌아올 URL 스킴. 콘솔에 등록한 값과 같아야 한다.
    let urlScheme: String
    /// 네이버 로그인 화면에 보이는 앱 이름.
    let appName: String
}
