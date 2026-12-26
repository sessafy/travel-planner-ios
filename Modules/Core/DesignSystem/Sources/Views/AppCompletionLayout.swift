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
/// 내용 카드 없이 만들면(`content` 를 받지 않는 생성자) 일러스트·제목 묶음을 위에서 40% 지점쯤에 띄운다.
///
/// 글자와 여백은 Figma「디자인 최종」08_2.4·21_5.6·31_7.4·29_7.2·39_9.1 기준이다. 제목 22 Bold(오류는 20), 부제 14 Regular 회색,
/// 맨 아래 버튼은 안전 영역 바닥에 붙는다(안전 영역이 얕은 기기에서는 그만큼 띄운다).
///
/// - Important: `illustration`·`content`는 상태(`@State`)를 갖지 않는 뷰여야 한다.
///   `ViewThatFits`가 스크롤 없는 판과 스크롤 판을 함께 배치하므로 두 인스턴스가 생기고, 상태가 둘로 나뉜다.
///   상태는 이 틀을 쓰는 화면이 들고 값으로 넘긴다.
public struct AppCompletionLayout<Illustration: View, Content: View, Actions: View>: View {
    /// - Parameters:
    ///   - eyebrow: 제목 바로 위에 보라 작은 글씨로 놓는 한 줄(예: 초대자). `nil`이면 그리지 않는다.
    ///   - titleSize: 제목 크기. 완료·초대 화면은 `.large`(22), 오류 화면(39_9.1)은 `.medium`(20).
    ///   - isClosing: 닫기 전에 할 일이 남아 기다리는 중이면 `true`. 닫기 버튼 자리에 진행 표시를 그린다.
    ///   - onClose: 닫기 버튼을 눌렀을 때. `nil`이면 닫기 버튼을 그리지 않는다(강제 업데이트처럼 닫을 수 없는 화면).
    public init(
        eyebrow: String? = nil,
        title: String,
        titleSize: AppCompletionTitleSize = .large,
        subtitle: String? = nil,
        isClosing: Bool = false,
        onClose: (() -> Void)?,
        @ViewBuilder illustration: () -> Illustration,
        @ViewBuilder content: () -> Content,
        @ViewBuilder actions: () -> Actions
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.titleSize = titleSize
        self.subtitle = subtitle
        self.isClosing = isClosing
        self.onClose = onClose
        self.illustration = illustration()
        self.content = content()
        self.actions = actions()
    }

    public var eyebrow: String?
    public let title: String
    public var titleSize: AppCompletionTitleSize
    public var subtitle: String?
    public var isClosing: Bool
    public let onClose: (() -> Void)?
    private let illustration: Illustration
    private let content: Content
    private let actions: Actions

    @Environment(\.theme) private var theme
    /// 화면 아래 안전 영역 높이. 홈 표시줄이 없는 기기(0)에서만 버튼 아래 여백을 따로 둔다.
    @State private var bottomSafeAreaInset: CGFloat = 0

    public var body: some View {
        let spacing = theme.metrics.spacing

        // 내용이 화면에 들어가면 스크롤 없이 그린다. 접근성 글자 크기처럼 넘칠 때만 스크롤한다.
        ViewThatFits(in: .vertical) {
            if hasContent {
                mainContent(spacing: spacing)
            } else {
                // 남는 높이를 위아래로 나눠 묶음을 놓는다. 묶음이 들어가지 않으면 아래 스크롤 판으로 넘어간다.
                HeroPlacementLayout(topShare: CompletionLayout.heroTopShare, minimumTop: spacing.xxxl) {
                    heroStack(spacing: spacing)
                        .padding(.horizontal, spacing.screenHorizontal)
                }
            }
            ScrollView {
                mainContent(spacing: spacing)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) {
            Group {
                if isClosing {
                    ProgressView()
                        .appMinimumHitTarget()
                } else if let onClose {
                    AppIconButton(
                        icon: .close,
                        accessibilityLabel: DesignSystemStrings.close,
                        action: onClose
                    )
                }
            }
            .padding(.trailing, spacing.sm)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: spacing.sm) {
                actions
            }
            .padding(.horizontal, spacing.screenHorizontal)
            .padding(.top, spacing.sm)
            // 시안은 홈 표시줄 안전 영역(34pt)에 버튼을 바로 붙인다. 안전 영역이 그보다 얕으면 모자란 만큼 띄운다.
            .padding(.bottom, max(spacing.lg - bottomSafeAreaInset, 0))
            .background(theme.colors.background)
        }
        // `safeAreaInset` 바깥에서 재야 버튼 스택이 더한 높이가 섞이지 않은 기기의 안전 영역이 나온다.
        .onGeometryChange(for: CGFloat.self, of: \.safeAreaInsets.bottom) { bottomSafeAreaInset = $0 }
        .appScreenBackground()
    }

