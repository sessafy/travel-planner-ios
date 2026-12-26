//
//  APIClientFactoryTests.swift
//  NetworkingTests
//

import Auth
import Foundation
@testable import Networking
import OpenAPIRuntime
import Testing

@Suite("APIClientFactory refresh 응답 매핑")
struct APIClientFactoryTests {
    @Test("200 응답은 토큰으로 바뀐다")
    func refreshTokens_ok_returnsTokens() async throws {
        let response = Components.Schemas.TokenResponse(accessToken: "new-access", refreshToken: "new-refresh")
        let client = StubRefreshAPI(output: .ok(.init(body: .json(response))))

        let tokens = try await APIClientFactory.refreshTokens(using: client, refreshToken: "old-refresh")

        #expect(tokens == AuthTokens(accessToken: "new-access", refreshToken: "new-refresh"))
    }

    @Test("거절과 명세 밖 응답을 구분한다", arguments: [
        RejectedResponse.badRequest,
        RejectedResponse.unauthorized,
        RejectedResponse.undocumented,
    ])
    private func refreshTokens_nonOK_throwsMatchingError(response: RejectedResponse) async {
        let client = StubRefreshAPI(output: response.output)

        await #expect(throws: response.expectedError) {
            try await APIClientFactory.refreshTokens(using: client, refreshToken: "old-refresh")
        }
    }
}

/// 매핑 테스트의 인자. 기대 에러가 로그아웃(`sessionExpired`)과 토큰 유지(`refreshFailed`)를 가른다.
private enum RejectedResponse: Sendable, CustomTestStringConvertible {
    case badRequest
    case unauthorized
    case undocumented

    var output: Operations.Refresh.Output {
        let error = Components.Schemas.ErrorResponse(code: "rejected", message: "")
        switch self {
        case .badRequest:
            return .badRequest(.init(body: .json(error)))
        case .unauthorized:
            return .unauthorized(.init(body: .json(error)))
        case .undocumented:
            return .undocumented(statusCode: 500, UndocumentedPayload())
        }
    }

    var expectedError: AuthenticationError {
        switch self {
        case .badRequest, .unauthorized:
            .sessionExpired
        case .undocumented:
            .refreshFailed
        }
    }

    var testDescription: String {
        switch self {
        case .badRequest:
            "400"
        case .unauthorized:
            "401"
        case .undocumented:
            "명세에 없는 500"
        }
    }
}

/// refresh 만 응답하는 `APIProtocol`. 나머지 operation 은 기록 후 실패한다.
private struct StubRefreshAPI: APIProtocol {
    let output: Operations.Refresh.Output

    func refresh(_: Operations.Refresh.Input) async throws -> Operations.Refresh.Output {
        output
    }

    func login(_: Operations.Login.Input) async throws -> Operations.Login.Output {
        try unexpected("login")
    }

    func logout(_: Operations.Logout.Input) async throws -> Operations.Logout.Output {
        try unexpected("logout")
    }

    func signup(_: Operations.Signup.Input) async throws -> Operations.Signup.Output {
        try unexpected("signup")
    }

    func previewInvitation(_: Operations.PreviewInvitation.Input) async throws -> Operations.PreviewInvitation.Output {
        try unexpected("previewInvitation")
    }

    func joinTrip(_: Operations.JoinTrip.Input) async throws -> Operations.JoinTrip.Output {
        try unexpected("joinTrip")
    }

    func getMe(_: Operations.GetMe.Input) async throws -> Operations.GetMe.Output {
        try unexpected("getMe")
    }

    func updateProfile(_: Operations.UpdateProfile.Input) async throws -> Operations.UpdateProfile.Output {
        try unexpected("updateProfile")
    }

    func withdraw(_: Operations.Withdraw.Input) async throws -> Operations.Withdraw.Output {
        try unexpected("withdraw")
    }

    func getRegions(_: Operations.GetRegions.Input) async throws -> Operations.GetRegions.Output {
        try unexpected("getRegions")
    }

