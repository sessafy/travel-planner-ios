//
//  AppConfigStoreTests.swift
//  TravelPlannerTests
//

import Domain
import Testing
@testable import TravelPlanner

@MainActor
@Suite("AppConfigStore")
struct AppConfigStoreTests {
    private let config = AppConfig(isReviewLoginEnabled: true, minimumBuild: 12)

    @Test("내 빌드가 최소 빌드보다 낮을 때만 업데이트를 요구한다", arguments: [
        (11, true),
        (12, false),
        (13, false),
        (nil, false),
    ] as [(Int?, Bool)])
    func start_success_requiresUpdateOnlyWhenLower(build: Int?, expected: Bool) async {
        let store = AppConfigStore(repository: SpyAppConfigRepository(result: .success(config)), build: build)

        await load(store)

        #expect(store.isUpdateRequired == expected)
    }

    @Test("받은 설정을 그대로 들고 있는다")
    func start_success_keepsConfig() async {
        let store = AppConfigStore(repository: SpyAppConfigRepository(result: .success(config)), build: 12)

        await load(store)

        #expect(store.config == config)
    }

    @Test("심사용 로그인 여부는 받은 설정을 따른다", arguments: [true, false])
    func start_success_followsReviewLoginEnabled(isEnabled: Bool) async {
        let config = AppConfig(isReviewLoginEnabled: isEnabled, minimumBuild: 1)
        let store = AppConfigStore(repository: SpyAppConfigRepository(result: .success(config)), build: 1)

        await load(store)

        #expect(store.isReviewLoginEnabled == isEnabled)
    }

    @Test("받지 못하면 설정 없이 통과시키고 심사용 로그인을 숨긴다")
    func start_failure_doesNotRequireUpdate() async {
        let store = AppConfigStore(repository: SpyAppConfigRepository(result: .failure(.unavailable)), build: 1)

        await load(store)

        #expect(store.config == nil)
        #expect(!store.isReviewLoginEnabled)
        #expect(!store.isUpdateRequired)
    }

    @Test("여러 번 시작해도 내 빌드 번호로 한 번만 요청한다")
    func start_twice_fetchesOnceWithBuild() async {
        let repository = SpyAppConfigRepository(result: .success(config))
        let store = AppConfigStore(repository: repository, build: 12)

        store.start()
        await load(store)

        #expect(await repository.builds == [12])
    }

    /// 응답이 늦어도 스플래시가 멈추지 않아야 한다. 시작하지 않은 저장소는 끝나지 않는 요청과 같다.
    @Test("요청이 끝나지 않아도 제한 시간이 끝나면 기다리기를 마친다")
    func waitUntilFinished_neverFinishing_returnsAfterTimeout() async {
        let store = AppConfigStore(repository: SpyAppConfigRepository(result: .success(config)), build: 1)

        await store.waitUntilFinished {}

        #expect(!store.isUpdateRequired)
    }

    /// 요청이 끝날 때까지만 기다린다. 제한 시간은 취소될 때까지 끝나지 않는다.
    private func load(_ store: AppConfigStore) async {
        store.start()
        await store.waitUntilFinished {
            for await _ in AsyncStream<Void>.makeStream().stream {}
        }
    }
}

/// 받은 빌드 번호를 기록하고 정해진 결과를 돌려준다.
private actor SpyAppConfigRepository: AppConfigRepository {
    private let result: Result<AppConfig, AppConfigError>
    private(set) var builds: [Int?] = []

    init(result: Result<AppConfig, AppConfigError>) {
        self.result = result
    }

    func fetchConfig(build: Int?) async throws(AppConfigError) -> AppConfig {
        builds.append(build)
        return try result.get()
    }
}
