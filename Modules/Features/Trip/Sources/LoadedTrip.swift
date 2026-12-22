//
//  LoadedTrip.swift
//  Trip
//

import Domain

/// 상세가 마지막으로 읽은 서버 값. 일부만 다시 읽을 때 나머지를 여기서 채운다.
struct LoadedTrip: Sendable {
    let detail: TripDetail
    let candidates: [PlaceCandidate]
    let status: ReactionStatus
    let schedule: TripSchedule

    /// 그날 일정을 `itemIDs` 순서로 바꾼다. 항목 구성이 다르면(그사이 더해지거나 빠짐) 읽은 값을 그대로 둔다.
    func reorderingSchedule(day: Int, to itemIDs: [ScheduleItemID]) -> LoadedTrip {
        let days = schedule.days.map { scheduleDay in
            guard scheduleDay.day == day, scheduleDay.items.count == itemIDs.count else { return scheduleDay }
            let items = itemIDs.compactMap { id in scheduleDay.items.first { $0.id == id } }
            guard items.count == itemIDs.count else { return scheduleDay }
            return ScheduleDay(day: scheduleDay.day, date: scheduleDay.date, items: items)
        }
        return LoadedTrip(
            detail: detail,
            candidates: candidates,
            status: status,
            schedule: TripSchedule(days: days)
        )
    }
}
