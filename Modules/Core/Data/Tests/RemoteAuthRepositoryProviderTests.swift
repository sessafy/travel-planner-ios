//
//  RemoteAuthRepositoryProviderTests.swift
//  DataTests
//

import Auth
import AuthTesting
import Data
import DiagnosticsTesting
import Domain
import Networking
import OpenAPIRuntime
import Testing

/// 로그인에 쓴 소셜 제공자의 보관(`signedInProvider()`). 약관 미동의 회원의 탈퇴가 가입 경로를 알아내는 데 쓴다.
@Suite("RemoteAuthRepository 가입 경로 보관", .timeLimit(.minutes(1)))
struct RemoteAuthRepositoryProviderTests {
    private let reporter = SpyDiagnosticReporter()

    @Test("세션을 만든 로그인은 제공자를 보관한다")
    func signIn_sessionStarted_storesProvider() async throws {
        let providerStore = InMemorySignInProviderStore()
        let repository = makeRepository(
            client: StubAPI(login: .success(.ok(.init(body: .json(Self.signedInResponse))))),
            providerStore: providerStore
        )

        _ = try await repository.signIn(with: .naver(accessToken: "naver-token"))

        #expect(await repository.signedInProvider() == .naver)
    }

    @Test("가입이 필요한 로그인도 제공자를 보관한다")
    func signIn_signupRequired_storesProvider() async throws {
        let providerStore = InMemorySignInProviderStore()
        let response = Components.Schemas.LoginResponse(
            accessToken: nil,
            refreshToken: nil,
            signupRequired: true,
            signupToken: "signup",
            termsAgreementRequired: false
        )
        let repository = makeRepository(
            client: StubAPI(login: .success(.ok(.init(body: .json(response))))),
            providerStore: providerStore
        )

        _ = try await repository.signIn(with: .kakao(accessToken: "kakao-token"))

        #expect(await providerStore.provider == "kakao")
    }

    /// 만료로 끝난 이전 세션의 값이 남은 채 저장이 실패하면, 틀린 제공자 대신 모르는 것(nil)으로 둔다.
    @Test("제공자를 저장하지 못하면 남은 이전 값을 지운다")
    func signIn_saveFailure_clearsStaleProvider() async throws {
        let providerStore = InMemorySignInProviderStore(provider: "naver", failsSave: true)
        let repository = makeRepository(
            client: StubAPI(login: .success(.ok(.init(body: .json(Self.signedInResponse))))),
            providerStore: providerStore
        )

        _ = try await repository.signIn(with: .kakao(accessToken: "kakao-token"))

        #expect(await repository.signedInProvider() == nil)
    }

    @Test("제공자를 저장하지 못하면 Keychain 실패로 보고한다")
    func signIn_saveFailure_reportsKeychainFailure() async throws {
        let repository = makeRepository(
            client: StubAPI(login: .success(.ok(.init(body: .json(Self.signedInResponse))))),
            providerStore: InMemorySignInProviderStore(failsSave: true)
        )

        _ = try await repository.signIn(with: .kakao(accessToken: "kakao-token"))

        #expect(reporter.reported.map(\.errorType) == [Self.storeFailureType])
        #expect(reporter.reported.map(\.errorCode) == [Int(InMemorySignInProviderStore.failureStatus)])
    }

    @Test("보관한 값을 읽지 못하면 nil 이고 보고한다")
    func signedInProvider_loadFailure_isNilAndReports() async {
        let repository = makeRepository(
            client: StubAPI(),
            providerStore: InMemorySignInProviderStore(provider: "naver", failsLoad: true)
        )

        #expect(await repository.signedInProvider() == nil)
        #expect(reporter.reported.map(\.errorType) == [Self.storeFailureType])
        #expect(reporter.reported.map(\.errorCode) == [Int(InMemorySignInProviderStore.failureStatus)])
    }

    @Test("로그아웃 때 보관한 값을 지우지 못하면 보고하고 로그아웃은 계속한다")
    func signOut_clearFailure_reportsAndSignsOut() async {
        let repository = makeRepository(
            client: StubAPI(logout: .success(.noContent(.init()))),
            tokens: Self.tokens,
            providerStore: InMemorySignInProviderStore(provider: "naver", failsClear: true)
        )
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedIn)

