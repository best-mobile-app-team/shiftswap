//
//  ShiftDetailView.swift
//  ShiftSwap
//
//  Shift Detail: see the shift and claim it. Managers approve or decline claims.
//  Reads the shift live from ShiftStore so status changes appear immediately.
//

import SwiftUI

struct ShiftDetailView: View {

    let shiftId: String

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore
    @Environment(\.dismiss) private var dismiss

    @State private var confirmCancel = false

    private var shift: Shift? { shiftStore.shift(id: shiftId) }

    var body: some View {
        Group {
            if let shift, let user = session.user {
                content(shift: shift, user: user)
            } else {
                ContentUnavailableView("Shift removed", systemImage: "trash",
                                       description: Text("This shift is no longer posted."))
            }
        }
        .navigationTitle("Shift")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func content(shift: Shift, user: AppUser) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(shift.role.isEmpty ? "Shift" : shift.role)
                            .font(.title2.bold())
                        Spacer()
                        StatusBadge(status: shift.status)
                    }
                    Label(shift.dayText, systemImage: "calendar")
                    Label("\(shift.timeText) (\(shift.lengthText))", systemImage: "clock")
                }
                .padding(.vertical, 4)
            }

            Section("Details") {
                LabeledContent("Posted by", value: shift.postedBy == user.id ? "You" : shift.postedByName)
                if let claimedByName = shift.claimedByName {
                    LabeledContent(shift.status == .approved ? "Covered by" : "Claimed by",
                                   value: shift.claimedBy == user.id ? "You" : claimedByName)
                }
                if !shift.note.isEmpty {
                    Text(shift.note)
                        .foregroundStyle(.secondary)
                }
            }

            actionSection(shift: shift, user: user)
        }
        .confirmationDialog("Remove this shift?", isPresented: $confirmCancel, titleVisibility: .visible) {
            Button("Remove Shift", role: .destructive) {
                shiftStore.cancel(shift)
                dismiss()
            }
        }
    }

    @ViewBuilder
    private func actionSection(shift: Shift, user: AppUser) -> some View {
        let isMine = shift.postedBy == user.id

        switch shift.status {
        case .open:
            Section {
                if isMine {
                    Text("Waiting for a coworker to claim it.")
                        .foregroundStyle(.secondary)
                    Button("Remove Shift", role: .destructive) { confirmCancel = true }
                } else if shift.isPast {
                    Text("This shift has already ended.")
                        .foregroundStyle(.secondary)
                } else {
                    Button {
                        shiftStore.claim(shift, by: user)
                    } label: {
                        Label("Claim This Shift", systemImage: "hand.raised.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowBackground(Color.clear)
                }
            }

        case .claimed:
            Section {
                if user.isManager {
                    HStack(spacing: 12) {
                        Button {
                            shiftStore.decline(shift)
                        } label: {
                            Text("Decline").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)

                        Button {
                            shiftStore.approve(shift)
                        } label: {
                            Text("Approve").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }
                    .listRowBackground(Color.clear)
                } else if shift.claimedBy == user.id {
                    Label("You claimed this. Waiting for manager approval.", systemImage: "hourglass")
                } else {
                    Label("Claimed. Waiting for manager approval.", systemImage: "hourglass")
                        .foregroundStyle(.secondary)
                }
            }

        case .approved:
            Section {
                Label("Approved. This shift is covered.", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            }

        case .declined:
            Section {
                Label("This claim was declined.", systemImage: "xmark.seal")
                    .foregroundStyle(.red)
            }
        }
    }
}
