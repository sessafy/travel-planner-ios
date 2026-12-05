//
//  FontLineHeightCache.swift
//  DesignSystem
//

import CoreGraphics

/// 글꼴 이름·크기별 한 줄 높이 캐시.
///
/// `appText` 가 붙은 모든 `Text` 가 `body` 를 평가할 때마다 `UIFont(name:size:)` 로 글꼴을 찾지 않게 한다.
/// 쓰이는 크기는 토큰 수 × Dynamic Type 단계로 한정되므로 비우지 않는다.
///
/// 모듈 기본 격리(`MainActor`)를 그대로 따른다. 부르는 곳이 뷰 `body` 뿐이라 잠금을 두지 않는다.
final class FontLineHeightCache {
    private struct Key: Hashable {
        let name: String
        let size: CGFloat
    }

    private var storage: [Key: CGFloat] = [:]

    /// 캐시된 값을 돌려준다. 없으면 `compute` 로 구해 저장한다. `compute` 가 `nil` 이면 저장하지 않는다.
    func lineHeight(name: String, size: CGFloat, compute: () -> CGFloat?) -> CGFloat? {
        let key = Key(name: name, size: size)
        if let cached = storage[key] {
            return cached
        }
        guard let value = compute() else { return nil }
        storage[key] = value
        return value
    }
}
