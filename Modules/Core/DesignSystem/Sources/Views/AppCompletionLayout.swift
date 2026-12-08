//
//  AppCompletionLayout.swift
//  DesignSystem
//
//  여행 생성 완료·확정 완료처럼 한 흐름을 마친 뒤 보여 주는 전체 화면 틀.
//

import SwiftUI

/// 우상단 닫기, 가운데 일러스트·제목·부제, 내용 카드, 하단 버튼 스택으로 된 완료 화면.
///
/// 버튼 스택은 `safeAreaInset(edge: .bottom)`에 둬서 내용이 길어져 스크롤돼도 화면 아래에 붙어 있다.
///
/// - Important: `illustration`·`content`는 상태(`@State`)를 갖지 않는 뷰여야 한다.
///   `ViewThatFits`가 스크롤 없는 판과 스크롤 판을 함께 배치하므로 두 인스턴스가 생기고, 상태가 둘로 나뉜다.
///   상태는 이 틀을 쓰는 화면이 들고 값으로 넘긴다.
public struct AppCompletionLayout<Illustration: View, Content: View, Actions: View>: View {
    /// - Parameter eyebrow: 제목 바로 위에 보라 작은 글씨로 놓는 한 줄(예: 초대자). `nil`이면 그리지 않는다.
    public init(
        eyebrow: String? = nil,
        title: String,
        subtitle: String? = nil,
        onClose: @escaping () -> Void,
        @ViewBuilder illustration: () -> Illustration,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.onClose = onClose
        self.illustration = illustration()
        self.content = content()
        self.actions = actions()
    }

    public var eyebrow: String?
    public let title: String
    public var subtitle: String?
    public let onClose: () -> Void
    private let illustration: Illustration
    private let content: Content
    private let actions: Actions

    @Environment(\.theme) private var theme

    public var body: some View {
        let spacing = theme.metrics.spacing

        // 내용이 화면에 들어가면 스크롤 없이 그린다. 접근성 글자 크기처럼 넘칠 때만 스크롤한다.
        ViewThatFits(in: .vertical) {
            mainContent(spacing: spacing)
            ScrollView {
                mainContent(spacing: spacing)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) {
            AppIconButton(
                icon: .close,
                accessibilityLabel: DesignSystemStrings.close,
                action: onClose
            )
            .padding(.trailing, spacing.sm)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: spacing.sm) {
                actions
            }
            .padding(.horizontal, spacing.screenHorizontal)
            .padding(.top, spacing.sm)
            .padding(.bottom, spacing.lg)
            .background(theme.colors.background)
        }
        .appScreenBackground()
    }

    private func mainContent(spacing: SpacingTokens) -> some View {
        VStack(spacing: spacing.xl) {
            VStack(spacing: spacing.md) {
                illustration
                if let eyebrow {
                    // 제목 위에 둬서 VoiceOver도 "초대자 → 제목" 순서로 읽는다.
                    Text(eyebrow)
                        .appText(\.captionStrong, color: \.accentText)
                }
                Text(title)
                    .appText(\.titleMedium, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .appText(\.bodySmall, color: \.textSecondary)
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            content
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, spacing.screenHorizontal)
        .padding(.top, spacing.xxxl)
    }
}
