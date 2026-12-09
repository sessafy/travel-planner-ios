//
//  TripDetailMenuItem.swift
//  Trip
//

import Foundation

/// 상세 "더보기" 메뉴 항목. 내 역할과 여행 단계로 보이는 항목이 정해진다(`TripDetailViewModel.menuItems`).
public enum TripDetailMenuItem: String, Identifiable, Sendable {
    /// 이름·기간 수정. 계획자만, 확정 전에만.
    case edit
    /// 여행 삭제. 계획자만.
    case delete
    /// 여행 나가기. 동행자만.
    case leave

    public var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .edit: String(localized: "여행 수정", bundle: .module)
        case .delete: String(localized: "여행 삭제", bundle: .module)
        case .leave: String(localized: "여행 나가기", bundle: .module)
        }
    }

    /// 되돌릴 수 없는 항목은 메뉴에서 빨간색으로 보인다.
    var isDestructive: Bool {
        self != .edit
    }
}
