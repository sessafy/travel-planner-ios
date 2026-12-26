//
//  AppConfigError.swift
//  Domain
//

/// 앱 설정을 받을 때 도메인이 구분하는 실패.
public enum AppConfigError: Error, Equatable, Sendable {
    /// 지금은 받을 수 없다(연결 실패, 서버 오류 등). 앱은 설정 없이 그대로 쓴다.
    case unavailable
}
