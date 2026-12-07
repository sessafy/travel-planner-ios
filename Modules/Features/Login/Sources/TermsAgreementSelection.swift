//
//  TermsAgreementSelection.swift
//  Login
//

/// 약관 체크 상태와 그 계산. 화면과 떼어 순수 값으로 테스트한다.
///
/// "전체 동의"는 따로 저장하지 않고 항목이 모두 켜졌는지로 계산한다.
/// 그래서 항목 하나를 끄면 전체 동의도 저절로 꺼진다.
struct TermsAgreementSelection: Equatable {
    init(items: [TermsAgreementItem], selectedIDs: Set<TermsAgreementItem.ID> = []) {
        self.items = items
        self.selectedIDs = selectedIDs
    }

    let items: [TermsAgreementItem]
    private(set) var selectedIDs: Set<TermsAgreementItem.ID>

    var isAllSelected: Bool {
        !items.isEmpty && items.allSatisfy { selectedIDs.contains($0.id) }
    }

    /// 필수 항목이 모두 켜졌는지. "동의하고 시작" 활성 조건이다.
    ///
    /// 항목이 하나도 없으면 막는다. 서버가 약관 목록을 주게 되면 빈 목록은 불러오기 실패로 보고,
    /// 동의 없이 가입이 진행되지 않게 한다. 선택 항목만 있으면 동의할 필수 약관이 없으므로 허용한다.
    var canSubmit: Bool {
        !items.isEmpty && items.filter(\.isRequired).allSatisfy { selectedIDs.contains($0.id) }
    }

    func isSelected(_ id: TermsAgreementItem.ID) -> Bool {
        selectedIDs.contains(id)
    }

    /// 모두 켜져 있으면 모두 끄고, 하나라도 꺼져 있으면 모두 켠다.
    mutating func toggleAll() {
        selectedIDs = isAllSelected ? [] : Set(items.map(\.id))
    }

    mutating func setSelected(_ isSelected: Bool, for id: TermsAgreementItem.ID) {
        if isSelected {
            selectedIDs.insert(id)
        } else {
            selectedIDs.remove(id)
        }
    }
}
