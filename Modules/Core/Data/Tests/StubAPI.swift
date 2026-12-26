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
    private let withdraw: Result<Operations.Withdraw.Output, any Error>?
    private let getTerms: Result<Operations.GetTerms.Output, any Error>?
    private let agree: Result<Operations.Agree.Output, any Error>?
    private let getMyTrips: Result<Operations.GetMyTrips.Output, any Error>?
    private let getTrip: Result<Operations.GetTrip.Output, any Error>?
    private let createTrip: Result<Operations.CreateTrip.Output, any Error>?
    private let updateTrip: Result<Operations.UpdateTrip.Output, any Error>?
    private let deleteTrip: Result<Operations.DeleteTrip.Output, any Error>?
    private let leaveTrip: Result<Operations.LeaveTrip.Output, any Error>?
    private let getRegions: Result<Operations.GetRegions.Output, any Error>?
    private let previewInvitation: Result<Operations.PreviewInvitation.Output, any Error>?
    private let joinTrip: Result<Operations.JoinTrip.Output, any Error>?
    private let getCandidates: Result<Operations.GetCandidates.Output, any Error>?
    private let createCandidate: Result<Operations.CreateCandidate.Output, any Error>?
    private let deleteCandidate: Result<Operations.DeleteCandidate.Output, any Error>?
    private let updateCandidate: Result<Operations.UpdateCandidate.Output, any Error>?
    private let react: Result<Operations.React.Output, any Error>?
    private let cancelReaction: Result<Operations.CancelReaction.Output, any Error>?
    private let getReactionStatus: Result<Operations.GetReactionStatus.Output, any Error>?
    private let getSchedule: Result<Operations.GetSchedule.Output, any Error>?
    private let addScheduleItems: Result<Operations.AddScheduleItems.Output, any Error>?
    private let reorderScheduleItems: Result<Operations.ReorderScheduleItems.Output, any Error>?
    private let removeScheduleItem: Result<Operations.RemoveScheduleItem.Output, any Error>?
    private let confirmTrip: Result<Operations.ConfirmTrip.Output, any Error>?
    private let cancelConfirmation: Result<Operations.CancelConfirmation.Output, any Error>?
    private let getAppConfig: Result<Operations.GetAppConfig.Output, any Error>?
    private let reviewLogin: Result<Operations.ReviewLogin.Output, any Error>?

    init(
        login: Result<Operations.Login.Output, any Error>? = nil,
        signup: Result<Operations.Signup.Output, any Error>? = nil,
        logout: Result<Operations.Logout.Output, any Error>? = nil,
        getMe: Result<Operations.GetMe.Output, any Error>? = nil,
        updateProfile: Result<Operations.UpdateProfile.Output, any Error>? = nil,
        withdraw: Result<Operations.Withdraw.Output, any Error>? = nil,
        getTerms: Result<Operations.GetTerms.Output, any Error>? = nil,
        agree: Result<Operations.Agree.Output, any Error>? = nil,
        getMyTrips: Result<Operations.GetMyTrips.Output, any Error>? = nil,
        getTrip: Result<Operations.GetTrip.Output, any Error>? = nil,
        createTrip: Result<Operations.CreateTrip.Output, any Error>? = nil,
        updateTrip: Result<Operations.UpdateTrip.Output, any Error>? = nil,
        deleteTrip: Result<Operations.DeleteTrip.Output, any Error>? = nil,
        leaveTrip: Result<Operations.LeaveTrip.Output, any Error>? = nil,
        getRegions: Result<Operations.GetRegions.Output, any Error>? = nil,
        previewInvitation: Result<Operations.PreviewInvitation.Output, any Error>? = nil,
        joinTrip: Result<Operations.JoinTrip.Output, any Error>? = nil,
        getCandidates: Result<Operations.GetCandidates.Output, any Error>? = nil,
        createCandidate: Result<Operations.CreateCandidate.Output, any Error>? = nil,
        deleteCandidate: Result<Operations.DeleteCandidate.Output, any Error>? = nil,
        updateCandidate: Result<Operations.UpdateCandidate.Output, any Error>? = nil,
        react: Result<Operations.React.Output, any Error>? = nil,
        cancelReaction: Result<Operations.CancelReaction.Output, any Error>? = nil,
        getReactionStatus: Result<Operations.GetReactionStatus.Output, any Error>? = nil,
        getSchedule: Result<Operations.GetSchedule.Output, any Error>? = nil,
        addScheduleItems: Result<Operations.AddScheduleItems.Output, any Error>? = nil,
        reorderScheduleItems: Result<Operations.ReorderScheduleItems.Output, any Error>? = nil,
        removeScheduleItem: Result<Operations.RemoveScheduleItem.Output, any Error>? = nil,
        confirmTrip: Result<Operations.ConfirmTrip.Output, any Error>? = nil,
        cancelConfirmation: Result<Operations.CancelConfirmation.Output, any Error>? = nil,
        getAppConfig: Result<Operations.GetAppConfig.Output, any Error>? = nil,
        reviewLogin: Result<Operations.ReviewLogin.Output, any Error>? = nil
    ) {
        self.login = login
        self.signup = signup
        self.logout = logout
        self.getMe = getMe
        self.updateProfile = updateProfile
        self.withdraw = withdraw
        self.getTerms = getTerms
        self.agree = agree
        self.getMyTrips = getMyTrips
        self.getTrip = getTrip
        self.createTrip = createTrip
        self.updateTrip = updateTrip
        self.deleteTrip = deleteTrip
        self.leaveTrip = leaveTrip
        self.getRegions = getRegions
        self.previewInvitation = previewInvitation
        self.joinTrip = joinTrip
        self.getCandidates = getCandidates
        self.createCandidate = createCandidate
        self.deleteCandidate = deleteCandidate
        self.updateCandidate = updateCandidate
        self.react = react
        self.cancelReaction = cancelReaction
        self.getReactionStatus = getReactionStatus
        self.getSchedule = getSchedule
        self.addScheduleItems = addScheduleItems
        self.reorderScheduleItems = reorderScheduleItems
        self.removeScheduleItem = removeScheduleItem
        self.confirmTrip = confirmTrip
        self.cancelConfirmation = cancelConfirmation
        self.getAppConfig = getAppConfig
        self.reviewLogin = reviewLogin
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

    func getMyTrips(_: Operations.GetMyTrips.Input) async throws -> Operations.GetMyTrips.Output {
        try result(getMyTrips, "getMyTrips")
    }

    func getTrip(_ input: Operations.GetTrip.Input) async throws -> Operations.GetTrip.Output {
        await recorder.record(getTrip: input)
        return try result(getTrip, "getTrip")
    }

    func createTrip(_ input: Operations.CreateTrip.Input) async throws -> Operations.CreateTrip.Output {
        await recorder.record(createTrip: input)
        return try result(createTrip, "createTrip")
    }

    func updateTrip(_ input: Operations.UpdateTrip.Input) async throws -> Operations.UpdateTrip.Output {
        await recorder.record(updateTrip: input)
        return try result(updateTrip, "updateTrip")
    }

    func deleteTrip(_ input: Operations.DeleteTrip.Input) async throws -> Operations.DeleteTrip.Output {
        await recorder.record(deleteTrip: input)
        return try result(deleteTrip, "deleteTrip")
    }

    func leaveTrip(_ input: Operations.LeaveTrip.Input) async throws -> Operations.LeaveTrip.Output {
        await recorder.record(leaveTrip: input)
        return try result(leaveTrip, "leaveTrip")
    }

    func getRegions(_: Operations.GetRegions.Input) async throws -> Operations.GetRegions.Output {
        try result(getRegions, "getRegions")
    }

    func previewInvitation(_ input: Operations.PreviewInvitation.Input) async throws -> Operations.PreviewInvitation.Output {
        await recorder.record(previewInvitation: input)
        return try result(previewInvitation, "previewInvitation")
    }

    func joinTrip(_ input: Operations.JoinTrip.Input) async throws -> Operations.JoinTrip.Output {
        await recorder.record(joinTrip: input)
        return try result(joinTrip, "joinTrip")
    }

    func getCandidates(_ input: Operations.GetCandidates.Input) async throws -> Operations.GetCandidates.Output {
        await recorder.record(getCandidates: input)
        return try result(getCandidates, "getCandidates")
    }

    func createCandidate(_ input: Operations.CreateCandidate.Input) async throws -> Operations.CreateCandidate.Output {
        await recorder.record(createCandidate: input)
        return try result(createCandidate, "createCandidate")
    }

    func deleteCandidate(_ input: Operations.DeleteCandidate.Input) async throws -> Operations.DeleteCandidate.Output {
        await recorder.record(deleteCandidate: input)
        return try result(deleteCandidate, "deleteCandidate")
    }

    func react(_ input: Operations.React.Input) async throws -> Operations.React.Output {
        await recorder.record(react: input)
        return try result(react, "react")
    }

    func cancelReaction(_ input: Operations.CancelReaction.Input) async throws -> Operations.CancelReaction.Output {
        await recorder.record(cancelReaction: input)
        return try result(cancelReaction, "cancelReaction")
    }

    func getReactionStatus(_ input: Operations.GetReactionStatus.Input) async throws -> Operations.GetReactionStatus.Output {
        await recorder.record(getReactionStatus: input)
        return try result(getReactionStatus, "getReactionStatus")
    }

    func getSchedule(_ input: Operations.GetSchedule.Input) async throws -> Operations.GetSchedule.Output {
        await recorder.record(getSchedule: input)
        return try result(getSchedule, "getSchedule")
    }

    func addScheduleItems(_ input: Operations.AddScheduleItems.Input) async throws -> Operations.AddScheduleItems.Output {
        await recorder.record(addScheduleItems: input)
        return try result(addScheduleItems, "addScheduleItems")
    }

    func reorderScheduleItems(
        _ input: Operations.ReorderScheduleItems.Input
    ) async throws -> Operations.ReorderScheduleItems.Output {
        await recorder.record(reorderScheduleItems: input)
        return try result(reorderScheduleItems, "reorderScheduleItems")
    }

    func removeScheduleItem(_ input: Operations.RemoveScheduleItem.Input) async throws -> Operations.RemoveScheduleItem.Output {
        await recorder.record(removeScheduleItem: input)
        return try result(removeScheduleItem, "removeScheduleItem")
    }

    func confirmTrip(_ input: Operations.ConfirmTrip.Input) async throws -> Operations.ConfirmTrip.Output {
        await recorder.record(confirmTrip: input)
        return try result(confirmTrip, "confirmTrip")
    }

    func cancelConfirmation(_ input: Operations.CancelConfirmation.Input) async throws -> Operations.CancelConfirmation.Output {
        await recorder.record(cancelConfirmation: input)
        return try result(cancelConfirmation, "cancelConfirmation")
    }

    func getAppConfig(_ input: Operations.GetAppConfig.Input) async throws -> Operations.GetAppConfig.Output {
        await recorder.record(getAppConfig: input)
        return try result(getAppConfig, "getAppConfig")
    }

    func reviewLogin(_ input: Operations.ReviewLogin.Input) async throws -> Operations.ReviewLogin.Output {
        await recorder.record(reviewLogin: input)
        return try result(reviewLogin, "reviewLogin")
    }

    // MARK: - 결과를 정할 수 없는 operation

    func refresh(_: Operations.Refresh.Input) async throws -> Operations.Refresh.Output {
        try result(nil, "refresh")
    }

    func updateCandidate(_ input: Operations.UpdateCandidate.Input) async throws -> Operations.UpdateCandidate.Output {
        await recorder.record(updateCandidate: input)
        return try result(updateCandidate, "updateCandidate")
    }

    private func result<Output>(_ result: Result<Output, any Error>?, _ operationID: String) throws -> Output {
        guard let result else {
            Issue.record("이 테스트는 \(operationID) 를 호출하지 않아야 한다")
            throw UnexpectedCall()
        }
        return try result.get()
    }
}

