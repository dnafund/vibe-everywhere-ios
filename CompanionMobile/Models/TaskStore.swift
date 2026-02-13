import Foundation

@MainActor
final class TaskStore: ObservableObject {
  @Published var tasks: [AgentTask] = []
  @Published var filter: TaskFilter = .all
  @Published var isLoading = false

  enum TaskFilter: String, CaseIterable {
    case all = "All"
    case active = "Active"
    case completed = "Completed"
  }

  var filteredTasks: [AgentTask] {
    switch filter {
    case .all:
      return tasks
    case .active:
      return tasks.filter { $0.status == .pending || $0.status == .inProgress }
    case .completed:
      return tasks.filter { $0.status == .completed || $0.status == .failed || $0.status == .cancelled }
    }
  }

  func refresh(via client: APIClient) async {
    isLoading = true
    do {
      tasks = try await client.listTasks()
    } catch {
      // Keep existing tasks on error
    }
    isLoading = false
  }

  func handleWebSocketEvent(_ event: WebSocketEvent) {
    guard case .taskUpdate(let updatedTask) = event else { return }

    if let index = tasks.firstIndex(where: { $0.id == updatedTask.id }) {
      var updated = tasks
      updated[index] = updatedTask
      tasks = updated
    } else {
      tasks = [updatedTask] + tasks
    }
  }
}
