import SwiftUI

struct WebViewScreen: View {
  let settings: SettingsStore
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Group {
        if let url = settings.makeLaunchURL(path: "/") {
          CompanionWebView(
            url: url,
            credentials: CompanionCredentials(
              username: settings.settings.trimmedUsername,
              password: settings.settings.trimmedPassword
            )
          )
          .ignoresSafeArea(edges: .bottom)
        } else {
          EmptyStateView(
            icon: "globe",
            title: "No Server URL",
            subtitle: "Configure your server URL in Settings first"
          )
        }
      }
      .navigationTitle("Web UI")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Close") { dismiss() }
        }
        ToolbarItem(placement: .topBarTrailing) {
          if let url = settings.makeLaunchURL(path: "/") {
            Link("Safari", destination: url)
          }
        }
      }
    }
  }
}
