//
//  HomeInviteCode.swift
//  Home
//

import Foundation

/// 홈에서 입력한 초대코드를 다듬는다(결정 I4). 형식 검증은 서버가 한다(없는 코드는 404).
enum HomeInviteCode {
    /// 앞뒤 공백·줄바꿈을 지우고 대문자로 바꾼다. 남은 것이 없으면 `nil` 이다.
    static func normalized(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return trimmed.uppercased()
    }
}
