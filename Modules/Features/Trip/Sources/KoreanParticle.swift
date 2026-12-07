//
//  KoreanParticle.swift
//  Trip
//

import Foundation

/// 이름 뒤에 붙는 한국어 조사를 받침에 맞춰 고른다.
///
/// 장소명처럼 사용자가 입력한 이름을 문장에 넣을 때 쓴다. 한글 음절로 끝나지 않으면(영문, 숫자 등)
/// 받침을 판정할 수 없어 두 형태를 함께 보인다.
/// 자모가 나뉜 형태(NFD)로 들어와도 같은 결과가 나오도록 판정 전에 NFC 로 합친다.
enum KoreanParticle {
    /// 목적격 조사. "해변을", "카페거리를", "Cafe을(를)".
    static func object(for word: String) -> String {
        guard let scalar = word.precomposedStringWithCanonicalMapping.unicodeScalars.last,
              Syllable.range.contains(scalar.value)
        else { return Particle.objectUnknown }
        let hasFinalConsonant = !(scalar.value - Syllable.first).isMultiple(of: Syllable.finalConsonantCount)
        return hasFinalConsonant ? Particle.objectAfterConsonant : Particle.objectAfterVowel
    }

    /// 유니코드 한글 음절 블록(가–힣). 음절 = 첫소리·가운뎃소리·끝소리 조합이고 끝소리는 28가지(없음 포함)다.
    private enum Syllable {
        static let first: UInt32 = 0xAC00
        static let last: UInt32 = 0xD7A3
        static let range = first ... last
        static let finalConsonantCount: UInt32 = 28
    }

    private enum Particle {
        static let objectAfterConsonant = "을"
        static let objectAfterVowel = "를"
        static let objectUnknown = "을(를)"
    }
}
