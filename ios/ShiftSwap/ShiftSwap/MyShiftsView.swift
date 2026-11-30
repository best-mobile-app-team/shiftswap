
import SwiftUI

struct MyShiftsView: View {

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    @State private var showClaimed = false
    @State private var selectedMode: DisplayMode = .upcoming
    @State private var selectedDate = Date()
    @State private var displayedMonth = Date()

    private let calendar = Calendar.current

    // MARK: - Display Mode

    private enum DisplayMode: String, CaseIterable {
        case upcoming = "Upcoming"
        case calendar = "Calendar"
        case history = "History"
    }

    // MARK: - Shift Data

    private var shifts: [Shift] {

        guard let uid = session.user?.id else {
            return []
        }

        return showClaimed
            ? shiftStore.claimed(by: uid)
            : shiftStore.posted(by: uid)
    }

    private var upcomingShifts: [Shift] {

        shifts
            .filter { !$0.isPast }
            .sorted {
                $0.startTime < $1.startTime
            }
    }

    private var pastShifts: [Shift] {

        shifts
            .filter { $0.isPast }
            .sorted {
                $0.startTime > $1.startTime
            }
    }

    private var pendingShifts: [Shift] {

        upcomingShifts.filter {
            $0.status == .claimed
        }
    }

    private var selectedDayShifts: [Shift] {

        shifts
            .filter {
                calendar.isDate(
                    $0.startTime,
                    inSameDayAs: selectedDate
                )
            }
            .sorted {
                $0.startTime < $1.startTime
            }
    }

    private var visibleShifts: [Shift] {

        switch selectedMode {

        case .upcoming:
            return upcomingShifts

        case .calendar:
            return selectedDayShifts

        case .history:
            return pastShifts
        }
    }

    // MARK: - Main View

