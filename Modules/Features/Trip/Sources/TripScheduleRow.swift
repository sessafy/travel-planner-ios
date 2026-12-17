//
//  TripScheduleRow.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 일정 탭의 장소 한 줄. 번호 원과 점선 연결선, 장소명·주소, 손잡이 아이콘.
///
/// 순서 바꾸기는 `TripScheduleReorderList` 가 이 행을 셀에 넣고 셀 accessory 손잡이로 한다. 그때는 `showsHandle` 을 끈다.
/// 여기 손잡이는 모양만 그린다(동작 없음).
struct TripScheduleRow: View {
    let number: Int
    let place: TripSchedulePlace
    let showsConnector: Bool
    /// 확정된 일정에서는 순서를 바꿀 수 없어 손잡이를 숨긴다.
    var showsHandle = true

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: Layout.columnSpacing) {
            VStack(spacing: Layout.connectorSpacing) {
                Text(number, format: .number)
                    .appText(\.microStrong, color: \.onAccent)
                    .frame(width: Layout.circleDiameter, height: Layout.circleDiameter)
                    // 디자인 최종(16_5.1)의 번호 원은 기본 버튼과 같은 Lilac 300 이다.
                    .background(theme.colors.accent, in: Circle())
                if showsConnector {
                    Line()
                        .stroke(
                            theme.colors.accentLine,
                            style: StrokeStyle(lineWidth: Layout.connectorWidth, dash: Layout.dash)
                        )
                        .frame(width: Layout.connectorWidth, height: Layout.connectorHeight)
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Layout.addressSpacing) {
                Text(place.name)
                    .appText(\.label, color: \.textPrimary)
                if let address = place.address {
                    Text(address)
                        .appText(\.caption, color: \.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if showsHandle {
                Image(.dragHandle)
                    .appIcon(\.sm)
                    .foregroundStyle(theme.colors.textTertiary)
                    .padding(.top, Layout.handleTopPadding)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            return path
        }
    }

    private enum Layout {
        static let columnSpacing: CGFloat = 12
        static let circleDiameter: CGFloat = 24
        static let connectorSpacing: CGFloat = 4
        static let connectorHeight: CGFloat = 29
        static let connectorWidth: CGFloat = 1
        static let dashLength: CGFloat = 3
        static let dash = [dashLength, dashLength]
        static let addressSpacing: CGFloat = 2
        static let handleTopPadding: CGFloat = 4
    }
}
