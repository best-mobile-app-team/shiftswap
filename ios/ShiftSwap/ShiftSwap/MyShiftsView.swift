//
//  MyShiftsView.swift
//  ShiftSwap
//
//  My Shifts: everything you posted and everything you claimed, in one place.
//

import SwiftUI

struct MyShiftsView: View {

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    @State private var showClaimed = false

    private var shifts: [Shift] {
        guard let uid = session.user?.id else { return [] }
        return showClaimed ? shiftStore.claimed(by: uid) : shiftStore.posted(by: uid)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Show", selection: $showClaimed) {
                        Text("Posted").tag(false)
                        Text("Claimed").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                }

                Section {
                    if shifts.isEmpty {
                        ContentUnavailableView(
                            showClaimed ? "No claimed shifts" : "No posted shifts",
                            systemImage: showClaimed ? "hand.raised" : "tray",
                            description: Text(showClaimed
                                              ? "Shifts you pick up from the feed show up here."
                                              : "Shifts you post for coverage show up here.")
                        )
                    } else {
                        ForEach(shifts) { shift in
                            NavigationLink(value: shift.id) {
                                ShiftRow(shift: shift)
                            }
                            .opacity(shift.isPast ? 0.5 : 1)
                        }
                    }
                }
            }
            .navigationTitle("My Shifts")
            .navigationDestination(for: String.self) { shiftId in
                ShiftDetailView(shiftId: shiftId)
            }
        }
    }
}