    var body: some View {

        NavigationStack {

            ScrollView(.vertical, showsIndicators: true) {

                VStack(alignment: .leading, spacing: 20) {

                    header

                    overviewCard

                    sourcePicker

                    modeSelector

                    if selectedMode == .calendar {
                        calendarCard
                    }

                    resultsHeader

                    shiftResults

                    footer
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .scrollDisabled(false)
            .scrollBounceBehavior(.always, axes: .vertical)
            .background(
                AppTheme.background.ignoresSafeArea()
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in

                ShiftDetailView(shiftId: id)
                    .toolbar(.visible, for: .navigationBar)
            }
        }
    }

    // MARK: - Header

    private var header: some View {

        HStack(alignment: .center) {

            VStack(alignment: .leading, spacing: 6) {

                Text("My shifts.")
                    .font(.system(size: 36, design: .serif))
                    .tracking(-1.5)
                    .foregroundStyle(AppTheme.burgundy)

                Text("Your time, all in one place.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
            }

            Spacer()

            Image(systemName: "calendar")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 48, height: 48)
                .background(
                    AppTheme.cream,
                    in: Circle()
                )
        }
    }

    // MARK: - Overview

    private var overviewCard: some View {

        VStack(alignment: .leading, spacing: 16) {

            Text(
                showClaimed
                ? "YOUR CLAIMED SHIFTS"
                : "YOUR POSTED SHIFTS"
            )
            .font(.caption2.weight(.medium))
            .tracking(1.5)
            .foregroundStyle(AppTheme.cream)

            HStack(spacing: 12) {

                Button {
                    selectedMode = .upcoming
                } label: {
                    statistic(
                        upcomingShifts.count,
                        title: "Upcoming"
                    )
                }

                statisticDivider

                statistic(
                    pendingShifts.count,
                    title: "Pending"
                )

                statisticDivider

                Button {
                    selectedMode = .history
                } label: {
                    statistic(
                        pastShifts.count,
                        title: "Past"
                    )
                }
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppTheme.burgundy,
            in: RoundedRectangle(cornerRadius: 22)
        )
    }

    private func statistic(
        _ count: Int,
        title: String
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            Text(String(format: "%02d", count))
                .font(.system(size: 32, design: .serif))
                .foregroundStyle(.white)

            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.cream)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var statisticDivider: some View {

        Rectangle()
            .fill(AppTheme.cream.opacity(0.25))
            .frame(width: 1, height: 42)
    }

    // MARK: - Posted / Claimed

    private var sourcePicker: some View {

        Picker("Shift type", selection: $showClaimed) {

            Text("Posted")
                .tag(false)

            Text("Claimed")
                .tag(true)
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Mode Selector

    private var modeSelector: some View {

        HStack(spacing: 8) {

            ForEach(DisplayMode.allCases, id: \.self) { mode in

                Button {

                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedMode = mode
                    }

                } label: {

                    Text(mode.rawValue)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(
                            selectedMode == mode
                            ? AppTheme.cream
                            : AppTheme.burgundy
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            selectedMode == mode
                            ? AppTheme.burgundy
                            : AppTheme.cream,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Calendar Data

    private var monthStart: Date {

        calendar.dateInterval(
            of: .month,
            for: displayedMonth
        )?.start ?? displayedMonth
    }

    private var daysInMonth: Int {

        calendar.range(
            of: .day,
            in: .month,
            for: displayedMonth
        )?.count ?? 30
    }

    private var leadingBlankDays: Int {

        let weekday = calendar.component(
            .weekday,
            from: monthStart
        )

        return (
            weekday - calendar.firstWeekday + 7
        ) % 7
    }

    private var weekdayLabels: [String] {

        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let offset = calendar.firstWeekday - 1

        return Array(symbols.dropFirst(offset)) +
            Array(symbols.prefix(offset))
    }

    private var calendarColumns: [GridItem] {

        Array(
            repeating: GridItem(
                .flexible(),
                spacing: 4
            ),
            count: 7
        )
    }

    // MARK: - Calendar Card

    private var calendarCard: some View {

        VStack(spacing: 16) {

            calendarHeader

            LazyVGrid(
                columns: calendarColumns,
                spacing: 8
            ) {

                ForEach(
                    Array(weekdayLabels.enumerated()),
                    id: \.offset
                ) { item in

                    Text(item.element)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondary)
                        .frame(maxWidth: .infinity)
                }

                ForEach(
                    0..<leadingBlankDays,
                    id: \.self
                ) { _ in

                    Color.clear
                        .frame(height: 40)
                }

                ForEach(
                    1...daysInMonth,
                    id: \.self
                ) { day in

                    calendarDay(day)
                }
            }

            HStack(spacing: 6) {

                Circle()
                    .fill(AppTheme.burgundy)
                    .frame(width: 6, height: 6)

                Text("Scheduled shift")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondary)

                Spacer()

                Button("Today") {

                    displayedMonth = Date()
                    selectedDate = Date()
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.burgundy)
            }
        }
        .padding(16)
        .background(
            Color.white,
            in: RoundedRectangle(cornerRadius: 18)
        )
        .overlay {

            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(
                    AppTheme.burgundy.opacity(0.08),
                    lineWidth: 1
                )
        }
    }

    // MARK: - Calendar Header

    private var calendarHeader: some View {

        HStack {

            Button {

                changeMonth(by: -1)

            } label: {

                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.medium))
                    .frame(width: 36, height: 36)
            }

            Spacer()

            Text(
                displayedMonth.formatted(
                    .dateTime.month(.wide).year()
                )
            )
            .font(.system(.headline, design: .serif))

            Spacer()

            Button {

                changeMonth(by: 1)

            } label: {

                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.medium))
                    .frame(width: 36, height: 36)
            }
        }
        .foregroundStyle(AppTheme.burgundy)
        .buttonStyle(.plain)
    }

    // MARK: - Calendar Day

    private func calendarDay(_ day: Int) -> some View {

        let date = calendar.date(
            byAdding: .day,
            value: day - 1,
            to: monthStart
        ) ?? monthStart

        let isSelected = calendar.isDate(
            date,
            inSameDayAs: selectedDate
        )

        let isToday = calendar.isDateInToday(date)

        let hasShift = shifts.contains { shift in

            calendar.isDate(
                shift.startTime,
                inSameDayAs: date
            )
        }

        return Button {

            selectedDate = date

        } label: {

            VStack(spacing: 3) {

                Text("\(day)")
                    .font(.subheadline)
                    .fontWeight(
                        isToday ? .semibold : .regular
                    )

                Circle()
                    .fill(
                        hasShift
                        ? (
                            isSelected
                            ? AppTheme.cream
                            : AppTheme.burgundy
                        )
                        : Color.clear
                    )
                    .frame(width: 4, height: 4)
            }
            .foregroundStyle(
                isSelected
                ? AppTheme.cream
                : AppTheme.burgundy
            )
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(
                isSelected
                ? AppTheme.burgundy
                : (
                    isToday
                    ? AppTheme.cream
                    : Color.clear
                ),
                in: RoundedRectangle(cornerRadius: 10)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            date.formatted(
                .dateTime.month(.wide).day().year()
            )
        )
        .accessibilityValue(
            hasShift ? "Has scheduled shifts" : "No shifts"
        )
        .accessibilityAddTraits(
            isSelected ? .isSelected : []
        )
    }

    private func changeMonth(by amount: Int) {

        if let newMonth = calendar.date(
            byAdding: .month,
            value: amount,
            to: monthStart
        ) {

            displayedMonth = newMonth
            selectedDate = newMonth
        }
    }

    // MARK: - Results Header

    private var resultsTitle: String {

        switch selectedMode {

        case .upcoming:
            return "Coming up"

        case .calendar:
            return selectedDate.formatted(
                .dateTime.month(.wide).day()
            )

        case .history:
            return "Past shifts"
        }
    }

    private var resultsHeader: some View {

        HStack {

            Text(resultsTitle)
                .font(.system(.title2, design: .serif))
                .foregroundStyle(AppTheme.burgundy)

            Spacer()

            Text(
                "\(visibleShifts.count) " +
                (visibleShifts.count == 1 ? "shift" : "shifts")
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
    }

    // MARK: - Shift Results

    @ViewBuilder
    private var shiftResults: some View {

        if visibleShifts.isEmpty {

            emptyState

        } else {

            LazyVStack(spacing: 12) {

                ForEach(visibleShifts) { shift in

                    shiftCard(shift)
                }
            }
        }
    }

    private func shiftCard(_ shift: Shift) -> some View {

        NavigationLink(value: shift.id) {

            HStack(spacing: 8) {

                ShiftRow(shift: shift)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondary)
            }
            .padding(14)
            .background(
                Color.white,
                in: RoundedRectangle(cornerRadius: 16)
            )
            .overlay {

                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.08),
                        lineWidth: 1
                    )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyTitle: String {

        switch selectedMode {

        case .upcoming:
            return "No upcoming shifts"

        case .calendar:
            return "Nothing scheduled"

        case .history:
            return "No past shifts yet"
        }
    }

    private var emptyDescription: String {

        switch selectedMode {

        case .upcoming:

            return showClaimed
                ? "Shifts you claim from the feed will appear here."
                : "Shifts you post for coverage will appear here."

        case .calendar:

            return "You don't have any shifts in this category on the selected date."

        case .history:

            return "Your past shifts will appear here once their scheduled time has passed."
        }
    }

    private var emptyState: some View {

        VStack(spacing: 12) {

            Image(
                systemName: selectedMode == .history
                ? "clock.arrow.circlepath"
                : "calendar"
            )
            .font(.system(size: 26, weight: .light))
            .foregroundStyle(AppTheme.burgundy)
            .frame(width: 58, height: 58)
            .background(
                AppTheme.cream,
                in: Circle()
            )

            Text(emptyTitle)
                .font(.system(.title2, design: .serif))
                .foregroundStyle(AppTheme.burgundy)

            Text(emptyDescription)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(
            Color.white,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    // MARK: - Footer

    private var footer: some View {

        Text("A little flexibility goes a long way.")
            .font(
                .system(.caption, design: .serif)
                .italic()
            )
            .foregroundStyle(AppTheme.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
    }
}
