//
//  TripRoute+PathComponents.swift
//  TripInterface
//

import Domain

public extension TripRoute {
    /// 딥링크 경로 세그먼트로 Route 를 만든다.
    ///
    /// URL 형식은 이 피처가 소유한다. 탭 세그먼트(`home`)는 App 이 이미 소비했으므로
    /// 이 피처 몫의 세그먼트만 들어온다. 외부 입력이므로 알 수 없는 형식이면 `nil` 이다.
    ///
    ///     ["trips", "new"] → .create
    ///     ["trips", "42"]  → .detail(id: TripID(42))
    ///     ["trips", "abc"] → nil
    ///     ["trips", "-1"]  → nil
    ///
    /// `new`는 만들기 화면 몫이라 식별자로 쓸 수 없다. 여행 식별자는 서버의 양의 정수이므로
    /// 숫자로만 이뤄진 양수가 아니면(부호·공백 포함) 형식이 틀린 링크다.
    init?(pathComponents: [String]) {
        guard pathComponents.first == PathComponent.trips else { return nil }
        let rest = pathComponents.dropFirst()
        guard rest.count == 1, let segment = rest.first, !segment.isEmpty else { return nil }

        if segment == PathComponent.new {
            self = .create
        } else if segment.allSatisfy({ $0.isASCII && $0.isNumber }), let rawValue = Int64(segment), rawValue > 0 {
            self = .detail(id: TripID(rawValue))
        } else {
            return nil
        }
    }
}

public extension TripRoute {
    /// 초대 링크의 경로 세그먼트로 초대 Route 를 만든다.
    ///
    /// 초대 링크는 탭 아래가 아니라 최상위 경로다. `init?(pathComponents:)` 와 나눠 둬서
    /// `home/invite/…` 처럼 탭 스택에 push 되는 경로로는 만들어지지 않게 한다.
    /// `invite` 는 대소문자를 무시하고, 코드는 대소문자를 그대로 둔다.
    /// 형식만 보고, 유효한 코드인지는 화면이 조회해 정한다.
    ///
    ///     ["invite", "K7Q2MX"] → .invitation(code: "K7Q2MX")
    ///     ["invite"]           → nil
    ///     ["invite", "A", "B"] → nil
    init?(invitationPathComponents: [String]) {
        // 앱이 탭 세그먼트를 대소문자 무시로 읽는 것과 맞춘다. 코드는 그대로 둔다.
        guard invitationPathComponents.first?.lowercased() == PathComponent.invite else { return nil }
        let rest = invitationPathComponents.dropFirst()
        guard rest.count == 1, let code = rest.first, !code.isEmpty else { return nil }
        self = .invitation(code: code)
    }
}

private enum PathComponent {
    static let trips = "trips"
    static let invite = "invite"
    static let new = "new"
}
