import Foundation
import FirebaseAuth
import FirebaseFirestore
import Observation

@Observable
class SessionStore {

    enum Phase {
        case loading
        case signedOut
        case needsWorkplace
        case ready
    }

    var state: Phase = .loading
    var user: AppUser?
    var workplace: Workplace?
    var workplaceNames: [String: String] = [:]
    var errorMessage: String?
    var isWorking = false

    // MARK: - Session Configuration

    private let sessionDuration: TimeInterval = 600
    
    private let expirationKey = "sessionExpiration"
    private let sessionUserKey = "sessionUserID"

    var sessionExpiresAt: Date?

    @ObservationIgnored
    private var sessionTimer: Timer?

    @ObservationIgnored
    private var pendingAuthentication = false

    @ObservationIgnored
    private var requestedManagerLogin: Bool?

    @ObservationIgnored
    private var authHandle: AuthStateDidChangeListenerHandle?

    @ObservationIgnored
    private var userListener: ListenerRegistration?

    @ObservationIgnored
    private var pendingDisplayName: String?

    private var db: Firestore {
        Firestore.firestore()
    }

    // MARK: - Initialization

    init() {
        authHandle = Auth.auth()
            .addStateDidChangeListener {
                [weak self] _, firebaseUser in

                guard let self else { return }

                self.userListener?.remove()
                self.userListener = nil

                if let firebaseUser {

                    self.state = .loading

                    if self.pendingAuthentication {

                        self.pendingAuthentication = false

                        self.startSession(
                            uid: firebaseUser.uid
                        )

                    } else {

                        guard self.restoreSession(
                            uid: firebaseUser.uid
                        ) else {
                            self.expireSession()
                            return
                        }
                    }

                    self.listenToProfile(
                        uid: firebaseUser.uid,
                        email: firebaseUser.email ?? ""
                    )

                } else {

                    self.clearSession()
                    self.user = nil
                    self.workplace = nil
                    self.workplaceNames = [:]
                    self.state = .signedOut
                }
            }
    }

    // MARK: - Session Management

    private func startSession(uid: String) {

        let expiration = Date().addingTimeInterval(
            sessionDuration
        )

        sessionExpiresAt = expiration

        UserDefaults.standard.set(
            expiration.timeIntervalSince1970,
            forKey: expirationKey
        )

        UserDefaults.standard.set(
            uid,
            forKey: sessionUserKey
        )

        scheduleExpiration()
    }

    private func restoreSession(uid: String) -> Bool {

        let savedUID = UserDefaults.standard.string(
            forKey: sessionUserKey
        )

        let timestamp = UserDefaults.standard.double(
            forKey: expirationKey
        )

        guard savedUID == uid,
              timestamp > 0 else {
            return false
        }

        let expiration = Date(
            timeIntervalSince1970: timestamp
        )

        guard expiration > Date() else {
            return false
        }

        sessionExpiresAt = expiration

        scheduleExpiration()

        return true
    }

    private func scheduleExpiration() {

        sessionTimer?.invalidate()
        sessionTimer = nil

        guard let expiration = sessionExpiresAt else {
            return
        }

        let remaining = expiration.timeIntervalSinceNow

        guard remaining > 0 else {
            expireSession()
            return
        }

        sessionTimer = Timer.scheduledTimer(
            withTimeInterval: remaining,
            repeats: false
        ) { [weak self] _ in

            DispatchQueue.main.async {
                self?.checkSessionExpiration()
            }
        }
    }

    func checkSessionExpiration() {

        guard Auth.auth().currentUser != nil else {
            return
        }

        guard let expiration = sessionExpiresAt else {
            expireSession()
            return
        }

        if Date() >= expiration {
            expireSession()
        } else {
            scheduleExpiration()
        }
    }

    private func expireSession() {

        signOut()

        errorMessage =
            "Your 10-minute session has expired. Please sign in again."
    }

    private func clearSession() {

        sessionTimer?.invalidate()
        sessionTimer = nil

        sessionExpiresAt = nil
        pendingAuthentication = false
        requestedManagerLogin = nil
        pendingDisplayName = nil

        UserDefaults.standard.removeObject(
            forKey: expirationKey
        )

        UserDefaults.standard.removeObject(
            forKey: sessionUserKey
        )

        UserDefaults.standard.removeObject(
            forKey: "rememberedEmail"
        )
    }

    // MARK: - Authentication

    func signUp(
        name: String,
        email: String,
        password: String
    ) {

        let trimmedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter your name."
            return
        }

        errorMessage = nil
        pendingDisplayName = trimmedName
        pendingAuthentication = true
        requestedManagerLogin = nil

        isWorking = true

