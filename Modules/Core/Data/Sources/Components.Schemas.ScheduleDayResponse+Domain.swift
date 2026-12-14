//
//  Components.Schemas.ScheduleDayResponse+Domain.swift
//  Data
//

import Domain
import Networking

extension Components.Schemas.ScheduleDayResponse {
    /// 날짜를 읽지 못하면 `.unavailable` 이다(명세 위반이라 화면이 할 수 있는 일이 없다).
    func toDomain() throws(TripError) -> ScheduleDay {
        guard let localDate = LocalDate(isoString: date) else {
            throw .unavailable
        }
        return ScheduleDay(day: Int(day), date: localDate, items: items.map { $0.toDomain() })
    }
}

extension Components.Schemas.ScheduleItemResponse {
    func toDomain() -> ScheduleItem {
        ScheduleItem(
            id: ScheduleItemID(scheduleItemId),
            candidateID: PlaceCandidateID(candidateId),
            name: name,
            address: address
        )
    }
}
