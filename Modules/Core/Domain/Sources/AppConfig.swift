//
//  AppConfig.swift
//  Domain
//

/// 앱을 켤 때 서버에서 받는 앱 설정.
///
/// 빌드 설정에서 읽는 값(서버 주소, SDK 키)은 App 의 `AppConfiguration` 이다. 이것은 서버가 정하는 값이다.
public struct AppConfig: Equatable, Sendable {
    /// 로그인 화면에 심사용 로그인 버튼을 보여도 되는지. 앱스토어 심사 기간에만 `true` 다.
    public let isReviewLoginEnabled: Bool
    /// 쓸 수 있는 가장 낮은 빌드 번호.
    public let minimumBuild: Int

    public init(isReviewLoginEnabled: Bool, minimumBuild: Int) {
        self.isReviewLoginEnabled = isReviewLoginEnabled
        self.minimumBuild = minimumBuild
    }

    /// `build` 가 최소 빌드보다 낮으면 업데이트해야 한다. 같으면 그대로 쓴다.
    public func requiresUpdate(build: Int) -> Bool {
        build < minimumBuild
    }
}
