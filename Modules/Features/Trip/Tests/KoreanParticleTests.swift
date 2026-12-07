//
//  KoreanParticleTests.swift
//  TripTests
//

import Foundation
import Testing
@testable import Trip

@Suite("한국어 조사")
struct KoreanParticleTests {
    @Test
    func object_받침있음_을() {
        #expect(KoreanParticle.object(for: "해변") == "을")
    }

    @Test
    func object_받침없음_를() {
        #expect(KoreanParticle.object(for: "카페거리") == "를")
    }

    @Test
    func object_한글로끝나지않음_두형태() {
        #expect(KoreanParticle.object(for: "Cafe") == "을(를)")
    }

    @Test
    func object_빈문자열_두형태() {
        #expect(KoreanParticle.object(for: "") == "을(를)")
    }

    @Test
    func object_한글음절첫글자_를() {
        #expect(KoreanParticle.object(for: "가") == "를")
    }

    @Test
    func object_한글음절끝글자_을() {
        #expect(KoreanParticle.object(for: "힣") == "을")
    }

    @Test
    func object_자모가나뉜형태_합친형태와같음() {
        let decomposed = "해변".decomposedStringWithCanonicalMapping

        #expect(KoreanParticle.object(for: decomposed) == "을")
    }
}
