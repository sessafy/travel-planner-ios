//
//  TripCard.swift
//  Home
//

import DesignSystem
import Domain
import SwiftUI

/// "내 여행" 카드(시안 06_2.2). 테두리 상자 안에 상태 태그와 일러스트, 아래에 제목과 요약.
///
/// 태그는 상태와 인원을 함께 보인다("의견 받는 중 · 3/4명"). 끝난 여행은 인원 없이 "끝난 여행"이다.
/// 일러스트는 시안처럼 선글라스·물음표 캐릭터를 섞는다. 어느 쪽인지는 여행 id 로 정해 목록이 바뀌어도 카드마다 그대로다.
struct TripCard: View {
    let trip: HomeTrip
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    AppIllustrationImage(Self.illustration(for: trip.id))
                        .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
                        .padding(.top, Layout.illustrationTopPadding)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    AppTag(text: statusText, style: tagStyle)
                        .padding(Layout.tagInset)
                }
                .frame(height: Layout.boxHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
                        .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
                )

                Text(trip.title)
                    .appText(\.header, color: \.textPrimary)
                    .lineLimit(1)
                    .padding(.top, Layout.titleTopPadding)
                Text(trip.summary)
                    .appText(\.bodySmall, color: \.textSecondary)
                    .lineLimit(1)
                    .padding(.top, Layout.summaryTopPadding)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 여행 id 가 짝수면 선글라스, 홀수면 물음표 캐릭터.
    static func illustration(for id: TripID) -> AppIllustration {
        id.rawValue.isMultiple(of: 2) ? .sunglasses : .curious
    }

    private var statusText: String {
        switch trip.status {
        case .collecting:
            String(localized: "의견 받는 중 · \(trip.memberCount)/\(trip.maxMemberCount)명", bundle: .module)
        case .confirmed:
            String(localized: "확정 · \(trip.memberCount)/\(trip.maxMemberCount)명", bundle: .module)
        case .ended:
            String(localized: "끝난 여행", bundle: .module)
        }
    }

    private var tagStyle: AppTag.Style {
        switch trip.status {
        case .collecting: .filled
        case .confirmed: .outlined
        case .ended: .muted
        }
    }

    private enum Layout {
        static let boxHeight: CGFloat = 120
        static let tagInset: CGFloat = 8
        static let illustrationWidth: CGFloat = 80
        static let illustrationHeight: CGFloat = 68
        static let illustrationTopPadding: CGFloat = 37
        static let titleTopPadding: CGFloat = 10
        static let summaryTopPadding: CGFloat = 2
    }
}
