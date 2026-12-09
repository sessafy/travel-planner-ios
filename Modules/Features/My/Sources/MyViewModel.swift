//
//  MyViewModel.swift
//  My
//

import Domain
import Observation

/// 마이 탭 루트의 내 정보와 마케팅 정보 수신 동의.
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
    /// 마케팅 동의를 저장하는 중. 이 동안 스위치를 잠근다.
    private(set) var isSavingMarketing = false
    /// 알림으로 보여 줄 실패. 알림을 닫으면 `nil` 로 돌린다.
    var failure: MyFailure?

    @ObservationIgnored private let memberRepository: any MemberRepository
    /// 마케팅 저장을 시작할 때마다 1 늘린다. 불러오기 응답이 그 뒤에 시작된 저장보다 오래된 값인지 판단한다.
    @ObservationIgnored private var marketingRevision = 0

    /// 내 정보를 불러온다. 화면이 나타날 때마다 불러 프로필 변경 결과를 반영한다.
    ///
    /// 이미 그린 값이 있으면 지우지 않고 성공했을 때만 바꿔 끼운다. 그때 실패하면 그린 값을 그대로 둔다.
    func load() async {
        if phase == .failed {
            phase = .loading
        }
        let revision = marketingRevision
        let member: Member
        do {
            member = try await memberRepository.fetchMe()
        } catch {
            // 화면이 사라져 `.task` 가 취소된 것은 실패가 아니다. 다시 나타나면 다시 불러온다.
            // 약관 미동의(403)는 다시 시도할 수 있는 실패로 둔다. 재동의 이동은 후속 작업이다.
            if case .loaded = phase {
                return
            }
            if !Task.isCancelled {
                phase = .failed
            }
            return
        }
        var state = MyViewState(member: member)
        // 이 요청 뒤에 마케팅 저장이 시작됐으면(진행 중이든 끝났든) 응답의 동의 값이 저장보다 오래됐을 수 있다.
        // 스위치는 화면 값을 유지한다. 저장 결과가 이미 맞췄거나 곧 맞춘다.
        if revision != marketingRevision || isSavingMarketing, case let .loaded(current) = phase {
            state = state.replacingMarketingAgreed(current.isMarketingAgreed)
        }
        phase = .loaded(state)
    }

    /// 마케팅 정보 수신 동의를 바꾼다. 스위치는 바로 바뀌고, 저장에 실패하면 이전 값으로 돌아간다.
    func setMarketingAgreed(_ isAgreed: Bool) async {
        guard !isSavingMarketing, case let .loaded(state) = phase, state.isMarketingAgreed != isAgreed else { return }
        isSavingMarketing = true
        marketingRevision += 1
        defer { isSavingMarketing = false }

        phase = .loaded(state.replacingMarketingAgreed(isAgreed))
        do {
            let member = try await memberRepository.updateMarketingAgreement(isAgreed)
            phase = .loaded(MyViewState(member: member))
        } catch {
            if case let .loaded(current) = phase {
                phase = .loaded(current.replacingMarketingAgreed(state.isMarketingAgreed))
            }
            failure = .marketingNotSaved
        }
    }
}
