import SwiftUI

struct MainTabView: View {
  @EnvironmentObject private var appState: AppState

  var body: some View {
    TabView(selection: $appState.selectedTab) {
      DashboardView()
        .tabItem {
          Label("Home", systemImage: "house.fill")
        }
        .tag(AppTab.dashboard)

      ChatView()
        .tabItem {
          Label("Chat", systemImage: "bubble.left.and.bubble.right.fill")
        }
        .tag(AppTab.chat)

      TasksView()
        .tabItem {
          Label("Tasks", systemImage: "checklist")
        }
        .tag(AppTab.tasks)

      AgentsView()
        .tabItem {
          Label("Agents", systemImage: "cpu")
        }
        .tag(AppTab.agents)

      SettingsView()
        .tabItem {
          Label("Settings", systemImage: "gearshape.fill")
        }
        .tag(AppTab.settings)
    }
    .tint(AppColors.accentSecondary)
  }
}
