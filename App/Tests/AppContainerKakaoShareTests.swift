//
//  AppContainerKakaoShareTests.swift
//  TravelPlannerTests
//

import Diagnostics
import Foundation
import Testing
@testable import TravelPlanner
import Trip

/// 카카오 SDK 는 초기화 전 호출에서 멈춘다. 공유기 선택이 `makeSocialLogin` 의 SDK 초기화 조건과 같은지 고정한다.
@MainActor
@Suite("AppContainer 카카오톡 공유 조립")
struct AppContainerKakaoShareTests {
    @Test
    func makeKakaoSharer_키없음_대체물() {
        let sharer = AppContainer.makeKakaoSharer(
            Self.configuration(kakaoKey: nil),
            isStubbed: false,
            reporter: NoopReporter()
        )

        #expect(sharer is UnavailableTripKakaoSharer)
    }

    /// UI 테스트는 로컬 키가 있어도 SDK 를 초기화하지 않는다(`makeSocialLogin`).
    @Test
    func makeKakaoSharer_스텁_키가있어도대체물() {
        let sharer = AppContainer.makeKakaoSharer(
            Self.configuration(kakaoKey: Self.kakaoKey),
            isStubbed: true,
            reporter: NoopReporter()
        )

        #expect(sharer is UnavailableTripKakaoSharer)
    }

    @Test
    func makeKakaoSharer_키있음_SDK어댑터() {
        let sharer = AppContainer.makeKakaoSharer(
            Self.configuration(kakaoKey: Self.kakaoKey),
            isStubbed: false,
            reporter: NoopReporter()
        )

        #expect(sharer is KakaoTripSharer)
    }

    @Test
    func failure_SDK밖의에러_타입과코드를담음() {
        let failure = KakaoTripSharer.failure(for: URLError(.notConnectedToInternet))

        // 타입 이름은 브리징에 따라 달라질 수 있어 카카오 SDK 에러로 읽히지 않는지만 본다.
        #expect(!failure.errorType.hasPrefix("KakaoSdkError"))
        #expect(failure.errorCode == URLError.Code.notConnectedToInternet.rawValue)
    }

    private static let kakaoKey = "test-key"

    private static func configuration(kakaoKey: String?) -> AppConfiguration {
        guard let url = URL(string: "https://example.invalid") else {
            preconditionFailure("고정 문자열이라 URL 이 된다.")
        }
        return AppConfiguration(apiBaseURL: url, kakaoNativeAppKey: kakaoKey, naverLogin: nil)
    }
}

/// 보고를 버린다. 조립 분기만 본다.
private struct NoopReporter: DiagnosticReporting {
    func report(_: DiagnosticFailure) {}
}
