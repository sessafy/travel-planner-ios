//
//  TripInviteLink.swift
//  Trip
//

/// 공유할 초대 링크를 만든다(결정 I5).
///
/// 도메인·AASA 가 없어 https 링크는 앱을 열지 못한다. 그래서 커스텀 스킴 링크(`<스킴>://invite/<코드>`)를 쓴다.
/// 앱의 딥링크 해석(`TripRoute(invitationPathComponents:)`)과 같은 모양이다. 도메인이 생기면 이 함수만 바꾼다.
enum TripInviteLink {
    /// "travelplanner://invite/K7Q2MX".
    static func make(code: String, scheme: String) -> String {
        "\(scheme)://\(Path.invite)/\(code)"
    }

    private enum Path {
        /// 딥링크의 첫 세그먼트. 커스텀 스킴에서는 host 자리다.
        static let invite = "invite"
    }
}
