//
//  Terms+Fixtures.swift
//  DomainTesting
//

import Domain
import Foundation

public extension Terms {
    /// 테스트·데모용 표본. 필수 둘, 선택 하나.
    ///
    /// 서버는 1차에 모든 약관을 필수로 주지만, 화면의 선택 약관 처리를 확인하려고 하나는 선택으로 둔다.
    static let samples: [Terms] = [
        Terms(
            id: SampleTerms.serviceID,
            kind: .service,
            title: "서비스 이용약관",
            version: SampleTerms.version,
            isRequired: true,
            contentURL: SampleTerms.contentURL
        ),
        Terms(
            id: SampleTerms.privacyID,
            kind: .privacy,
            title: "개인정보 처리방침",
            version: SampleTerms.version,
            isRequired: true,
            contentURL: SampleTerms.contentURL
        ),
        Terms(
            id: SampleTerms.age14ID,
            kind: .age14,
            title: "만 14세 이상 확인",
            version: SampleTerms.version,
            isRequired: false,
            contentURL: SampleTerms.contentURL
        ),
    ]
}

private enum SampleTerms {
    static let serviceID: Int64 = 1
    static let privacyID: Int64 = 2
    static let age14ID: Int64 = 3
    static let version = 1
    static let contentURL = URL(fileURLWithPath: "/terms")
}
