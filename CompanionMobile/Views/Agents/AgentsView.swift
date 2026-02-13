import SwiftUI

struct AgentsView: View {
  @EnvironmentObject private var appState: AppState

  private let columns = [
    GridItem(.flexible(), spacing: 12),
    GridItem(.flexible(), spacing: 12),
  ]

  var body: some View {
    NavigationStack {
      ScrollView {
        if appState.agentStore.agents.isEmpty {
          EmptyStateView(
            icon: "cpu",
            title: "No Agents",
            subtitle: "Agents will appear here when they are spawned"
          )
        } else {
          LazyVGrid(columns: columns, spacing: 12) {
            ForEach(appState.agentStore.agents) { agent in
              NavigationLink(destination: AgentDetailView(agent: agent)) {
                AgentCard(agent: agent)
              }
              .buttonStyle(.plain)
            }
          }
          .padding(16)
        }
      }
      .background(AppColors.background)
      .navigationTitle("Agents")
      .refreshable {
        await appState.agentStore.refresh(via: appState.apiClient)
      }
    }
  }
}
