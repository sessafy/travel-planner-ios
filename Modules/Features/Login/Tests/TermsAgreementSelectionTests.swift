//
//  TermsAgreementSelectionTests.swift
//  LoginTests
//

import Foundation
@testable import Login
import Testing

@Suite("약관 체크 상태")
struct TermsAgreementSelectionTests {
    /// "보기"가 있는 항목. 선택 로직은 주소를 보지 않는다.
    private static let detailURL = URL(filePath: "/terms")

    private let required = [
        TermsAgreementItem(id: "service", title: "서비스", isRequired: true, detailURL: Self.detailURL),
        TermsAgreementItem(id: "privacy", title: "개인정보", isRequired: true, detailURL: Self.detailURL),
    ]
    private let optional = TermsAgreementItem(id: "optional", title: "선택", isRequired: false, detailURL: Self.detailURL)

    private var items: [TermsAgreementItem] {
        required + [optional]
    }

    @Test
    func toggleAll_모두꺼짐_모두켜짐() {
        var selection = TermsAgreementSelection(items: items)

        selection.toggleAll()

        #expect(selection.selectedIDs == Set(items.map(\.id)))
    }

    @Test
    func toggleAll_모두켜짐_모두꺼짐() {
        var selection = TermsAgreementSelection(items: items, selectedIDs: Set(items.map(\.id)))

        selection.toggleAll()

        #expect(selection.selectedIDs.isEmpty)
    }

    /// 일부만 켜진 상태에서 전체 동의를 누르면 끄는 게 아니라 나머지를 켠다.
    @Test
    func toggleAll_일부켜짐_모두켜짐() {
        var selection = TermsAgreementSelection(items: items, selectedIDs: [optional.id])

        selection.toggleAll()

        #expect(selection.isAllSelected)
    }

    @Test
    func isAllSelected_하나끔_전체동의해제() {
        var selection = TermsAgreementSelection(items: items, selectedIDs: Set(items.map(\.id)))

        selection.setSelected(false, for: optional.id)

        #expect(!selection.isAllSelected)
    }

    @Test
    func canSubmit_필수만켬_가능() {
        let selection = TermsAgreementSelection(items: items, selectedIDs: Set(required.map(\.id)))

        #expect(selection.canSubmit)
    }

    @Test
    func canSubmit_선택만켬_불가() {
        let selection = TermsAgreementSelection(items: items, selectedIDs: [optional.id])

        #expect(!selection.canSubmit)
    }

    @Test
    func canSubmit_필수하나빠짐_불가() {
        let selection = TermsAgreementSelection(items: items, selectedIDs: [required[0].id, optional.id])

        #expect(!selection.canSubmit)
    }

    /// 빈 목록은 불러오기 실패로 본다. 동의 없이 가입이 진행되면 안 된다.
    @Test
    func canSubmit_항목없음_불가() {
        let selection = TermsAgreementSelection(items: [])

        #expect(!selection.canSubmit)
    }

    /// 필수 약관이 없으면 동의할 것이 없으므로 아무것도 켜지 않아도 시작할 수 있다.
    @Test
    func canSubmit_선택항목만있음_가능() {
        let selection = TermsAgreementSelection(items: [optional])

        #expect(selection.canSubmit)
    }

    /// 항목이 없을 때 전체 동의가 켜진 것으로 보이면 체크박스가 처음부터 켜져 그려진다.
    @Test
    func isAllSelected_항목없음_꺼짐() {
        let selection = TermsAgreementSelection(items: [])

        #expect(!selection.isAllSelected)
    }
}
