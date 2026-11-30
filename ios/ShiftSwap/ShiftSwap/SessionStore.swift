//
//  SessionStore.swift
//  ShiftSwap
//
//  Owns sign-in state, the current user's profile and their workplace.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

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
    var errorMessage: String?
    var isWorking = false

    @ObservationIgnored private var authHandle: AuthStateDidChangeListenerHandle?
    @ObservationIgnored private var userListener: ListenerRegistration?
    /// Name typed on the sign-up form, used when the profile document is first created.
    @ObservationIgnored private var pendingDisplayName: String?

    private var db: Firestore { Firestore.firestore() }

    init() {
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, firebaseUser in
            guard let self else { return }
            self.userListener?.remove()
            self.userListener = nil

            if let firebaseUser {
                self.state = .loading
                self.listenToProfile(uid: firebaseUser.uid, email: firebaseUser.email ?? "")
            } else {
                self.user = nil
                self.workplace = nil
                self.state = .signedOut
            }
        }
    }

    // MARK: - Auth

    func signUp(name: String, email: String, password: String) {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else {
            errorMessage = "Please enter your name."
            return
        }
        pendingDisplayName = trimmedName
        isWorking = true
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] _, error in
            guard let self else { return }
            self.isWorking = false
            if let error {
                self.pendingDisplayName = nil
                self.errorMessage = error.localizedDescription
            }
            // On success the auth listener fires and creates the profile document.
        }
    }

    func signIn(email: String, password: String) {
        isWorking = true
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] _, error in
            guard let self else { return }
            self.isWorking = false
            if let error {
                self.errorMessage = error.localizedDescription
            }
        }
    }

    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Workplace

    /// Creates a new workplace and makes the current user its manager.
    func createWorkplace(name: String, role: String) {
        guard let user else { return }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            errorMessage = "Please enter a workplace name."
            return
        }

        let workplace = Workplace(id: UUID().uuidString, name: trimmed, inviteCode: Workplace.makeInviteCode())
        isWorking = true
        do {
            try db.collection("workplaces").document(workplace.id).setData(from: workplace) { [weak self] error in
                guard let self else { return }
                if let error {
                    self.isWorking = false
                    self.errorMessage = error.localizedDescription
                    return
                }
                self.updateProfile(uid: user.id, fields: [
                    "workplaceId": workplace.id,
                    "role": role.trimmingCharacters(in: .whitespaces),
                    "isManager": true
                ])
            }
        } catch {
            isWorking = false
            errorMessage = error.localizedDescription
        }
    }

    /// Joins an existing workplace by its invite code.
    func joinWorkplace(code: String, role: String) {
        guard let user else { return }
        let cleaned = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard cleaned.count == 6 else {
            errorMessage = "Invite codes are 6 characters."
            return
        }

        isWorking = true
        db.collection("workplaces")
            .whereField("inviteCode", isEqualTo: cleaned)
            .limit(to: 1)
            .getDocuments { [weak self] snapshot, error in
                guard let self else { return }
                if let error {
                    self.isWorking = false
                    self.errorMessage = error.localizedDescription
                    return
                }
                guard let document = snapshot?.documents.first else {
                    self.isWorking = false
                    self.errorMessage = "No workplace found with code \(cleaned)."
                    return
                }
                self.updateProfile(uid: user.id, fields: [
                    "workplaceId": document.documentID,
                    "role": role.trimmingCharacters(in: .whitespaces),
                    "isManager": false
                ])
            }
    }

    func leaveWorkplace() {
        guard let user else { return }
        updateProfile(uid: user.id, fields: ["workplaceId": NSNull(), "isManager": false])
    }

    // MARK: - Private

    /// Live listener on users/{uid}. Drives the app's state.
    private func listenToProfile(uid: String, email: String) {
        userListener = db.collection("users").document(uid).addSnapshotListener { [weak self] snapshot, error in
            guard let self else { return }
            if let error {
                self.errorMessage = error.localizedDescription
                return
            }
            guard let snapshot else { return }

            // First sign-in after sign-up: create the profile document.
            guard snapshot.exists else {
                let name = self.pendingDisplayName ?? email.components(separatedBy: "@").first ?? "New user"
                self.pendingDisplayName = nil
                let profile = AppUser(id: uid, email: email, displayName: name,
                                      workplaceId: nil, role: "", isManager: false)
                do {
                    try self.db.collection("users").document(uid).setData(from: profile)
                } catch {
                    self.errorMessage = error.localizedDescription
                }
                return
            }

            do {
                let profile = try snapshot.data(as: AppUser.self)
                self.user = profile
                if let workplaceId = profile.workplaceId {
                    self.loadWorkplace(id: workplaceId)
                } else {
                    self.workplace = nil
                    self.state = .needsWorkplace
                }
            } catch {
                self.errorMessage = "Could not read your profile: \(error.localizedDescription)"
            }
        }
    }

    private func loadWorkplace(id: String) {
        if workplace?.id == id {
            state = .ready
            return
        }
        db.collection("workplaces").document(id).getDocument { [weak self] snapshot, error in
            guard let self else { return }
            self.isWorking = false
            if let error {
                self.errorMessage = error.localizedDescription
                return
            }
            do {
                if let snapshot, snapshot.exists {
                    self.workplace = try snapshot.data(as: Workplace.self)
                    self.state = .ready
                } else {
                    self.state = .needsWorkplace
                }
            } catch {
                self.errorMessage = "Could not read your workplace: \(error.localizedDescription)"
            }
        }
    }

    private func updateProfile(uid: String, fields: [String: Any]) {
        db.collection("users").document(uid).updateData(fields) { [weak self] error in
            guard let self else { return }
            self.isWorking = false
            if let error {
                self.errorMessage = error.localizedDescription
            }
            // The profile listener picks up the change and moves the app to .ready.
        }
    }
}
