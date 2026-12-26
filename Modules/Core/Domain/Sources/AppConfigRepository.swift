//
//  AppConfigRepository.swift
//  Domain
//

/// 앱 설정 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteAppConfigRepository` 다.
public protocol AppConfigRepository: Sendable {
    /// 앱 설정을 받는다. 로그인 전에도 부를 수 있다.
    /// - Parameter build: 앱 빌드 번호. 모르면 `nil` 이고, 이때 서버는 심사용 로그인을 항상 끈다.
    func fetchConfig(build: Int?) async throws(AppConfigError) -> AppConfig
}
