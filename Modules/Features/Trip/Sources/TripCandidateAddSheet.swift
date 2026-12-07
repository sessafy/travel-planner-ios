//
//  TripCandidateAddSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 후보 직접 추가 시트(시안 86:1554). 장소명·주소·메모를 받는다.
///
/// "여행지 추가"를 누르면 같은 이름의 후보가 있는지 보고, 있으면 안내 시트로 바꾸고 없으면 닫는다.
/// 서버 연동 전이라 실제로 후보를 더하지는 않는다.
public struct TripCandidateAddSheet: View {
    public init(state: TripDetailViewState, router: any Routing) {
        self.state = state
        self.router = router
    }

    private let state: TripDetailViewState
    private let router: any Routing

    // 같은 이름 안내를 바로 볼 수 있도록 시안 값을 미리 채운다.
    @State private var name = String(localized: "강릉 중앙시장", bundle: .module)
    @State private var address = ""
    @State private var memo = ""
    @Environment(\.theme) private var theme

    public var body: some View {
        AppFittedSheet {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
                    Text(String(localized: "여행지 추가", bundle: .module))
                        .appText(\.titleSmall, color: \.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(String(localized: "장소 정보를 직접 입력해주세요.", bundle: .module))
                        .appText(\.bodyMedium, color: \.textSecondary)
                }

                AppUnderlineTextField(label: String(localized: "장소명 *", bundle: .module), text: $name)
                AppUnderlineTextField(label: String(localized: "주소", bundle: .module), text: $address)
                AppUnderlineTextField(
                    label: String(localized: "메모", bundle: .module),
                    text: $memo,
                    placeholder: String(localized: "같이 보고 싶은 이유를 적어주세요", bundle: .module)
                )

                Button(String(localized: "여행지 추가", bundle: .module), action: submit)
                    .buttonStyle(.appPrimary(size: .large))
                    .disabled(isNameEmpty)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var isNameEmpty: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submit() {
        if let duplicate = TripCandidateDuplicateFinder.match(name: name, in: state.candidates) {
            router.present(
                TripRoute.duplicateCandidate(tripID: state.id, candidateID: duplicate.id),
                style: .sheet
            )
        } else {
            router.dismiss()
        }
    }

    private enum Layout {
        static let sectionSpacing: CGFloat = 24
    }
}
