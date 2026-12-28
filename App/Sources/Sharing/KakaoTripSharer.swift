//
//  KakaoTripSharer.swift
//  TravelPlanner
//

import Diagnostics
import KakaoSDKCommon
import KakaoSDKShare
import KakaoSDKTemplate
import Trip
import UIKit

/// 카카오 SDK 로 여행 초대·확정 일정 메시지를 보낸다(텍스트 기본 템플릿).
///
/// 카카오톡이 있으면 카카오톡을 열고, 없으면 브라우저의 웹 공유로 넘어간다(SDK 가 권하는 순서).
/// 앱 키로 `KakaoCredentialProvider.configureSDK(appKey:)` 를 부른 뒤에만 만든다. SDK 가 초기화 전 호출에서 멈춘다.
/// 실패는 화면에 `.failed` 하나로 알리고, 원인(콘솔 설정 누락 등)은 `reporter` 로 남긴다.
@MainActor
struct KakaoTripSharer: TripKakaoSharing {
    init(reporter: any DiagnosticReporting) {
        self.reporter = reporter
    }

    private let reporter: any DiagnosticReporting

    func share(_ message: TripShareMessage) async throws(TripShareError) {
        let params = KakaoShareLink.executionParams(link: message.link)
        let template = TextTemplate(
            text: message.text,
            link: KakaoSDKTemplate.Link(androidExecutionParams: params, iosExecutionParams: params),
            buttonTitle: message.buttonTitle
        )
        // 검증(서버 호출)이 실패하면 웹 공유도 같은 검증을 거치므로 바로 실패로 본다.
        let talkURL: URL
        switch await Self.talkSharingURL(for: template) {
        case let .success(url):
            talkURL = url
        case let .failure(error):
            reporter.report(Self.failure(for: error))
            throw .failed
        }
        if await UIApplication.shared.open(talkURL) {
            return
        }
        // 카카오톡이 없어 열지 못했다.
        guard
            let webURL = ShareApi.shared.makeDefaultUrl(templatable: template),
            await UIApplication.shared.open(webURL)
        else {
            reporter.report(Self.webSharingFailure)
            throw .failed
        }
    }

    /// 템플릿을 카카오 서버에서 검증하고 카카오톡 실행 URL 을 받는다.
    private static func talkSharingURL(for template: TextTemplate) async -> Result<URL, any Error> {
        await withCheckedContinuation { continuation in
            ShareApi.shared.shareDefault(templatable: template) { result, error in
                if let url = result?.url {
                    continuation.resume(returning: .success(url))
                } else {
                    continuation.resume(returning: .failure(error ?? SdkError(reason: .Unknown, message: nil)))
                }
            }
        }
    }

    /// SDK 에러를 진단 보고로 바꾼다. 에러 메시지는 담지 않고 종류·사유 코드만 담는다.
    nonisolated static func failure(for error: any Error) -> DiagnosticFailure {
        let errorType: String
        let errorCode: Int?
        let reason: String
        switch error as? SdkError {
        case let .ApiFailed(apiReason, _):
            errorType = ErrorType.apiFailed
            errorCode = apiReason.rawValue
            reason = String(apiReason.rawValue)
        case let .ClientFailed(clientReason, _):
            errorType = ErrorType.clientFailed
            errorCode = nil
            reason = String(describing: clientReason)
        case let .AuthFailed(authReason, _):
            errorType = ErrorType.authFailed
            errorCode = nil
            reason = String(describing: authReason)
        case let .AppsFailed(appsReason, _):
            errorType = ErrorType.appsFailed
            errorCode = nil
            reason = String(describing: appsReason)
        case nil:
            errorType = String(describing: type(of: error))
            errorCode = (error as NSError).code
            reason = String((error as NSError).code)
        }
        return DiagnosticFailure(
            operationID: Operation.validate,
            errorType: errorType,
            errorCode: errorCode,
            summary: "\(errorType)(\(reason))",
            requestID: nil
        )
    }

    /// 카카오톡도, 브라우저의 웹 공유도 열지 못했다.
    nonisolated static let webSharingFailure = DiagnosticFailure(
        operationID: Operation.webSharing,
        errorType: ErrorType.openURLFailed,
        errorCode: nil,
        summary: ErrorType.openURLFailed,
        requestID: nil
    )

    private enum Operation {
        static let validate = "kakaoShareDefault"
        static let webSharing = "kakaoShareWeb"
    }

    private enum ErrorType {
        static let apiFailed = "KakaoSdkError.ApiFailed"
        static let clientFailed = "KakaoSdkError.ClientFailed"
        static let authFailed = "KakaoSdkError.AuthFailed"
        static let appsFailed = "KakaoSdkError.AppsFailed"
        static let openURLFailed = "OpenURLFailed"
    }
}
