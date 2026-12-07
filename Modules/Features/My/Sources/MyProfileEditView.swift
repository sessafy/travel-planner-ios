//
//  MyProfileEditView.swift
//  My
//

import DesignSystem
import Navigation
import SwiftUI

/// 프로필 변경(시안 86:2248). 아바타를 고르고 닉네임을 고친다.
///
/// 닉네임은 자르지 않고 `NicknameRule`로 판정만 한다. 규칙을 어기면 오류 문구를 보이고 "저장"을 끈다.
/// "저장"은 지금은 저장 없이 이전 화면으로 돌아간다(서버 연동 때 닉네임·아바타 저장을 붙인다).
public struct MyProfileEditView: View {
    public init(state: MyProfileEditViewState, router: any Routing) {
        self.router = router
        _nickname = State(initialValue: state.nickname)
        _avatar = State(initialValue: state.avatar)
    }

    private let router: any Routing

    @State private var nickname: String
    @State private var avatar: MyAvatar
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                MyAvatarView(avatar: avatar, diameter: Layout.largeAvatarDiameter)
                    .frame(maxWidth: .infinity)
                    .animation(.app(theme.metrics.duration.fast), value: avatar)
                sectionTitle(String(localized: "아이콘", bundle: .module))
                    .padding(.top, Layout.firstSectionTopSpacing)
                MyAvatarPicker(selection: $avatar)
                    .padding(.top, Layout.sectionContentSpacing)
                sectionTitle(String(localized: "닉네임", bundle: .module))
                    .padding(.top, Layout.sectionTopSpacing)
                AppTextField(
                    placeholder: String(localized: "닉네임", bundle: .module),
                    text: $nickname,
                    state: fieldState,
                    helperText: String(localized: "2~13자 · 특수문자, 이모지, 띄어쓰기는 쓸 수 없어요", bundle: .module),
                    characterLimit: NicknameRule.maximumLength
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.top, Layout.sectionContentSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "프로필 변경", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private var violation: NicknameRule.Violation? {
        NicknameRule.validate(nickname)
    }

    private var fieldState: AppFieldState {
        guard let violation else { return .normal }
        return .error(message(for: violation))
    }

    private func message(for violation: NicknameRule.Violation) -> String {
        switch violation {
        case .empty:
            String(localized: "닉네임을 입력해주세요", bundle: .module)
        case .invalidCharacters:
            String(localized: "특수문자, 이모지, 띄어쓰기는 쓸 수 없어요", bundle: .module)
        case .tooShort:
            String(localized: "\(NicknameRule.minimumLength)자 이상 입력해주세요", bundle: .module)
        case .tooLong:
            String(localized: "\(NicknameRule.maximumLength)자까지 쓸 수 있어요", bundle: .module)
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .appText(\.headline, color: \.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    private var footer: some View {
        Button(String(localized: "저장", bundle: .module)) {
            router.pop()
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(violation != nil)
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.vertical, Layout.footerVerticalPadding)
        .background(theme.colors.background)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 20
        static let bottomPadding: CGFloat = 16
        static let largeAvatarDiameter: CGFloat = 88
        static let firstSectionTopSpacing: CGFloat = 28
        static let sectionTopSpacing: CGFloat = 32
        static let sectionContentSpacing: CGFloat = 12
        static let footerHorizontalPadding: CGFloat = 20
        static let footerVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        MyProfileEditView(state: .sample, router: Router())
    }
    .theme(.standard)
}
