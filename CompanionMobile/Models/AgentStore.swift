import Foundation

@MainActor
final class AgentStore: ObservableObject {
  @Published var agents: [Agent] = []
  @Published var isLoading = false

  var runningAgents: [Agent] {
    agents.filter { $0.status == .running }
  }

  func refresh(via client: APIClient) async {
    isLoading = true
    do {
      agents = try await client.listAgents()
    } catch {
      // Keep existing agents on error
    }
    isLoading = false
  }

  func handleWebSocketEvent(_ event: WebSocketEvent) {
    guard case .agentUpdate(let updatedAgent) = event else { return }

    if let index = agents.firstIndex(where: { $0.id == updatedAgent.id }) {
      var updated = agents
      updated[index] = updatedAgent
      agents = updated
    } else {
      agents = agents + [updatedAgent]
    }
  }
}
