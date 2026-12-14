//
//  TripScheduleShrink.swift
//  Trip
//

import Domain
import Foundation

/// 기간을 바꾸면 지워질 일정의 DAY 를 고른다(결정 S7).
///
/// **가정(서버 확인 전)**: 서버는 일정을 DAY 번호로 들고, 기간을 바꿔도 번호를 유지한다. 그래서 새 기간의 일수보다 큰
/// DAY 만 지워지고, 시작일만 옮기면(일수가 같으면) 지워지는 일정 없이 날짜만 밀린다. 명세는 "기간을 줄이면 범위 밖 DAY 의
/// 일정이 지워진다" 고만 한다. 서버가 날짜를 기준으로 지운다면 이 함수 하나만 바꾼다.
/// 이 가정에 기대는 코드는 이 파일에만 둔다. 결정 기록 `docs/reviews/claude-trip-schedule-a0f3e4.md` 에 남겼다.
enum TripScheduleShrink {
    /// 새 기간(`start`~`end`)으로 바꾸면 지워질, 장소가 있는 DAY 번호들. 오름차순이다.
    static func removedDays(
        in schedule: TripSchedule,
        newStart start: LocalDate,
        newEnd end: LocalDate,
        calendar: Calendar
    ) -> [Int] {
        let dayCount = start.days(to: end, in: calendar) + 1
        return schedule.days
            .filter { $0.day > dayCount && !$0.items.isEmpty }
            .map(\.day)
            .sorted()
    }
}
