//
//  TripRegionNames.swift
//  Trip
//

import Domain

/// 지역을 시·도 칸과 시·군 칸으로 나눈 이름. 수정 화면(26_6.2)이 잠긴 두 칸에 보인다.
///
/// 서버는 시·군 이름(`name`)과 시·도를 붙인 이름(`fullName`, "강원 강릉")만 준다. 시·도 이름은 `fullName` 에서
/// 시·군 이름을 뗀 앞부분이다. 특별시·광역시는 `fullName` 이 시·군 이름과 같아("서울") 두 칸 모두 같은 이름이다.
/// 만들기 화면에서 특별시·광역시를 고르면 두 칸에 같은 이름이 보이는 것과 같다.
struct TripRegionNames: Equatable {
    init(_ region: Region) {
        city = region.name
        let suffix = " " + region.name
        if region.fullName.hasSuffix(suffix) {
            province = String(region.fullName.dropLast(suffix.count))
        } else {
            province = region.fullName
        }
    }

    init(province: String, city: String) {
        self.province = province
        self.city = city
    }

    /// "강원".
    let province: String
    /// "강릉".
    let city: String
}
