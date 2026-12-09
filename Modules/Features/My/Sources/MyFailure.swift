//
//  MyFailure.swift
//  My
//

import Foundation

/// 마이 탭 루트에서 알림으로 보여 줄 실패.
public enum MyFailure: Equatable, Sendable {
    /// 마케팅 정보 수신 동의를 저장하지 못했다. 스위치는 이전 값으로 돌아간다.
    case marketingNotSaved

    var title: String {
        String(localized: "저장하지 못했어요", bundle: .module)
    }

    var message: String {
        String(localized: "마케팅 정보 수신 설정을 바꾸지 못했어요. 잠시 후 다시 시도해주세요.", bundle: .module)
    }
}
