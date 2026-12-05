//
//  FontLineHeightCacheTests.swift
//  DesignSystemTests
//

import CoreGraphics
@testable import DesignSystem
import Testing

@MainActor
@Suite("FontLineHeightCache")
struct FontLineHeightCacheTests {
    private static let name = "Sample"
    private static let size: CGFloat = 14
    private static let value: CGFloat = 20

    @Test
    func lineHeight_같은키두번_한번만계산() {
        let cache = FontLineHeightCache()
        var computeCount = 0

        for _ in 0 ..< 2 {
            _ = cache.lineHeight(name: Self.name, size: Self.size) {
                computeCount += 1
                return Self.value
            }
        }

        #expect(computeCount == 1)
    }

    @Test
    func lineHeight_계산실패후_다음에다시계산() {
        let cache = FontLineHeightCache()
        _ = cache.lineHeight(name: Self.name, size: Self.size) { nil }

        let value = cache.lineHeight(name: Self.name, size: Self.size) { Self.value }

        #expect(value == Self.value)
    }
}
