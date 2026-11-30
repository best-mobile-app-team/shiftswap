
import SwiftUI

struct ShiftDetailView: View {

    let shiftId: String

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore
    @Environment(\.dismiss) private var dismiss

    @State private var pendingAction: ShiftAction?

    private var shift: Shift? {
        shiftStore.shift(id: shiftId)
    }

    // MARK: - Confirmation Actions

    private enum ShiftAction: String, Identifiable {

        case claim
        case approve
        case decline
        case remove

        var id: String {
            rawValue
        }

        var title: String {

            switch self {

            case .claim:
                return "Claim this shift?"

            case .approve:
                return "Approve coverage?"

            case .decline:
                return "Decline this request?"

            case .remove:
                return "Remove this shift?"
            }
        }

        var message: String {

            switch self {

            case .claim:
                return """
                Your request will be sent for manager approval. \
                The shift is not confirmed until it is approved.
                """

            case .approve:
                return """
                Approving this request confirms that the \
                selected coworker will cover the shift.
                """

            case .decline:
                return """
                This coverage request will be marked as declined.
                """

            case .remove:
                return """
                This shift will be removed from your workplace's feed.
                """
            }
        }

        var buttonTitle: String {

            switch self {

            case .claim:
                return "Claim Shift"

            case .approve:
                return "Approve"

            case .decline:
                return "Decline"

            case .remove:
                return "Remove Shift"
            }
        }

        var isDestructive: Bool {

            self == .remove || self == .decline
        }
    }

    // MARK: - Main View

