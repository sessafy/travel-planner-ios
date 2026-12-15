//
//  TripCardIllustrationTests.swift
//  HomeTests
//

import Domain
@testable import Home
import Testing

@Suite("TripCard 일러스트")
@MainActor
struct TripCardIllustrationTests {
    @Test
    func illustration_같은id_항상같은그림() {
        let first = TripCard.illustration(for: TripID(7))
        let second = TripCard.illustration(for: TripID(7))
        #expect(first == second)
    }

    @Test
    func illustration_이웃한id_서로다른그림() {
        #expect(TripCard.illustration(for: TripID(4)) != TripCard.illustration(for: TripID(5)))
    }

    @Test
    func illustration_짝수id끼리_같은그림() {
        #expect(TripCard.illustration(for: TripID(2)) == TripCard.illustration(for: TripID(10)))
    }
}
