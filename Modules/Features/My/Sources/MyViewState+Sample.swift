//
//  MyViewState+Sample.swift
//  My
//

import Foundation

/// 시안(노드 86:2209)과 같은 값. 데모·프리뷰와 서버 연동 전 앱 화면에 쓴다.
public extension MyViewState {
    static let sample = MyViewState(
        nickname: String(localized: "여행가는구름", bundle: .module),
        avatar: .color(.purple),
        accountSummary: String(localized: "카카오 계정으로 로그인", bundle: .module),
        isMarketingAgreed: true
    )
}
