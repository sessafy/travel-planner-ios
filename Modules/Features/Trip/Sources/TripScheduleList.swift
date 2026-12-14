//
//  TripScheduleList.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 일정 탭 내용. 날짜 탭, 그날 장소 목록, "+ 여행지 추가" 버튼, 안내 문구.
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

            if isEditable {
                Button(String(localized: "+ 여행지 추가", bundle: .module)) {
                    if let selectedDay {
                        onAddPlace(selectedDay)
                    }
                }
                .buttonStyle(.appSecondary(size: .large))
                .padding(.top, Layout.addButtonTopPadding)

                Text(TripScheduleHint.text(for: days))
                    .appText(\.caption, color: \.textSecondary)
                    .padding(.top, Layout.hintTopPadding)
            }
        }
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
    }
}