    func getTerms(_: Operations.GetTerms.Input) async throws -> Operations.GetTerms.Output {
        try unexpected("getTerms")
    }

    func agree(_: Operations.Agree.Input) async throws -> Operations.Agree.Output {
        try unexpected("agree")
    }

    func getMyTrips(_: Operations.GetMyTrips.Input) async throws -> Operations.GetMyTrips.Output {
        try unexpected("getMyTrips")
    }

    func createTrip(_: Operations.CreateTrip.Input) async throws -> Operations.CreateTrip.Output {
        try unexpected("createTrip")
    }

    func getTrip(_: Operations.GetTrip.Input) async throws -> Operations.GetTrip.Output {
        try unexpected("getTrip")
    }

    func updateTrip(_: Operations.UpdateTrip.Input) async throws -> Operations.UpdateTrip.Output {
        try unexpected("updateTrip")
    }

    func deleteTrip(_: Operations.DeleteTrip.Input) async throws -> Operations.DeleteTrip.Output {
        try unexpected("deleteTrip")
    }

    func getCandidates(_: Operations.GetCandidates.Input) async throws -> Operations.GetCandidates.Output {
        try unexpected("getCandidates")
    }

    func createCandidate(_: Operations.CreateCandidate.Input) async throws -> Operations.CreateCandidate.Output {
        try unexpected("createCandidate")
    }

    func updateCandidate(_: Operations.UpdateCandidate.Input) async throws -> Operations.UpdateCandidate.Output {
        try unexpected("updateCandidate")
    }

    func deleteCandidate(_: Operations.DeleteCandidate.Input) async throws -> Operations.DeleteCandidate.Output {
        try unexpected("deleteCandidate")
    }

    func react(_: Operations.React.Input) async throws -> Operations.React.Output {
        try unexpected("react")
    }

    func cancelReaction(_: Operations.CancelReaction.Input) async throws -> Operations.CancelReaction.Output {
        try unexpected("cancelReaction")
    }

    func confirmTrip(_: Operations.ConfirmTrip.Input) async throws -> Operations.ConfirmTrip.Output {
        try unexpected("confirmTrip")
    }

    func cancelConfirmation(_: Operations.CancelConfirmation.Input) async throws -> Operations.CancelConfirmation.Output {
        try unexpected("cancelConfirmation")
    }

    func leaveTrip(_: Operations.LeaveTrip.Input) async throws -> Operations.LeaveTrip.Output {
        try unexpected("leaveTrip")
    }

    func getReactionStatus(_: Operations.GetReactionStatus.Input) async throws -> Operations.GetReactionStatus.Output {
        try unexpected("getReactionStatus")
    }

    func getSchedule(_: Operations.GetSchedule.Input) async throws -> Operations.GetSchedule.Output {
        try unexpected("getSchedule")
    }

    func addScheduleItems(_: Operations.AddScheduleItems.Input) async throws -> Operations.AddScheduleItems.Output {
        try unexpected("addScheduleItems")
    }

    func reorderScheduleItems(_: Operations.ReorderScheduleItems.Input) async throws -> Operations.ReorderScheduleItems.Output {
        try unexpected("reorderScheduleItems")
    }

    func removeScheduleItem(_: Operations.RemoveScheduleItem.Input) async throws -> Operations.RemoveScheduleItem.Output {
        try unexpected("removeScheduleItem")
    }

    func getAppConfig(_: Operations.GetAppConfig.Input) async throws -> Operations.GetAppConfig.Output {
        try unexpected("getAppConfig")
    }

    func reviewLogin(_: Operations.ReviewLogin.Input) async throws -> Operations.ReviewLogin.Output {
        try unexpected("reviewLogin")
    }

    private func unexpected<Output>(_ operationID: String) throws -> Output {
        Issue.record("이 테스트는 \(operationID) 를 호출하지 않아야 한다")
        throw UnexpectedCall()
    }
}

private struct UnexpectedCall: Error {}
