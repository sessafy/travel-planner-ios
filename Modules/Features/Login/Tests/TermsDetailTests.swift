//
//  TermsDetailTests.swift
//  LoginTests
//

import Foundation
@testable import Login
import Testing

@Suite("약관 본문 시트 내용")
struct TermsDetailTests {
    @Test
    func init_주소있음_제목과주소() throws {
        let url = URL(filePath: "/terms")
        let item = TermsAgreementItem(id: "1", title: "서비스 이용약관", isRequired: true, detailURL: url)

        let detail = try #require(TermsDetail(item: item))

        #expect(detail.id == "1")
        #expect(detail.title == "서비스 이용약관")
        #expect(detail.url == url)
    }

    /// 주소가 없으면 시트가 빈 채로 뜨지 않게 아예 만들지 않는다.
    @Test
    func init_주소없음_nil() {
        let item = TermsAgreementItem(id: "9", title: "만 14세", isRequired: true, detailURL: nil)

        #expect(TermsDetail(item: item) == nil)
    }
}
