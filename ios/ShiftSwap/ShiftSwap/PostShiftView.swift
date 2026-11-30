//
//  PostShiftView.swift
//  ShiftSwap
//
//  Post a shift you need covered: date, start, end, role and an optional note.
//

import SwiftUI

struct PostShiftView: View {

    var onPosted: () -> Void = {}

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    @State private var day = Date()
    @State private var start = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var end = Calendar.current.date(bySettingHour: 17, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var role = ""
    @State private var note = ""
    @State private var isPosting = false

    /// Start and end on the chosen day. An end time earlier than the start
    /// means an overnight shift, so it rolls into the next day.
    private var startDate: Date { combine(day, start) }
    private var endDate: Date {
        let sameDay = combine(day, end)
        return sameDay > startDate ? sameDay : Calendar.current.date(byAdding: .day, value: 1, to: sameDay) ?? sameDay
    }

    private var canPost: Bool {
        !role.trimmingCharacters(in: .whitespaces).isEmpty && endDate > Date() && !isPosting
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("When") {
                    DatePicker("Date", selection: $day, in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date)
                    DatePicker("Start", selection: $start, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: $end, displayedComponents: .hourAndMinute)
                    if endDate.timeIntervalSince(startDate) > 0 {
                        LabeledContent("Length", value: lengthText)
                    }
                }

                Section("Role needed") {
                    TextField("e.g. Server", text: $role)
                }

                Section("Note (optional)") {
                    TextField("Anything your coworkers should know", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section {
                    Button {
                        post()
                    } label: {
                        Group {
                            if isPosting {
                                ProgressView()
                            } else {
                                Text("Post Shift")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .disabled(!canPost)
                }
            }
            .navigationTitle("Post a Shift")
            .onAppear {
                if role.isEmpty { role = session.user?.role ?? "" }
            }
        }
    }

    private var lengthText: String {
        let hours = endDate.timeIntervalSince(startDate) / 3600
        let rounded = (hours * 2).rounded() / 2
        return rounded == rounded.rounded() ? "\(Int(rounded)) hrs" : "\(rounded) hrs"
    }

    private func post() {
        guard let user = session.user else { return }
        isPosting = true
        shiftStore.post(role: role, start: startDate, end: endDate, note: note, by: user) { success in
            isPosting = false
            if success {
                note = ""
                onPosted()
            }
        }
    }

    private func combine(_ day: Date, _ time: Date) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        let timeParts = calendar.dateComponents([.hour, .minute], from: time)
        components.hour = timeParts.hour
        components.minute = timeParts.minute
        return calendar.date(from: components) ?? day
    }
}
