//
//  FlowComponentSnapshotTests.swift
//  DesignSystemTests
//
//  핵심 흐름(로그인·홈·여행) 시안에서 온 컴포넌트의 스냅샷.
//  `ComponentSnapshotTests`가 길어져 스위트를 나눴다. 조건과 비교 방식은 같다.
//

@testable import DesignSystem
import SwiftUI
import Testing

@Suite(
    "핵심 흐름 컴포넌트 스냅샷",
    .enabled(
        if: Snapshot.isSupportedEnvironment,
        "스냅샷 테스트는 시뮬레이터에서만 실행됩니다"
    )
)
@MainActor
struct FlowComponentSnapshotTests {
    /// `ComponentSnapshotTests.conditions`와 같다. 라이트·다크·접근성 확대.
    private nonisolated static let conditions: [(name: String, scheme: ColorScheme, size: DynamicTypeSize)] = [
        ("light", .light, .large),
        ("dark", .dark, .large),
        ("a11y", .light, .accessibility2),
    ]

    @Test("큰 버튼", arguments: conditions)
    func largeButtons(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            VStack(spacing: 10) {
                Button("다음 단계로") {}
                    .buttonStyle(.appPrimary(size: .large))
                Button("+ 여행지 추가") {}
                    .buttonStyle(.appSecondary(size: .large))
                Button("Apple로 시작하기") {}
                    .buttonStyle(.appSecondary(size: .large, border: \.textPrimary))
                Button("동행자 초대") {}
                    .buttonStyle(.appCapsule)
            }
            .padding()
            .appScreenBackground(),
            named: "LargeButtons",
            size: CGSize(width: 360, height: 280),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("태그", arguments: conditions)
    func tags(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            VStack(alignment: .leading, spacing: 8) {
                AppTag(text: "함께 쓰는 여행 플래너", shape: .capsule)
                AppTag(text: "확정")
                AppTag(text: "의견 받는 중", style: .outlinedStrong)
                AppTag(text: "4/4명", style: .filled)
            }
            .padding()
            .appScreenBackground(),
            named: "AppTag",
            size: CGSize(width: 240, height: 180),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("칩", arguments: conditions)
    func chips(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            HStack(spacing: 8) {
                AppChip(text: "좋아요 3", isSelected: true) {}
                AppChip(text: "별로 0", isSelected: false) {}
            }
            .padding()
            .appScreenBackground(),
            named: "AppChip",
            size: CGSize(width: 240, height: 100),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    /// 선택형만 기록한다. `AppUnderlineTextField`는 UIKit 기반 `TextField`라 `ImageRenderer`가 그리지 못하고
    /// 금지 표시로 대체한다. 텍스트 입력은 데모 앱과 시뮬레이터에서 확인한다.
    @Test("밑줄 선택 입력", arguments: conditions)
    func underlineFields(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            VStack(alignment: .leading, spacing: 16) {
                AppUnderlineSelectField(label: "지역", value: "강원", showsDisclosure: true) {}
                HStack(spacing: 16) {
                    AppUnderlineSelectField(value: "강원", showsDisclosure: true) {}
                    AppUnderlineSelectField(value: "12.27 (일)", leadingIcon: .calendar) {}
                }
            }
            .padding()
            .appScreenBackground(),
            named: "AppUnderlineField",
            size: CGSize(width: 360, height: 200),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("밑줄 탭", arguments: conditions)
    func underlineTabs(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            VStack(alignment: .leading, spacing: 16) {
                AppUnderlineTabs(
                    tabs: [
                        AppUnderlineTab(value: 0, title: "후보 5"),
                        AppUnderlineTab(value: 1, title: "반응 현황"),
                        AppUnderlineTab(value: 2, title: "일정"),
                    ],
                    selection: .constant(0)
                )
                AppUnderlineTabs(
                    tabs: [
                        AppUnderlineTab(value: 0, title: "첫째 날 12.27"),
                        AppUnderlineTab(value: 1, title: "둘째 날"),
                        AppUnderlineTab(value: 2, title: "셋째 날"),
                    ],
                    selection: .constant(0),
                    style: .inline
                )
                .padding(.horizontal)
            }
            .appScreenBackground(),
            named: "AppUnderlineTabs",
            size: CGSize(width: 390, height: 140),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("탭바", arguments: conditions)
    func tabBar(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            VStack {
                Spacer()
                AppTabBar(
                    items: [
                        AppTabBarItem(value: 0, title: "홈", icon: .home),
                        AppTabBarItem(value: 1, title: "마이", icon: .profile),
                    ],
                    selection: .constant(0),
                    centerAction: AppTabBarAction(title: "여행 만들기", icon: .add) {}
                )
            }
            .appScreenBackground(),
            named: "AppTabBar",
            size: CGSize(width: 390, height: 120),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("일러스트 자리표시자", arguments: conditions)
    func illustrationPlaceholder(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            HStack(spacing: 12) {
                AppIllustrationPlaceholder()
                    .frame(width: 104, height: 93)
                // 모듈 안에서는 Xcode 가 만든 `ImageResource.kakaoSymbol` 과 겹치므로 타입을 적는다.
                Image(AppBrandImage.kakaoSymbol)
                    .frame(width: 18, height: 18)
            }
            .padding()
            .appScreenBackground(),
            named: "AppIllustrationPlaceholder",
            size: CGSize(width: 200, height: 130),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    /// 모든 캐릭터 일러스트가 번들에서 읽히고 비율을 지켜 칸에 맞는지. 칸 크기는 일부러 그림 비율과 다르게 둔다.
    @Test("캐릭터 일러스트", arguments: conditions)
    func illustrations(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(80)), count: 3), spacing: 8) {
                ForEach(AppIllustration.allCases, id: \.self) { illustration in
                    AppIllustrationImage(illustration)
                        .frame(width: 80, height: 60)
                }
            }
            .padding()
            .appScreenBackground(),
            named: "AppIllustrationImage",
            size: CGSize(width: 300, height: 250),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    /// 단색 6개와 캐릭터 6개가 번들에서 읽히고 원으로 잘리는지.
    @Test("프로필 아바타", arguments: conditions)
    func avatars(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(44)), count: 6), spacing: 8) {
                ForEach(AppAvatar.allChoices, id: \.self) { avatar in
                    AppAvatarView(avatar: avatar, diameter: 44)
                }
            }
            .padding()
            .appScreenBackground(),
            named: "AppAvatarView",
            size: CGSize(width: 350, height: 130),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("확인 시트 틀", arguments: conditions)
    func confirmSheetLayout(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            AppConfirmPopupLayout(
                title: "안목해변 카페거리를 삭제할까요?",
                message: "삭제하면 일정에서도 빠지고, 받은 반응도 함께 지워져요."
            ) {
                AppSummaryCard {
                    AppKeyValueRow(title: "포함된 일정", value: "DAY 1")
                    AppKeyValueRow(title: "받은 반응", value: "2개")
                }
            } actions: {
                Button("취소") {}
                    .buttonStyle(.appMuted)
                Button("삭제") {}
                    .buttonStyle(.appDestructive)
            }
            .padding()
            .appScreenBackground(),
            named: "AppConfirmPopupLayout",
            size: CGSize(width: 390, height: 360),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("가운데 팝업", arguments: conditions)
    func popup(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            Color.clear
                .appScreenBackground()
                .appPopup(isPresented: .constant(true)) {
                    AppConfirmPopupLayout(
                        title: "탈퇴 처리된 계정이에요",
                        message: "복구는 고객센터로 문의해주세요. 탈퇴 후 30일까지 복구할 수 있고, 닉네임과 프로필이 돌아와요."
                    ) {
                        Button("확인") {}
                            .buttonStyle(.appMuted)
                        Button("고객센터 문의") {}
                            .buttonStyle(.appPrimary(size: .sheet))
                    }
                }
                // `ImageRenderer` 는 `ScrollView` 안을 그리지 못해 빈 카드만 찍힌다. 카드를 스크롤 없이 그린다.
                .environment(\.popupScrollsOverflow, false),
            named: "AppPopup",
            // 접근성 확대에서도 카드가 잘리지 않게 화면 한 장 높이로 그린다.
            size: CGSize(width: 390, height: 844),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("완료 화면 틀", arguments: conditions)
    func completionLayout(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            AppCompletionLayout(
                title: "여행 계획을 확정했어요",
                subtitle: "동행자는 같은 초대 링크로\n확정된 일정을 볼 수 있어요",
                onClose: {},
                illustration: {
                    AppIllustrationPlaceholder()
                        .frame(width: 130, height: 119)
                },
                content: {
                    AppSummaryCard {
                        AppKeyValueRow(title: "장소", value: "5곳")
                    }
                },
                actions: {
                    Button("링크 복사") {}
                        .buttonStyle(.appSecondary(size: .large))
                    Button("확정 일정 보기") {}
                        .buttonStyle(.appTextButton)
                }
            ),
            named: "AppCompletionLayout",
            size: CGSize(width: 390, height: 700),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    /// 내용 카드 없이 만들면 일러스트·제목 묶음이 버튼 위 남는 높이의 40% 지점에 놓인다(08_2.4).
    @Test("완료 화면 틀 - 내용 카드 없음", arguments: conditions)
    func completionLayoutWithoutContent(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            AppCompletionLayout(
                title: "여행을 만들었어요",
                subtitle: "강릉 바다 보러 가자 · 강원 강릉 · 12.27 - 12.29",
                onClose: {},
                illustration: {
                    AppIllustrationPlaceholder()
                        .frame(width: 120, height: 95)
                },
                actions: {
                    Button("카카오톡으로 초대하기") {}
                        .buttonStyle(.appPrimary(size: .large))
                    Button("나중에 하기") {}
                        .buttonStyle(.appTextButton(role: .secondary))
                }
            ),
            named: "AppCompletionLayout-noContent",
            size: CGSize(width: 390, height: 700),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("완료 화면 틀 - 제목 위 한 줄", arguments: conditions)
    func completionLayoutWithEyebrow(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            AppCompletionLayout(
                eyebrow: "여행가는구름 님이 초대했어요",
                title: "강릉 바다 보러 가자",
                onClose: {},
                illustration: {
                    AppIllustrationPlaceholder()
                        .frame(width: 144, height: 120)
                },
                content: {
                    AppSummaryCard {
                        AppKeyValueRow(title: "지역", value: "강원 강릉")
                    }
                },
                actions: {
                    Button("참여하기") {}
                        .buttonStyle(.appPrimary(size: .large))
                }
            ),
            named: "AppCompletionLayout-eyebrow",
            size: CGSize(width: 390, height: 700),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }

    @Test("정보 띠", arguments: conditions)
    func inlineNotice(condition: (name: String, scheme: ColorScheme, size: DynamicTypeSize)) {
        let failure = Snapshot.compare(
            AppInlineNotice(text: "확정된 일정이에요. 수정하려면 확정을 취소해주세요")
                .padding()
                .appScreenBackground(),
            named: "AppInlineNotice",
            size: CGSize(width: 360, height: 120),
            colorScheme: condition.scheme,
            dynamicTypeSize: condition.size
        )

        #expect(failure == nil, "\(failure ?? "")")
    }
}
