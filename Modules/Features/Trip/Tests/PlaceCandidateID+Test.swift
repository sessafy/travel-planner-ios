//
//  PlaceCandidateID+Test.swift
//  TripTests
//

import Domain

extension PlaceCandidateID {
    /// 테스트에서 읽기 쉬운 이름으로 후보 식별자를 만든다. 같은 이름은 늘 같은 값이다(FNV-1a).
    init(test name: String) {
        var hash = FNV.offsetBasis
        for byte in name.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* FNV.prime
        }
        self.init(Int64(bitPattern: hash))
    }
}

private enum FNV {
    static let offsetBasis: UInt64 = 0xCBF2_9CE4_8422_2325
    static let prime: UInt64 = 0x0000_0100_0000_01B3
}
