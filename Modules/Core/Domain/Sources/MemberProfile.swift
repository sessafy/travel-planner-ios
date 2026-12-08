//
//  MemberProfile.swift
//  Domain
//

/// 회원 프로필 아이콘. 단색 하나 또는 색 위의 캐릭터 하나다.
///
/// 색·캐릭터 이름표(각 6가지)는 서버 명세에서 아직 "변경 가능" 이라 서버 값을 그대로 담는다.
/// 디자인이 목록을 확정하면 열거형으로 바꾼다. 화면 표시용 변환은 Feature 가 맡는다.
public struct MemberProfile: Equatable, Sendable {
    /// 배경 색 이름표(예: `MINT`). 가입할 때 서버가 무작위로 고른다.
    public let color: String
    /// 캐릭터 이름표(예: `CAT`). `nil` 이면 단색만 보여 준다.
    public let character: String?

    public init(color: String, character: String?) {
        self.color = color
        self.character = character
    }
}
