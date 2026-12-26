//
//  RemoteAppConfigRepository.swift
//  Data
//

import Diagnostics
import Domain
import Networking

/// 서버에서 앱 설정을 받는 `AppConfigRepository` 구현.
///
/// 보고 규칙은 `RemoteTermsRepository` 와 같다. 생성 클라이언트를 부르는 `catch` 에서만 보고하고,
/// 서버가 돌려준 응답은 보고하지 않는다.
public struct RemoteAppConfigRepository: AppConfigRepository {
    private let client: any APIProtocol
    private let reporter: any DiagnosticReporting

    public init(client: any APIProtocol, reporter: any DiagnosticReporting) {
        self.client = client
        self.reporter = reporter
    }

    public func fetchConfig(build: Int?) async throws(AppConfigError) -> AppConfig {
        let output: Operations.GetAppConfig.Output
        do {
            output = try await client.getAppConfig(query: .init(build: build.map { Int32(clamping: $0) }))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            // 지금 명세의 200 본문은 JSON 하나뿐이라 던지지 않는다. 콘텐츠 타입이 늘면 JSON 이 아닌 본문이 여기로 온다.
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case .badRequest, .undocumented:
            throw .unavailable
        }
    }
}
