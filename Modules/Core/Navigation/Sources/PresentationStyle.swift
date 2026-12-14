//
//  PresentationStyle.swift
//  Navigation
//

/// 모달을 띄우는 방식. 뷰모델이 `Routing.present(_:style:)` 에 넘긴다.
public nonisolated enum PresentationStyle: Hashable, Sendable {
    case sheet
    case fullScreenCover
    /// 화면 가운데 뜨는 팝업(딤 배경 위 카드). 자기 내비게이션 스택이 없어 안에서 push 하지 않는다.
    case popup
}
