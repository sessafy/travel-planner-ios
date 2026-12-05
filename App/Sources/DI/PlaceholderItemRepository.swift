//
//  PlaceholderItemRepository.swift
//  TravelPlanner
//

import Domain

/// 항목 원격 저장소 자리표시자. 늘 빈 목록을 돌려준다.
///
/// 서버 명세에 항목 API 가 없어 `CachedItemRepository` 의 원격 자리를 채운다. 캐시 비우기 연결과
/// UI 테스트 스텁(`UITestLaunchArgument.stubItems`)을 그대로 두기 위해서다.
/// 여행 API 가 생기면 그것을 부르는 Data 구현으로 교체한다.
struct PlaceholderItemRepository: ItemRepository {
    func fetchItems() async throws(ItemError) -> [Item] {
        []
    }
}
