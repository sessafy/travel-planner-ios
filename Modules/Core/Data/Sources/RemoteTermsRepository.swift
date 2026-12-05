//
//  RemoteTermsRepository.swift
//  Data
//

import Diagnostics
import Domain
import Networking

/// 서버에서 약관 목록을 읽고 동의를 보내는 `TermsRepository` 구현.
///
/// 생성된 `APIProtocol` 에 의존한다. 기본 URL, 인증, 재시도는 App 이 `APIClientFactory` 로 조립한다.
/// 보고 규칙은 `RemoteAuthRepository` 와 같다. 생성 클라이언트를 부르는 `catch` 에서만 보고하고,
/// 서버가 돌려준 응답은 보고하지 않는다.
public struct RemoteTermsRepository: TermsRepository {
    private let client: any APIProtocol
    private let reporter: any DiagnosticReporting

    public init(client: any APIProtocol, reporter: any DiagnosticReporting) {
        self.client = client
        self.reporter = reporter
    }

    public func fetchTerms() async throws(TermsError) -> [Terms] {
        let output: Operations.GetTerms.Output
        do {
            output = try await client.getTerms()
        } catch {
            // 전송 실패의 종류는 화면이 구분하지 않으므로 도메인 에러 하나로 모은다.
            // 본문 디코딩 실패와 콘텐츠 타입 불일치도 생성 코드가 ClientError 로 던지므로 여기로 온다.
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            // 지금 명세의 200 본문은 JSON 하나뿐이라 던지지 않는다. 콘텐츠 타입이 늘면 JSON 이 아닌 본문이 여기로 온다.
            // 다른 Repository 와 같이 `.unavailable` 로 둔다. `.invalidData` 는 받은 약관을 해석하지 못한 경우만 뜻한다.
            guard let responses = try? ok.body.json else {
                throw .unavailable
            }
            var terms: [Terms] = []
            for response in responses {
                try terms.append(response.toDomain())
            }
            return terms
        case .undocumented:
            // 서버가 돌려준 응답이라 서버 로그에 남는다. 클라이언트는 보고하지 않는다.
            throw .unavailable
        }
    }

    /// 빈 배열도 그대로 보낸다. 서버의 `minItems 1` 위반은 400 으로 와서 `.requiredTermsNotAgreed` 가 된다.
    public func agree(_ agreements: [TermsAgreement]) async throws(TermsError) {
        let body = Components.Schemas.TermsAgreementRequest(
            agreements: agreements.map { .init(agreed: $0.agreed, termsId: $0.termsID) }
        )
        let output: Operations.Agree.Output
        do {
            output = try await client.agree(body: .json(body))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case .noContent:
            return
        case .badRequest:
            throw .requiredTermsNotAgreed
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }
}
