//
//  TripDraft.swift
//  Domain
//

/// 여행 만들기 입력.
public struct TripDraft: Equatable, Sendable {
    /// 여행 이름. `nil` 이면 서버가 "시도 시군구 N박 M일" 로 짓는다.
    public let title: String?
    public let regionCode: String
    public let startDate: LocalDate
    public let endDate: LocalDate

    public init(title: String?, regionCode: String, startDate: LocalDate, endDate: LocalDate) {
        self.title = title
        self.regionCode = regionCode
        self.startDate = startDate
        self.endDate = endDate
    }
}
