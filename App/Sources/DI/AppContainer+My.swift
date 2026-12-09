//
//  AppContainer+My.swift
//  TravelPlanner
//

import Domain
import My
import MyInterface
import Navigation
import SwiftUI

extension AppContainer {
    /// 마이 탭의 루트 화면.
    ///
    /// 서버 연동 전이라 샘플 상태를 넣는다. "로그아웃"은 확인 없이 세션을 끝내고, 서버 응답까지 화면이 진행 표시를 한다.
    /// 로그인 화면으로 돌아가는 것은 세션 상태 구독(`followSessionStatuses`)이 `.signedOut` 을 받아 한다.
    /// - Parameter session: 화면 전환을 세션 상태 구독이 맡아 쓰지 않는다. 다른 탭과 같은 모양으로 받는다.
    func makeMyView(router: any Routing, session _: any SessionControlling) -> MyView {
        MyView(state: .sample, router: router) { [authRepository] in
            await Self.signOut(authRepository)
        }
    }

    /// `MyRoute` 를 화면으로 바꾼다.
    ///
    /// - Parameters:
    ///   - router: 이 화면이 놓일 문맥의 `Routing`.
    ///   - session: 화면 전환을 세션 상태 구독이 맡아 쓰지 않는다.
    @ViewBuilder
    func makeView(for route: MyRoute, router: any Routing, session _: any SessionControlling) -> some View {
        switch route {
        case .profileEdit:
            MyProfileEditView(state: .sample, router: router)
        case .withdraw:
            // 탈퇴 호출은 범위 밖이다. 지금은 로컬 토큰을 지워(로그아웃) 재시작 때 세션이 복원되지 않게 한다.
            MyWithdrawView(state: .sample) { [authRepository] in
                await Self.signOut(authRepository)
            }
        }
    }

    /// 세션을 끝낸다. 성공하면 세션 상태에 `.signedOut` 이 와서 로그인 화면으로 돌아간다.
    private static func signOut(_ authRepository: any AuthRepository) async {
        do {
            try await authRepository.signOut()
        } catch {
            // 서버 호출이 실패해도 보관한 토큰은 지우고 `.signedOut` 을 보낸다(`AuthRepository.signOut()`). 화면 전환도 같다.
        }
    }
}
