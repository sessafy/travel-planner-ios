//
//  TripRevision.swift
//  Domain
//

/// 여행 수정 입력. 지역은 바꿀 수 없다.
public struct TripRevision: Equatable, Sendable {
    /// 여행 이름. `nil` 이면 서버가 "시도 시군구 N박 M일" 로 짓는다.
    public let title: String?
    public let startDate: LocalDate
    public let endDate: LocalDate

    public init(title: String?, startDate: LocalDate, endDate: LocalDate) {
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
    }
}
