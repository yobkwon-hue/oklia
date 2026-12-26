import SwiftUI

@main
struct OkliaApp: App {
    @StateObject private var store = OkliaStore()
    @StateObject private var storeKit = StoreManager()

    var body: some Scene {
        WindowGroup {
            RootContentView()
                .environmentObject(store)
                .environmentObject(storeKit)
                .preferredColorScheme(store.appearance.colorScheme)
        }
    }
}
