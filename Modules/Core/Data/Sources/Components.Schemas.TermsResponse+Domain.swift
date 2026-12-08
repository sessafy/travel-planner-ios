//
//  Components.Schemas.TermsResponse+Domain.swift
//  Data
//

import Domain
import Foundation
import Networking

/// 생성 모델을 도메인 모델로 바꾼다. 명세가 바뀌어도 여기서 흡수하고 `Terms` 는 그대로 둔다.
extension Components.Schemas.TermsResponse {
    /// - Throws: 약관 주소가 있는데 http(s) 절대 주소가 아니면 `.invalidData`. 조용히 빼면 필수 약관 내용이 숨어 동의 흐름이 깨진다.
    ///   iOS 17 부터 `URL(string:)` 은 잘못된 문자를 퍼센트 인코딩해 받아들이므로 스킴과 host 를 따로 확인한다.
    ///   주소가 `null` 인 것은 명세상 정상이다(볼 내용이 없는 항목).
    func toDomain() throws(TermsError) -> Terms {
        let contentURL: URL?
        if let contentUrl {
            guard let url = URL(string: contentUrl),
                  let scheme = url.scheme?.lowercased(),
                  ContentURL.allowedSchemes.contains(scheme),
                  url.host() != nil
            else {
                throw .invalidData
            }
            contentURL = url
        } else {
            contentURL = nil
        }
        return Terms(
            id: termsId,
            kind: kind,
            title: title,
            version: Int(version),
            isRequired: required,
            contentURL: contentURL
        )
    }

    private var kind: TermsKind {
        switch _type {
        case .service:
            .service
        case .privacy:
            .privacy
        case .age14:
            .age14
        case .marketing:
            .marketing
        }
    }
}

private enum ContentURL {
    /// 약관 화면이 웹 페이지로 연다.
    static let allowedSchemes: Set<String> = ["http", "https"]
}
