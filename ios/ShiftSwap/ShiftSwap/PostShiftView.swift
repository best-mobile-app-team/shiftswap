
import SwiftUI

struct PostShiftView: View {

    var onPosted: () -> Void = {}

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    @State private var day = Date()

    @State private var start =
        Date().addingTimeInterval(3600)

    @State private var end =
        Date().addingTimeInterval(9 * 3600)

    @State private var role = ""
    @State private var note = ""
    @State private var isPosting = false

    @FocusState private var focusedField: Field?

    private let calendar = Calendar.current

    private enum Field: Hashable {
        case role
        case note
    }

    // MARK: - Date Calculations

    private var startDate: Date {
        combine(day, start)
    }

    private var endDate: Date {

        let sameDay = combine(day, end)

        if sameDay < startDate {

            return calendar.date(
                byAdding: .day,
                value: 1,
                to: sameDay
            ) ?? sameDay
        }

        return sameDay
    }

    private var isOvernight: Bool {

        !calendar.isDate(
            startDate,
            inSameDayAs: endDate
        )
    }

    private var isUrgent: Bool {

        let remaining = startDate.timeIntervalSinceNow

        return remaining > 0 &&
               remaining <= 24 * 3600
    }

    private var durationMinutes: Int {

        max(
            0,
            Int(
                endDate.timeIntervalSince(startDate) / 60
            )
        )
    }

    private var lengthText: String {

        let hours = durationMinutes / 60
        let minutes = durationMinutes % 60

        if hours == 0 {
            return "\(minutes) min"
        }

        if minutes == 0 {
            return "\(hours) \(hours == 1 ? "hr" : "hrs")"
        }

        return "\(hours) hr \(minutes) min"
    }

    private var cleanRole: String {

        role.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    // MARK: - Validation

    private var validationMessage: String? {

        if startDate <= Date() {

            return "Please select a start time in the future."
        }

        if endDate <= startDate {

            return "Start and end times cannot be identical."
        }

        if cleanRole.isEmpty {

            return "Please enter the role needed for this shift."
        }

        return nil
    }

    private var canPost: Bool {

        validationMessage == nil &&
        !isPosting &&
        session.user != nil
    }

    // MARK: - Main View

    var body: some View {

        NavigationStack {

            ScrollView(.vertical, showsIndicators: true) {

                VStack(alignment: .leading, spacing: 22) {

                    header

                    introductionCard

                    scheduleSection

                    if isUrgent {
                        urgentCard
                    }

                    detailsSection

                    previewSection

                    if let message = validationMessage {

                        validationCard(message)
                    }

                    submitButton

                    footer
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .scrollDisabled(false)
            .scrollBounceBehavior(
                .always,
                axes: .vertical
            )
            .scrollDismissesKeyboard(.interactively)
            .background(
                AppTheme.background.ignoresSafeArea()
            )
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {

                if role.isEmpty {

                    role = session.user?.role ?? ""
                }

                if startDate <= Date() {

                    resetSchedule()
                }
            }
        }
    }

    // MARK: - Header

    private var header: some View {

        HStack(alignment: .center) {

            VStack(alignment: .leading, spacing: 6) {

                Text("Post a shift.")
                    .font(
                        .system(size: 36, design: .serif)
                    )
                    .tracking(-1.5)
                    .foregroundStyle(AppTheme.burgundy)

                Text("Life happens. Let your team help.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
            }

            Spacer()

            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 48, height: 48)
                .background(
                    AppTheme.cream,
                    in: Circle()
                )
        }
    }

    // MARK: - Introduction

    private var introductionCard: some View {

        VStack(alignment: .leading, spacing: 10) {

            Text("COVERAGE REQUEST")
                .font(.caption2.weight(.medium))
                .tracking(1.5)
                .foregroundStyle(AppTheme.cream)

            Text("Need someone to cover?")
                .font(.system(.title2, design: .serif))
                .foregroundStyle(.white)

            Text(
                "Post your shift and let available coworkers pick it up."
            )
            .font(.subheadline)
            .foregroundStyle(AppTheme.cream)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppTheme.burgundy,
            in: RoundedRectangle(cornerRadius: 20)
        )
    }

    // MARK: - Schedule Section

    private var scheduleSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionHeading(
                number: "01",
                title: "When is your shift?"
            )

            VStack(spacing: 16) {

                DatePicker(
                    selection: $day,
                    in: calendar.startOfDay(for: Date())...,
                    displayedComponents: .date
                ) {

                    Label(
                        "Date",
                        systemImage: "calendar"
                    )
                }
                .datePickerStyle(.compact)

                fieldDivider

                DatePicker(
                    selection: $start,
                    displayedComponents: .hourAndMinute
                ) {

                    Label(
                        "Starts",
                        systemImage: "clock"
                    )
                }
                .datePickerStyle(.compact)

                fieldDivider

                DatePicker(
                    selection: $end,
                    displayedComponents: .hourAndMinute
                ) {

                    Label(
                        "Ends",
                        systemImage: "clock"
                    )
                }
                .datePickerStyle(.compact)

                fieldDivider

                HStack {

                    Text("Total duration")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondary)

                    Spacer()

                    Text(lengthText)
                        .font(.headline)
                        .foregroundStyle(AppTheme.burgundy)
                }

                if isOvernight {

                    overnightNotice
                }
            }
            .font(.subheadline)
            .foregroundStyle(AppTheme.burgundy)
            .tint(AppTheme.burgundy)
            .padding(16)
            .background(cardBackground)
            .disabled(isPosting)
        }
    }

