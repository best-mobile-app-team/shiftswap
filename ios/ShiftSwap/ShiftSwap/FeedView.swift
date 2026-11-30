//
//  FeedView.swift
//  ShiftSwap
//
//  Shift Feed (Home): open shifts at the workplace, soonest first.
//  Managers also see claims waiting for approval at the top.
//

import SwiftUI

struct FeedView: View {

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    var body: some View {
        NavigationStack {
            List {
                if session.user?.isManager == true, !shiftStore.awaitingApproval.isEmpty {
                    Section("Needs your approval") {
                        ForEach(shiftStore.awaitingApproval) { shift in
                            NavigationLink(value: shift.id) {
                                ShiftRow(shift: shift)
                            }
                        }
                    }
                }

                Section("Open shifts") {
                    if shiftStore.openShifts.isEmpty {
                        ContentUnavailableView(
                            "No open shifts",
                            systemImage: "checkmark.seal",
                            description: Text("Everything is covered. Post a shift from the Post tab.")
                        )
                    } else {
                        ForEach(shiftStore.openShifts) { shift in
                            NavigationLink(value: shift.id) {
                                ShiftRow(shift: shift)
                            }
                        }
                    }
                }
            }
            .navigationTitle(session.workplace?.name ?? "Shifts")
            .navigationDestination(for: String.self) { shiftId in
                ShiftDetailView(shiftId: shiftId)
            }
        }
    }
}

/// One shift in a list: role, day, time, who posted it, and status.
struct ShiftRow: View {

    let shift: Shift

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 2) {
                Text(shift.startTime.formatted(.dateTime.month(.abbreviated)).uppercased())
                    .font(.caption2.bold())
                    .foregroundStyle(.tint)
                Text(shift.startTime.formatted(.dateTime.day()))
                    .font(.title2.bold())
            }
            .frame(width: 44)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(shift.role.isEmpty ? "Shift" : shift.role)
                        .font(.headline)
                    Spacer()
                    StatusBadge(status: shift.status)
                }
                Text("\(shift.timeText) · \(shift.lengthText)")
                    .font(.subheadline)
                Text("Posted by \(shift.postedByName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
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
        case .open: return .blue
        case .claimed: return .orange
        case .approved: return .green
        case .declined: return .red
        }
    }

    var body: some View {
        Text(label)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}
