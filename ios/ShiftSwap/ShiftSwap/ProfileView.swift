
import SwiftUI
import UIKit

private enum ProfileRoute: Hashable {
    case swapHistory
}

struct ProfileView: View {

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    @State private var copied = false
    @State private var confirmLeave = false
    @State private var confirmLogout = false
    @State private var addingWorkplace = false

    private var memberships: [(id: String, name: String, membership: Membership)] {

        guard let user = session.user else { return [] }

        return user.allMemberships
            .map {
                (
                    id: $0.key,
                    name: session.workplaceNames[$0.key] ?? "Loading...",
                    membership: $0.value
                )
            }
            .sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name)
                    == .orderedAscending
            }
    }

    // MARK: - Main View

    var body: some View {

        NavigationStack {

            ScrollView(.vertical, showsIndicators: true) {

                VStack(alignment: .leading, spacing: 22) {

                    header

                    if let user = session.user {

                        profileCard(user)

                        if let workplace = session.workplace {

                            workplaceSection(
                                workplace: workplace,
                                user: user
                            )
                        }

                        workplacesSection

                        securitySection

                        accountActions(user)
                    }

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
            .background(
                AppTheme.background.ignoresSafeArea()
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ProfileRoute.self) { _ in
                SwapHistoryView()
            }
            .navigationDestination(for: String.self) { id in
                ShiftDetailView(shiftId: id)
                    .toolbar(.visible, for: .navigationBar)
            }
            .sheet(isPresented: $addingWorkplace) {
                JoinWorkplaceView(isAddingAnother: true)
            }

            // MARK: - Leave Confirmation

            .confirmationDialog(
                "Leave \(session.workplace?.name ?? "this workplace")?",
                isPresented: $confirmLeave,
                titleVisibility: .visible
            ) {

                Button(
                    "Leave workplace",
                    role: .destructive
                ) {

                    session.leaveWorkplace()
                }

                Button("Cancel", role: .cancel) {}

            } message: {

                Text(
                    memberships.count > 1
                        ? """
                          You will lose access to this workplace's \
                          shifts and switch to another of your workplaces.
                          """
                        : """
                          You will lose access to this workplace's \
                          shifts until you rejoin using an invitation code.
                          """
                )
            }

            // MARK: - Logout Confirmation

            .alert(
                "Log out of ShiftSwap?",
                isPresented: $confirmLogout
            ) {

                Button("Cancel", role: .cancel) {}

                Button("Log out", role: .destructive) {

                    session.signOut()
                }

            } message: {

                Text(
                    """
                    Your account, workplace and shifts \
                    will remain saved.
                    """
                )
            }
        }
    }

    // MARK: - Header

    private var header: some View {

        HStack(alignment: .center) {

            VStack(alignment: .leading, spacing: 6) {

                Text("Your profile.")
                    .font(
                        .system(size: 36, design: .serif)
                    )
                    .tracking(-1.5)
                    .foregroundStyle(AppTheme.burgundy)

                Text("A little space that's yours.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
            }

            Spacer()

            Image(systemName: "person.crop.circle")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 48, height: 48)
                .background(
                    AppTheme.cream,
                    in: Circle()
                )
        }
    }

    // MARK: - Profile Card

    private func profileCard(
        _ user: AppUser
    ) -> some View {

        VStack(spacing: 14) {

            Text(initials(user.displayName))
                .font(
                    .system(size: 32, design: .serif)
                )
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 84, height: 84)
                .background(
                    AppTheme.cream,
                    in: Circle()
                )
                .overlay {

                    Circle()
                        .strokeBorder(
                            Color.white.opacity(0.35),
                            lineWidth: 3
                        )
                }

            Text(user.displayName)
                .font(
                    .system(size: 30, design: .serif)
                )
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text(user.email)
                .font(.subheadline)
                .foregroundStyle(AppTheme.cream)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)

            roleBadge(user)

            if !user.role.isEmpty {

                Text(user.role)
                    .font(.caption)
                    .foregroundStyle(AppTheme.cream)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(
            AppTheme.burgundy,
            in: RoundedRectangle(cornerRadius: 24)
        )
    }

    private func initials(
        _ name: String
    ) -> String {

        let letters = name
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }
            .map { String($0).uppercased() }
            .joined()

        return letters.isEmpty ? "SS" : letters
    }

    private func roleBadge(
        _ user: AppUser
    ) -> some View {

        HStack(spacing: 6) {

            Image(
                systemName: user.isManager
                    ? "checkmark.shield"
                    : "person.fill"
            )
            .font(.caption)

            Text(
                user.isManager
                    ? "Manager"
                    : "Employee"
            )
            .font(.caption.weight(.semibold))
        }
        .foregroundStyle(AppTheme.burgundy)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            AppTheme.cream,
            in: Capsule()
        )
    }

    // MARK: - Workplace Section

    private func workplaceSection(
        workplace: Workplace,
        user: AppUser
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("Your workplace")

            VStack(alignment: .leading, spacing: 18) {

                HStack(spacing: 12) {

                    Image(systemName: "building.2")
                        .font(
                            .system(size: 24, weight: .light)
                        )
                        .foregroundStyle(AppTheme.burgundy)
                        .frame(width: 52, height: 52)
                        .background(
                            AppTheme.cream,
                            in: RoundedRectangle(
                                cornerRadius: 14
                            )
                        )

                    VStack(alignment: .leading, spacing: 5) {

                        Text(workplace.name)
                            .font(
                                .system(
                                    .headline,
                                    design: .serif
                                )
                            )
                            .foregroundStyle(AppTheme.burgundy)

                        Text(
                            user.role.isEmpty
                                ? "Team member"
                                : user.role
                        )
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)
                    }

                    Spacer(minLength: 0)
                }

                fieldDivider

                invitationSection(workplace)

                fieldDivider

                NavigationLink(value: ProfileRoute.swapHistory) {

                    HStack(spacing: 12) {

                        Image(systemName: "arrow.left.arrow.right")
                            .frame(width: 24)

                        Text("Swap history")

                        Spacer()

                        Text("\(shiftStore.swapHistory.count)")
                            .foregroundStyle(AppTheme.secondary)

                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                fieldDivider

                HStack(alignment: .top, spacing: 8) {

                    Image(
                        systemName: user.isManager
                            ? "checkmark.shield"
                            : "person.2"
                    )

                    Text(
                        user.isManager
                            ? """
                              You manage this workplace and \
                              can approve coverage requests.
                              """
                            : """
                              You are a member of this workplace \
                              and can post or claim shifts.
                              """
                    )
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
                }
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
            }
            .padding(18)
            .background(cardBackground)
        }
    }

    // MARK: - All Workplaces

    private var workplacesSection: some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("Your workplaces")

            VStack(alignment: .leading, spacing: 14) {

                ForEach(
                    Array(memberships.enumerated()),
                    id: \.element.id
                ) { index, item in

                    if index > 0 {
                        fieldDivider
                    }

                    workplaceRow(item)
                }

                if !memberships.isEmpty {
                    fieldDivider
                }

                Button {

                    addingWorkplace = true

                } label: {

                    HStack(spacing: 8) {

                        Image(systemName: "plus")

                        Text("Join or create another workplace")
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            .padding(18)
            .background(cardBackground)
        }
        .disabled(session.isWorking)
    }

    private func workplaceRow(
        _ item: (id: String, name: String, membership: Membership)
    ) -> some View {

        let isCurrent = item.id == session.user?.workplaceId

        return HStack(spacing: 12) {

            VStack(alignment: .leading, spacing: 4) {

                Text(item.name)
                    .font(.system(.subheadline, design: .serif).weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)

                Text(
                    [
                        item.membership.role.isEmpty
                            ? "Team member"
                            : item.membership.role,
                        item.membership.isManager ? "Manager" : nil
                    ]
                    .compactMap { $0 }
                    .joined(separator: " · ")
                )
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
            }

            Spacer(minLength: 0)

            if isCurrent {

                Label("Current", systemImage: "checkmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.burgundy)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.cream, in: Capsule())

            } else {

                Button {

                    session.switchWorkplace(to: item.id)

                } label: {

                    Text("Switch")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.cream)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(AppTheme.burgundy, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Invitation Code

    private func invitationSection(
        _ workplace: Workplace
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("WORKPLACE INVITATION CODE")
                .font(.caption2.weight(.medium))
                .tracking(1)
                .foregroundStyle(AppTheme.secondary)

            HStack(spacing: 6) {

                ForEach(
                    Array(
                        workplace.inviteCode.enumerated()
                    ),
                    id: \.offset
                ) { item in

                    Text(String(item.element))
                        .font(
                            .system(
                                size: 23,
                                weight: .medium,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(AppTheme.burgundy)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(
                            AppTheme.cream,
                            in: RoundedRectangle(
                                cornerRadius: 9
                            )
                        )
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                "Invitation code \(workplace.inviteCode)"
            )

            HStack(spacing: 10) {

                Button {

                    copyCode(workplace.inviteCode)

                } label: {

                    HStack(spacing: 6) {

                        Image(
                            systemName: copied
                                ? "checkmark"
                                : "doc.on.doc"
                        )

                        Text(
                            copied
                                ? "Copied!"
                                : "Copy code"
                        )
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(
                        Color.white,
                        in: RoundedRectangle(
                            cornerRadius: 10
                        )
                    )
                    .overlay {

                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(
                                AppTheme.burgundy.opacity(0.4),
                                lineWidth: 1
                            )
                    }
                }
                .buttonStyle(.plain)

                ShareLink(
                    item: """
                    Join \(workplace.name) on ShiftSwap!

                    Invitation code: \(workplace.inviteCode)

                    Connect with your team, post shifts and \
                    request coverage.
                    """
                ) {

                    HStack(spacing: 6) {

                        Image(
                            systemName: "square.and.arrow.up"
                        )

                        Text("Share invite")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.cream)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(
                        AppTheme.burgundy,
                        in: RoundedRectangle(
                            cornerRadius: 10
                        )
                    )
                }
                .buttonStyle(.plain)
            }

            Text(
                """
                Share this code with trusted coworkers \
                who need access to your workplace.
                """
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
    }

    private func copyCode(
        _ code: String
    ) {

        UIPasteboard.general.string = code

        withAnimation(.easeInOut(duration: 0.2)) {

            copied = true
        }

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 2
        ) {

            withAnimation(.easeInOut(duration: 0.2)) {

                copied = false
            }
        }
    }

    // MARK: - Session and Security

    private var securitySection: some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("Session & security")

            VStack(alignment: .leading, spacing: 16) {

                TimelineView(
                    .periodic(from: .now, by: 1)
                ) { context in

                    sessionCountdown(
                        now: context.date
                    )
                }

                fieldDivider

                securityRow(
                    icon: "lock.shield",
                    title: "Secure authentication",
                    subtitle: "Your account uses Firebase Authentication."
                )

                fieldDivider

                securityRow(
                    icon: "clock",
                    title: "Automatic logout",
                    subtitle: "Sessions expire 10 minutes after signing in."
                )

                fieldDivider

                securityRow(
                    icon: "person.crop.circle.badge.checkmark",
                    title: "Account preserved",
                    subtitle: """
                    Your account, workplace and shifts \
                    remain saved after logout.
                    """
                )
            }
            .padding(18)
            .background(cardBackground)
        }
    }

    // MARK: - Live Session Countdown

    private func sessionCountdown(
        now: Date
    ) -> some View {

        let expiration = session.sessionExpiresAt

        let remaining = max(
            0,
            Int(
                ceil(
                    expiration?
                        .timeIntervalSince(now) ?? 0
                )
            )
        )

        let progress = min(
            1.0,
            Double(remaining) / 600.0
        )

        let isEndingSoon =
            remaining <= 60 && expiration != nil

        return VStack(alignment: .leading, spacing: 12) {

            HStack(spacing: 12) {

                Image(
                    systemName: isEndingSoon
                        ? "clock.badge.exclamationmark"
                        : "checkmark.shield"
                )
                .font(
                    .system(size: 24, weight: .light)
                )
                .foregroundStyle(AppTheme.burgundy)

                VStack(alignment: .leading, spacing: 5) {

                    Text(
                        expiration == nil
                            ? "Session status"
                            : isEndingSoon
                                ? "Session ending soon"
                                : "Active session"
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.burgundy)

                    Text("Automatic logout in")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)
                }

                Spacer(minLength: 0)

                Text(
                    expiration == nil
                        ? "--:--"
                        : countdownText(remaining)
                )
                .font(
                    .system(
                        size: 27,
                        weight: .medium,
                        design: .monospaced
                    )
                )
                .foregroundStyle(
                    isEndingSoon
                        ? Color.red
                        : AppTheme.burgundy
                )
                .monospacedDigit()
            }

            ProgressView(value: progress)
                .tint(
                    isEndingSoon
                        ? Color.red
                        : AppTheme.burgundy
                )
                .animation(
                    .linear(duration: 0.3),
                    value: progress
                )

            if isEndingSoon {

                Text(
                    """
                    Your session is about to expire. \
                    Finish any unsaved changes.
                    """
                )
                .font(.caption)
                .foregroundStyle(.red)

            } else {

                Text(
                    """
                    You can sign in again using your \
                    existing account when the session expires.
                    """
                )
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
            }
        }
    }

    private func countdownText(
        _ seconds: Int
    ) -> String {

        let minutes = seconds / 60
        let remainder = seconds % 60

        return String(
            format: "%02d:%02d",
            minutes,
            remainder
        )
    }

    private func securityRow(
        icon: String,
        title: String,
        subtitle: String
    ) -> some View {

        HStack(alignment: .top, spacing: 12) {

            Image(systemName: icon)
                .font(.system(size: 18, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 24)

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

            Spacer(minLength: 0)
        }
    }

    // MARK: - Account Actions

    private func accountActions(
        _ user: AppUser
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            sectionTitle("Account settings")

            if session.workplace != nil {

                Button {

                    confirmLeave = true

                } label: {

                    HStack(spacing: 12) {

                        Image(
                            systemName: "rectangle.portrait.and.arrow.right"
                        )

                        Text("Leave workplace")

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.burgundy)
                    .padding(16)
                    .background(cardBackground)
                }
                .buttonStyle(.plain)

                if user.isManager {

                    Text(
                        """
                        Leaving as a manager may leave your \
                        workplace without someone to approve shifts.
                        """
                    )
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondary)
                }
            }

            Button {

                confirmLogout = true

            } label: {

                HStack(spacing: 8) {

                    Image(
                        systemName: "rectangle.portrait.and.arrow.right"
                    )

                    Text("Log out")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.cream)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(
                    AppTheme.burgundy,
                    in: RoundedRectangle(cornerRadius: 14)
                )
            }
            .buttonStyle(.plain)
        }
        .disabled(session.isWorking)
    }

    // MARK: - Shared Styling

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

        RoundedRectangle(cornerRadius: 18)
            .fill(Color.white)
            .overlay {

                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.08),
                        lineWidth: 1
                    )
            }
    }

    // MARK: - Footer

    private var footer: some View {

        VStack(spacing: 6) {

            Text("shiftswap.")
                .font(
                    .system(size: 24, design: .serif)
                )
                .tracking(-1)
                .foregroundStyle(AppTheme.burgundy)

            Text("Make time for what matters.")
                .font(
                    .system(.caption, design: .serif)
                    .italic()
                )
                .foregroundStyle(AppTheme.secondary)

            Text(
                "Version " +
                (
                    Bundle.main.object(
                        forInfoDictionaryKey:
                            "CFBundleShortVersionString"
                    ) as? String ?? "1.0"
                )
            )
            .font(.caption2)
            .foregroundStyle(AppTheme.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}
