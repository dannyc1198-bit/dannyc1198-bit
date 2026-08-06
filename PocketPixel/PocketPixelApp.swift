import SwiftUI

@main
struct PocketPixelApp: App {
    @StateObject private var console = ConsoleCore(cartridges: [
        SuperHopperGame(),
        CritterQuestGame(),
    ])

    var body: some Scene {
        WindowGroup {
            ConsoleShellView()
                .environmentObject(console)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        }
    }
}
