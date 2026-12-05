//
//  TripRoute+PathComponents.swift
//  TripInterface
//

public extension TripRoute {
    /// 딥링크 경로 세그먼트로 Route 를 만든다.
    ///
    /// URL 형식은 이 피처가 소유한다. 탭 세그먼트(`home`)는 App 이 이미 소비했으므로
    /// 이 피처 몫의 세그먼트만 들어온다. 외부 입력이므로 알 수 없는 형식이면 `nil` 이다.
    ///
    ///     ["trips", "new"] → .create
    ///     ["trips", "42"]  → .detail(id: TripID("42"))
    ///
    /// `new`는 만들기 화면 몫이라 식별자로 쓸 수 없다.
    init?(pathComponents: [String]) {
        guard pathComponents.first == PathComponent.trips else { return nil }
        let rest = pathComponents.dropFirst()
        guard rest.count == 1, let segment = rest.first, !segment.isEmpty else { return nil }

        if segment == PathComponent.new {
            self = .create
        } else {
            self = .detail(id: TripID(segment))
        }
    }
}

private enum PathComponent {
    static let trips = "trips"
    static let new = "new"
}
