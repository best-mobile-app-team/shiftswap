//
//  RootView.swift
//  ShiftSwap
//
//  Routes between Login, Join Workplace and the main tabs based on session state.
//

import SwiftUI

struct RootView: View {

    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore

    var body: some View {
        Group {
            switch session.state {
            case .loading:
                ProgressView("Loading...")
            case .signedOut:
                AuthView()
            case .needsWorkplace:
                JoinWorkplaceView()
            case .ready:
                MainTabView()
            }
        }
        .onChange(of: session.user?.workplaceId, initial: true) { _, workplaceId in
            if let workplaceId {
                shiftStore.start(workplaceId: workplaceId)
            } else {
                shiftStore.stop()
            }
        }
        .alert("Something went wrong", isPresented: Binding(
            get: { session.errorMessage != nil || shiftStore.errorMessage != nil },
            set: { if !$0 { session.errorMessage = nil; shiftStore.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(session.errorMessage ?? shiftStore.errorMessage ?? "")
        }
    }
}

struct MainTabView: View {

    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Feed", systemImage: "list.bullet.rectangle", value: 0) {
                FeedView()
            }
            Tab("Post", systemImage: "plus.circle", value: 1) {
                PostShiftView(onPosted: { selectedTab = 0 })
            }
            Tab("My Shifts", systemImage: "calendar", value: 2) {
                MyShiftsView()
            }
            Tab("Profile", systemImage: "person.crop.circle", value: 3) {
                ProfileView()
            }
        }
    }
}
