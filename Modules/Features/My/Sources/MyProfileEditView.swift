//
//  MyProfileEditView.swift
//  My
//

import DesignSystem
import Domain
import SwiftUI

/// 프로필 변경(시안 37_8.2). 닉네임을 고치고 아바타를 고른다.
///
/// 지금 값은 `MyProfileEditViewModel` 이 서버에서 채운다. 불러오는 동안 진행 표시, 실패하면 "다시 시도"를 보인다.
/// 닉네임은 자르지 않고 `NicknameRule`로 판정만 한다. 규칙을 어기면 오류 문구를 보이고 "저장"을 끈다.
/// 서버가 닉네임 중복이라고 하면 닉네임 칸에 오류를 보인다. 그 밖의 저장 실패는 알림으로 보인다.
/// 저장 중에는 "저장"과 뒤로 가기를 잠근다. 성공하면 ViewModel 의 `onSaved` 로 App 이 이전 화면으로 돌아간다.
public struct MyProfileEditView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: MyProfileEditViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: MyProfileEditViewModel
    @Environment(\.theme) private var theme

    public var body: some View {
        content
            .background(theme.colors.background.ignoresSafeArea())
            .navigationTitle(String(localized: "프로필 변경", bundle: .module))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(viewModel.isSaving)
            .task {
                await viewModel.load()
            }
            .alert(
                viewModel.failure?.title ?? "",
                isPresented: isShowingFailure,
                presenting: viewModel.failure
            ) { _ in
                Button(String(localized: "확인", bundle: .module), role: .cancel) {}
            } message: { failure in
                Text(failure.message)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .loading:
            ProgressView()
                .accessibilityLabel(String(localized: "프로필 불러오는 중", bundle: .module))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            Button(String(localized: "다시 시도", bundle: .module)) {
                Task { await viewModel.load() }
            }
            .buttonStyle(.appCapsule)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded:
            form
        }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                MyAvatarView(avatar: viewModel.avatar, diameter: Layout.largeAvatarDiameter)
                    .frame(maxWidth: .infinity)
                    .animation(.app(theme.metrics.duration.fast), value: viewModel.avatar)
                AppTextField(
                    title: String(localized: "닉네임", bundle: .module),
                    placeholder: String(localized: "닉네임", bundle: .module),
                    text: $viewModel.nickname,
                    state: fieldState,
                    helperText: String(localized: "2~13자 · 특수문자, 이모지, 띄어쓰기는 쓸 수 없어요", bundle: .module),
                    characterLimit: NicknameRule.maximumLength
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.top, Layout.nicknameTopSpacing)
                sectionTitle(String(localized: "아이콘", bundle: .module))
                    .padding(.top, Layout.iconSectionTopSpacing)
                MyAvatarPicker(selection: $viewModel.avatar)
                    .padding(.top, Layout.sectionContentSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
            .disabled(viewModel.isSaving)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private var fieldState: AppFieldState {
        if let violation = viewModel.nicknameViolation {
            return .error(message(for: violation))
        }
        if viewModel.isNicknameDuplicate {
            return .error(String(localized: "이미 쓰고 있는 닉네임이에요", bundle: .module))
        }
        return .normal
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
            }
        }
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

    /// 위 닉네임 칸의 라벨(`AppTextField` 제목)과 같은 글자로 맞춘다(시안).
    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .appText(\.labelSmall, color: \.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    /// 응답을 기다리는 동안 다시 누를 수 없다. 화면이 사라져도 저장을 취소하지 않는다.
    private var footer: some View {
        Button {
            Task { await viewModel.save() }
        } label: {
            if viewModel.isSaving {
                ProgressView()
                    .accessibilityLabel(String(localized: "저장 중", bundle: .module))
            } else {
                Text(String(localized: "저장", bundle: .module))
            }
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(!viewModel.canSave)
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.top, Layout.footerTopPadding)
        .padding(.bottom, Layout.footerBottomPadding)
        .background(theme.colors.background)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 26
        static let bottomPadding: CGFloat = 16
        static let largeAvatarDiameter: CGFloat = 90
        static let nicknameTopSpacing: CGFloat = 24
        static let iconSectionTopSpacing: CGFloat = 30
        static let sectionContentSpacing: CGFloat = 14
        static let footerHorizontalPadding: CGFloat = 20
        static let footerTopPadding: CGFloat = 8
        /// 안전 영역 위 여백. 디자인 최종보다 조금 넉넉하게 둔다.
        static let footerBottomPadding: CGFloat = 16
    }
}

#Preview {
    NavigationStack {
        MyProfileEditView(viewModel: MyProfileEditViewModel(memberRepository: PreviewMemberRepository()) {})
    }
    .theme(.standard)
}
