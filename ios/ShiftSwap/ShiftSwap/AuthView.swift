//
//  AuthView.swift
//  ShiftSwap
//
//  Login / Sign Up screen.
//

import SwiftUI

struct AuthView: View {

    @Environment(SessionStore.self) private var session

    @State private var isSigningUp = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    private var canSubmit: Bool {
        !email.isEmpty && password.count >= 6 && (!isSigningUp || !name.isEmpty) && !session.isWorking
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 8) {
                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.tint)
                Text("ShiftSwap")
                    .font(.largeTitle.bold())
                Text("Cover shifts without the group chat.")
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 12) {
                if isSigningUp {
                    TextField("Your name", text: $name)
                        .textContentType(.name)
                        .textFieldStyle(.roundedBorder)
                }
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                SecureField("Password (6+ characters)", text: $password)
                    .textContentType(isSigningUp ? .newPassword : .password)
                    .textFieldStyle(.roundedBorder)
            }

            Button {
                if isSigningUp {
                    session.signUp(name: name, email: email, password: password)
                } else {
                    session.signIn(email: email, password: password)
                }
            } label: {
                Group {
                    if session.isWorking {
                        ProgressView()
                    } else {
                        Text(isSigningUp ? "Create Account" : "Log In")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!canSubmit)

            Button(isSigningUp ? "Already have an account? Log in" : "New here? Create an account") {
                withAnimation { isSigningUp.toggle() }
            }
            .font(.footnote)

            Spacer()
        }
        .padding(24)
    }
}
