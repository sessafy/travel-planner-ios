//
//  DeepLink.swift
//  TravelPlanner
//

import Navigation

/// 딥링크·푸시가 가리키는 목적지. 어느 탭의 스택을 무엇으로 바꾸고, 그 위에 무엇을 띄울지 담는다.
struct DeepLink: Equatable {
    init(tab: AppTab, path: [AppRoute], modal: Modal? = nil) {
        self.tab = tab
        self.path = path
        self.modal = modal
    }

    let tab: AppTab
    /// 탭 스택을 이 값으로 교체한다. 비어 있으면 탭 루트다.
    let path: [AppRoute]
    /// 탭·스택을 바꾼 뒤 그 위에 띄울 모달. 초대 링크처럼 탭 스택에 쌓이지 않는 목적지에 쓴다.
    let modal: Modal?

    /// 딥링크로 띄우는 모달의 루트와 표시 방식.
    struct Modal: Equatable {
        let route: AppRoute
        let style: PresentationStyle
    }
}
