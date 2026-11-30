//
//  JoinWorkplaceView.swift
//  ShiftSwap
//
//  First-launch screen: join a workplace with an invite code, or create one
//  (the creator becomes the manager who approves claims).
//

import SwiftUI

struct JoinWorkplaceView: View {

    @Environment(SessionStore.self) private var session

    @State private var isCreating = false
    @State private var inviteCode = ""
    @State private var workplaceName = ""
    @State private var role = ""

    private var canSubmit: Bool {
        guard !session.isWorking, !role.isEmpty else { return false }
        return isCreating ? !workplaceName.isEmpty : inviteCode.count == 6
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mode", selection: $isCreating) {
                        Text("Join").tag(false)
                        Text("Create").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                }

                if isCreating {
                    Section {
                        TextField("Workplace name", text: $workplaceName)
                    } footer: {
                        Text("You'll be the manager. Share the invite code with your coworkers.")
                    }
                } else {
                    Section {
                        TextField("6-character invite code", text: $inviteCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.title3.monospaced())
                            .onChange(of: inviteCode) { _, newValue in
                                inviteCode = String(newValue.uppercased().prefix(6))
                            }
                    } footer: {
                        Text("Ask your manager for the code.")
                    }
                }

                Section("Your role") {
                    TextField("e.g. Server, Barista, RBT", text: $role)
                }

                Section {
                    Button {
                        if isCreating {
                            session.createWorkplace(name: workplaceName, role: role)
                        } else {
                            session.joinWorkplace(code: inviteCode, role: role)
                        }
                    } label: {
                        Group {
                            if session.isWorking {
                                ProgressView()
                            } else {
                                Text(isCreating ? "Create Workplace" : "Join Workplace")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(!canSubmit)
                }
            }
            .navigationTitle(isCreating ? "Create Workplace" : "Join Workplace")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Log Out") { session.signOut() }
                }
            }
        }
    }
}
