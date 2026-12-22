//
//  MyWithdrawViewState+Standard.swift
//  My
//

import Foundation

/// 앱이 실제로 보여 주는 탈퇴 안내(시안 노드 86:2283). 탈퇴 정책이 서버에서 오면 바꿀 자리다.
public extension MyWithdrawViewState {
    static let standard = MyWithdrawViewState(notices: [
        String(localized: "탈퇴하면 바로 계정이 비활성화돼요", bundle: .module),
        String(localized: "내가 남긴 반응은 삭제되고, 제안한 후보는 남아요", bundle: .module),
        String(localized: "내가 만든 여행은 가장 먼저 참여한 동행자에게 넘어가요. 동행자가 없으면 여행이 삭제돼요", bundle: .module),
        String(localized: "30일 안에 고객센터로 요청하면 복구할 수 있어요. 복구하면 닉네임과 프로필만 돌아와요", bundle: .module),
        String(localized: "30일 동안은 같은 계정으로 다시 가입할 수 없어요", bundle: .module),
        String(localized: "30일이 지나면 모든 정보가 완전히 삭제돼요", bundle: .module),
    ])
}
