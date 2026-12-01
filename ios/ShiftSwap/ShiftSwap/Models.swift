//
//  Models.swift
//  ShiftSwap
//
//  Matches the Schema section of the README: User, Workplace, Shift.
//

import Foundation

/// A signed-in person. The document id is the Firebase Auth uid.
struct AppUser: Identifiable, Codable, Hashable {
    let id: String
    var email: String
    var displayName: String
    var workplaceId: String?
    var role: String
    var isManager: Bool
    var memberships: [String: Membership]?

    /// Includes the active workplace for profiles saved before memberships existed.
    var allMemberships: [String: Membership] {
        var all = memberships ?? [:]
        if let workplaceId, all[workplaceId] == nil {
            all[workplaceId] = Membership(role: role, isManager: isManager)
        }
        return all
    }
}

struct Membership: Codable, Hashable {
    var role: String
    var isManager: Bool
}

/// A job site. Coworkers join it with the invite code.
struct Workplace: Identifiable, Codable, Hashable {
    let id: String
    var name: String
    var inviteCode: String

    /// Six characters, no easily confused letters or digits (0/O, 1/I).
    static func makeInviteCode() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).map { _ in alphabet.randomElement()! })
    }
}

enum ShiftStatus: String, Codable {
    case open
    case claimed
    case approved
    case declined
}

/// A shift someone needs covered.
struct Shift: Identifiable, Codable, Hashable {
    let id: String
    var workplaceId: String
    var postedBy: String
    var postedByName: String
    var startTime: Date
    var endTime: Date
    var role: String
    var note: String
    var status: ShiftStatus
    var claimedBy: String?
    var claimedByName: String?
    var createdAt: Date
    /// Set when a manager re-posts an uncovered shift (issue #19).
    var repostedAt: Date? = nil
    var repostCount: Int? = nil

    var isPast: Bool { endTime < Date() }
}

// MARK: - Display helpers

extension Shift {

    /// "Mon, Nov 24"
    var dayText: String {
        startTime.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    /// "9:00 AM - 3:00 PM"
    var timeText: String {
        let start = startTime.formatted(date: .omitted, time: .shortened)
        let end = endTime.formatted(date: .omitted, time: .shortened)
        return "\(start) - \(end)"
    }

    /// "6 hrs" or "6.5 hrs"
    var lengthText: String {
        let hours = endTime.timeIntervalSince(startTime) / 3600
        let rounded = (hours * 2).rounded() / 2
        let number = rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
        return "\(number) \(rounded == 1 ? "hr" : "hrs")"
    }
}
