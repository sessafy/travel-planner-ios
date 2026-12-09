//
//  LoginOption.swift
//  Login
//

import Domain
import Foundation

/// 로그인 화면에 보이는 소셜 로그인 선택지. 표시 순서가 `allCases` 순서다.
public enum LoginOption: CaseIterable, Sendable {
    case kakao
    case naver
    case apple

    /// 버튼 문구.
    var title: String {
        switch self {
        case .kakao: String(localized: "카카오로 시작하기", bundle: .module)
        case .naver: String(localized: "네이버로 시작하기", bundle: .module)
        case .apple: String(localized: "Apple로 시작하기", bundle: .module)
        }
    }

    /// 이 선택지로 자격 증명을 받을 소셜 로그인 제공자.
    var provider: SocialProvider {
        switch self {
        case .kakao: .kakao
        case .naver: .naver
        case .apple: .apple
        }
    }
}
