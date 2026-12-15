//
//  DiagnosticReporting+KeychainError.swift
//  Data
//

import Auth
import Diagnostics

public extension DiagnosticReporting {
    /// Keychain 저장소의 실패를 보고한다. 서버를 거치지 않으므로 operation ID 와 request ID 는 없다.
    ///
    /// Repository 가 Keychain 저장소(`SignInProviderStore` 등)를 부르는 `catch` 에서 부른다. 결과를 기다리지 않는다.
    /// 형식은 `reportPersistenceFailure(_:)` 와 같다. `KeychainError` 면 `KeychainError.<case>`,
    /// 아니면 `KeychainError` 의 case 로 읽히지 않게 `KeychainStore.<타입 이름>` 으로 남긴다.
    func reportKeychainFailure(_ error: any Error) {
        let errorType: String
        let caseName: String
        let status: Int?
        switch error {
        case let KeychainError.unexpectedStatus(osStatus):
            (errorType, caseName, status) = (KeychainReport.errorType, KeychainReport.unexpectedStatus, Int(osStatus))
        case KeychainError.invalidData:
            (errorType, caseName, status) = (KeychainReport.errorType, KeychainReport.invalidData, nil)
        default:
            (errorType, caseName, status) = (KeychainReport.otherErrorType, String(describing: type(of: error)), nil)
        }
        report(DiagnosticFailure(
            operationID: nil,
            // case 마다 fingerprint 가 달라야 한 원인이 다른 원인의 보고를 억제하지 않는다. OSStatus 는 errorCode 로 나뉜다.
            errorType: "\(errorType).\(caseName)",
            errorCode: status,
            summary: caseName,
            requestID: nil
        ))
    }
}

private enum KeychainReport {
    static let errorType = "KeychainError"
    /// Keychain 저장소가 `KeychainError` 가 아닌 에러를 던졌을 때의 접두어.
    static let otherErrorType = "KeychainStore"
    static let unexpectedStatus = "unexpectedStatus"
    static let invalidData = "invalidData"
}
