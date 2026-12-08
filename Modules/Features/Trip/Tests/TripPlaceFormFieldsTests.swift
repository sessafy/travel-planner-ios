//
//  TripPlaceFormFieldsTests.swift
//  TripTests
//

import Testing
@testable import Trip

/// 후보 추가 시트와 장소 제안이 함께 쓰는 장소명 빈 값 판정.
@Suite("장소 입력 폼")
struct TripPlaceFormFieldsTests {
    @Test(arguments: ["", "   ", "\n\t "])
    func isNameEmpty_빈값이나공백_true(name: String) {
        #expect(TripPlaceFormFields.isNameEmpty(name))
    }

    @Test(arguments: ["주문진 수산시장", "  경포해변  "])
    func isNameEmpty_글자있음_false(name: String) {
        #expect(!TripPlaceFormFields.isNameEmpty(name))
    }
}
