//
//  TripInvitationView.swift
//  Trip
//

import Navigation
import SwiftUI

/// 초대 링크로 들어온 동행자가 처음 보는 화면. 초대 코드를 조회한 결과에 따라 화면을 고른다.
///
/// 앱은 이 화면을 홈 탭 위 전체 화면 모달의 루트로 띄운다. 이후 화면은 같은 모달 스택에 push 한다.
public struct TripInvitationView: View {
    public init(code: String, router: any Routing) {
        // 서버 연동 때 초대 조회 결과로 바뀔 자리다. 지금은 코드로 샘플 결과를 고른다(계획 D8).
        outcome = .sample(for: code)
        self.router = router
    }

    private let outcome: TripInvitationOutcome
    private let router: any Routing

    public var body: some View {
        switch outcome {
        case let .open(state):
            TripInvitationEntryView(state: state, router: router)
        case let .confirmed(state):
            TripCompanionScheduleView(state: state, router: router, isPresentedAsRoot: true)
        case let .unavailable(error):
            TripInvitationErrorView(error: error, router: router)
        }
    }
}

#Preview("초대 진입") {
    NavigationStack {
        TripInvitationView(code: TripInvitationOutcome.openSampleCode, router: Router())
    }
    .theme(.standard)
}

#Preview("확정 일정") {
    NavigationStack {
        TripInvitationView(code: TripInvitationOutcome.confirmedSampleCode, router: Router())
    }
    .theme(.standard)
}

#Preview("인원 초과") {
    NavigationStack {
        TripInvitationView(code: TripInvitationOutcome.fullSampleCode, router: Router())
    }
    .theme(.standard)
}
