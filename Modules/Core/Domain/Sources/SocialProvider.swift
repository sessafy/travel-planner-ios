//
//  SocialProvider.swift
//  Domain
//

/// 가입·로그인에 쓴 소셜 로그인 종류.
public enum SocialProvider: Equatable, Hashable, Sendable, CaseIterable {
    case kakao
    case naver
    case apple
}