    private var overnightNotice: some View {

        HStack(alignment: .top, spacing: 8) {

            Image(systemName: "moon.stars")
                .font(.subheadline)

            VStack(alignment: .leading, spacing: 4) {

                Text("Overnight shift")
                    .font(.caption.weight(.semibold))

                Text(
                    "Your shift ends on " +
                    endDate.formatted(
                        .dateTime.month(.abbreviated).day()
                    ) + "."
                )
                .font(.caption)
            }

            Spacer(minLength: 0)
        }
        .foregroundStyle(AppTheme.burgundy)
        .padding(12)
        .background(
            AppTheme.cream,
            in: RoundedRectangle(cornerRadius: 10)
        )
    }

    // MARK: - Urgent Coverage

    private var urgentCard: some View {

        HStack(alignment: .top, spacing: 12) {

            Image(systemName: "clock.badge.exclamationmark")
                .font(.system(size: 24, weight: .light))

            VStack(alignment: .leading, spacing: 5) {

                Text("Urgent coverage")
                    .font(.subheadline.weight(.semibold))

                Text(
                    "This shift starts within 24 hours and will be marked as urgent in the feed."
                )
                .font(.caption)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )
            }

            Spacer(minLength: 0)
        }
        .foregroundStyle(AppTheme.burgundy)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppTheme.dustyRose,
            in: RoundedRectangle(cornerRadius: 14)
        )
    }

    // MARK: - Shift Details

    private var detailsSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionHeading(
                number: "02",
                title: "Shift details"
            )

            VStack(alignment: .leading, spacing: 10) {

                fieldLabel("Role needed")

                HStack(spacing: 10) {

                    Image(systemName: "person.text.rectangle")
                        .foregroundStyle(AppTheme.secondary)

                    TextField(
                        "e.g. Server, Barista, Host",
                        text: $role
                    )
                    .textInputAutocapitalization(.words)
                    .focused(
                        $focusedField,
                        equals: .role
                    )
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .note
                    }
                }
                .padding(14)
                .background(cardBackground)
            }

            VStack(alignment: .leading, spacing: 10) {

                HStack {

                    fieldLabel("Note")

                    Spacer()

                    Text("Optional")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)
                }

                TextField(
                    "Anything your coworkers should know...",
                    text: $note,
                    axis: .vertical
                )
                .lineLimit(3...6)
                .focused(
                    $focusedField,
                    equals: .note
                )
                .padding(14)
                .background(cardBackground)

                Text(
                    "You only need to share what you're comfortable sharing."
                )
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
            }
        }
        .foregroundStyle(AppTheme.burgundy)
        .disabled(isPosting)
    }

    // MARK: - Shift Preview

    private var previewSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionHeading(
                number: "03",
                title: "Review your shift"
            )

            VStack(alignment: .leading, spacing: 14) {

                HStack(alignment: .center, spacing: 14) {

                    dateTile

                    VStack(alignment: .leading, spacing: 6) {

                        Text(
                            cleanRole.isEmpty
                            ? "Your shift"
                            : cleanRole
                        )
                        .font(
                            .system(.headline, design: .serif)
                        )
                        .foregroundStyle(AppTheme.burgundy)

                        Text(
                            startDate.formatted(
                                date: .omitted,
                                time: .shortened
                            )
                            + " – " +
                            endDate.formatted(
                                date: .omitted,
                                time: .shortened
                            )
                        )
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondary)

                        HStack(spacing: 6) {

                            Text(lengthText)

                            if isOvernight {

                                Text("· Overnight")
                            }

                            if isUrgent {

                                Text("· Urgent")
                            }
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.burgundy)
                    }

                    Spacer(minLength: 0)
                }

                if !note.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty {

                    fieldDivider

                    Text(note)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )
                }

                fieldDivider

                HStack(spacing: 6) {

                    Image(systemName: "person.2")

                    Text("Visible to your workplace")

                    Spacer()
                }
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
            }
            .padding(16)
            .background(
                AppTheme.cream,
                in: RoundedRectangle(cornerRadius: 18)
            )
        }
    }

    private var dateTile: some View {

        VStack(spacing: 3) {

            Text(
                startDate.formatted(
                    .dateTime.month(.abbreviated)
                )
                .uppercased()
            )
            .font(.caption2.weight(.medium))
            .tracking(1)

            Text(
                startDate.formatted(
                    .dateTime.day()
                )
            )
            .font(
                .system(size: 30, design: .serif)
            )
        }
        .foregroundStyle(AppTheme.burgundy)
        .frame(width: 64, height: 72)
        .background(
            Color.white,
            in: RoundedRectangle(cornerRadius: 12)
        )
    }

    // MARK: - Validation Notice

    private func validationCard(
        _ message: String
    ) -> some View {

        HStack(alignment: .top, spacing: 8) {

            Image(systemName: "info.circle")

            Text(message)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )

            Spacer(minLength: 0)
        }
        .font(.caption)
        .foregroundStyle(AppTheme.burgundy)
        .padding(12)
        .background(
            AppTheme.dustyRose.opacity(0.6),
            in: RoundedRectangle(cornerRadius: 10)
        )
    }

    // MARK: - Submit Button

    private var submitButton: some View {

        Button {

            post()

        } label: {

            HStack(spacing: 10) {

                if isPosting {

                    ProgressView()
                        .tint(AppTheme.cream)

                    Text("Posting...")

                } else {

                    Text("Post shift")

                    Image(systemName: "arrow.right")
                        .font(.subheadline)
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.cream)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                AppTheme.burgundy.opacity(
                    canPost ? 1 : 0.45
                ),
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
        .buttonStyle(.plain)
        .disabled(!canPost)
    }

    // MARK: - Firebase Posting

    private func post() {

        guard canPost,
              let user = session.user else {
            return
        }

        focusedField = nil

        isPosting = true

        shiftStore.post(
            role: cleanRole,
            start: startDate,
            end: endDate,
            note: note.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            by: user
        ) { success in

            DispatchQueue.main.async {

                isPosting = false

                if success {

                    note = ""

                    role = session.user?.role ?? ""

                    resetSchedule()

                    onPosted()
                }
            }
        }
    }

    // MARK: - Date Helpers

    private func combine(
        _ day: Date,
        _ time: Date
    ) -> Date {

        var components = calendar.dateComponents(
            [.year, .month, .day],
            from: day
        )

        let timeParts = calendar.dateComponents(
            [.hour, .minute],
            from: time
        )

        components.hour = timeParts.hour
        components.minute = timeParts.minute
        components.second = 0

        return calendar.date(from: components) ?? day
    }

    private func resetSchedule() {

        let nextStart = Date().addingTimeInterval(3600)

        day = nextStart
        start = nextStart
        end = nextStart.addingTimeInterval(8 * 3600)
    }

    // MARK: - Shared Styling

    private func sectionHeading(
        number: String,
        title: String
    ) -> some View {

        HStack(spacing: 8) {

            Text(number)
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.secondary)

            Text("—")
                .foregroundStyle(AppTheme.secondary)

            Text(title)
                .font(
                    .system(.title3, design: .serif)
                )
                .foregroundStyle(AppTheme.burgundy)
        }
    }

    private func fieldLabel(
        _ title: String
    ) -> some View {

        Text(title)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.burgundy)
    }

    private var fieldDivider: some View {

        Rectangle()
            .fill(AppTheme.burgundy.opacity(0.08))
            .frame(height: 1)
    }

    private var cardBackground: some View {

        RoundedRectangle(cornerRadius: 14)
            .fill(Color.white)
            .overlay {

                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.08),
                        lineWidth: 1
                    )
            }
    }

    private var footer: some View {

        Text("Make time for what matters.")
            .font(
                .system(.caption, design: .serif)
                .italic()
            )
            .foregroundStyle(AppTheme.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
    }
}
