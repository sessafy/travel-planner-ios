//
//  TripDetailViewState+Reorder.swift
//  Trip
//

import Domain

extension TripDetailViewState {
    /// 그날 장소를 `itemIDs` 순서로 늘어놓은 사본. 다른 날과 다른 값은 그대로다.
    ///
    /// 그날이 없거나 `itemIDs` 가 그날 항목과 같은 집합이 아니면(빠지거나 늘거나 겹침) `nil` 이다.
    func reorderingPlaces(day: Int, to itemIDs: [ScheduleItemID]) -> TripDetailViewState? {
        guard let index = scheduleDays.firstIndex(where: { $0.id == day }),
              let reordered = scheduleDays[index].reorderingPlaces(to: itemIDs)
        else { return nil }
        var days = scheduleDays
        days[index] = reordered
        return TripDetailViewState(
            id: id,
            title: title,
            regionSummary: regionSummary,
            region: region,
            dateRange: dateRange,
            status: status,
            periodSummary: periodSummary,
            candidates: candidates,
            scheduleDays: days,
            members: members,
            capacity: capacity,
            isPlanner: isPlanner
        )
    }
}

extension TripScheduleDay {
    /// 장소를 `itemIDs` 순서로 늘어놓은 사본. 같은 집합이 아니면 `nil` 이다.
    func reorderingPlaces(to itemIDs: [ScheduleItemID]) -> TripScheduleDay? {
        guard itemIDs.count == places.count, Set(itemIDs).count == itemIDs.count else { return nil }
        let placesByID = Dictionary(places.map { ($0.id, $0) }) { first, _ in first }
        let reordered = itemIDs.compactMap { placesByID[$0] }
        guard reordered.count == places.count else { return nil }
        return TripScheduleDay(id: id, title: title, dateText: dateText, places: reordered)
    }
}
