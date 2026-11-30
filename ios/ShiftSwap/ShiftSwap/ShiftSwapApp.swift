//
//  ShiftSwapApp.swift
//  ShiftSwap
//

import SwiftUI
import FirebaseCore

@main
struct ShiftSwapApp: App {

    // Both stores touch Firebase in their initializers, so they are created
    // inside init() after FirebaseApp.configure(), never as default values.
    @State private var session: SessionStore
    @State private var shiftStore: ShiftStore

    init() {
        FirebaseApp.configure()
        _session = State(initialValue: SessionStore())
        _shiftStore = State(initialValue: ShiftStore())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(shiftStore)
        }
    }
}
