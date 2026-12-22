//
//  HomeViewModel.swift
//  Home
//

import Domain
import Observation

/// 홈 탭의 상태와 동작. 내 여행 목록과 인사말 닉네임을 읽고, 여행이 바뀌면 다시 읽는다.
///
/// 화면 이동은 하지 않는다. 카드·버튼의 push 는 지금처럼 `HomeView` 가 `router` 로 한다.
@MainActor
@Observable
public final class HomeViewModel {
    public init(tripRepository: any TripRepository, memberRepository: any MemberRepository) {
        self.tripRepository = tripRepository
        self.memberRepository = memberRepository
    }

    public private(set) var state: HomeLoadState = .loading
    /// 알림으로 보여 줄 새로고침 실패. 목록은 그대로 둔다. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let memberRepository: any MemberRepository
    /// 겹친 다시 읽기 중 최신 요청의 결과만 반영한다(결정 T2).
    @ObservationIgnored private let requests = LatestRequestGate()

    /// 화면이 나타날 때 부른다. 이미 목록이 있으면(다른 탭·화면에서 돌아옴) 목록을 둔 채 다시 읽는다.
    public func load() async {
        if case .loaded = state {
            await reload(showsFailure: false)
            return
        }
        state = .loading
        let request = requests.begin()
        let (trips, nickname) = await fetch()
        // 더 최근 읽기가 시작됐으면 그쪽이 상태를 정한다.
        guard requests.isLatest(request) else { return }
        defer { requests.finish(request) }
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 실패 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        switch trips {
        case let .success(trips):
            state = .loaded(HomeViewState(nickname: nickname, trips: trips), isRefreshing: false)
        case let .failure(error):
            state = .failed(error)
        }
    }

    /// 당겨서 새로고침. 실패하면 목록을 두고 `failure` 알림만 띄운다.
    public func refresh() async {
        await reload(showsFailure: true)
    }

    /// 여행 변경을 구독하다가 값이 오면 목록을 다시 읽는다. 화면의 `.task` 가 취소하면 끝난다.
    ///
    /// 후보·반응·일정 변경(`.candidatesChanged`·`.reactionChanged`·`.scheduleChanged`)은 목록에 보이는 값이 없어 다시 읽지 않는다
    /// (반응·장소 추가마다 목록을 읽지 않게). 확정·확정 취소는 `.updated` 라 다시 읽는다(섹션이 바뀐다).
    public func observeChanges() async {
        for await change in await tripRepository.tripChanges() where !Self.isDetailOnlyChange(change) {
            await reload(showsFailure: false)
        }
    }

    private static func isDetailOnlyChange(_ change: TripChange) -> Bool {
        switch change {
        case .candidatesChanged, .reactionChanged, .scheduleChanged:
            true
        case .created, .updated, .deleted, .left, .joined:
            false
        }
    }

    /// 목록이 있으면 둔 채 다시 읽고, 없으면 처음부터 읽는다.
    ///
    /// 읽기가 겹치면(새로고침과 변경 알림) 최신 요청의 결과만 반영한다. 밀린 읽기는 최신 읽기가 끝날 때까지
    /// 기다렸다 끝나고, 밀린 쪽이 직접 한 새로고침이었으면 최신 읽기가 실패를 대신 알린다. 실패·취소하면 그 시점의 목록을 두고
    /// 진행 표시만 끈다. 시작할 때의 목록으로 되돌리면 먼저 끝난 새 결과를 옛 값으로 덮기 때문이다.
    /// - Parameter showsFailure: 사용자가 직접 새로고침했을 때만 실패를 알린다. 변경 알림·재진입으로 읽다 실패하면
    ///   지금 목록을 그대로 둔다(다른 화면에 있을 때 홈의 알림이 뜨지 않게).
    private func reload(showsFailure: Bool) async {
        guard case let .loaded(current, _) = state else {
            await load()
            return
        }
        let request = requests.begin(alertsFailure: showsFailure)
        state = .loaded(current, isRefreshing: true)
        let (trips, nickname) = await fetch()
        guard requests.isLatest(request) else {
            // 밀렸으면 최신 읽기가 끝날 때까지 기다린다. 당겨서 새로고침 표시가 결과보다 먼저 사라지지 않게 한다.
            await requests.waitForLatest()
            return
        }
        defer { requests.finish(request) }
        let alertsFailure = requests.consumeAlertsFailure()
        guard !Task.isCancelled else {
            stopRefreshing()
            return
        }
        switch trips {
        case let .success(trips):
            state = .loaded(HomeViewState(nickname: nickname ?? current.nickname, trips: trips), isRefreshing: false)
        case let .failure(error):
            stopRefreshing()
            if alertsFailure {
                failure = error
            }
        }
    }

    private func stopRefreshing() {
        if case let .loaded(shown, _) = state {
            state = .loaded(shown, isRefreshing: false)
        }
    }

    /// 목록과 닉네임을 함께 읽는다. 닉네임은 실패해도 목록을 실패로 만들지 않는다(`nil`).
    private func fetch() async -> (trips: Result<[TripSummary], TripError>, nickname: String?) {
        async let trips = fetchTrips()
        async let nickname = fetchNickname()
        return await (trips, nickname)
    }

    private func fetchTrips() async -> Result<[TripSummary], TripError> {
        do {
            return try await .success(tripRepository.fetchMyTrips())
        } catch {
            return .failure(error)
        }
    }

    private func fetchNickname() async -> String? {
        do {
            return try await memberRepository.fetchMe().nickname
        } catch {
            // 닉네임은 인사말 장식이다. 실패하면 닉네임 없는 인사말을 쓰고, 목록 화면은 그대로 보여 준다.
            return nil
        }
    }
}
