//
//  TripConfirmedSummary.swift
//  Trip
//

/// 확정 완료 화면(5.4) 요약 카드의 문구.
enum TripConfirmedSummary {
    /// "강원 강릉 · 12.27 - 12.29 · 장소 5곳".
    static func tripText(for state: TripDetailViewState) -> String {
        let placeCount = state.scheduleDays.reduce(0) { $0 + $1.places.count }
        return String(localized: "\(state.region) · \(state.dateRange) · 장소 \(placeCount)곳", bundle: .module)
    }

    /// "멤버 3/4명 · 자리가 남아 있어 더 초대할 수 있어요". 정원이 차면 앞부분만 보인다.
    static func memberText(memberCount: Int, capacity: Int) -> String {
        let count = String(localized: "멤버 \(memberCount)/\(capacity)명", bundle: .module)
        guard memberCount < capacity else { return count }
        return String(localized: "\(count) · 자리가 남아 있어 더 초대할 수 있어요", bundle: .module)
    }
}