extension StubAPI {
    /// 요청 본문을 확인하는 테스트를 위해 받은 입력을 모은다.
    actor Recorder {
        private(set) var loginInputs: [Operations.Login.Input] = []
        private(set) var signupInputs: [Operations.Signup.Input] = []
        private(set) var logoutInputs: [Operations.Logout.Input] = []
        private(set) var updateProfileInputs: [Operations.UpdateProfile.Input] = []
        private(set) var withdrawInputs: [Operations.Withdraw.Input] = []
        private(set) var agreeInputs: [Operations.Agree.Input] = []
        private(set) var getTripInputs: [Operations.GetTrip.Input] = []
        private(set) var createTripInputs: [Operations.CreateTrip.Input] = []
        private(set) var updateTripInputs: [Operations.UpdateTrip.Input] = []
        private(set) var deleteTripInputs: [Operations.DeleteTrip.Input] = []
        private(set) var leaveTripInputs: [Operations.LeaveTrip.Input] = []
        private(set) var previewInvitationInputs: [Operations.PreviewInvitation.Input] = []
        private(set) var joinTripInputs: [Operations.JoinTrip.Input] = []
        private(set) var getCandidatesInputs: [Operations.GetCandidates.Input] = []
        private(set) var createCandidateInputs: [Operations.CreateCandidate.Input] = []
        private(set) var updateCandidateInputs: [Operations.UpdateCandidate.Input] = []
        private(set) var deleteCandidateInputs: [Operations.DeleteCandidate.Input] = []
        private(set) var reactInputs: [Operations.React.Input] = []
        private(set) var cancelReactionInputs: [Operations.CancelReaction.Input] = []
        private(set) var getReactionStatusInputs: [Operations.GetReactionStatus.Input] = []
        private(set) var getScheduleInputs: [Operations.GetSchedule.Input] = []
        private(set) var addScheduleItemsInputs: [Operations.AddScheduleItems.Input] = []
        private(set) var reorderScheduleItemsInputs: [Operations.ReorderScheduleItems.Input] = []
        private(set) var removeScheduleItemInputs: [Operations.RemoveScheduleItem.Input] = []
        private(set) var confirmTripInputs: [Operations.ConfirmTrip.Input] = []
        private(set) var cancelConfirmationInputs: [Operations.CancelConfirmation.Input] = []
        private(set) var getAppConfigInputs: [Operations.GetAppConfig.Input] = []
        private(set) var reviewLoginInputs: [Operations.ReviewLogin.Input] = []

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

        func record(getTrip input: Operations.GetTrip.Input) {
            getTripInputs.append(input)
        }

        func record(createTrip input: Operations.CreateTrip.Input) {
            createTripInputs.append(input)
        }

        func record(updateTrip input: Operations.UpdateTrip.Input) {
            updateTripInputs.append(input)
        }

        func record(deleteTrip input: Operations.DeleteTrip.Input) {
            deleteTripInputs.append(input)
        }

        func record(leaveTrip input: Operations.LeaveTrip.Input) {
            leaveTripInputs.append(input)
        }

        func record(previewInvitation input: Operations.PreviewInvitation.Input) {
            previewInvitationInputs.append(input)
        }

        func record(joinTrip input: Operations.JoinTrip.Input) {
            joinTripInputs.append(input)
        }

        func record(getCandidates input: Operations.GetCandidates.Input) {
            getCandidatesInputs.append(input)
        }

        func record(createCandidate input: Operations.CreateCandidate.Input) {
            createCandidateInputs.append(input)
        }

        func record(updateCandidate input: Operations.UpdateCandidate.Input) {
            updateCandidateInputs.append(input)
        }

        func record(deleteCandidate input: Operations.DeleteCandidate.Input) {
            deleteCandidateInputs.append(input)
        }

        func record(react input: Operations.React.Input) {
            reactInputs.append(input)
        }

        func record(cancelReaction input: Operations.CancelReaction.Input) {
            cancelReactionInputs.append(input)
        }

        func record(getReactionStatus input: Operations.GetReactionStatus.Input) {
            getReactionStatusInputs.append(input)
        }

        func record(getSchedule input: Operations.GetSchedule.Input) {
            getScheduleInputs.append(input)
        }

        func record(addScheduleItems input: Operations.AddScheduleItems.Input) {
            addScheduleItemsInputs.append(input)
        }

        func record(reorderScheduleItems input: Operations.ReorderScheduleItems.Input) {
            reorderScheduleItemsInputs.append(input)
        }

        func record(removeScheduleItem input: Operations.RemoveScheduleItem.Input) {
            removeScheduleItemInputs.append(input)
        }

        func record(confirmTrip input: Operations.ConfirmTrip.Input) {
            confirmTripInputs.append(input)
        }

        func record(cancelConfirmation input: Operations.CancelConfirmation.Input) {
            cancelConfirmationInputs.append(input)
        }

        func record(getAppConfig input: Operations.GetAppConfig.Input) {
            getAppConfigInputs.append(input)
        }

        func record(reviewLogin input: Operations.ReviewLogin.Input) {
            reviewLoginInputs.append(input)
        }
    }
}

private struct UnexpectedCall: Error {}
