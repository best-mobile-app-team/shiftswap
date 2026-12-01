
import Foundation
import Observation
import FirebaseAuth
import FirebaseFirestore

@Observable
class ShiftStore {

    var shifts: [Shift] = []
    var errorMessage: String?

    var isLoading = false

    @ObservationIgnored
    private var listener: ListenerRegistration?

    @ObservationIgnored
    private var workplaceId: String?

    @ObservationIgnored
    private var listenerToken = UUID()

    @ObservationIgnored
    private var activeActions: Set<String> = []

    private var db: Firestore {
        Firestore.firestore()
    }

    private var collection: CollectionReference {
        db.collection("shifts")
    }

    // MARK: - Listening

    func start(workplaceId: String) {

        guard workplaceId != self.workplaceId else {
            return
        }

        stop()

        self.workplaceId = workplaceId
        self.isLoading = true

        let token = UUID()
        listenerToken = token

        listener = collection
            .whereField(
                "workplaceId",
                isEqualTo: workplaceId
            )
            .addSnapshotListener { [weak self] snapshot, error in

                DispatchQueue.main.async {

                    guard let self,
                          self.listenerToken == token,
                          self.workplaceId == workplaceId else {
                        return
                    }

                    self.isLoading = false

                    if let error {

                        self.errorMessage =
                            "Could not load shifts: \(error.localizedDescription)"

                        return
                    }

                    guard let snapshot else {
                        return
                    }

                    let decoded = snapshot.documents.compactMap {
                        document -> Shift? in

                        do {

                            return try document.data(
                                as: Shift.self
                            )

                        } catch {

                            print(
                                "Could not decode shift \(document.documentID): \(error)"
                            )

                            return nil
                        }
                    }

                    self.shifts = decoded.sorted {
                        $0.startTime < $1.startTime
                    }
                }
            }
    }

    func stop() {

        listener?.remove()

        listener = nil
        workplaceId = nil

        listenerToken = UUID()

        shifts = []
        activeActions = []

        isLoading = false
        errorMessage = nil
    }

    // MARK: - Derived Lists

    var openShifts: [Shift] {

        shifts
            .filter {
                $0.status == .open &&
                $0.startTime > Date()
            }
            .sorted {
                $0.startTime < $1.startTime
            }
    }

    var awaitingApproval: [Shift] {

        shifts
            .filter {
                $0.status == .claimed &&
                $0.startTime > Date()
            }
            .sorted {
                $0.startTime < $1.startTime
            }
    }

    var urgentShifts: [Shift] {

        openShifts.filter {

            let remaining =
                $0.startTime.timeIntervalSinceNow

            return remaining > 0 &&
                   remaining <= 86400
        }
    }

    var coveredShifts: [Shift] {

        shifts.filter {
            $0.status == .approved
        }
    }

    var swapHistory: [Shift] {

        Array(
            coveredShifts
                .filter { $0.claimedBy != nil }
                .sorted { $0.startTime > $1.startTime }
                .prefix(50)
        )
    }

    var pastShifts: [Shift] {

        shifts
            .filter {
                $0.isPast
            }
            .sorted {
                $0.startTime > $1.startTime
            }
    }

    func posted(by uid: String) -> [Shift] {

        shifts
            .filter {
                $0.postedBy == uid
            }
            .sorted {
                $0.startTime < $1.startTime
            }
    }

    func claimed(by uid: String) -> [Shift] {

        shifts
            .filter {
                $0.claimedBy == uid
            }
            .sorted {
                $0.startTime < $1.startTime
            }
    }

    func shift(id: String) -> Shift? {

        shifts.first {
            $0.id == id
        }
    }

    // MARK: - Post Shift

