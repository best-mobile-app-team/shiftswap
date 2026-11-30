//
//  ProfileView.swift
//  ShiftSwap
//
//  Profile / Settings: who you are, your workplace, the invite code, log out.
//

import SwiftUI

struct ProfileView: View {

    @Environment(SessionStore.self) private var session

    @State private var copied = false
    @State private var confirmLeave = false

    var body: some View {
        NavigationStack {
            Form {
                if let user = session.user {
                    Section("You") {
                        LabeledContent("Name", value: user.displayName)
                        LabeledContent("Email", value: user.email)
                        LabeledContent("Role", value: user.role.isEmpty ? "Not set" : user.role)
                        LabeledContent("Manager", value: user.isManager ? "Yes" : "No")
                    }
                }

                if let workplace = session.workplace {
                    Section {
                        LabeledContent("Workplace", value: workplace.name)
                        HStack {
                            Text("Invite code")
                            Spacer()
                            Text(workplace.inviteCode)
                                .font(.body.monospaced().bold())
                            Button {
                                UIPasteboard.general.string = workplace.inviteCode
                                copied = true
                            } label: {
                                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            }
                            .buttonStyle(.borderless)
                        }
                        ShareLink(item: "Join \(workplace.name) on ShiftSwap with invite code \(workplace.inviteCode)") {
                            Label("Share Invite Code", systemImage: "square.and.arrow.up")
                        }
                    } header: {
                        Text("Workplace")
                    } footer: {
                        Text("Coworkers enter this code to see your workplace's shifts.")
                    }
                }

                Section {
                    Button("Leave Workplace", role: .destructive) { confirmLeave = true }
                    Button("Log Out", role: .destructive) { session.signOut() }
                }
            }
            .navigationTitle("Profile")
            .confirmationDialog("Leave this workplace?", isPresented: $confirmLeave, titleVisibility: .visible) {
                Button("Leave", role: .destructive) { session.leaveWorkplace() }
            } message: {
                Text("You can rejoin with the invite code.")
            }
        }
    }
}
