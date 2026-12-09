//
//  Region.swift
//  Domain
//

/// 여행 지역(시·군·구 단위).
public struct Region: Equatable, Sendable {
    /// 서버 지역 코드. 여행을 만들 때 보낸다.
    public let code: String
    /// 시·군 이름(예: "강릉").
    public let name: String
    /// 시·도를 붙인 이름(예: "강원 강릉"). 화면의 지역 표시는 어디서나 이 값을 쓴다.
    public let fullName: String

    public init(code: String, name: String, fullName: String) {
        self.code = code
        self.name = name
        self.fullName = fullName
    }
}