    func post(
        role: String,
        start: Date,
        end: Date,
        note: String,
        by user: AppUser,
        completion: @escaping (Bool) -> Void
    ) {

        errorMessage = nil

        guard Auth.auth().currentUser?.uid == user.id else {

            errorMessage = "Please sign in again."

            completion(false)
            return
        }

        guard let workplaceId = user.workplaceId,
              workplaceId == self.workplaceId else {

            errorMessage =
                "You must join a workplace before posting shifts."

            completion(false)
            return
        }

        let cleanRole = role.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let cleanNote = note.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanRole.isEmpty else {

            errorMessage = "Please enter a job title."

            completion(false)
            return
        }

        guard start > Date() else {

            errorMessage =
                "The shift must start in the future."

            completion(false)
            return
        }

        guard end > start else {

            errorMessage =
                "The end time must be after the start time."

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

            role: cleanRole,

            note: cleanNote,

            status: .open,

            claimedBy: nil,

            claimedByName: nil,

            createdAt: Date()
        )

        let token = listenerToken

        do {

            try collection
                .document(shift.id)
                .setData(from: shift) { [weak self] error in

                    DispatchQueue.main.async {

                        guard let self,
                              self.listenerToken == token else {

                            completion(false)
                            return
                        }

                        if let error {

                            self.errorMessage =
                                "Could not post shift: \(error.localizedDescription)"
                        }

                        completion(error == nil)
                    }
                }

        } catch {

            errorMessage =
                "Could not post shift: \(error.localizedDescription)"

            completion(false)
        }
    }

    // MARK: - Claim Shift

    func claim(
        _ shift: Shift,
        by user: AppUser
    ) {

        guard Auth.auth().currentUser?.uid == user.id else {

            errorMessage = "Please sign in again."
            return
        }

        performTransaction(
            shift: shift,
            action: .claim
        )
    }

    // MARK: - Approve Shift

    func approve(_ shift: Shift) {

        performTransaction(
            shift: shift,
            action: .approve
        )
    }

    // MARK: - Decline Shift

    func decline(_ shift: Shift) {

        performTransaction(
            shift: shift,
            action: .decline
        )
    }

    // MARK: - Remove Shift

    func cancel(_ shift: Shift) {

        performTransaction(
            shift: shift,
            action: .remove
        )
    }

    // MARK: - Re-post Uncovered Shift (#19)

    /// Managers can re-post an open shift that is still uncovered
    /// within 24 hours. It moves to the top of everyone's feed.
    func repost(_ shift: Shift) {

        performTransaction(
            shift: shift,
            action: .repost
        )
    }

    /// Open shifts starting within 24 hours, re-posted ones last
    /// so the manager sees the ones still needing attention first.
    var uncoveredSoon: [Shift] {

        urgentShifts.sorted {
            ($0.repostedAt ?? .distantPast) < ($1.repostedAt ?? .distantPast)
        }
    }

    // MARK: - Transaction Actions

    private enum Action {

        case claim
        case approve
        case decline
        case remove
        case repost

        var failureMessage: String {

            switch self {

            case .claim:
                return "Could not claim shift"

            case .approve:
                return "Could not approve request"

            case .decline:
                return "Could not decline request"

            case .remove:
                return "Could not remove shift"

            case .repost:
                return "Could not re-post shift"
            }
        }
    }

    // MARK: - Atomic Firestore Transactions

