//
//  StubAPI.swift
//  DataTests
//

import Networking
import Testing

/// 정해진 결과를 돌려주는 `APIProtocol`. Data 테스트끼리만 쓰므로 Testing 모듈로 빼지 않는다.
///
/// 결과를 정하지 않은 operation 은 호출되면 기록 후 실패한다.
/// 명세에 operation 이 늘면 여기에도 메서드가 늘어난다. 아직 Repository 가 없는 operation 은
/// 맨 아래에 결과 없이 둔다.
/// 요청 본문을 확인하는 테스트는 `recorder` 로 받은 입력을 읽는다.
struct StubAPI: APIProtocol {
    let recorder = Recorder()

    private let login: Result<Operations.Login.Output, any Error>?
    private let signup: Result<Operations.Signup.Output, any Error>?
    private let logout: Result<Operations.Logout.Output, any Error>?
    private let getMe: Result<Operations.GetMe.Output, any Error>?
    private let updateProfile: Result<Operations.UpdateProfile.Output, any Error>?
    private let updateMarketingAgreement: Result<Operations.UpdateMarketingAgreement.Output, any Error>?
    private let withdraw: Result<Operations.Withdraw.Output, any Error>?
    private let getTerms: Result<Operations.GetTerms.Output, any Error>?
    private let agree: Result<Operations.Agree.Output, any Error>?

    init(
        login: Result<Operations.Login.Output, any Error>? = nil,
        signup: Result<Operations.Signup.Output, any Error>? = nil,
        logout: Result<Operations.Logout.Output, any Error>? = nil,
        getMe: Result<Operations.GetMe.Output, any Error>? = nil,
        updateProfile: Result<Operations.UpdateProfile.Output, any Error>? = nil,
        updateMarketingAgreement: Result<Operations.UpdateMarketingAgreement.Output, any Error>? = nil,
        withdraw: Result<Operations.Withdraw.Output, any Error>? = nil,
        getTerms: Result<Operations.GetTerms.Output, any Error>? = nil,
        agree: Result<Operations.Agree.Output, any Error>? = nil
    ) {
        self.login = login
        self.signup = signup
        self.logout = logout
        self.getMe = getMe
        self.updateProfile = updateProfile
        self.updateMarketingAgreement = updateMarketingAgreement
        self.withdraw = withdraw
        self.getTerms = getTerms
        self.agree = agree
    }

    func login(_ input: Operations.Login.Input) async throws -> Operations.Login.Output {
        await recorder.record(login: input)
        return try result(login, "login")
    }

    func signup(_ input: Operations.Signup.Input) async throws -> Operations.Signup.Output {
        await recorder.record(signup: input)
        return try result(signup, "signup")
    }

    func logout(_ input: Operations.Logout.Input) async throws -> Operations.Logout.Output {
        await recorder.record(logout: input)
        return try result(logout, "logout")
    }

    func getMe(_: Operations.GetMe.Input) async throws -> Operations.GetMe.Output {
        try result(getMe, "getMe")
    }

    func updateProfile(_ input: Operations.UpdateProfile.Input) async throws -> Operations.UpdateProfile.Output {
        await recorder.record(updateProfile: input)
        return try result(updateProfile, "updateProfile")
    }

    func updateMarketingAgreement(_: Operations.UpdateMarketingAgreement.Input) async throws -> Operations.UpdateMarketingAgreement.Output {
        try result(updateMarketingAgreement, "updateMarketingAgreement")
    }

    func withdraw(_ input: Operations.Withdraw.Input) async throws -> Operations.Withdraw.Output {
        await recorder.record(withdraw: input)
        return try result(withdraw, "withdraw")
    }

    func getTerms(_: Operations.GetTerms.Input) async throws -> Operations.GetTerms.Output {
        try result(getTerms, "getTerms")
    }

    func agree(_ input: Operations.Agree.Input) async throws -> Operations.Agree.Output {
        await recorder.record(agree: input)
        return try result(agree, "agree")
    }

    // MARK: - 결과를 정할 수 없는 operation

    func refresh(_: Operations.Refresh.Input) async throws -> Operations.Refresh.Output {
        try result(nil, "refresh")
    }

    func previewInvitation(_: Operations.PreviewInvitation.Input) async throws -> Operations.PreviewInvitation.Output {
        try result(nil, "previewInvitation")
    }

    func joinTrip(_: Operations.JoinTrip.Input) async throws -> Operations.JoinTrip.Output {
        try result(nil, "joinTrip")
    }

    func getRegions(_: Operations.GetRegions.Input) async throws -> Operations.GetRegions.Output {
        try result(nil, "getRegions")
    }

