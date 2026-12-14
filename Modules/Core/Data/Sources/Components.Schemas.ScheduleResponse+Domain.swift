//
//  Components.Schemas.ScheduleResponse+Domain.swift
//  Data
//

import Domain
import Networking

extension Components.Schemas.ScheduleResponse {
    /// 하루라도 날짜를 읽지 못하면 `.unavailable` 이다.
    func toDomain() throws(TripError) -> TripSchedule {
        var result: [ScheduleDay] = []
        for day in days {
            try result.append(day.toDomain())
        }
        return TripSchedule(days: result)
    }
}
