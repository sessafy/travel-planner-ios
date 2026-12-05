//
//  StubAPI.swift
//  DataTests
//

import Networking
import Testing

/// 정해진 결과를 돌려주는 `APIProtocol`. Data 테스트끼리만 쓰므로 Testing 모듈로 빼지 않는다.
///
/// 결과를 정하지 않은 operation 은 호출되면 기록 후 실패한다.
/// 명세에 operation 이 늘면 여기에도 메서드가 늘어난다.
/// 요청 본문을 확인하는 테스트는 `recorder` 로 받은 입력을 읽는다.
struct StubAPI: APIProtocol {
    let recorder = Recorder()

    private let login: Result<Operations.Login.Output, any Error>?
    private let logout: Result<Operations.Logout.Output, any Error>?
    private let getMe: Result<Operations.GetMe.Output, any Error>?
    private let updateNickname: Result<Operations.UpdateNickname.Output, any Error>?
    private let withdraw: Result<Operations.Withdraw.Output, any Error>?
    private let getTerms: Result<Operations.GetTerms.Output, any Error>?
    private let agree: Result<Operations.Agree.Output, any Error>?

    init(
        login: Result<Operations.Login.Output, any Error>? = nil,
        logout: Result<Operations.Logout.Output, any Error>? = nil,
        getMe: Result<Operations.GetMe.Output, any Error>? = nil,
        updateNickname: Result<Operations.UpdateNickname.Output, any Error>? = nil,
        withdraw: Result<Operations.Withdraw.Output, any Error>? = nil,
        getTerms: Result<Operations.GetTerms.Output, any Error>? = nil,
        agree: Result<Operations.Agree.Output, any Error>? = nil
    ) {
        self.login = login
        self.logout = logout
        self.getMe = getMe
        self.updateNickname = updateNickname
        self.withdraw = withdraw
        self.getTerms = getTerms
        self.agree = agree
    }

    func login(_ input: Operations.Login.Input) async throws -> Operations.Login.Output {
        await recorder.record(login: input)
        return try result(login, "login")
    }

    func refresh(_: Operations.Refresh.Input) async throws -> Operations.Refresh.Output {
        try result(nil, "refresh")
    }

    func logout(_ input: Operations.Logout.Input) async throws -> Operations.Logout.Output {
        await recorder.record(logout: input)
        return try result(logout, "logout")
    }

    func getMe(_: Operations.GetMe.Input) async throws -> Operations.GetMe.Output {
        try result(getMe, "getMe")
    }

    func updateNickname(_: Operations.UpdateNickname.Input) async throws -> Operations.UpdateNickname.Output {
        try result(updateNickname, "updateNickname")
    }

    func withdraw(_: Operations.Withdraw.Input) async throws -> Operations.Withdraw.Output {
        try result(withdraw, "withdraw")
    }

    func getTerms(_: Operations.GetTerms.Input) async throws -> Operations.GetTerms.Output {
        try result(getTerms, "getTerms")
    }

    func agree(_ input: Operations.Agree.Input) async throws -> Operations.Agree.Output {
        await recorder.record(agree: input)
        return try result(agree, "agree")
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
        private(set) var logoutInputs: [Operations.Logout.Input] = []
        private(set) var agreeInputs: [Operations.Agree.Input] = []

        func record(login input: Operations.Login.Input) {
            loginInputs.append(input)
        }

        func record(logout input: Operations.Logout.Input) {
            logoutInputs.append(input)
        }

        func record(agree input: Operations.Agree.Input) {
            agreeInputs.append(input)
        }
    }
}

private struct UnexpectedCall: Error {}
