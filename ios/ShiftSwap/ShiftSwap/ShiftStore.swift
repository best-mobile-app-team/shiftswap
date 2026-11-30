//
//  ShiftStore.swift
//  ShiftSwap
//
//  Keeps every shift for the current workplace in sync with Firestore and
//  performs the post / claim / approve / decline actions.
//
//  One listener on shifts where workplaceId == current workplace. Sorting and
//  filtering happen in Swift, so no composite Firestore index is needed.
//

import Foundation
import FirebaseFirestore

@Observable
class ShiftStore {

    var shifts: [Shift] = []
    var errorMessage: String?

    @ObservationIgnored private var listener: ListenerRegistration?
    @ObservationIgnored private var workplaceId: String?

    private var db: Firestore { Firestore.firestore() }
    private var collection: CollectionReference { db.collection("shifts") }

    // MARK: - Listening

    func start(workplaceId: String) {
        guard workplaceId != self.workplaceId else { return }
        stop()
        self.workplaceId = workplaceId

        listener = collection
            .whereField("workplaceId", isEqualTo: workplaceId)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                if let error {
                    self.errorMessage = "Could not load shifts: \(error.localizedDescription)"
                    return
                }
                let decoded = snapshot?.documents.compactMap { document -> Shift? in
                    do {
                        return try document.data(as: Shift.self)
                    } catch {
                        print("Could not decode shift \(document.documentID): \(error)")
                        return nil
                    }
                } ?? []
                self.shifts = decoded.sorted { $0.startTime < $1.startTime }
            }
    }

    func stop() {
        listener?.remove()
        listener = nil
        workplaceId = nil
        shifts = []
    }

    // MARK: - Derived lists

    /// Feed: open shifts that haven't ended yet, soonest first.
    var openShifts: [Shift] {
        shifts.filter { $0.status == .open && !$0.isPast }
    }

    /// Manager queue: claimed shifts waiting on approve or decline.
    var awaitingApproval: [Shift] {
        shifts.filter { $0.status == .claimed && !$0.isPast }
    }

    func posted(by uid: String) -> [Shift] {
        shifts.filter { $0.postedBy == uid }
    }

    func claimed(by uid: String) -> [Shift] {
        shifts.filter { $0.claimedBy == uid }
    }

    func shift(id: String) -> Shift? {
        shifts.first { $0.id == id }
    }

    // MARK: - Actions

    func post(role: String, start: Date, end: Date, note: String, by user: AppUser, completion: @escaping (Bool) -> Void) {
        guard let workplaceId = user.workplaceId else {
            completion(false)
            return
        }
        let shift = Shift(
            id: UUID().uuidString,
            workplaceId: workplaceId,
            postedBy: user.id,
            postedByName: user.displayName,
            startTime: start,
            endTime: end,
            role: role.trimmingCharacters(in: .whitespaces),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            status: .open,
            claimedBy: nil,
            claimedByName: nil,
            createdAt: Date()
        )
        do {
            try collection.document(shift.id).setData(from: shift) { [weak self] error in
                if let error {
                    self?.errorMessage = "Could not post shift: \(error.localizedDescription)"
                }
                completion(error == nil)
            }
        } catch {
            errorMessage = "Could not post shift: \(error.localizedDescription)"
            completion(false)
        }
    }

    /// Claims an open shift. Re-reads it from the server first so a shift that
    /// a coworker claimed a moment ago isn't claimed twice.
    func claim(_ shift: Shift, by user: AppUser) {
        let ref = collection.document(shift.id)
        ref.getDocument(source: .server) { [weak self] snapshot, error in
            guard let self else { return }
            if let error {
                self.errorMessage = error.localizedDescription
                return
            }
            guard snapshot?.data()?["status"] as? String == ShiftStatus.open.rawValue else {
                self.errorMessage = "Someone already claimed this shift."
                return
            }
            self.update(shift, [
                "status": ShiftStatus.claimed.rawValue,
                "claimedBy": user.id,
                "claimedByName": user.displayName
            ])
        }
    }

    func approve(_ shift: Shift) {
        update(shift, ["status": ShiftStatus.approved.rawValue])
    }

    /// Declining puts the shift back on the feed so someone else can claim it.
    func decline(_ shift: Shift) {
        update(shift, [
            "status": ShiftStatus.open.rawValue,
            "claimedBy": NSNull(),
            "claimedByName": NSNull()
        ])
    }

    /// The poster can take down a shift nobody has claimed yet.
    func cancel(_ shift: Shift) {
        collection.document(shift.id).delete { [weak self] error in
            if let error {
                self?.errorMessage = "Could not remove shift: \(error.localizedDescription)"
            }
        }
    }

    private func update(_ shift: Shift, _ fields: [String: Any]) {
        collection.document(shift.id).updateData(fields) { [weak self] error in
            if let error {
                self?.errorMessage = error.localizedDescription
            }
        }
    }
}
