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
    /// 내 정보는 `MyViewModel` 이 서버에서 불러온다.
    /// "로그아웃"은 확인 없이 세션을 끝내고, 서버 응답까지 화면이 진행 표시를 한다.
    /// 로그인 화면으로 돌아가는 것은 세션 상태 구독(`followSessionStatuses`)이 `.signedOut` 을 받아 한다.
    /// 로그아웃 중 만료(`.expired` 선행)를 만료 안내로 보이지 않게 서버 호출 전에 `expectUserSignOut()` 을 부른다.
    /// - Parameter session: 화면 전환을 세션 상태 구독이 맡아 쓰지 않는다. 다른 탭과 같은 모양으로 받는다.
    func makeMyView(router: any Routing, session _: any SessionControlling) -> MyView {
        let viewModel = MyViewModel(memberRepository: memberRepositories.signaling)
        return MyView(
            viewModel: viewModel,
            router: router,
            supportMailURL: AppConfiguration.supportMailURL
        ) { [authRepository, sessionNotices] in
            sessionNotices.expectUserSignOut()
            await Self.signOut(authRepository)
        }
    }

    /// `MyRoute` 를 화면으로 바꾼다.
    ///
    /// 프로필 변경은 저장에 성공하면 이전 화면으로 돌아간다. 탈퇴에 성공하면 세션 상태 구독이 로그인 화면으로 보낸다.
    /// - Parameters:
    ///   - router: 이 화면이 놓일 문맥의 `Routing`.
    ///   - session: 화면 전환을 세션 상태 구독이 맡아 쓰지 않는다.
    @ViewBuilder
    func makeView(for route: MyRoute, router: any Routing, session _: any SessionControlling) -> some View {
        switch route {
        case .profileEdit:
            MyProfileEditView(viewModel: MyProfileEditViewModel(memberRepository: memberRepositories.signaling) {
                router.pop()
            })
        case .withdraw:
            // 탈퇴 안내 문구는 서버 명세에 없어 앱에 둔 문구를 쓴다.
            MyWithdrawView(
                state: .standard,
                viewModel: MyWithdrawViewModel(
                    authRepository: authRepository,
                    credentialProvider: socialCredentialProvider
                )
            )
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
