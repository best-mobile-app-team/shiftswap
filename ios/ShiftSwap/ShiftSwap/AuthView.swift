
import SwiftUI

struct AuthView: View {

    @Environment(SessionStore.self) private var session

    @State private var isSigningUp = false
    @State private var isManager = false
    @State private var showPassword = false

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case name
        case email
        case password
    }

    private var roleName: String {
        isManager ? "Manager" : "Employee"
    }

    private var canSubmit: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        password.count >= 6 &&
        (!isSigningUp || !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) &&
        !session.isWorking
    }

    // MARK: - Main View

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 18) {

                branding

                welcomeSection

                authenticationMode

                roleSelector

                roleDescription

                credentialsForm

                if let message = session.errorMessage {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }

                submitButton

                securityFooter
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .scrollDisabled(false)
        .scrollBounceBehavior(.always, axes: .vertical)
        .scrollDismissesKeyboard(.interactively)
        .background(AppTheme.background.ignoresSafeArea())
        .onAppear {
            UserDefaults.standard.removeObject(
                forKey: "rememberedEmail"
            )
        }
        .onDisappear {
            password = ""
            email = ""
            name = ""
            showPassword = false
        }
    }

    // MARK: - Branding

    private var branding: some View {
        VStack(spacing: 6) {

            Image("TigerLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 76, height: 76)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .accessibilityLabel("ShiftSwap tiger logo")
                

            Text("shiftswap.")
                .font(.system(size: 36, design: .serif))
                .tracking(-1.5)
                .foregroundStyle(AppTheme.burgundy)

            Text("Make time for what matters.")
                .font(.system(.caption, design: .serif).italic())
                .foregroundStyle(AppTheme.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Welcome

    private var welcomeSection: some View {
        VStack(alignment: .leading, spacing: 4) {

            Text(
                isSigningUp
                ? "Let's get started."
                : "Welcome back."
            )
            .font(.system(size: 27, design: .serif))
            .foregroundStyle(AppTheme.burgundy)

            Text(
                isSigningUp
                ? "Create your ShiftSwap account."
                : "Sign in to your workplace."
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Authentication Mode

    private var authenticationMode: some View {
        Picker("Authentication", selection: $isSigningUp) {
            Text("Sign In").tag(false)
            Text("Create Account").tag(true)
        }
        .pickerStyle(.segmented)
        .disabled(session.isWorking)
        .onChange(of: isSigningUp) { _, _ in
            password = ""
            showPassword = false
            session.errorMessage = nil
        }
    }

    // MARK: - Role Selection

    private var roleSelector: some View {
        HStack(spacing: 10) {

            roleButton(
                title: "Employee",
                icon: "person",
                manager: false
            )

            roleButton(
                title: "Manager",
                icon: "briefcase",
                manager: true
            )
        }
        .disabled(session.isWorking)
    }

    private func roleButton(
        title: String,
        icon: String,
        manager: Bool
    ) -> some View {

        let selected = isManager == manager

        return Button {
            isManager = manager
            session.errorMessage = nil
        } label: {
            HStack(spacing: 8) {

                Image(systemName: icon)
                    .font(.system(size: 16))

                Text(title)
                    .font(.system(.subheadline, design: .serif))

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                }
            }
            .foregroundStyle(
                selected
                ? AppTheme.cream
                : AppTheme.burgundy
            )
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                selected
                ? AppTheme.burgundy
                : Color.white,
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.12),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Role Description

    private var roleDescription: some View {
        HStack(alignment: .top, spacing: 8) {

            Image(
                systemName: isManager
                ? "checkmark.shield"
                : "person.crop.circle"
            )

            VStack(alignment: .leading, spacing: 4) {

                Text("\(roleName) access")
                    .font(.caption.weight(.semibold))

                Text(
                    isManager
                    ? "Manage your workplace and approve shift requests."
                    : "Find shifts and manage your schedule."
                )
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)

                if isSigningUp {
                    Text(
                        isManager
                        ? "Create your workplace after registration."
                        : "Join using your workplace invitation code."
                    )
                    .font(.caption2)
                }
            }

            Spacer(minLength: 0)
        }
        .foregroundStyle(AppTheme.burgundy)
        .padding(12)
        .background(
            AppTheme.cream.opacity(0.55),
            in: RoundedRectangle(cornerRadius: 12)
        )
    }

    // MARK: - Credentials

    private var credentialsForm: some View {
        VStack(alignment: .leading, spacing: 12) {

            if isSigningUp {

                fieldLabel("Full name")

                HStack(spacing: 10) {

                    Image(systemName: "person")
                        .foregroundStyle(AppTheme.secondary)

                    TextField("Your name", text: $name)
                        .textContentType(.name)
                        .focused($focusedField, equals: .name)
                        .submitLabel(.next)
                        .onSubmit {
                            focusedField = .email
                        }
                }
                .padding(12)
                .background(fieldBackground)
            }

            fieldLabel("Email address")

            HStack(spacing: 10) {

                Image(systemName: "envelope")
                    .foregroundStyle(AppTheme.secondary)

                TextField("Enter your email", text: $email)
                    .textContentType(.username)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .password
                    }
            }
            .padding(12)
            .background(fieldBackground)

            fieldLabel("Password")

            HStack(spacing: 10) {

                Image(systemName: "lock")
                    .foregroundStyle(AppTheme.secondary)

                Group {
                    if showPassword {
                        TextField(
                            "Enter password",
                            text: $password
                        )
                    } else {
                        SecureField(
                            "Enter password",
                            text: $password
                        )
                    }
                }
                .textContentType(
                    isSigningUp ? .newPassword : .password
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focusedField, equals: .password)
                .submitLabel(.go)
                .onSubmit {
                    if canSubmit {
                        submit()
                    }
                }

                Button {
                    showPassword.toggle()
                } label: {
                    Image(
                        systemName: showPassword
                        ? "eye.slash"
                        : "eye"
                    )
                    .foregroundStyle(AppTheme.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    showPassword
                    ? "Hide password"
                    : "Show password"
                )
            }
            .padding(12)
            .background(fieldBackground)

            if isSigningUp {
                Text("At least 6 characters.")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.secondary)
            }
        }
        .foregroundStyle(AppTheme.burgundy)
        .disabled(session.isWorking)
    }

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.medium))
            .foregroundStyle(AppTheme.burgundy)
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.white)
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.12),
                        lineWidth: 1
                    )
            }
    }

    // MARK: - Submit Button

    private var submitButton: some View {
        Button {
            submit()
        } label: {
            HStack(spacing: 8) {

                if session.isWorking {
                    ProgressView()
                        .tint(AppTheme.cream)
                } else {

                    Text(
                        isSigningUp
                        ? "Create \(roleName.lowercased()) account"
                        : "Sign in as \(roleName.lowercased())"
                    )
                    .font(.subheadline.weight(.semibold))

                    Image(systemName: "arrow.right")
                        .font(.caption)
                }
            }
            .foregroundStyle(AppTheme.cream)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                AppTheme.burgundy.opacity(
                    canSubmit ? 1 : 0.45
                ),
                in: RoundedRectangle(cornerRadius: 14)
            )
        }
        .buttonStyle(.plain)
        .disabled(!canSubmit)
    }

    private func submit() {

        focusedField = nil

        let cleanEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let cleanName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if isSigningUp {
            session.signUp(
                name: cleanName,
                email: cleanEmail,
                password: password
            )
        } else {
            session.signIn(
                email: cleanEmail,
                password: password,
                asManager: isManager
            )
        }
    }

    // MARK: - Footer

    private var securityFooter: some View {
        Label(
            "Secure authentication",
            systemImage: "lock.shield"
        )
        .font(.caption2)
        .foregroundStyle(AppTheme.secondary)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }
}
