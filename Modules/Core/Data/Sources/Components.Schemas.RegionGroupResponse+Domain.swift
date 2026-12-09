//
//  Components.Schemas.RegionGroupResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 생성 모델을 도메인 모델로 바꾼다. 명세가 바뀌어도 여기서 흡수하고 `RegionGroup` 은 그대로 둔다.
extension Components.Schemas.RegionGroupResponse {
    func toDomain() -> RegionGroup {
        RegionGroup(name: name, regions: regions.map { $0.toDomain() })
    }
}

extension Components.Schemas.RegionResponse {
    func toDomain() -> Region {
        Region(code: code, name: name, fullName: fullName)
    }
}
