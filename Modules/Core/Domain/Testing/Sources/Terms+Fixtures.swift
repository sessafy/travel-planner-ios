//
//  Terms+Fixtures.swift
//  DomainTesting
//

import Domain
import Foundation

public extension Terms {
    /// 테스트·데모용 표본. 필수 둘, 선택 하나.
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
            id: SampleTerms.marketingID,
            kind: .marketing,
            title: "마케팅 정보 수신",
            version: SampleTerms.version,
            isRequired: false,
            contentURL: SampleTerms.contentURL
        ),
    ]
}

private enum SampleTerms {
    static let serviceID: Int64 = 1
    static let privacyID: Int64 = 2
    static let marketingID: Int64 = 3
    static let version = 1
    static let contentURL = URL(fileURLWithPath: "/terms")
}
