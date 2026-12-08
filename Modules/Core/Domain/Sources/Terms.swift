//
//  Terms.swift
//  Domain
//

import Foundation

/// 동의를 받는 약관 하나.
///
/// 엔티티는 저장 방식(JSON, DB)을 모른다. 변환은 Data 가 맡는다.
public struct Terms: Identifiable, Equatable, Sendable {
    /// 동의를 보낼 때 이 값을 쓴다.
    public let id: Int64
    public let kind: TermsKind
    /// 화면에 보여 줄 약관 이름.
    public let title: String
    /// 약관이 바뀌면 올라간다.
    public let version: Int
    /// 필수 약관이면 `true`. 필수 약관에 모두 동의해야 다음으로 간다.
    public let isRequired: Bool
    /// 약관 내용 페이지 주소. 볼 내용이 없는 항목(만 14세 이상 확인)은 `nil` 이고, 이때는 [보기] 버튼을 숨긴다.
    public let contentURL: URL?

    public init(id: Int64, kind: TermsKind, title: String, version: Int, isRequired: Bool, contentURL: URL?) {
        self.id = id
        self.kind = kind
        self.title = title
        self.version = version
        self.isRequired = isRequired
        self.contentURL = contentURL
    }
}
