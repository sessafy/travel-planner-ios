//
//  RemoteMemberRepository.swift
//  Data
//

import Diagnostics
import Domain
import Networking

/// 서버에서 내 정보를 읽고 프로필·마케팅 동의를 바꾸는 `MemberRepository` 구현.
///
/// 생성된 `APIProtocol` 에 의존한다. 기본 URL, 인증, 재시도는 App 이 `APIClientFactory` 로 조립한다.
/// 보고 규칙은 `RemoteAuthRepository` 와 같다. 생성 클라이언트를 부르는 `catch` 에서만 보고하고,
/// 서버가 돌려준 응답은 보고하지 않는다.
///
/// 401 은 미들웨어가 토큰을 갱신하고 다시 보낸 뒤에도 거절된 것이다. 세션 만료는 `AuthSession` 이 알리므로
/// 여기서는 `.unavailable` 로만 올린다.
public struct RemoteMemberRepository: MemberRepository {
    private let client: any APIProtocol
    private let reporter: any DiagnosticReporting

    public init(client: any APIProtocol, reporter: any DiagnosticReporting) {
        self.client = client
        self.reporter = reporter
    }

    public func fetchMe() async throws(MemberError) -> Member {
        let output: Operations.GetMe.Output
        do {
            output = try await client.getMe()
        } catch {
            // 전송 실패의 종류는 화면이 구분하지 않으므로 도메인 에러 하나로 모은다.
            // 본문 디코딩 실패와 콘텐츠 타입 불일치도 생성 코드가 ClientError 로 던지므로 여기로 온다.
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
        case .forbidden:
            throw .termsNotAgreed
        case .unauthorized, .undocumented:
            // 서버가 돌려준 응답이라 서버 로그에 남는다. 클라이언트는 보고하지 않는다.
            throw .unavailable
        }
    }

    public func updateProfile(nickname: String, profile: MemberProfile) async throws(MemberError) -> Member {
        let body = Components.Schemas.ProfileUpdateRequest(
            character: profile.character,
            color: profile.color,
            nickname: nickname
        )
        let output: Operations.UpdateProfile.Output
        do {
            output = try await client.updateProfile(body: .json(body))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case .badRequest:
            throw .invalidProfile
        case .conflict:
            throw .duplicateNickname
        case .unauthorized, .undocumented:
            // 명세에 403 이 없어 TERMS_NOT_AGREED 도 여기로 온다. 약관 동의 화면 이동은 getMe 의 403 이 맡는다.
            throw .unavailable
        }
    }

    public func updateMarketingAgreement(_ agreed: Bool) async throws(MemberError) -> Member {
        let output: Operations.UpdateMarketingAgreement.Output
        do {
            output = try await client.updateMarketingAgreement(body: .json(.init(agreed: agreed)))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return response.toDomain()
        case .unauthorized, .undocumented:
            throw .unavailable
        }
    }
}