        _ = try? await repository.signOut()

        #expect(await statuses.next() == .signedOut)
        #expect(reporter.reported.map(\.errorType) == [Self.storeFailureType])
        #expect(reporter.reported.map(\.errorCode) == [Int(InMemorySignInProviderStore.failureStatus)])
    }

    @Test("로그인이 거절되면 보관한 값을 바꾸지 않는다")
    func signIn_unauthorized_keepsStoredProvider() async {
        let providerStore = InMemorySignInProviderStore(provider: "naver")
        let error = Components.Schemas.ErrorResponse(code: "SOCIAL_AUTH_FAILED", message: "")
        let repository = makeRepository(
            client: StubAPI(login: .success(.unauthorized(.init(body: .json(error))))),
            providerStore: providerStore
        )

        _ = try? await repository.signIn(with: .kakao(accessToken: "kakao-token"))

        #expect(await providerStore.provider == "naver")
    }

    @Test("로그아웃하면 보관한 값을 지운다")
    func signOut_always_clearsProvider() async {
        let providerStore = InMemorySignInProviderStore(provider: "naver")
        let repository = makeRepository(
            client: StubAPI(logout: .success(.noContent(.init()))),
            tokens: Self.tokens,
            providerStore: providerStore
        )

        _ = try? await repository.signOut()

        #expect(await providerStore.provider == nil)
    }

    @Test("탈퇴에 성공하면 보관한 값을 지운다")
    func withdraw_noContent_clearsProvider() async throws {
        let providerStore = InMemorySignInProviderStore(provider: "naver")
        let repository = makeRepository(
            client: StubAPI(withdraw: .success(.noContent(.init()))),
            tokens: Self.tokens,
            providerStore: providerStore
        )

        try await repository.withdraw(naverAccessToken: "naver-token")

        #expect(await providerStore.provider == nil)
    }

    @Test("탈퇴에 실패하면 계정이 남으므로 보관한 값도 남긴다")
    func withdraw_failure_keepsProvider() async {
        let providerStore = InMemorySignInProviderStore(provider: "naver")
        let error = Components.Schemas.ErrorResponse(code: "INVALID_TOKEN", message: "")
        let repository = makeRepository(
            client: StubAPI(withdraw: .success(.unauthorized(.init(body: .json(error))))),
            tokens: Self.tokens,
            providerStore: providerStore
        )

        _ = try? await repository.withdraw(naverAccessToken: "naver-token")

        #expect(await providerStore.provider == "naver")
    }

    @Test("보관한 값을 알 수 없으면 nil 이다")
    func signedInProvider_unknownStoredValue_isNil() async {
        let repository = makeRepository(
            client: StubAPI(),
            providerStore: InMemorySignInProviderStore(provider: "unknown")
        )

        #expect(await repository.signedInProvider() == nil)
    }

    @Test("보관한 값이 없으면 nil 이다")
    func signedInProvider_nothingStored_isNil() async {
        let repository = makeRepository(client: StubAPI(), providerStore: InMemorySignInProviderStore())

        #expect(await repository.signedInProvider() == nil)
    }

    private static let tokens = AuthTokens(accessToken: "access", refreshToken: "refresh")
    /// 메모리 저장소는 실제 Keychain 저장소처럼 `KeychainError.unexpectedStatus` 로 실패한다.
    private static let storeFailureType = "KeychainError.unexpectedStatus"

    private static let signedInResponse = Components.Schemas.LoginResponse(
        accessToken: "access",
        refreshToken: "refresh",
        signupRequired: false,
        signupToken: nil,
        termsAgreementRequired: false
    )

    private func makeRepository(
        client: StubAPI,
        tokens: AuthTokens? = nil,
        providerStore: InMemorySignInProviderStore
    ) -> RemoteAuthRepository {
        // 로그인·로그아웃·탈퇴는 갱신하지 않는다.
        let session = AuthSession(
            store: InMemoryTokenStore(tokens: tokens),
            refresh: { _ in throw AuthenticationError.refreshFailed }
        )
        return RemoteAuthRepository(client: client, session: session, providerStore: providerStore, reporter: reporter)
    }
}
