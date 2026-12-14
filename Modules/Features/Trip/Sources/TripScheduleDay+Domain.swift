//
//  TripScheduleDay+Domain.swift
//  Trip
//

import Domain
import Foundation

extension TripScheduleDay {
    /// 서버 일정의 하루로 표시 값을 만든다. 제목은 "첫째 날", 날짜는 "12.27" 형식이다.
    init(_ day: ScheduleDay) {
        self.init(
            id: day.day,
            title: Self.title(forDay: day.day),
            dateText: TripDateText.monthDay(day.date),
            places: day.items.map { TripSchedulePlace(id: $0.id, name: $0.name, address: $0.address) }
        )
    }

    /// "첫째 날" ~ "열째 날". 열하루 이상(여행은 최대 99일)은 우리말 서수가 길고 낯설어 "DAY 11" 로 쓴다.
    static func title(forDay day: Int) -> String {
        let ordinals = ordinalNames
        guard ordinals.indices.contains(day - 1) else {
            return String(localized: "DAY \(day)", bundle: .module)
        }
        return ordinals[day - 1]
    }

    private static var ordinalNames: [String] {
        [
            String(localized: "첫째 날", bundle: .module),
            String(localized: "둘째 날", bundle: .module),
            String(localized: "셋째 날", bundle: .module),
            String(localized: "넷째 날", bundle: .module),
            String(localized: "다섯째 날", bundle: .module),
            String(localized: "여섯째 날", bundle: .module),
            String(localized: "일곱째 날", bundle: .module),
            String(localized: "여덟째 날", bundle: .module),
            String(localized: "아홉째 날", bundle: .module),
            String(localized: "열째 날", bundle: .module),
        ]
    }
}
