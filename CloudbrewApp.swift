import SwiftUI

/// App entry point. Launches straight into `ContentView`, which itself
/// handles showing the intro screen before the game starts.
@main
struct CloudbrewApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
