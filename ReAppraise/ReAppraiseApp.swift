import SwiftUI
import FirebaseCore

@main
struct ReAppraiseApp: App {
    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