    /// 내용 카드를 받지 않는 생성자로 만들었는지.
    private var hasContent: Bool {
        Content.self != EmptyView.self
    }

    private func mainContent(spacing: SpacingTokens) -> some View {
        VStack(spacing: spacing.xl) {
            heroStack(spacing: spacing)
            content
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, spacing.screenHorizontal)
        .padding(.top, spacing.xxxl)
    }

    /// 일러스트, (초대자), 제목, 부제.
    private func heroStack(spacing: SpacingTokens) -> some View {
        VStack(spacing: spacing.md) {
            illustration
            if let eyebrow {
                // 제목 위에 둬서 VoiceOver도 "초대자 → 제목" 순서로 읽는다.
                Text(eyebrow)
                    .appText(\.captionStrong, color: \.accentText)
            }
            Text(title)
                .appText(titleSize.font, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .appText(\.bodyMedium, color: \.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
    }
}

public extension AppCompletionLayout where Content == EmptyView {
    /// 내용 카드 없이 일러스트·제목 묶음과 버튼만 두는 완료 화면(08_2.4 여행 생성 완료).
    /// 묶음은 버튼 위 남는 높이의 40% 지점에 놓인다.
    init(
        eyebrow: String? = nil,
        title: String,
        titleSize: AppCompletionTitleSize = .large,
        subtitle: String? = nil,
        onClose: (() -> Void)?,
        @ViewBuilder illustration: () -> Illustration,
        @ViewBuilder actions: () -> Actions
    ) {
        self.init(
            eyebrow: eyebrow,
            title: title,
            titleSize: titleSize,
            subtitle: subtitle,
            onClose: onClose,
            illustration: illustration,
            content: { EmptyView() },
            actions: actions
        )
    }
}

/// 완료 화면 제목 크기. 시안의 제목은 모두 Bold(700)라 Heavy 인 제목 토큰의 굵기만 낮춰 쓴다.
public enum AppCompletionTitleSize: Sendable {
    /// 22 Bold. 여행 생성·확정·반응 완료, 초대 진입(08_2.4·21_5.6·31_7.4·29_7.2).
    case large
    /// 20 Bold. 공통 오류(39_9.1).
    case medium

    var font: KeyPath<TypographyTokens, FontToken> {
        switch self {
        case .large: \.completionTitleLarge
        case .medium: \.completionTitleMedium
        }
    }
}

extension TypographyTokens {
    var completionTitleLarge: FontToken {
        boldened(titleLarge)
    }

    var completionTitleMedium: FontToken {
        boldened(titleMedium)
    }

    private func boldened(_ token: FontToken) -> FontToken {
        var token = token
        token.weight = .bold
        return token
    }
}

/// `AppCompletionLayout` 은 제네릭이라 안에 static 저장 프로퍼티를 둘 수 없어 밖에 둔다.
private enum CompletionLayout {
    /// 남는 높이 중 묶음 위에 두는 몫. 08_2.4 에서 안전 영역 아래 194pt, 버튼 위 291pt 라 약 0.4 다.
    static let heroTopShare: CGFloat = 0.4
}

/// 자식 하나를 남는 높이의 `topShare` 지점에 놓는다. 위 여백은 `minimumTop` 보다 작아지지 않는다.
/// 높이가 모자라면 필요한 높이를 돌려줘 `ViewThatFits` 가 스크롤 판을 고르게 한다.
private struct HeroPlacementLayout: Layout {
    let topShare: CGFloat
    let minimumTop: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard let hero = subviews.first else { return .zero }
        let heroSize = hero.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        let neededHeight = heroSize.height + minimumTop
        return CGSize(
            width: proposal.width ?? heroSize.width,
            height: max(proposal.height ?? neededHeight, neededHeight)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        guard let hero = subviews.first else { return }
        let heroSize = hero.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
        let freeHeight = max(bounds.height - heroSize.height, 0)
        let top = max(freeHeight * topShare, minimumTop)
        hero.place(
            at: CGPoint(x: bounds.midX, y: bounds.minY + top),
            anchor: .top,
            proposal: ProposedViewSize(width: bounds.width, height: heroSize.height)
        )
    }
}