        Auth.auth().createUser(
            withEmail: email,
            password: password
        ) { [weak self] _, error in

            guard let self else { return }

            self.isWorking = false

            if let error {

                self.pendingDisplayName = nil
                self.pendingAuthentication = false

                self.errorMessage =
                    error.localizedDescription
            }
        }
    }

    func signIn(
        email: String,
        password: String,
        asManager: Bool? = nil
    ) {

        errorMessage = nil

        pendingAuthentication = true
        requestedManagerLogin = asManager

        isWorking = true

        Auth.auth().signIn(
            withEmail: email,
            password: password
        ) { [weak self] _, error in

            guard let self else { return }

            self.isWorking = false

            if let error {

                self.pendingAuthentication = false
                self.requestedManagerLogin = nil

                self.errorMessage =
                    error.localizedDescription
            }
        }
    }

    func signOut() {

        do {

            try Auth.auth().signOut()

            userListener?.remove()
            userListener = nil

            clearSession()

            user = nil
            workplace = nil
            workplaceNames = [:]
            isWorking = false

            state = .signedOut

        } catch {

            errorMessage =
                error.localizedDescription
        }
    }

    // MARK: - Workplace Management

    func createWorkplace(
        name: String,
        role: String
    ) {

        checkSessionExpiration()

        guard let user else { return }

        let trimmed = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmed.isEmpty else {
            errorMessage =
                "Please enter a workplace name."
            return
        }

        let workplace = Workplace(
            id: UUID().uuidString,
            name: trimmed,
            inviteCode: Workplace.makeInviteCode()
        )

        isWorking = true

        do {

            try db.collection("workplaces")
                .document(workplace.id)
                .setData(from: workplace) {
                    [weak self] error in

                    guard let self else { return }

                    guard Auth.auth().currentUser?.uid
                            == user.id else {
                        return
                    }

                    if let error {

                        self.isWorking = false

                        self.errorMessage =
                            error.localizedDescription

                        return
                    }

                    self.activate(
                        workplace.id,
                        Membership(
                            role: role.trimmingCharacters(
                                in: .whitespaces
                            ),
                            isManager: true
                        ),
                        for: user
                    )
                }

        } catch {

            isWorking = false

            errorMessage =
                error.localizedDescription
        }
    }

    func joinWorkplace(
        code: String,
        role: String
    ) {

        checkSessionExpiration()

        guard let user else { return }

        let cleaned = code.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).uppercased()

        guard cleaned.count == 6 else {
            errorMessage =
                "Invite codes are 6 characters."
            return
        }

        isWorking = true

        db.collection("workplaces")
            .whereField(
                "inviteCode",
                isEqualTo: cleaned
            )
            .limit(to: 1)
            .getDocuments {
                [weak self] snapshot, error in

                guard let self else { return }

                guard Auth.auth().currentUser?.uid
                        == user.id else {
                    return
                }

                if let error {

                    self.isWorking = false

                    self.errorMessage =
                        error.localizedDescription

                    return
                }

                guard let document =
                        snapshot?.documents.first else {

                    self.isWorking = false

                    self.errorMessage =
                        "No workplace found with code \(cleaned)."

                    return
                }

                if let existing =
                        user.allMemberships[document.documentID] {

                    self.activate(
                        document.documentID,
                        existing,
                        for: user
                    )

                    return
                }

                self.activate(
                    document.documentID,
                    Membership(
                        role: role.trimmingCharacters(
                            in: .whitespaces
                        ),
                        isManager: false
                    ),
                    for: user
                )
            }
    }

    func switchWorkplace(to workplaceId: String) {

        checkSessionExpiration()

        guard let user,
              workplaceId != user.workplaceId,
              let membership =
                user.allMemberships[workplaceId] else {
            return
        }

        isWorking = true

        activate(workplaceId, membership, for: user)
    }

    /// Moves to another workplace the user belongs to, if any.
    func leaveWorkplace() {

        checkSessionExpiration()

        guard let user,
              let leaving = user.workplaceId else {
            return
        }

        var remaining = user.allMemberships
        remaining[leaving] = nil

        var fields: [String: Any] = [
            "memberships.\(leaving)": FieldValue.delete()
        ]

        fields.merge(
            legacyMembershipFields(for: user, excluding: leaving)
        ) { current, _ in current }

        if let nextId = remaining.keys.sorted().first,
           let next = remaining[nextId] {

            fields["workplaceId"] = nextId
            fields["role"] = next.role
            fields["isManager"] = next.isManager

        } else {

            fields["workplaceId"] = NSNull()
            fields["role"] = ""
            fields["isManager"] = false
        }

        updateProfile(uid: user.id, fields: fields)
    }

    // MARK: - Memberships

    private func activate(
        _ workplaceId: String,
        _ membership: Membership,
        for user: AppUser
    ) {

        var fields: [String: Any] = [
            "workplaceId": workplaceId,
            "role": membership.role,
            "isManager": membership.isManager,
            "memberships.\(workplaceId)": [
                "role": membership.role,
                "isManager": membership.isManager
            ]
        ]

        fields.merge(
            legacyMembershipFields(for: user, excluding: workplaceId)
        ) { current, _ in current }

        updateProfile(uid: user.id, fields: fields)
    }

    /// Saves an older profile's only workplace into memberships before it is replaced.
    private func legacyMembershipFields(
        for user: AppUser,
        excluding workplaceId: String
    ) -> [String: Any] {

        guard let current = user.workplaceId,
              current != workplaceId,
              user.memberships?[current] == nil else {
            return [:]
        }

        return [
            "memberships.\(current)": [
                "role": user.role,
                "isManager": user.isManager
            ]
        ]
    }

    private func loadWorkplaceNames(ids: [String]) {

        let missing = ids.filter {
            workplaceNames[$0] == nil
        }

        guard !missing.isEmpty else { return }

        db.collection("workplaces")
            .whereField(
                FieldPath.documentID(),
                in: Array(missing.prefix(30))
            )
            .getDocuments { [weak self] snapshot, _ in

                guard let self, let snapshot else { return }

                for document in snapshot.documents {
                    self.workplaceNames[document.documentID] =
                        document.data()["name"] as? String
                }
            }
    }

    // MARK: - User Profile

    private func listenToProfile(
        uid: String,
        email: String
    ) {

        userListener = db.collection("users")
            .document(uid)
            .addSnapshotListener {
                [weak self] snapshot, error in

                guard let self else { return }

                guard Auth.auth().currentUser?.uid
                        == uid else {
                    return
                }

                self.checkSessionExpiration()

                guard Auth.auth().currentUser?.uid
                        == uid else {
                    return
                }

                if let error {

                    self.errorMessage =
                        error.localizedDescription

                    return
                }

                guard let snapshot else { return }

                // Create a profile for a new account.

                guard snapshot.exists else {

                    let name =
                        self.pendingDisplayName ??
                        email.components(
                            separatedBy: "@"
                        ).first ??
                        "New user"

                    self.pendingDisplayName = nil

                    let profile = AppUser(
                        id: uid,
                        email: email,
                        displayName: name,
                        workplaceId: nil,
                        role: "",
                        isManager: false
                    )

                    do {

                        try self.db.collection("users")
                            .document(uid)
                            .setData(from: profile)

                    } catch {

                        self.errorMessage =
                            error.localizedDescription
                    }

                    return
                }

                do {

                    let profile = try snapshot.data(
                        as: AppUser.self
                    )

                    // Verify the requested login role
                    // against the saved user profile.

                    if let requestedRole =
                            self.requestedManagerLogin {

                        if profile.workplaceId != nil {

                            if requestedRole != profile.isManager,
                               let match = profile.allMemberships
                                .sorted(by: { $0.key < $1.key })
                                .first(where: {
                                    $0.value.isManager == requestedRole
                                }) {

                                self.requestedManagerLogin = nil

                                self.activate(
                                    match.key,
                                    match.value,
                                    for: profile
                                )

                                return
                            }

                            if requestedRole != profile.isManager {

                                let actualRole =
                                    profile.isManager
                                    ? "manager"
                                    : "employee"

                                self.signOut()

                                self.errorMessage =
                                    "This account is registered as a \(actualRole). Please select the correct login option."

                                return
                            }
                        }

                        self.requestedManagerLogin = nil
                    }

                    self.user = profile

                    self.loadWorkplaceNames(
                        ids: Array(profile.allMemberships.keys)
                    )

                    if let workplaceId =
                            profile.workplaceId {

                        self.loadWorkplace(
                            id: workplaceId
                        )

                    } else {

                        self.workplace = nil
                        self.state = .needsWorkplace
                    }

                } catch {

                    self.errorMessage =
                        "Could not read your profile: \(error.localizedDescription)"
                }
            }
    }

    // MARK: - Load Workplace

    private func loadWorkplace(id: String) {

        guard let uid =
                Auth.auth().currentUser?.uid else {
            return
        }

        if workplace?.id == id {

            state = .ready
            return
        }

        db.collection("workplaces")
            .document(id)
            .getDocument {
                [weak self] snapshot, error in

                guard let self else { return }

                guard Auth.auth().currentUser?.uid
                        == uid else {
                    return
                }

                guard self.user?.workplaceId == id else {
                    return
                }

                self.checkSessionExpiration()

                guard Auth.auth().currentUser?.uid
                        == uid else {
                    return
                }

                self.isWorking = false

                if let error {

                    self.errorMessage =
                        error.localizedDescription

                    return
                }

                do {

                    if let snapshot, snapshot.exists {

                        let workplace = try snapshot.data(
                            as: Workplace.self
                        )

                        self.workplace = workplace
                        self.workplaceNames[workplace.id] =
                            workplace.name

                        self.state = .ready

                    } else {

                        self.workplace = nil
                        self.state = .needsWorkplace
                    }

                } catch {

                    self.errorMessage =
                        "Could not read your workplace: \(error.localizedDescription)"
                }
            }
    }

    // MARK: - Update Profile

    private func updateProfile(
        uid: String,
        fields: [String: Any]
    ) {

        guard Auth.auth().currentUser?.uid
                == uid else {
            return
        }

        db.collection("users")
            .document(uid)
            .updateData(fields) {
                [weak self] error in

                guard let self else { return }

                guard Auth.auth().currentUser?.uid
                        == uid else {
                    return
                }

                self.isWorking = false

                if let error {

                    self.errorMessage =
                        error.localizedDescription
                }
            }
    }
}