    func getMyTrips(_: Operations.GetMyTrips.Input) async throws -> Operations.GetMyTrips.Output {
        try result(nil, "getMyTrips")
    }

    func createTrip(_: Operations.CreateTrip.Input) async throws -> Operations.CreateTrip.Output {
        try result(nil, "createTrip")
    }

    func getTrip(_: Operations.GetTrip.Input) async throws -> Operations.GetTrip.Output {
        try result(nil, "getTrip")
    }

    func updateTrip(_: Operations.UpdateTrip.Input) async throws -> Operations.UpdateTrip.Output {
        try result(nil, "updateTrip")
    }

    func deleteTrip(_: Operations.DeleteTrip.Input) async throws -> Operations.DeleteTrip.Output {
        try result(nil, "deleteTrip")
    }

    func getCandidates(_: Operations.GetCandidates.Input) async throws -> Operations.GetCandidates.Output {
        try result(nil, "getCandidates")
    }

    func createCandidate(_: Operations.CreateCandidate.Input) async throws -> Operations.CreateCandidate.Output {
        try result(nil, "createCandidate")
    }

    func updateCandidate(_: Operations.UpdateCandidate.Input) async throws -> Operations.UpdateCandidate.Output {
        try result(nil, "updateCandidate")
    }

    func deleteCandidate(_: Operations.DeleteCandidate.Input) async throws -> Operations.DeleteCandidate.Output {
        try result(nil, "deleteCandidate")
    }

    func react(_: Operations.React.Input) async throws -> Operations.React.Output {
        try result(nil, "react")
    }

    func cancelReaction(_: Operations.CancelReaction.Input) async throws -> Operations.CancelReaction.Output {
        try result(nil, "cancelReaction")
    }

    func confirmTrip(_: Operations.ConfirmTrip.Input) async throws -> Operations.ConfirmTrip.Output {
        try result(nil, "confirmTrip")
    }

    func cancelConfirmation(_: Operations.CancelConfirmation.Input) async throws -> Operations.CancelConfirmation.Output {
        try result(nil, "cancelConfirmation")
    }

    func leaveTrip(_: Operations.LeaveTrip.Input) async throws -> Operations.LeaveTrip.Output {
        try result(nil, "leaveTrip")
    }

    func getReactionStatus(_: Operations.GetReactionStatus.Input) async throws -> Operations.GetReactionStatus.Output {
        try result(nil, "getReactionStatus")
    }

    func getSchedule(_: Operations.GetSchedule.Input) async throws -> Operations.GetSchedule.Output {
        try result(nil, "getSchedule")
    }

    func addScheduleItems(_: Operations.AddScheduleItems.Input) async throws -> Operations.AddScheduleItems.Output {
        try result(nil, "addScheduleItems")
    }

    func reorderScheduleItems(_: Operations.ReorderScheduleItems.Input) async throws -> Operations.ReorderScheduleItems.Output {
        try result(nil, "reorderScheduleItems")
    }

    func removeScheduleItem(_: Operations.RemoveScheduleItem.Input) async throws -> Operations.RemoveScheduleItem.Output {
        try result(nil, "removeScheduleItem")
    }

    private func result<Output>(_ result: Result<Output, any Error>?, _ operationID: String) throws -> Output {
        guard let result else {
            Issue.record("이 테스트는 \(operationID) 를 호출하지 않아야 한다")
            throw UnexpectedCall()
        }
        return try result.get()
    }

    /// 요청 본문을 확인하는 테스트를 위해 받은 입력을 모은다.
    actor Recorder {
        private(set) var loginInputs: [Operations.Login.Input] = []
        private(set) var signupInputs: [Operations.Signup.Input] = []
        private(set) var logoutInputs: [Operations.Logout.Input] = []
        private(set) var updateProfileInputs: [Operations.UpdateProfile.Input] = []
        private(set) var withdrawInputs: [Operations.Withdraw.Input] = []
        private(set) var agreeInputs: [Operations.Agree.Input] = []

        func record(login input: Operations.Login.Input) {
            loginInputs.append(input)
        }

        func record(signup input: Operations.Signup.Input) {
            signupInputs.append(input)
        }

        func record(logout input: Operations.Logout.Input) {
            logoutInputs.append(input)
        }

        func record(updateProfile input: Operations.UpdateProfile.Input) {
            updateProfileInputs.append(input)
        }

        func record(withdraw input: Operations.Withdraw.Input) {
            withdrawInputs.append(input)
        }

        func record(agree input: Operations.Agree.Input) {
            agreeInputs.append(input)
        }
    }
}

private struct UnexpectedCall: Error {}
