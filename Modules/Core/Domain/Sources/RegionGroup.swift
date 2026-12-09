//
//  RegionGroup.swift
//  Domain
//

/// 시·도 하나와 그 안의 지역들. 여행 만들기의 지역 선택지다.
///
/// 특별시·광역시처럼 나눌 시·군이 없는 시·도는 `regions` 가 자기 하나다.
public struct RegionGroup: Equatable, Sendable {
    /// 시·도 이름(예: "강원").
    public let name: String
    public let regions: [Region]

    public init(name: String, regions: [Region]) {
        self.name = name
        self.regions = regions
    }
}
