//
//  TripDateFields.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 여행 시작일·종료일 칸과 기간 안내. 칸을 누르면 화면 안 시트로 달력(`DatePicker(.graphical)`)을 띄운다.
///
/// 만들기와 수정이 함께 쓴다. 고를 수 있는 범위는 `TripDateBounds` 다(시작일은 오늘 이후, 종료일은 시작일+98일까지).
/// 칸 아래 안내는 화면마다 다르다(`Hint`, Figma「디자인 최종」07_2.3·26_6.2).
/// 시안이 없어 시스템 달력을 쓴다(계획 D9). 시안이 나오면 칸을 누를 때의 동작만 바꾼다.
struct TripDateFields: View {
    let startDate: LocalDate
    let endDate: LocalDate
    let today: LocalDate
    let calendar: Calendar
    let onChangeStart: (LocalDate) -> Void
    let onChangeEnd: (LocalDate) -> Void
    var hint: Hint = .create

    @State private var editing: Field?

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            Text(String(localized: "날짜", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
            HStack(spacing: Layout.fieldGap) {
                AppUnderlineSelectField(
                    value: TripDateText.monthDayWeekday(startDate, calendar: calendar),
                    leadingIcon: .calendar
                ) { editing = .start }
                AppUnderlineSelectField(
                    value: TripDateText.monthDayWeekday(endDate, calendar: calendar),
                    leadingIcon: .calendar
                ) { editing = .end }
            }
            Text(hintText)
                .appText(\.caption, color: \.textSecondary)
                .padding(.top, Layout.hintSpacing)
        }
        .sheet(item: $editing) { field in
            picker(for: field)
                .presentationDetents([.medium, .large])
        }
    }

    private var hintText: String {
        switch hint {
        case .create:
            let duration = TripDateText.duration(from: startDate, to: endDate, calendar: calendar)
            let nights = TripDateBounds.maximumNights
            return String(
                localized: "\(duration) · 오늘부터 최대 \(nights)박 \(nights + 1)일까지 고를 수 있어요",
                bundle: .module
            )
        case .edit:
            return String(localized: "기간을 줄이면 빠지는 날의 일정이 함께 지워져요", bundle: .module)
        }
    }

    /// 칸 아래 안내.
    enum Hint {
        /// 만들기: 지금 기간과 고를 수 있는 범위.
        case create
        /// 수정: 기간을 줄일 때 지워지는 일정.
        case edit
    }

    @ViewBuilder
    private func picker(for field: Field) -> some View {
        switch field {
        case .start:
            DatePicker(
                String(localized: "시작일", bundle: .module),
                selection: binding(startDate, onChange: onChangeStart),
                in: TripDateBounds.startRange(today: today).lowerBound.date(in: calendar)...,
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .padding()
        case .end:
            let range = TripDateBounds.endRange(start: startDate, calendar: calendar)
            DatePicker(
                String(localized: "종료일", bundle: .module),
                selection: binding(endDate, onChange: onChangeEnd),
                in: range.lowerBound.date(in: calendar) ... range.upperBound.date(in: calendar),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .padding()
        }
    }

    /// 달력은 `Date` 를 다루므로 같은 캘린더로 `LocalDate` 와 오간다. 고르면 시트를 닫는다.
    private func binding(_ value: LocalDate, onChange: @escaping (LocalDate) -> Void) -> Binding<Date> {
        Binding {
            value.date(in: calendar)
        } set: { date in
            onChange(LocalDate(date: date, in: calendar))
            editing = nil
        }
    }

    private enum Field: Identifiable {
        case start
        case end

        var id: Self {
            self
        }
    }

    private enum Layout {
        static let labelSpacing: CGFloat = 8
        static let fieldGap: CGFloat = 16
        static let hintSpacing: CGFloat = 4
    }
}
