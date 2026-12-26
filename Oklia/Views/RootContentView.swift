import SwiftUI

struct RootContentView: View {
    @EnvironmentObject private var store: OkliaStore
    @EnvironmentObject private var storeKit: StoreManager

    var body: some View {
        let palette = store.palette

        ZStack {
            palette.appSurface
                .ignoresSafeArea()

            if store.hasCompletedOnboarding {
                DashboardView()
            } else {
                OnboardingView()
            }
        }
        .sheet(isPresented: $store.isShowingPaywall) {
            LifetimePaywallView()
                .environmentObject(store)
                .environmentObject(storeKit)
                .preferredColorScheme(store.appearance.colorScheme)
        }
        .fullScreenCover(item: $store.activeRingingAlarm) { alarm in
            WakeMissionFullScreenView(alarm: alarm)
                .environmentObject(store)
                .interactiveDismissDisabled(true)
                .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $store.isShowingWakeRecheck) {
            WakeRecheckView()
                .environmentObject(store)
                .interactiveDismissDisabled(true)
                .preferredColorScheme(.dark)
        }
    }
}
