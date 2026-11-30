//
//  ShiftSwapApp.swift
//  ShiftSwap
//


import SwiftUI
import FirebaseCore

@main
struct ShiftSwapApp: App {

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
                .tint(AppTheme.burgundy)
                .preferredColorScheme(.light)
        }
    }
}

