
import SwiftUI

struct JoinWorkplaceView: View {

    var isAddingAnother = false

    @Environment(SessionStore.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var isCreating = false
    @State private var inviteCode = ""
    @State private var workplaceName = ""
    @State private var role = ""

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case workplace
        case code
        case role
    }

    // MARK: - Validation

    private var canSubmit: Bool {

        let cleanRole = role.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let cleanName = workplaceName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !session.isWorking,
              !cleanRole.isEmpty else {
            return false
        }

        return isCreating
            ? !cleanName.isEmpty
            : inviteCode.count == 6
    }

    // MARK: - Main View

    var body: some View {

        ScrollView(.vertical, showsIndicators: true) {

            VStack(alignment: .leading, spacing: 22) {

                header

                introduction

                modeSelector

                Rectangle()
                    .fill(AppTheme.burgundy.opacity(0.12))
                    .frame(height: 1)

                workplaceForm

                if isAddingAnother,
                   let error = session.errorMessage {

                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                submitButton

                footer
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
        .background(
            AppTheme.background.ignoresSafeArea()
        )
        .onChange(of: session.user?.workplaceId) {
            if isAddingAnother { dismiss() }
        }
        .onDisappear {
            if isAddingAnother { session.errorMessage = nil }
        }
    }

    // MARK: - Header

    private var header: some View {

        HStack {

            Text("shiftswap.")
                .font(.system(size: 30, design: .serif))
                .tracking(-1.2)
                .foregroundStyle(AppTheme.burgundy)

            Spacer()

            Button {
                focusedField = nil
                if isAddingAnother {
                    dismiss()
                } else {
                    session.signOut()
                }
            } label: {

                HStack(spacing: 6) {

                    Text(isAddingAnother ? "Cancel" : "Log out")
                        .font(.caption.weight(.medium))

                    if !isAddingAnother {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .font(.caption)
                    }
                }
                .foregroundStyle(AppTheme.burgundy)
                .padding(10)
                .background(
                    AppTheme.cream,
                    in: Capsule()
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Introduction

    private var introduction: some View {

        VStack(alignment: .leading, spacing: 10) {

            Image(systemName: "building.2")
                .font(.system(size: 25, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 54, height: 54)
                .background(
                    AppTheme.cream,
                    in: RoundedRectangle(cornerRadius: 16)
                )

            Text(isAddingAnother ? "Add a workplace." : "Find your workplace.")
                .font(.system(size: 32, design: .serif))
                .foregroundStyle(AppTheme.burgundy)
                .fixedSize(
                    horizontal: false,
                    vertical: true
                )

            Text(
                "Connect with your team and make scheduling a little easier."
            )
            .font(.subheadline)
            .foregroundStyle(AppTheme.secondary)
            .fixedSize(
                horizontal: false,
                vertical: true
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Workplace Mode

    private var modeSelector: some View {

        HStack(spacing: 12) {

            modeButton(
                title: "Employee",
                subtitle: "Join a workplace",
                icon: "person.2",
                creating: false
            )

            modeButton(
                title: "Manager",
                subtitle: "Create a workplace",
                icon: "briefcase",
                creating: true
            )
        }
        .disabled(session.isWorking)
    }

    private func modeButton(
        title: String,
        subtitle: String,
        icon: String,
        creating: Bool
    ) -> some View {

        let selected = isCreating == creating

        return Button {

            focusedField = nil

            withAnimation(.easeInOut(duration: 0.2)) {
                isCreating = creating
            }

            session.errorMessage = nil

        } label: {

            VStack(alignment: .leading, spacing: 8) {

                HStack {

                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .light))

                    Spacer(minLength: 0)

                    Image(
                        systemName: selected
                        ? "checkmark.circle.fill"
                        : "circle"
                    )
                    .font(.caption)
                }

                Text(title)
                    .font(.system(.headline, design: .serif))

                Text(subtitle)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(
                selected
                ? AppTheme.cream
                : AppTheme.burgundy
            )
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                selected
                ? AppTheme.burgundy
                : Color.white,
                in: RoundedRectangle(cornerRadius: 16)
            )
            .overlay {

                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        AppTheme.burgundy.opacity(0.12),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(
            selected ? .isSelected : []
        )
    }

    // MARK: - Workplace Form

    private var workplaceForm: some View {

        VStack(alignment: .leading, spacing: 18) {

            if isCreating {

                createWorkplaceFields

            } else {

                joinWorkplaceFields
            }

            jobTitleField
        }
        .disabled(session.isWorking)
    }

    // MARK: - Create Workplace

    private var createWorkplaceFields: some View {

        VStack(alignment: .leading, spacing: 8) {

            fieldLabel("Workplace name")

            HStack(spacing: 10) {

                Image(systemName: "building.2")
                    .foregroundStyle(AppTheme.secondary)

                TextField(
                    "e.g. The Corner Café",
                    text: $workplaceName
                )
                .textInputAutocapitalization(.words)
                .focused(
                    $focusedField,
                    equals: .workplace
                )
                .submitLabel(.next)
                .onSubmit {
                    focusedField = .role
                }
            }
            .padding(14)
            .background(fieldBackground)

            Label(
                "You'll become the manager of this workplace.",
                systemImage: "checkmark.shield"
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)

            Text(
                "After creating your workplace, share its invitation code with your employees."
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
    }

    // MARK: - Join Workplace

    private var joinWorkplaceFields: some View {

        VStack(alignment: .leading, spacing: 10) {

            fieldLabel("Invitation code")

            inviteCodeField

            Text(
                "Ask your manager for your team's six-character invitation code."
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
    }

    private var inviteCodeField: some View {

        ZStack {

            HStack(spacing: 8) {

                ForEach(0..<6, id: \.self) { index in

                    let characters = Array(inviteCode)

                    let character = index < characters.count
                        ? String(characters[index])
                        : "–"

                    Text(character)
                        .font(
                            .system(
                                size: 23,
                                weight: .medium,
                                design: .monospaced
                            )
                        )
                        .foregroundStyle(
                            index < characters.count
                            ? AppTheme.burgundy
                            : AppTheme.secondary.opacity(0.5)
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            Color.white,
                            in: RoundedRectangle(cornerRadius: 10)
                        )
                        .overlay {

                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(
                                    focusedField == .code &&
                                    index == inviteCode.count
                                    ? AppTheme.burgundy
                                    : AppTheme.burgundy.opacity(0.12),
                                    lineWidth: 1
                                )
                        }
                }
            }
            .accessibilityHidden(true)

            TextField("", text: $inviteCode)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(Color.clear)
                .tint(Color.clear)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .focused($focusedField, equals: .code)
                .submitLabel(.next)
                .accessibilityLabel("Invitation code")
                .onChange(of: inviteCode) { _, newValue in

                    let cleaned = newValue
                        .uppercased()
                        .filter {
                            $0.isASCII &&
                            ($0.isLetter || $0.isNumber)
                        }

                    inviteCode = String(cleaned.prefix(6))
                }
                .onSubmit {
                    focusedField = .role
                }
                .frame(height: 54)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            focusedField = .code
        }
    }

    // MARK: - Job Title

    private var jobTitleField: some View {

        VStack(alignment: .leading, spacing: 8) {

            fieldLabel("Your job title")

            HStack(spacing: 10) {

                Image(systemName: "person.text.rectangle")
                    .foregroundStyle(AppTheme.secondary)

                TextField(
                    isCreating
                    ? "e.g. General Manager"
                    : "e.g. Server, Barista, Host",
                    text: $role
                )
                .textInputAutocapitalization(.words)
                .focused($focusedField, equals: .role)
                .submitLabel(.done)
                .onSubmit {
                    focusedField = nil
                }
            }
            .padding(14)
            .background(fieldBackground)

            Text(
                "This helps your team identify which shifts you can cover."
            )
            .font(.caption)
            .foregroundStyle(AppTheme.secondary)
        }
    }

    // MARK: - Shared Field Styling

    private func fieldLabel(_ title: String) -> some View {

        Text(title)
            .font(.subheadline.weight(.medium))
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

            HStack(spacing: 10) {

                if session.isWorking {

                    ProgressView()
                        .tint(AppTheme.cream)

                } else {

                    Text(
                        isCreating
                        ? "Create workplace"
                        : "Join workplace"
                    )
                    .font(.subheadline.weight(.semibold))

                    Image(systemName: "arrow.right")
                        .font(.subheadline)
                }
            }
            .foregroundStyle(AppTheme.cream)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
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

    // MARK: - Submit Action

    private func submit() {

        guard canSubmit else { return }

        focusedField = nil

        let cleanRole = role.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if isCreating {

            session.createWorkplace(
                name: workplaceName,
                role: cleanRole
            )

        } else {

            session.joinWorkplace(
                code: inviteCode,
                role: cleanRole
            )
        }
    }

    // MARK: - Footer

    private var footer: some View {

        VStack(spacing: 8) {

            Rectangle()
                .fill(AppTheme.burgundy.opacity(0.12))
                .frame(height: 1)

            Text("Better schedules. Better together.")
                .font(
                    .system(.caption, design: .serif)
                    .italic()
                )
                .foregroundStyle(AppTheme.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }
}
