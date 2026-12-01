import SwiftUI
struct FeedView: View {
    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore
    @State private var searchText = ""
    @State private var selectedRole = "All"
    @State private var selectedDate = "Any date"
    @State private var urgentOnly = false
    @State private var latestFirst = false
    @State private var showFilters = false
    private let dates: [String] = [
        "Any date",
        "Today",
        "Tomorrow",
        "Next 7 days"
    ]
    // MARK: - User Information
    private var firstName: String {
        guard let name = session.user?.displayName else {
            return "there"
        }
        let parts = name.split(separator: " ")
        if let first = parts.first {
            return String(first)
        }
        return "there"
    }
    // MARK: - Shift Data
    private var availableShifts: [Shift] {
        return shiftStore.openShifts
    }
    private var urgentCount: Int {
        availableShifts.filter { shift in
            return shift.needsUrgentCoverage
        }.count
    }
    private var roles: [String] {
        let allRoles = availableShifts.map { shift in
            shift.role
        }
        let nonEmptyRoles = allRoles.filter { role in
            !role.isEmpty
        }
        let uniqueRoles = Set(nonEmptyRoles)
        return ["All"] + uniqueRoles.sorted()
    }
    // MARK: - Filters
    private var filterCount: Int {
        var count = 0
        if selectedRole != "All" {
            count += 1
        }
        if selectedDate != "Any date" {
            count += 1
        }
        if urgentOnly {
            count += 1
        }
        if latestFirst {
            count += 1
        }
        return count
    }
    private var filteredShifts: [Shift] {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let calendar = Calendar.current
        let now = Date()
        let nextWeek = calendar.date(
            byAdding: .day,
            value: 7,
            to: now
        ) ?? now
        let results = availableShifts.filter { shift in
            // Role filter
            if selectedRole != "All" {
                if shift.role != selectedRole {
                    return false
                }
            }
            // Urgency filter
            if urgentOnly && !shift.needsUrgentCoverage {
                return false
            }
            // Search filter
            if !query.isEmpty {
                let matchesRole =
                    shift.role.localizedCaseInsensitiveContains(query)
                let matchesName =
                    shift.postedByName.localizedCaseInsensitiveContains(query)
                let matchesNote =
                    shift.note.localizedCaseInsensitiveContains(query)
                if !matchesRole && !matchesName && !matchesNote {
                    return false
                }
            }
            // Date filter
            switch selectedDate {
            case "Today":
                return calendar.isDateInToday(
                    shift.startTime
                )
            case "Tomorrow":
                return calendar.isDateInTomorrow(
                    shift.startTime
                )
            case "Next 7 days":
                return shift.startTime >= now &&
                       shift.startTime <= nextWeek
            default:
                return true
            }
        }
        // Sort shifts
        if latestFirst {
            return results.sorted { first, second in
                first.startTime > second.startTime
            }
        }
        // Re-posted shifts that still need coverage go to the top (#19)
        return results.sorted { first, second in
            let firstPinned = first.repostedAt != nil && first.needsUrgentCoverage
            let secondPinned = second.repostedAt != nil && second.needsUrgentCoverage
            if firstPinned != secondPinned {
                return firstPinned
            }
            return first.startTime < second.startTime
        }
    }
    // MARK: - Main View
    var body: some View {
        NavigationStack {
            homeContent
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: String.self) { id in
                    ShiftDetailView(shiftId: id)
                        .toolbar(.visible, for: .navigationBar)
                }
                .sheet(isPresented: $showFilters) {
                    filterSheet
                }
                .onChange(of: roles) { _, newRoles in
                    if !newRoles.contains(selectedRole) {
                        selectedRole = "All"
                    }
                }
        }
    }
    // MARK: - Scrollable Home Content
    private var homeContent: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 24) {
                brand
                dashboard
                managerApprovals
                uncoveredSoon
                explore
                shiftResults
                Text("Make time for what matters.")
                    .font(
                        .system(.footnote, design: .serif)
                        .italic()
                    )
                    .foregroundStyle(AppTheme.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 30)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .scrollDisabled(false)
        .scrollBounceBehavior(.always, axes: .vertical)
        .scrollDismissesKeyboard(.interactively)
        .background(
            AppTheme.background.ignoresSafeArea()
        )
    }
    // MARK: - Manager Approvals
    @ViewBuilder
    private var managerApprovals: some View {
        if session.user?.isManager == true {
            if !shiftStore.awaitingApproval.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Awaiting approval")
                        .font(.system(.title2, design: .serif))
                        .foregroundStyle(AppTheme.burgundy)
                    ForEach(shiftStore.awaitingApproval) { shift in
                        shiftLink(shift)
                    }
                }
            }
        }
    }
    // MARK: - Uncovered Within 24 Hours (#19)
    @ViewBuilder
    private var uncoveredSoon: some View {
        if session.user?.isManager == true, !shiftStore.uncoveredSoon.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Needs coverage soon")
                        .font(.system(.title2, design: .serif))
                        .foregroundStyle(AppTheme.wine)
                    Spacer()
                    Text("\(shiftStore.uncoveredSoon.count) within 24h")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondary)
                }
                ForEach(shiftStore.uncoveredSoon) { shift in
                    VStack(alignment: .leading, spacing: 8) {
                        shiftLink(shift)
                        HStack {
                            if let reposted = shift.repostedAt {
                                Label("Re-posted \(reposted.formatted(.relative(presentation: .named)))", systemImage: "arrow.clockwise")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondary)
                            } else {
                                Text("Starts \(shift.startTime.formatted(.relative(presentation: .named)))")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondary)
                            }
                            Spacer()
                            Button {
                                shiftStore.repost(shift)
                            } label: {
                                Label("Re-post", systemImage: "megaphone")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.wine)
                        }
                        .padding(.horizontal, 4)
                    }
                }
            }
        }
    }
    // MARK: - Shift Results
    @ViewBuilder
    private var shiftResults: some View {
        if filteredShifts.isEmpty {
            emptyState
        } else {
            LazyVStack(spacing: 12) {
                ForEach(filteredShifts) { shift in
                    shiftLink(shift)
                }
            }
        }
    }
    // MARK: - Brand
    private var brand: some View {
        HStack {
            Text("shiftswap.")
                .font(
                    .system(
                        size: 34,
                        weight: .regular,
                        design: .serif
                    )
                )
                .tracking(-1.5)
            Spacer()
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 18, weight: .medium))
                .frame(width: 44, height: 44)
                .background(
                    AppTheme.cream,
                    in: Circle()
                )
        }
        .foregroundStyle(AppTheme.burgundy)
        .accessibilityElement(children: .combine)
    }
        private var dashboard: some View {
            VStack(alignment: .leading, spacing: 14) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                    .font(.caption2.weight(.medium))
                    .tracking(1.5)
                    .foregroundStyle(AppTheme.cream)
                Text("Hello, \(firstName).")
                    .font(.system(.largeTitle, design: .serif))
                    .foregroundStyle(.white)
                Text(session.workplace?.name ?? "Your schedule, your way.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.cream)
                Rectangle().fill(AppTheme.cream.opacity(0.25)).frame(height: 1)
                HStack(spacing: 16) {
                    Button { resetFilters() } label: {
                        statistic(availableShifts.count, title: "Open shifts")
                    }
                    Rectangle().fill(AppTheme.cream.opacity(0.25)).frame(width: 1, height: 44)
                    Button {
                        resetFilters()
                        urgentOnly = true
                    } label: {
                        statistic(urgentCount, title: "Urgent coverage")
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.burgundy, in: RoundedRectangle(cornerRadius: 22))
        }
    private func statistic(_ count: Int, title: String) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "%02d", count))
                    .font(.system(size: 32, weight: .regular, design: .serif))
                    .foregroundStyle(.white)
                Text(title).font(.caption).foregroundStyle(AppTheme.cream)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        private var explore: some View {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Explore shifts")
                        .font(.system(.title, design: .serif))
                        .foregroundStyle(AppTheme.burgundy)
                    Spacer(minLength: 8)
                    Button { showFilters = true } label: {
                        Label(filterCount == 0 ? "Filter" : "Filter (\(filterCount))", systemImage: "slider.horizontal.3")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 44)
                            .background(filterCount == 0 ? AppTheme.cream : AppTheme.dustyRose, in: Capsule())
                            .foregroundStyle(AppTheme.burgundy)
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(AppTheme.secondary)
                    TextField("Find a shift", text: $searchText)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.burgundy)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(AppTheme.secondary)
                        }
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(14)
                .background(.white, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(AppTheme.sand.opacity(0.45), lineWidth: 1))
                HStack {
                    Text("\(filteredShifts.count) of \(availableShifts.count) open shifts")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)
                    Spacer()
                    if filterCount > 0 || !searchText.isEmpty {
                        Button("Clear") { resetFilters() }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.burgundy)
                    }
                }
            }
        }
        private var filterSheet: some View {
            NavigationStack {
                Form {
                    Section("Shift preferences") {
                        Picker("Role", selection: $selectedRole) {
                            ForEach(roles, id: \.self) { Text($0).tag($0) }
                        }
                        Picker("Date", selection: $selectedDate) {
                            ForEach(dates, id: \.self) { Text($0).tag($0) }
                        }
                        Toggle("Urgent coverage only", isOn: $urgentOnly)
                        Toggle("Latest shifts first", isOn: $latestFirst)
                    }
                    Section {
                        Button("Reset filters") { resetFilters() }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(AppTheme.background)
                .navigationTitle("Filters")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showFilters = false }.fontWeight(.semibold)
                    }
                }
            }
            .tint(AppTheme.burgundy)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    private func shiftLink(_ shift: Shift) -> some View {
            NavigationLink(value: shift.id) {
                HStack(spacing: 8) {
                    ShiftRow(shift: shift)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.secondary)
                }
                .padding(14)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(AppTheme.sand.opacity(0.35), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        private var emptyState: some View {
            VStack(spacing: 12) {
                Image(systemName: "calendar")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(AppTheme.burgundy)
                    .padding(16)
                    .background(AppTheme.cream, in: Circle())
                Text(availableShifts.isEmpty ? "No open shifts yet" : "No matching shifts")
                    .font(.system(.title2, design: .serif))
                    .foregroundStyle(AppTheme.burgundy)
                Text(availableShifts.isEmpty ? "Post a shift from the Post tab or check back later." : "Try clearing your search and filters.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
                    .multilineTextAlignment(.center)
                if !availableShifts.isEmpty {
                    Button("Clear filters") { resetFilters() }
                        .font(.subheadline.weight(.medium))
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(.white, in: RoundedRectangle(cornerRadius: 16))
        }
        private func resetFilters() {
            searchText = ""
            selectedRole = "All"
            selectedDate = "Any date"
            urgentOnly = false
            latestFirst = false
        }
    }
    // Shared with My Shifts and other screens.
    struct ShiftRow: View {
        let shift: Shift
        var body: some View {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 2) {
                    Text(shift.startTime.formatted(.dateTime.month(.abbreviated)).uppercased())
                        .font(.caption2.weight(.medium)).tracking(1)
                    Text(shift.startTime.formatted(.dateTime.day()))
                        .font(.system(size: 30, design: .serif))
                    Text(shift.startTime.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.caption2)
                }
                .foregroundStyle(AppTheme.burgundy)
                            .frame(width: 58)
                            .padding(.vertical, 10)
                            .background(AppTheme.cream, in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 5) {
                                Text(shift.role.isEmpty ? "Shift" : shift.role)
                                    .font(.system(.headline, design: .serif))
                                    .foregroundStyle(AppTheme.burgundy)
                                Text(shift.timeText)
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.secondary)
                                Text("\(shift.lengthText) · \(shift.postedByName)")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondary)
                                if !shift.note.isEmpty {
                                    Text(shift.note).font(.caption).foregroundStyle(AppTheme.secondary).lineLimit(2)
                                }
                                if shift.needsUrgentCoverage {
                                    Label(shift.repostedAt == nil ? "Urgent · Within 24h" : "Re-posted · Urgent · Within 24h", systemImage: "clock")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(AppTheme.wine)
                                } else {
                                    StatusBadge(status: shift.status)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 3)
                    }
                }
struct StatusBadge: View {
    let status: ShiftStatus
    private var label: String {
        switch status {
        case .open: return "Open"
        case .claimed: return "Pending"
        case .approved: return "Covered"
        case .declined: return "Declined"
        }
    }
    private var color: Color {
        switch status {
        case .open: return AppTheme.burgundy
        case .claimed: return Color(red: 0.55, green: 0.35, blue: 0.12)
        case .approved: return Color(red: 0.20, green: 0.42, blue: 0.30)
        case .declined: return .red
        }
    }
    var body: some View {
        Text(label)
            .font(.caption2.weight(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
    }
}
// MARK: - Urgent Coverage Logic
extension Shift {
    var needsUrgentCoverage: Bool {
        let secondsUntilShift = startTime.timeIntervalSinceNow
        return status == .open &&
            secondsUntilShift > 0 &&
            secondsUntilShift <= 86400
    }
}
