//
//  TripScheduleList.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 일정 탭 내용. 날짜 탭, 그날 장소 목록, "+ 여행지 추가" 버튼, 안내 문구(디자인 최종 5.1·5.2·5.7).
///
/// 고른 날이 비었으면 목록 대신 "아직 일정이 없어요" 안내를 그린다(5.2). 모든 날이 비었을 때의 확정 안내
/// ("일정을 1곳 이상 넣으면…")는 상세가 확정 버튼 위에 둔다. 여기서는 빈 날·순서 안내만 그린다.
///
/// 탭을 오가도 고른 날짜가 남도록 선택은 `TripDetailView` 가 들고 바인딩으로 넘긴다.
/// 일정이 비어 날이 하나도 없으면 선택은 `nil` 이다.
struct TripScheduleList: View {
    let days: [TripScheduleDay]
    @Binding var selectedDayID: TripScheduleDay.ID?
    /// 확정된 일정이거나 계획자가 아니면 `false`. 손잡이, "+ 여행지 추가", 안내 문구를 숨긴다.
    var isEditable = true
    /// "+ 여행지 추가"를 눌렀을 때. 지금 고른 날을 넘긴다.
    var onAddPlace: (TripScheduleDay) -> Void = { _ in }

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppUnderlineTabs(
                tabs: days.map { day in
                    AppUnderlineTab(value: Optional(day.id), title: title(for: day))
                },
                selection: $selectedDayID,
                style: .inline
            )

            let places = selectedDay?.places ?? []
            if places.isEmpty, isEditable {
                emptyDay
                    .padding(.top, Layout.emptyTopPadding)
            } else {
                VStack(alignment: .leading, spacing: Layout.rowSpacing) {
                    ForEach(Array(places.enumerated()), id: \.element.id) { index, place in
                        TripScheduleRow(
                            number: index + 1,
                            place: place,
                            showsConnector: index < places.count - 1,
                            showsHandle: isEditable
                        )
                    }
                }
                .padding(.top, Layout.listTopPadding)
            }

            if isEditable {
                Button(String(localized: "+ 여행지 추가", bundle: .module)) {
                    if let selectedDay {
                        onAddPlace(selectedDay)
                    }
                }
                .buttonStyle(.appSecondary(size: .large))
                .padding(.top, Layout.addButtonTopPadding)

                if !TripScheduleHint.isScheduleEmpty(days) {
                    Text(TripScheduleHint.text(for: days))
                        .appText(\.caption, color: \.textSecondary)
                        .padding(.top, Layout.hintTopPadding)
                }
            }
        }
    }

    /// 고른 날이 비었을 때(5.2).
    private var emptyDay: some View {
        VStack(spacing: theme.metrics.spacing.sm) {
            Text(String(localized: "아직 일정이 없어요", bundle: .module))
                .appText(\.titleSmall, color: \.textPrimary)
            Text(String(localized: "후보에서 가고 싶은 곳을 골라\n날짜별로 넣어보세요", bundle: .module))
                .appText(\.bodySmall, color: \.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Layout.emptyVerticalPadding)
        .accessibilityElement(children: .combine)
    }

    private var selectedDay: TripScheduleDay? {
        days.first { $0.id == selectedDayID }
    }

    /// 선택된 탭만 날짜를 붙인다. "첫째 날 12.27".
    private func title(for day: TripScheduleDay) -> String {
        guard day.id == selectedDayID else { return day.title }
        return String(localized: "\(day.title) \(day.dateText)", bundle: .module)
    }

    private enum Layout {
        static let listTopPadding: CGFloat = 20
        static let rowSpacing: CGFloat = 0
        static let addButtonTopPadding: CGFloat = 20
        static let hintTopPadding: CGFloat = 12
        /// 시안 5.2: 날짜 탭과 빈 안내 사이.
        static let emptyTopPadding: CGFloat = 24
        static let emptyVerticalPadding: CGFloat = 16
    }
}
