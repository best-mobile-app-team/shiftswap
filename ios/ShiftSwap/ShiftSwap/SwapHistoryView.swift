
import SwiftUI

struct SwapHistoryView: View {

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    var body: some View {

        ScrollView(.vertical, showsIndicators: true) {

            VStack(alignment: .leading, spacing: 20) {

                header

                if shiftStore.swapHistory.isEmpty {
                    emptyState
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(shiftStore.swapHistory) { shift in
                            swapCard(shift)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Swap history")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    // MARK: - Header

    private var header: some View {

        VStack(alignment: .leading, spacing: 6) {

            Text("Swap history.")
                .font(.system(size: 34, design: .serif))
                .tracking(-1.2)
                .foregroundStyle(AppTheme.burgundy)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondary)
        }
    }

    private var subtitle: String {

        let count = shiftStore.swapHistory.count
        let place = session.workplace?.name ?? "your workplace"

        return count == 1
            ? "1 completed swap at \(place)."
            : "\(count) completed swaps at \(place)."
    }

    // MARK: - Swap Card

    private func swapCard(_ shift: Shift) -> some View {

        NavigationLink(value: shift.id) {

            VStack(alignment: .leading, spacing: 10) {

                HStack(alignment: .firstTextBaseline) {

                    Text("\(shift.dayText) · \(shift.timeText)")
                        .font(.system(.headline, design: .serif))
                        .foregroundStyle(AppTheme.burgundy)

                    Spacer(minLength: 8)

                    statusBadge(isPast: shift.isPast)
                }

                Text(shift.role)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(AppTheme.secondary)

                HStack(spacing: 6) {

                    Text(name(shift.postedByName, id: shift.postedBy))

                    Image(systemName: "arrow.right")
                        .font(.caption)

                    Text("covered by \(name(shift.claimedByName, id: shift.claimedBy))")
                }
                .font(.subheadline)
                .foregroundStyle(AppTheme.burgundy)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(AppTheme.burgundy.opacity(0.08), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func name(_ displayName: String?, id: String?) -> String {

        if let id, id == session.user?.id {
            return "You"
        }

        let trimmed = displayName?.trimmingCharacters(in: .whitespaces) ?? ""
        return trimmed.isEmpty ? "A coworker" : trimmed
    }

    private func statusBadge(isPast: Bool) -> some View {

        Text(isPast ? "Completed" : "Upcoming")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(isPast ? AppTheme.burgundy : AppTheme.cream)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                isPast ? AppTheme.cream : AppTheme.burgundy,
                in: Capsule()
            )
    }

    // MARK: - Empty State

    private var emptyState: some View {

        VStack(spacing: 12) {

            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(AppTheme.burgundy)
                .frame(width: 58, height: 58)
                .background(AppTheme.cream, in: Circle())

            Text("No swaps yet")
                .font(.system(.title2, design: .serif))
                .foregroundStyle(AppTheme.burgundy)

            Text("Shifts a manager approves for coverage will appear here.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18))
    }
}
