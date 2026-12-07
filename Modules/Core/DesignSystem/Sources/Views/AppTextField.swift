//
//  AppTextField.swift
//  DesignSystem
//

import SwiftUI

// MARK: - 필드 상태

/// 입력 필드의 검증 상태.
public enum AppFieldState: Equatable {
    case normal
    case error(String)
    case success(String?)

    public var message: String? {
        switch self {
        case .normal: nil
        case let .error(message): message
        case let .success(message): message
        }
    }

    public var isError: Bool {
        if case .error = self {
            return true
        }
        return false
    }
}

// MARK: - 컨테이너 모디파이어

/// 텍스트 필드 외형을 담당한다.
///
/// `TextFieldStyle` 프로토콜은 구현에 언더스코어 API(`_body`)를 요구하는
/// 준-비공개 인터페이스라, 안정적인 `ViewModifier`로 대체했다.
private struct FieldContainerModifier: ViewModifier {
    private enum Layout {
        /// 입력 필드는 버튼보다 한 단계 높게 잡아 탭 영역과 텍스트 여유를 늘린다.
        static let extraHeight: CGFloat = 4
    }

    let state: AppFieldState
    let isFocused: Bool

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)

        content
            .appText(\.bodyLarge, color: isEnabled ? \.textPrimary : \.textDisabled)
            .padding(.horizontal, theme.metrics.spacing.md)
            .frame(minHeight: theme.metrics.minimumHitTarget + Layout.extraHeight)
            .background(isEnabled ? theme.colors.surface : theme.colors.surfaceMuted, in: shape)
            .overlay {
                shape.strokeBorder(borderColor, lineWidth: borderWidth)
            }
            .animation(.app(theme.metrics.duration.fast), value: isFocused)
            .animation(.app(theme.metrics.duration.fast), value: state)
    }

    private var borderColor: Color {
        if state.isError {
            return theme.colors.danger
        }
        if isFocused {
            return theme.colors.accent
        }
        return theme.colors.border
    }

    private var borderWidth: CGFloat {
        (isFocused || state.isError) ? theme.metrics.border.thick : theme.metrics.border.regular
    }
}

public extension View {
    /// 입력 컨트롤에 필드 외형을 적용한다. `TextEditor`, `Picker` 등에도 재사용 가능하다.
    func appFieldContainer(state: AppFieldState = .normal, isFocused: Bool = false) -> some View {
        modifier(FieldContainerModifier(state: state, isFocused: isFocused))
    }
}

// MARK: - AppTextField

/// 라벨 · 입력 · 도움말/오류 메시지를 묶은 표준 텍스트 필드.
public struct AppTextField: View {
    public init(
        title: String? = nil,
        placeholder: String,
        text: Binding<String>,
        state: AppFieldState = .normal,
        helperText: String? = nil,
        isSecure: Bool = false,
        keyboardType: UIKeyboardType = .default,
        textContentType: UITextContentType? = nil,
        submitLabel: SubmitLabel = .done,
        onSubmit: (() -> Void)? = nil,
        characterLimit: Int? = nil
    ) {
        self.title = title
        self.placeholder = placeholder
        _text = text
        self.state = state
        self.helperText = helperText
        self.isSecure = isSecure
        self.keyboardType = keyboardType
        self.textContentType = textContentType
        self.submitLabel = submitLabel
        self.onSubmit = onSubmit
        self.characterLimit = characterLimit
    }

    public let title: String?
    public let placeholder: String
    @Binding public var text: String

    public var state: AppFieldState = .normal
    public var helperText: String?
    public var isSecure: Bool = false
    public var keyboardType: UIKeyboardType = .default
    public var textContentType: UITextContentType?
    public var submitLabel: SubmitLabel = .done
    public var onSubmit: (() -> Void)?
    /// 도움말 줄 오른쪽에 "n/limit" 카운터를 그린다. `nil`이면 카운터 줄을 만들지 않는다.
    ///
    /// 입력은 자르지 않는다. 한글 조합 중에 문자열을 자르면 글자가 깨지므로
    /// 초과 여부는 카운터 색과 호출부의 검증(`state`)으로만 알린다.
    public var characterLimit: Int?

    @Environment(\.theme) private var theme
    @FocusState private var isFocused: Bool

    public var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            if let title {
                Text(title)
                    .appText(\.bodySmall, color: \.textSecondary)
            }

            field
                .appFieldContainer(state: state, isFocused: isFocused)
                .focused($isFocused)
                .keyboardType(keyboardType)
                .textContentType(textContentType)
                .submitLabel(submitLabel)
                .onSubmit { onSubmit?() }
                // 위의 제목은 별개의 Text 라서 VoiceOver 가 필드 이름으로 읽지 않는다.
                // 제목이 없으면 placeholder 가 이름 역할을 한다.
                .accessibilityLabel(title ?? placeholder)
                .accessibilityHint(helperText ?? "")
                .modifier(CharacterCountValueModifier(text: text, limit: characterLimit, isSecure: isSecure))

