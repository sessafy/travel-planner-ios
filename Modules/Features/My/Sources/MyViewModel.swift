//
//  MyViewModel.swift
//  My
//

import Domain
import Observation

/// 마이 탭 루트의 내 정보.
///
/// 화면 전환은 하지 않는다. 로그아웃·탈퇴 뒤 로그인 화면으로 가는 것은 App 의 세션 상태 구독이 맡는다.
@MainActor
@Observable
public final class MyViewModel {
    /// 내 정보를 불러온 상태.
    enum Phase: Equatable {
        case loading
        case loaded(MyViewState)
        case failed
    }

    public init(memberRepository: any MemberRepository) {
        self.memberRepository = memberRepository
    }

    private(set) var phase: Phase = .loading

    @ObservationIgnored private let memberRepository: any MemberRepository

    /// 내 정보를 불러온다. 화면이 나타날 때마다 불러 프로필 변경 결과를 반영한다.
    ///
    /// 이미 그린 값이 있으면 지우지 않고 성공했을 때만 바꿔 끼운다. 그때 실패하면 그린 값을 그대로 둔다.
    func load() async {
        if phase == .failed {
            phase = .loading
        }
        let member: Member
        do {
            member = try await memberRepository.fetchMe()
        } catch {
            // 화면이 사라져 `.task` 가 취소된 것은 실패가 아니다. 다시 나타나면 다시 불러온다.
            // 약관 미동의(403)도 여기서는 실패로 둔다. 재동의 이동은 App 이 내 정보 조회 실패에서 맡고, 이 화면은 곧 내려간다.
            if case .loaded = phase {
                return
            }
            if !Task.isCancelled {
                phase = .failed
            }
            return
        }
        phase = .loaded(MyViewState(member: member))
    }
}
