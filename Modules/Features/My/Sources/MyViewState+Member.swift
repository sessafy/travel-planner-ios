//
//  MyViewState+Member.swift
//  My
//

import Domain
import Foundation

extension MyViewState {
    /// 서버의 내 정보로 화면 값을 만든다.
    init(member: Member) {
        self.init(
            nickname: member.nickname,
            avatar: MyAvatar(profile: member.profile),
            accountSummary: Self.accountSummary(for: member.provider),
            isMarketingAgreed: member.isMarketingAgreed
        )
    }

    /// 마케팅 동의 값만 바꾼 화면 값.
    func replacingMarketingAgreed(_ isMarketingAgreed: Bool) -> MyViewState {
        MyViewState(
            nickname: nickname,
            avatar: avatar,
            accountSummary: accountSummary,
            isMarketingAgreed: isMarketingAgreed
        )
    }

    private static func accountSummary(for provider: SocialProvider) -> String {
        switch provider {
        case .kakao:
            String(localized: "카카오 계정으로 로그인", bundle: .module)
        case .naver:
            String(localized: "네이버 계정으로 로그인", bundle: .module)
        case .apple:
            String(localized: "Apple 계정으로 로그인", bundle: .module)
        }
    }
}