    var body: some View {

        Group {

            if let shift,
               let user = session.user {

                content(
                    shift: shift,
                    user: user
                )

            } else {

                unavailableView
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
        .background(
            AppTheme.background.ignoresSafeArea()
        )
        .navigationTitle("Shift details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .tint(AppTheme.burgundy)

        .alert(item: $pendingAction) { action in

            Alert(
                title: Text(action.title),
                message: Text(action.message),
                primaryButton: action.isDestructive
                    ? .destructive(
                        Text(action.buttonTitle)
                    ) {
                        perform(action)
                    }
                    : .default(
                        Text(action.buttonTitle)
                    ) {
                        perform(action)
                    },
                secondaryButton: .cancel()
            )
        }
    }

    // MARK: - Content

    private func content(
        shift: Shift,
        user: AppUser
    ) -> some View {

        ScrollView(.vertical, showsIndicators: true) {

            VStack(alignment: .leading, spacing: 22) {

                summaryCard(shift)

                if isUrgent(shift) {

                    urgentCard
                }

                if shift.isPast {

                    pastNotice
                }

                progressSection(shift)

                informationSection(
                    shift: shift,
                    user: user
                )

                actionSection(
                    shift: shift,
                    user: user
                )

                footer
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .scrollDisabled(false)
        .scrollBounceBehavior(
            .always,
            axes: .vertical
        )
    }

    // MARK: - Shift Summary

    private func summaryCard(
        _ shift: Shift
    ) -> some View {

        VStack(alignment: .leading, spacing: 18) {

            HStack {

                Text("COVERAGE REQUEST")
                    .font(.caption2.weight(.medium))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.cream)

                Spacer()

                Text(statusText(shift))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        AppTheme.cream,
                        in: Capsule()
                    )
            }

            Text(
                shift.role.isEmpty
                ? "Shift."
                : "\(shift.role)."
            )
            .font(.system(size: 38, design: .serif))
            .tracking(-1)
            .foregroundStyle(.white)

            HStack(alignment: .center, spacing: 16) {

                dateTile(shift)

                VStack(alignment: .leading, spacing: 8) {

                    Text(shift.dayText)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)

                    Label(
                        shift.timeText,
                        systemImage: "clock"
                    )
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.cream)

                    Text(shift.lengthText)
                        .font(.caption)
                        .foregroundStyle(AppTheme.cream)
                }

                Spacer(minLength: 0)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppTheme.burgundy,
            in: RoundedRectangle(cornerRadius: 22)
        )
    }

    private func dateTile(
        _ shift: Shift
    ) -> some View {

        VStack(spacing: 4) {

            Text(
                shift.startTime.formatted(
                    .dateTime.month(.abbreviated)
                )
                .uppercased()
            )
            .font(.caption2.weight(.medium))
            .tracking(1)

            Text(
                shift.startTime.formatted(
                    .dateTime.day()
                )
            )
            .font(.system(size: 32, design: .serif))
        }
        .foregroundStyle(AppTheme.burgundy)
        .frame(width: 68, height: 76)
        .background(
            AppTheme.cream,
            in: RoundedRectangle(cornerRadius: 12)
        )
    }

    private func statusText(
        _ shift: Shift
    ) -> String {

        switch shift.status {

        case .open:
            return "Open"

        case .claimed:
            return "Pending"

        case .approved:
            return "Covered"

        case .declined:
            return """
               This coverage request will be declined and \
               the shift will become available to other coworkers.
               """
        }
    }

    // MARK: - Urgent Coverage

    private func isUrgent(
        _ shift: Shift
    ) -> Bool {

        let remaining =
            shift.startTime.timeIntervalSinceNow

        return shift.status == .open &&
               remaining > 0 &&
               remaining <= 86400
    }

    private var urgentCard: some View {

        noticeCard(
            title: "Urgent coverage",
            message: """
            This shift starts within 24 hours \
            and still needs coverage.
            """,
            icon: "clock.badge.exclamationmark"
        )
    }

    private var pastNotice: some View {

        noticeCard(
            title: "Past shift",
            message: "The scheduled time for this shift has passed.",
            icon: "clock.arrow.circlepath"
        )
    }

    // MARK: - Coverage Progress

    private func progressSection(
        _ shift: Shift
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("Coverage progress")

            VStack(alignment: .leading, spacing: 0) {

                progressStep(
                    title: "Shift posted",
                    subtitle: "The coverage request is available to your team.",
                    completed: true,
                    last: false
                )

                progressStep(
                    title: "Coverage requested",
                    subtitle: shift.status == .open
                        ? "Waiting for a coworker."
                        : "A coworker has requested this shift.",
                    completed: shift.status != .open,
                    last: false
                )

                progressStep(
                    title: shift.status == .declined
                        ? "Request declined"
                        : "Manager approval",
                    subtitle: approvalDescription(shift),
                    completed:
                        shift.status == .approved ||
                        shift.status == .declined,
                    last: true,
                    failed: shift.status == .declined
                )
            }
            .padding(16)
            .background(cardBackground)
        }
    }

    private func approvalDescription(
        _ shift: Shift
    ) -> String {

        switch shift.status {

        case .open:
            return "Approval follows a coverage request."

        case .claimed:
            return "Waiting for manager confirmation."

        case .approved:
            return "Coverage has been confirmed."

        case .declined:
            return "The manager declined this request."
        }
    }

    private func progressStep(
        title: String,
        subtitle: String,
        completed: Bool,
        last: Bool,
        failed: Bool = false
    ) -> some View {

        HStack(alignment: .top, spacing: 12) {

            VStack(spacing: 4) {

                Image(
                    systemName: failed
                        ? "xmark"
                        : completed
                            ? "checkmark"
                            : "circle"
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(
                    completed
                    ? AppTheme.cream
                    : AppTheme.burgundy
                )
                .frame(width: 30, height: 30)
                .background(
                    completed
                    ? AppTheme.burgundy
                    : AppTheme.cream,
                    in: Circle()
                )

                if !last {

                    Rectangle()
                        .fill(
                            AppTheme.burgundy.opacity(0.15)
                        )
                        .frame(width: 1, height: 28)
                }
            }

            VStack(alignment: .leading, spacing: 5) {

                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondary)
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
            }
            .padding(.top, 3)
            .padding(.bottom, last ? 0 : 12)

            Spacer(minLength: 0)
        }
    }

    // MARK: - Shift Information

    private func informationSection(
        shift: Shift,
        user: AppUser
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("Shift information")

            VStack(alignment: .leading, spacing: 16) {

                informationRow(
                    title: "Posted by",
                    value: shift.postedBy == user.id
                        ? "You"
                        : shift.postedByName,
                    icon: "person"
                )

                if let claimedByName =
                    shift.claimedByName {

                    fieldDivider

                    informationRow(
                        title: shift.status == .approved
                            ? "Covered by"
                            : "Requested by",
                        value: shift.claimedBy == user.id
                            ? "You"
                            : claimedByName,
                        icon: "person.2"
                    )
                }

                if !shift.note.isEmpty {

                    fieldDivider

                    VStack(alignment: .leading, spacing: 8) {

                        Label(
                            "NOTE FROM COWORKER",
                            systemImage: "text.bubble"
                        )
                        .font(.caption2.weight(.medium))
                        .tracking(0.8)
                        .foregroundStyle(AppTheme.secondary)

                        Text(shift.note)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.burgundy)
                            .fixedSize(
                                horizontal: false,
                                vertical: true
                            )
                    }
                }
            }
            .padding(16)
            .background(cardBackground)
        }
    }

    private func informationRow(
        title: String,
        value: String,
        icon: String
    ) -> some View {

        HStack(spacing: 10) {

            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondary)
                .frame(width: 22)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondary)

            Spacer()

            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(AppTheme.burgundy)
                .multilineTextAlignment(.trailing)
        }
    }

    // MARK: - Available Actions

    @ViewBuilder
    private func actionSection(
        shift: Shift,
        user: AppUser
    ) -> some View {

        let isMine = shift.postedBy == user.id

        switch shift.status {

        case .open:

            if isMine {

                VStack(spacing: 12) {

                    noticeCard(
                        title: "Your coverage request",
                        message: shift.isPast
                            ? "This request is now part of your shift history."
                            : "Waiting for a coworker to claim your shift.",
                        icon: "hourglass"
                    )

                    if !shift.isPast {

                        secondaryButton(
                            title: "Remove shift",
                            icon: "trash"
                        ) {

                            pendingAction = .remove
                        }
                    }
                }

            } else if shift.startTime <= Date() {

                noticeCard(
                    title: "No longer available",
                    message: "This shift has already started.",
                    icon: "clock"
                )

            } else {

                VStack(alignment: .leading, spacing: 12) {

                    sectionTitle("Available to help?")

                    Text(
                        """
                        Request this shift if you are available. \
                        Your manager will review the request.
                        """
                    )
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)

                    primaryButton(
                        title: "Claim this shift",
                        icon: "hand.raised"
                    ) {

                        pendingAction = .claim
                    }
                }
            }

        case .claimed:

            if user.isManager &&
                shift.startTime > Date() {

                managerApprovalCard

            } else if shift.startTime <= Date() {

                noticeCard(
                    title: "Unresolved request",
                    message: "This shift has started without confirmed coverage.",
                    icon: "clock"
                )

            } else if shift.claimedBy == user.id {

                noticeCard(
                    title: "Request submitted",
                    message: """
                    You've requested this shift. \
                    Wait for your manager to confirm coverage.
                    """,
                    icon: "hourglass"
                )

            } else {

                noticeCard(
                    title: "Awaiting approval",
                    message: """
                    A coworker has requested this shift. \
                    Manager approval is still pending.
                    """,
                    icon: "hourglass"
                )
            }

        case .approved:

            noticeCard(
                title: "Coverage confirmed",
                message: approvedMessage(
                    shift: shift,
                    user: user
                ),
                icon: "checkmark.seal.fill"
            )

        case .declined:

            noticeCard(
                title: "Request declined",
                message: """
                The manager did not approve this \
                coverage request.
                """,
                icon: "xmark.seal"
            )
        }
    }

    // MARK: - Manager Approval

    private var managerApprovalCard: some View {

        VStack(alignment: .leading, spacing: 14) {

            HStack(spacing: 8) {

                Image(systemName: "checkmark.shield")
                    .font(.title3)

                Text("Manager approval")
                    .font(
                        .system(.title2, design: .serif)
                    )
            }
            .foregroundStyle(AppTheme.burgundy)

            Text(
                """
                Review the coverage request before \
                confirming the shift assignment.
                """
            )
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondary)

            HStack(spacing: 10) {

                secondaryButton(
                    title: "Decline",
                    icon: "xmark"
                ) {

                    pendingAction = .decline
                }

                primaryButton(
                    title: "Approve",
                    icon: "checkmark"
                ) {

                    pendingAction = .approve
                }
            }
        }
        .padding(18)
        .background(
            AppTheme.cream,
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    private func approvedMessage(
        shift: Shift,
        user: AppUser
    ) -> String {

        if shift.claimedBy == user.id {

            return """
            Your manager approved your request. \
            You are assigned to cover this shift.
            """
        }

        if shift.postedBy == user.id {

            return """
            Your coverage request was approved. \
            A coworker is assigned to cover your shift.
            """
        }

        return "This shift has been successfully covered."
    }

    // MARK: - Firebase Actions

    private func perform(
        _ action: ShiftAction
    ) {

        guard let shift,
              let user = session.user else {
            return
        }

        let isMine = shift.postedBy == user.id

        switch action {

        case .claim:

            guard shift.status == .open,
                  !isMine,
                  shift.startTime > Date() else {
                return
            }

            shiftStore.claim(
                shift,
                by: user
            )

        case .approve:

            guard user.isManager,
                  shift.status == .claimed,
                  shift.startTime > Date() else {
                return
            }

            shiftStore.approve(shift)

        case .decline:

            guard user.isManager,
                  shift.status == .claimed,
                  shift.startTime > Date() else {
                return
            }

            shiftStore.decline(shift)

        case .remove:

            guard isMine,
                  shift.status == .open,
                  !shift.isPast else {
                return
            }

            shiftStore.cancel(shift)

            dismiss()
        }
    }

    // MARK: - Shared Components

    private func primaryButton(
        title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            HStack(spacing: 8) {

                Image(systemName: icon)

                Text(title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.cream)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                AppTheme.burgundy,
                in: RoundedRectangle(cornerRadius: 12)
            )
        }
        .buttonStyle(.plain)
    }

    private func secondaryButton(
        title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            HStack(spacing: 8) {

                Image(systemName: icon)

                Text(title)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(AppTheme.burgundy)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                Color.white,
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay {

                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.4),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }

    private func noticeCard(
        title: String,
        message: String,
        icon: String
    ) -> some View {

        HStack(alignment: .top, spacing: 12) {

            Image(systemName: icon)
                .font(.system(size: 22, weight: .light))
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 6) {

                Text(title)
                    .font(.subheadline.weight(.semibold))

                Text(message)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondary)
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
            AppTheme.cream,
            in: RoundedRectangle(cornerRadius: 14)
        )
    }

    private func sectionTitle(
        _ title: String
    ) -> some View {

        Text(title)
            .font(.system(.title2, design: .serif))
            .foregroundStyle(AppTheme.burgundy)
    }

    private var fieldDivider: some View {

        Rectangle()
            .fill(AppTheme.burgundy.opacity(0.08))
            .frame(height: 1)
    }

    private var cardBackground: some View {

        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white)
            .overlay {

                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.08),
                        lineWidth: 1
                    )
            }
    }

    // MARK: - Unavailable Shift

    private var unavailableView: some View {

        VStack(spacing: 16) {

            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 72, height: 72)
                .background(
                    AppTheme.cream,
                    in: Circle()
                )

            Text("Shift unavailable.")
                .font(.system(.title, design: .serif))
                .foregroundStyle(AppTheme.burgundy)

            Text(
                "This shift is no longer available or could not be loaded."
            )
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondary)
            .multilineTextAlignment(.center)

            primaryButton(
                title: "Go back",
                icon: "arrow.left"
            ) {

                dismiss()
            }
        }
        .padding(30)
    }

    private var footer: some View {

        Text("A little teamwork goes a long way.")
            .font(
                .system(.caption, design: .serif)
                .italic()
            )
            .foregroundStyle(AppTheme.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
    }
}
