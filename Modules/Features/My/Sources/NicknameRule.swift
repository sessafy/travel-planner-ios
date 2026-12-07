//
//  NicknameRule.swift
//  My
//

import Foundation

/// 닉네임 규칙(시안 86:2248): 2~13자, 한글·영문·숫자만. 특수문자·이모지·띄어쓰기는 쓸 수 없다.
///
/// 입력을 자르지 않고 판정만 한다. 한글 조합 중에 문자열을 자르면 글자가 깨지기 때문이다.
/// 글자 수는 `String.count`(한글 음절 하나가 1자)로 센다.
/// 조합 중인 한글 자모(ㄱ, ㅏ 등)도 허용한다. 막으면 한 글자를 칠 때마다 오류 문구가 깜빡인다.
/// 판정 전에 NFC 로 합친다. 붙여넣은 한글은 첫소리·가운뎃소리·끝소리로 나뉜 형태(NFD)일 수 있고,
/// 그 자모(U+1100–U+11FF)는 허용 범위 밖이라 정상 한글이 오류로 보인다.
/// 판정만 NFC 로 하고 입력값은 바꾸지 않는다. 서버 연동 때 저장·전송하는 지점에서도 NFC 로 합쳐 보낸다.
/// 최종 판정은 서버 연동 때 서버 규칙과 맞춘다.
enum NicknameRule {
    static let minimumLength = 2
    static let maximumLength = 13

    enum Violation: Equatable {
        case empty
        case invalidCharacters
        case tooShort
        case tooLong
    }

    /// 규칙을 어기면 그 이유를, 지키면 `nil`을 돌려준다. 여러 개를 어기면 위 순서대로 앞의 것 하나만 알린다.
    static func validate(_ nickname: String) -> Violation? {
        let nickname = nickname.precomposedStringWithCanonicalMapping
        if nickname.isEmpty {
            return .empty
        }
        if !nickname.unicodeScalars.allSatisfy(isAllowed) {
            return .invalidCharacters
        }
        if nickname.count < minimumLength {
            return .tooShort
        }
        if nickname.count > maximumLength {
            return .tooLong
        }
        return nil
    }

    private static func isAllowed(_ scalar: Unicode.Scalar) -> Bool {
        AllowedRange.all.contains { $0.contains(scalar.value) }
    }

    private enum AllowedRange {
        static let digits: ClosedRange<UInt32> = 0x30 ... 0x39
        static let uppercase: ClosedRange<UInt32> = 0x41 ... 0x5A
        static let lowercase: ClosedRange<UInt32> = 0x61 ... 0x7A
        /// 한글 음절(가–힣).
        static let hangulSyllables: ClosedRange<UInt32> = 0xAC00 ... 0xD7A3
        /// 한글 호환 자모(ㄱ–ㆎ). 입력 중 조합 상태에서 나온다.
        static let hangulJamo: ClosedRange<UInt32> = 0x3131 ... 0x318E

        static let all = [digits, uppercase, lowercase, hangulSyllables, hangulJamo]
    }
}
