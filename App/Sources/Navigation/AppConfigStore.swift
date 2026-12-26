//
//  AppConfigStore.swift
//  TravelPlanner
//

import Domain
import Observation

/// 앱을 켤 때 한 번 받은 앱 설정. 앱 수명 동안 하나를 쓴다.
///
/// 받지 못하면 `config` 는 `nil` 로 남고 앱은 그대로 쓴다. 다음에 앱을 켤 때 다시 받는다.
@MainActor
@Observable
final class AppConfigStore {
    /// 받은 설정. 아직 받지 못했거나 실패했으면 `nil`.
    private(set) var config: AppConfig?

    @ObservationIgnored private let repository: any AppConfigRepository
    @ObservationIgnored private let build: Int?
    @ObservationIgnored private var isStarted = false
    /// 요청이 끝나면(성공·실패 모두) 닫힌다. 값은 보내지 않는다.
    @ObservationIgnored private let finished = AsyncStream<Void>.makeStream()

    /// - Parameter build: 내 앱의 빌드 번호. 모르면 `nil` 이고 업데이트를 강제하지 않는다.
    init(repository: any AppConfigRepository, build: Int?) {
        self.repository = repository
        self.build = build
    }

    /// 내 빌드가 최소 빌드보다 낮은지. `true` 면 `AppRootView` 가 앱 전체를 업데이트 화면으로 바꾼다.
    var isUpdateRequired: Bool {
        guard let build, let config else { return false }
        return config.requiresUpdate(build: build)
    }

    /// 로그인 화면에 심사용 로그인 버튼을 보일지. 설정을 받지 못했으면 숨긴다.
    var isReviewLoginEnabled: Bool {
        config?.isReviewLoginEnabled ?? false
    }

    /// 설정을 받기 시작한다. 여러 번 불러도 요청은 한 번이다.
    ///
    /// 화면의 수명과 상관없이 끝까지 받는다. 스플래시가 먼저 넘어간 뒤 늦게 온 결과도 반영한다.
    func start() {
        guard !isStarted else { return }
        isStarted = true
        Task {
            // 실패는 저장소가 보고했다. 설정 없이도 앱을 쓸 수 있어야 하므로 여기서는 넘어간다.
            config = try? await repository.fetchConfig(build: build)
            finished.continuation.finish()
        }
    }

    /// 요청이 끝나거나 `timeout` 이 끝날 때까지 기다린다. 느린 네트워크가 스플래시를 붙잡지 않게 한다.
    func waitUntilFinished(orUntil timeout: @escaping @Sendable () async -> Void) async {
        let stream = finished.stream
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                for await _ in stream {}
            }
            group.addTask { await timeout() }
            await group.next()
            group.cancelAll()
        }
    }
}
