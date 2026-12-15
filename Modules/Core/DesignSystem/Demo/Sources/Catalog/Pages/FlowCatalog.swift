//
//  FlowCatalog.swift
//  DesignSystemDemo
//
//  핵심 흐름 시안(로그인·홈·여행)에서 온 컴포넌트.
//  밑줄 텍스트 입력은 스냅샷으로 그릴 수 없어 여기서 포커스 밑줄을 눈으로 확인한다.
//

import DesignSystem
import SwiftUI

struct FlowCatalog: View {
    private enum Layout {
        static let placeholderWidth: CGFloat = 104
        static let placeholderHeight: CGFloat = 93
        static let kakaoSymbolSize: CGFloat = 18
        static let completionIllustrationWidth: CGFloat = 130
        static let completionIllustrationHeight: CGFloat = 119
    }

    private enum DetailTab: Hashable {
        case candidates, reactions, schedule
    }

    private enum Day: Hashable {
        case first, second, third
    }

    private enum RootTab: Hashable {
        case home, my
    }

    @Environment(\.theme) private var theme

    @State private var tripName = "강릉 바다 보러 가자"
    @State private var inviteCode = ""
    @State private var isLiked = true
    @State private var isDisliked = false
    @State private var detailTab = DetailTab.candidates
    @State private var day = Day.first
    @State private var rootTab = RootTab.home
    @State private var isCompletionPresented = false
    @State private var isEyebrowCompletionPresented = false

    var body: some View {
        CatalogScroll {
            CatalogSection(title: "Buttons") {
                VStack(spacing: theme.metrics.spacing.md) {
                    Button("다음 단계로") {}
                        .buttonStyle(.appPrimary(size: .large))
                    Button("+ 여행지 추가") {}
                        .buttonStyle(.appSecondary(size: .large))
                    Button("Apple로 시작하기") {}
                        .buttonStyle(.appSecondary(size: .large, border: \.textPrimary))
                    Button("동행자 초대") {}
                        .buttonStyle(.appCapsule)
                }
            }

            CatalogSection(title: "Tag") {
                VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
                    AppTag(text: "함께 쓰는 여행 플래너", shape: .capsule)
                    HStack(spacing: theme.metrics.spacing.sm) {
                        AppTag(text: "확정")
                        AppTag(text: "의견 받는 중", style: .outlinedStrong)
                        AppTag(text: "4/4명", style: .filled)
                        AppTag(text: "끝난 여행", style: .muted)
                    }
                }
            }

            CatalogSection(title: "Chip") {
                HStack(spacing: theme.metrics.spacing.sm) {
                    AppChip(text: "좋아요 3", isSelected: isLiked) { isLiked.toggle() }
                    AppChip(text: "별로 0", isSelected: isDisliked) { isDisliked.toggle() }
                }
            }

            CatalogSection(title: "Underline Field") {
                VStack(alignment: .leading, spacing: theme.metrics.spacing.lg) {
                    AppUnderlineTextField(label: "여행 이름", text: $tripName)
                    AppUnderlineTextField(text: $inviteCode, placeholder: "초대코드를 입력하고 참여하기")
                    HStack(spacing: theme.metrics.spacing.lg) {
                        AppUnderlineSelectField(value: "강원", showsDisclosure: true) {}
                        AppUnderlineSelectField(value: "12.27 (일)", leadingIcon: .calendar) {}
                    }
                }
            }

            CatalogSection(title: "Underline Tabs") {
                VStack(alignment: .leading, spacing: theme.metrics.spacing.lg) {
                    AppUnderlineTabs(
                        tabs: [
                            AppUnderlineTab(value: .candidates, title: "후보 5"),
                            AppUnderlineTab(value: .reactions, title: "반응 현황"),
                            AppUnderlineTab(value: .schedule, title: "일정"),
                        ],
                        selection: $detailTab
                    )
                    AppUnderlineTabs(
                        tabs: [
                            AppUnderlineTab(value: .first, title: "첫째 날 12.27"),
                            AppUnderlineTab(value: .second, title: "둘째 날"),
                            AppUnderlineTab(value: .third, title: "셋째 날"),
                        ],
                        selection: $day,
                        style: .inline
                    )
                }
            }

            CatalogSection(title: "Tab Bar") {
                AppTabBar(
                    items: [
                        AppTabBarItem(value: .home, title: "홈", icon: .home),
                        AppTabBarItem(value: .my, title: "마이", icon: .profile),
                    ],
                    selection: $rootTab,
                    centerAction: AppTabBarAction(title: "여행 만들기", icon: .add) {}
                )
            }

            CatalogSection(title: "Inline Notice") {
                AppInlineNotice(text: "확정된 일정이에요. 수정하려면 확정을 취소해주세요")
            }

            CatalogSection(title: "Completion") {
                Button("완료 화면 열기") { isCompletionPresented = true }
                    .buttonStyle(.appSecondary)
                    .fullScreenCover(isPresented: $isCompletionPresented) {
                        AppCompletionLayout(
                            title: "여행 계획을 확정했어요",
                            subtitle: "동행자는 같은 초대 링크로\n확정된 일정을 볼 수 있어요",
                            onClose: { isCompletionPresented = false },
                            illustration: {
                                AppIllustrationPlaceholder()
                                    .frame(
                                        width: Layout.completionIllustrationWidth,
                                        height: Layout.completionIllustrationHeight
                                    )
                            },
                            content: {
                                AppSummaryCard {
                                    AppKeyValueRow(title: "장소", value: "5곳")
                                }
                            },
                            actions: {
                                Button("카카오톡으로 공유하기") {}
                                    .buttonStyle(.appPrimary(size: .large))
                                Button("링크 복사") {}
                                    .buttonStyle(.appSecondary(size: .large))
                                Button("확정 일정 보기") { isCompletionPresented = false }
                                    .buttonStyle(.appTextButton)
                            }
                        )
                    }
            }

            CatalogSection(title: "Completion (eyebrow)") {
                Button("초대 화면 열기") { isEyebrowCompletionPresented = true }
                    .buttonStyle(.appSecondary)
                    .fullScreenCover(isPresented: $isEyebrowCompletionPresented) {
                        AppCompletionLayout(
                            eyebrow: "여행가는구름 님이 초대했어요",
                            title: "강릉 바다 보러 가자",
                            onClose: { isEyebrowCompletionPresented = false },
                            illustration: {
                                AppIllustrationPlaceholder()
                                    .frame(
                                        width: Layout.completionIllustrationWidth,
                                        height: Layout.completionIllustrationHeight
                                    )
                            },
                            content: {
                                AppSummaryCard {
                                    AppKeyValueRow(title: "지역", value: "강원 강릉")
                                }
                            },
                            actions: {
                                Button("참여하기") { isEyebrowCompletionPresented = false }
                                    .buttonStyle(.appPrimary(size: .large))
                            }
                        )
                    }
            }

            CatalogSection(title: "Illustration") {
                HStack(spacing: theme.metrics.spacing.md) {
                    AppIllustrationPlaceholder()
                        .frame(width: Layout.placeholderWidth, height: Layout.placeholderHeight)
                    Image(.kakaoSymbol)
                        .frame(width: Layout.kakaoSymbolSize, height: Layout.kakaoSymbolSize)
                        .accessibilityHidden(true)
                }
            }
        }
    }
}
