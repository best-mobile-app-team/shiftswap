
import SwiftUI

// MARK: - Root View

struct RootView: View {
    
    @Environment(SessionStore.self) private var session
    @Environment(ShiftStore.self) private var shiftStore
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        Group {
            switch session.state {
                
            case .loading:
                loadingView
                
            case .signedOut:
                AuthView()
                
            case .needsWorkplace:
                JoinWorkplaceView()
                
            case .ready:
                MainTabView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background.ignoresSafeArea())
        .tint(AppTheme.burgundy)
        
        // MARK: - Session Expiration
        
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                session.checkSessionExpiration()
            }
        }
        
        // MARK: - Workplace Listener
        
        .onChange(
            of: session.user?.workplaceId,
            initial: true
        ) { _, workplaceId in
            
            if let workplaceId {
                shiftStore.start(workplaceId: workplaceId)
            } else {
                shiftStore.stop()
            }
        }
        
        // MARK: - Error Handling
        
        .alert(
            "ShiftSwap",
            isPresented: Binding(
                get: {
                    shiftStore.errorMessage != nil ||
                    (
                        session.state != .signedOut &&
                        session.errorMessage != nil
                    )
                },
                set: { presented in
                    if !presented {
                        session.errorMessage = nil
                        shiftStore.errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                session.errorMessage = nil
                shiftStore.errorMessage = nil
            }
        } message: {
            Text(
                session.errorMessage ??
                shiftStore.errorMessage ??
                ""
            )
        }
    }
    
    // MARK: - Loading Screen
    
    private var loadingView: some View {
        
        VStack(spacing: 20) {
            
            Image("TigerLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 24))
            
            Text("shiftswap.")
                .font(.system(size: 42, design: .serif))
                .tracking(-1.5)
                .foregroundStyle(AppTheme.burgundy)
            
            Text("Make time for what matters.")
                .font(.system(.subheadline, design: .serif).italic())
                .foregroundStyle(AppTheme.secondary)
            
            ProgressView()
                .tint(AppTheme.burgundy)
                .padding(.top, 12)
            
            Text("Getting things ready...")
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background.ignoresSafeArea())
    }
    
    
    // MARK: - Main Tab View
    
    struct MainTabView: View {
        
        @State private var selectedTab = 0
        
        var body: some View {
            TabView(selection: $selectedTab) {
                
                Tab(
                    "Home",
                    systemImage: "house",
                    value: 0
                ) {
                    FeedView()
                }
                
                Tab(
                    "Post",
                    systemImage: "plus.circle",
                    value: 1
                ) {
                    PostShiftView(
                        onPosted: {
                            selectedTab = 0
                        }
                    )
                }
                
                Tab(
                    "My Shifts",
                    systemImage: "calendar",
                    value: 2
                ) {
                    MyShiftsView()
                }
                
                Tab(
                    "Profile",
                    systemImage: "person.crop.circle",
                    value: 3
                ) {
                    ProfileView()
                }
            }
            .tint(AppTheme.burgundy)
        }
    }
}
