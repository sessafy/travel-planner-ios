//
//  KeychainFailureReportTests.swift
//  DataTests
//

import Auth
import Data
import DiagnosticsTesting
import Testing

/// Keychain 실패 보고의 형식. 원인마다 fingerprint 가 달라 서로의 보고를 억제하지 않아야 한다.
@Suite("Keychain 실패 보고")
struct KeychainFailureReportTests {
    @Test("예상하지 못한 상태는 OSStatus 를 errorCode 로 담는다")
    func reportKeychainFailure_unexpectedStatus_carriesStatusCode() {
        let reporter = SpyDiagnosticReporter()

        reporter.reportKeychainFailure(KeychainError.unexpectedStatus(-25308))

        #expect(reporter.reported.map(\.errorType) == ["KeychainError.unexpectedStatus"])
        #expect(reporter.reported.map(\.errorCode) == [-25308])
    }

    @Test("원인이 다르면 fingerprint 가 다르다")
    func reportKeychainFailure_differentCauses_haveDifferentFingerprints() {
        let reporter = SpyDiagnosticReporter()

        reporter.reportKeychainFailure(KeychainError.invalidData)
        reporter.reportKeychainFailure(KeychainError.unexpectedStatus(-25308))
        reporter.reportKeychainFailure(KeychainError.unexpectedStatus(-34018))

        #expect(Set(reporter.reported.map(\.fingerprint)).count == 3)
    }

    @Test("KeychainError 가 아니면 KeychainError 의 case 로 읽히지 않게 접두어를 나눠 타입 이름을 남긴다")
    func reportKeychainFailure_otherError_usesTypeName() {
        let reporter = SpyDiagnosticReporter()

        reporter.reportKeychainFailure(OtherFailure())

        #expect(reporter.reported.map(\.errorType) == ["KeychainStore.OtherFailure"])
        #expect(reporter.reported.map(\.errorCode) == [nil])
    }
}

private struct OtherFailure: Error {}