            if let characterLimit {
                HStack(alignment: .firstTextBaseline, spacing: theme.metrics.spacing.sm) {
                    messageText
                    Spacer(minLength: 0)
                    Text(DesignSystemStrings.characterCounter(count: text.count, limit: characterLimit))
                        .appText(\.caption, color: text.count > characterLimit ? \.danger : \.textSecondary)
                        .monospacedDigit()
                        // 필드 값에 같은 내용을 붙여 읽으므로 따로 읽지 않는다.
                        .accessibilityHidden(true)
                }
            } else {
                messageText
            }
        }
        .animation(.app(theme.metrics.duration.fast), value: state)
        .onChange(of: state) { _, newState in
            guard case let .error(message) = newState else { return }
            AppAccessibility.announce(message)
        }
    }

    /// 오류·성공 문구는 힌트에 넣지 않는다. 힌트는 사용자가 꺼 둘 수 있어서
    /// 오류를 놓칠 수 있다. 화면에 보이는 요소로 두고, 바뀔 때 음성으로 알린다.
    @ViewBuilder
    private var messageText: some View {
        if let message = state.message ?? helperText {
            Text(message)
                .appText(\.caption, color: messageColor)
                // 도움말은 이미 필드 힌트로 읽히므로 두 번 읽지 않게 숨긴다.
                .accessibilityHidden(state.message == nil)
                .transition(.opacity)
        }
    }

    @ViewBuilder
    private var field: some View {
        if isSecure {
            SecureField(placeholder, text: $text)
        } else {
            TextField(placeholder, text: $text)
        }
    }

    private var messageColor: KeyPath<ColorTokens, Color> {
        switch state {
        case .normal: \.textSecondary
        case .error: \.danger
        case .success: \.success
        }
    }
}

// MARK: - 글자 수 접근성 값

/// 글자 수 제한이 있을 때만 필드 값 뒤에 "limit자 중 n자"를 붙인다.
/// 제한이 없으면 아무것도 바꾸지 않아 기존 필드의 VoiceOver 동작을 그대로 둔다.
/// 보안 입력이면 원문을 값에 넣지 않고 글자 수만 읽는다. 원문을 넣으면 VoiceOver 가 비밀번호를 소리 내어 읽는다.
/// 값 계산은 `value(text:limit:isSecure:)` 로 떼어 테스트한다.
struct CharacterCountValueModifier: ViewModifier {
    let text: String
    let limit: Int?
    let isSecure: Bool

    func body(content: Content) -> some View {
        if let limit {
            content.accessibilityValue(Self.value(text: text, limit: limit, isSecure: isSecure))
        } else {
            content
        }
    }

    /// VoiceOver 가 읽을 필드 값. 보안 입력이거나 비어 있으면 글자 수만, 아니면 "원문, 글자 수"다.
    static func value(text: String, limit: Int, isSecure: Bool) -> String {
        let count = DesignSystemStrings.characterCountAccessibilityValue(count: text.count, limit: limit)
        return isSecure || text.isEmpty ? count : "\(text), \(count)"
    }
}

// MARK: - 검색 필드

/// 지우기 버튼이 포함된 검색 전용 필드.
public struct AppSearchField: View {
    public init(
        placeholder: String,
        text: Binding<String>,
        onSubmit: (() -> Void)? = nil
    ) {
        self.placeholder = placeholder
        _text = text
        self.onSubmit = onSubmit
    }

    public let placeholder: String
    @Binding public var text: String
    public var onSubmit: (() -> Void)?

    @Environment(\.theme) private var theme
    @FocusState private var isFocused: Bool

    public var body: some View {
        HStack(spacing: theme.metrics.spacing.sm) {
            Image(.search)
                .appIcon(\.sm)
                .foregroundStyle(theme.colors.textTertiary)
                .accessibilityHidden(true)

            TextField(placeholder, text: $text)
                .appText(\.bodyLarge, color: \.textPrimary)
                .focused($isFocused)
                .submitLabel(.search)
                .onSubmit { onSubmit?() }

            if !text.isEmpty {
                AppIconButton(
                    icon: .clear,
                    accessibilityLabel: DesignSystemStrings.clearSearch,
                    size: \.sm,
                    tint: \.textTertiary,
                    haptic: nil
                ) {
                    text = ""
                    isFocused = true
                }
                .transition(.opacity)
            }
        }
        .padding(.horizontal, theme.metrics.spacing.md)
        .frame(minHeight: theme.metrics.minimumHitTarget)
        .background(theme.colors.surfaceMuted, in: Capsule(style: .continuous))
        .animation(.app(theme.metrics.duration.fast), value: text.isEmpty)
    }
}
