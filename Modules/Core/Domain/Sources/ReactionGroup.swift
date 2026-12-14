//
//  ReactionGroup.swift
//  Domain
//

/// 서버가 나눈 후보의 반응 묶음. 반응한 사람만 놓고 센다.
///
/// 기준은 서버가 정한다(바뀌어도 서버만 고친다). 앱은 값만 따른다.
public enum ReactionGroup: Equatable, Sendable {
    /// 반응한 사람 모두 좋아요.
    case allLike
    /// 좋아요가 절반 초과.
    case majorityLike
    /// 좋아요와 별로가 같다.
    case split
    /// 별로가 절반 초과.
    case dislike
    /// 반응이 없다.
    case none
}