    private func performTransaction(
        shift: Shift,
        action: Action
    ) {

        errorMessage = nil

        guard let uid = Auth.auth().currentUser?.uid else {

            errorMessage = "Please sign in again."
            return
        }

        guard let currentWorkplaceId = workplaceId,
              shift.workplaceId == currentWorkplaceId else {

            errorMessage =
                "This shift does not belong to your workplace."

            return
        }

        guard !activeActions.contains(shift.id) else {
            return
        }

        activeActions.insert(shift.id)

        let token = listenerToken

        let shiftRef = collection.document(shift.id)

        let userRef = db
            .collection("users")
            .document(uid)

        db.runTransaction({ transaction, errorPointer -> Any? in

            do {

                // Read the latest shift and user profile
                // before making any changes.

                let shiftSnapshot =
                    try transaction.getDocument(shiftRef)

                let userSnapshot =
                    try transaction.getDocument(userRef)

                guard shiftSnapshot.exists else {

                    throw Self.makeError(
                        "This shift no longer exists."
                    )
                }

                guard userSnapshot.exists else {

                    throw Self.makeError(
                        "Your account profile could not be found."
                    )
                }

                let currentShift = try shiftSnapshot.data(
                    as: Shift.self
                )

                let currentUser = try userSnapshot.data(
                    as: AppUser.self
                )

                // Verify workplace membership.

                guard currentUser.id == uid,
                      currentUser.workplaceId == currentShift.workplaceId,
                      currentShift.workplaceId == currentWorkplaceId else {

                    throw Self.makeError(
                        "You do not have access to this workplace."
                    )
                }

                switch action {

                // MARK: Claim

                case .claim:

                    guard currentShift.status == .open else {

                        throw Self.makeError(
                            "Someone already claimed this shift."
                        )
                    }

                    guard currentShift.postedBy != uid else {

                        throw Self.makeError(
                            "You cannot claim your own shift."
                        )
                    }

                    guard currentShift.startTime > Date() else {

                        throw Self.makeError(
                            "This shift has already started."
                        )
                    }

                    transaction.updateData(

                        [
                            "status":
                                ShiftStatus.claimed.rawValue,

                            "claimedBy":
                                uid,

                            "claimedByName":
                                currentUser.displayName
                        ],

                        forDocument: shiftRef
                    )

                // MARK: Approve

                case .approve:

                    guard currentUser.isManager else {

                        throw Self.makeError(
                            "Only managers can approve shifts."
                        )
                    }

                    guard currentShift.status == .claimed,
                          currentShift.claimedBy != nil else {

                        throw Self.makeError(
                            "This request is no longer awaiting approval."
                        )
                    }

                    guard currentShift.claimedBy == shift.claimedBy else {

                        throw Self.makeError(
                            "The coverage request has changed. Please review it again."
                        )
                    }

                    guard currentShift.startTime > Date() else {

                        throw Self.makeError(
                            "This shift has already started."
                        )
                    }

                    transaction.updateData(

                        [
                            "status":
                                ShiftStatus.approved.rawValue
                        ],

                        forDocument: shiftRef
                    )

                // MARK: Decline

                case .decline:

                    guard currentUser.isManager else {

                        throw Self.makeError(
                            "Only managers can decline shifts."
                        )
                    }

                    guard currentShift.status == .claimed,
                          currentShift.claimedBy != nil else {

                        throw Self.makeError(
                            "This request is no longer awaiting approval."
                        )
                    }

                    guard currentShift.claimedBy == shift.claimedBy else {

                        throw Self.makeError(
                            "The coverage request has changed. Please review it again."
                        )
                    }

                    guard currentShift.startTime > Date() else {

                        throw Self.makeError(
                            "This shift has already started."
                        )
                    }

                    // Reopen the shift so another employee
                    // can request coverage.

                    transaction.updateData(

                        [
                            "status":
                                ShiftStatus.open.rawValue,

                            "claimedBy":
                                NSNull(),

                            "claimedByName":
                                NSNull()
                        ],

                        forDocument: shiftRef
                    )

                // MARK: Re-post (#19)

                case .repost:

                    guard currentUser.isManager else {

                        throw Self.makeError(
                            "Only managers can re-post shifts."
                        )
                    }

                    guard currentShift.status == .open else {

                        throw Self.makeError(
                            "This shift is already covered or pending."
                        )
                    }

                    guard currentShift.startTime > Date() else {

                        throw Self.makeError(
                            "This shift has already started."
                        )
                    }

                    transaction.updateData(

                        [
                            "repostedAt":
                                Timestamp(date: Date()),

                            "repostCount":
                                FieldValue.increment(Int64(1))
                        ],

                        forDocument: shiftRef
                    )

                // MARK: Remove

                case .remove:

                    guard currentShift.postedBy == uid else {

                        throw Self.makeError(
                            "You can only remove shifts you posted."
                        )
                    }

                    guard currentShift.status == .open else {

                        throw Self.makeError(
                            "This shift cannot be removed because someone has claimed it."
                        )
                    }

                    guard !currentShift.isPast else {

                        throw Self.makeError(
                            "Past shifts are retained in your history."
                        )
                    }

                    transaction.deleteDocument(shiftRef)
                }

                return true

            } catch {

                errorPointer?.pointee = error as NSError

                return nil
            }

        }, completion: { [weak self] _, error in

            DispatchQueue.main.async {

                guard let self,
                      self.listenerToken == token else {
                    return
                }

                self.activeActions.remove(shift.id)

                if let error {

                    self.errorMessage =
                        "\(action.failureMessage): \(error.localizedDescription)"
                }
            }
        })
    }

    // MARK: - Error Helper

    private static func makeError(
        _ message: String
    ) -> NSError {

        NSError(

            domain: "ShiftSwap",

            code: 1,

            userInfo: [

                NSLocalizedDescriptionKey: message
            ]
        )
    }
}
