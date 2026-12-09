//
//  TripCalendar.swift
//  Trip
//

import Foundation

/// 여행 날짜 계산에 쓰는 캘린더.
///
/// 서버는 "오늘" 을 한국 시간으로 판단한다(만들기·수정의 기간 검증). 기기 타임존과 상관없이 같은 날을
/// 오늘로 보도록 그레고리력에 서울 타임존을 고정한다. 요일·일 수 계산도 같은 캘린더로 한다.
enum TripCalendar {
    static let seoul: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        // 시스템 타임존 데이터베이스에 항상 있는 식별자다. 없으면 기기 설정이 깨진 것이라 GMT+9 로 고정한다.
        calendar.timeZone = TimeZone(identifier: TimeZoneID.seoul)
            ?? TimeZone(secondsFromGMT: TimeZoneID.seoulSecondsFromGMT)
            ?? .gmt
        return calendar
    }()
}

private enum TimeZoneID {
    static let seoul = "Asia/Seoul"
    /// GMT+9.
    static let seoulSecondsFromGMT = 32400
}
