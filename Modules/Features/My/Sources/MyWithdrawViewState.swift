//
//  MyWithdrawViewState.swift
//  My
//

/// 회원 탈퇴 화면(시안 86:2283)이 보여 주는 안내 문장들.
public struct MyWithdrawViewState: Hashable, Sendable {
    public init(notices: [String]) {
        self.notices = notices
    }

    /// 구분선으로 나뉜 불릿 행. 위에서 아래 순서로 그린다.
    public let notices: [String]
}
