import SwiftUI

@main
struct maloadApp: App {
    @StateObject private var store = MaloadStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
