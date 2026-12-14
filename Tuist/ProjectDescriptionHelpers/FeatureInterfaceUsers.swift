//
//  FeatureInterfaceUsers.swift
//  TravelPlannerManifests
//

/// `Project.feature` 가 자기 `{name}Interface` 를 자동으로 연결할 타깃.
///
/// 기본은 전부다. import 하지 않는 타깃에 연결하면 `tuist inspect dependencies` 가 중복 의존으로 잡는다.
/// 예를 들어 Route 에 case 가 없는 피처(Home)는 아무 타깃도 Interface 를 import 하지 않으므로 `[]` 를 넘긴다.
/// Interface 를 실제로 쓰기 시작하면 그 타깃을 다시 넣는다. `{name}Testing` 은 Interface 의 목이라 항상 연결한다.
public struct FeatureInterfaceUsers: OptionSet, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// 구현 타깃(`{name}`).
    public static let implementation = FeatureInterfaceUsers(rawValue: 1 << 0)
    /// 단위 테스트 타깃(`{name}Tests`).
    public static let tests = FeatureInterfaceUsers(rawValue: 1 << 1)
    /// 데모 앱 타깃(`{name}Demo`).
    public static let demo = FeatureInterfaceUsers(rawValue: 1 << 2)

    public static let all: FeatureInterfaceUsers = [.implementation, .tests, .demo]
}
