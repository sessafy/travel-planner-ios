//
//  MyViewState.swift
//  My
//

/// 마이 화면(시안 86:2209)이 그리는 값.
///
/// Domain 엔티티가 생기기 전까지 화면은 이 표시용 값만 받는다. 문자열은 이미 사람이 읽는 형태다.
public struct MyViewState: Hashable, Sendable {
    public init(nickname: String, avatar: MyAvatar, accountSummary: String) {
        self.nickname = nickname
        self.avatar = avatar
        self.accountSummary = accountSummary
    }

    public let nickname: String
    public let avatar: MyAvatar
    /// 닉네임 아래 한 줄. 예: "카카오 계정으로 로그인".
    public let accountSummary: String
}
