import SwiftUI

@main
struct CompanionMobileApp: App {
  @StateObject private var appState = AppState()

  var body: some Scene {
    WindowGroup {
      MainTabView()
        .environmentObject(appState)
        .preferredColorScheme(.dark)
        .task {
          await appState.connectIfNeeded()
        }
    }
  }
}
