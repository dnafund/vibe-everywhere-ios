import Foundation

struct AgentTask: Identifiable, Codable, Equatable {
  let id: String
  let title: String
  let status: Status
  let createdAt: Date
  let updatedAt: Date
  let agentName: String?
  let description: String?
  let output: String?

  enum Status: String, Codable {
    case pending
    case inProgress = "in_progress"
    case completed
    case failed
    case cancelled

    var label: String {
      switch self {
      case .pending: return "Pending"
      case .inProgress: return "In Progress"
      case .completed: return "Completed"
      case .failed: return "Failed"
      case .cancelled: return "Cancelled"
      }
    }

    var icon: String {
      switch self {
      case .pending: return "circle"
      case .inProgress: return "arrow.triangle.2.circlepath"
      case .completed: return "checkmark.circle.fill"
      case .failed: return "xmark.circle.fill"
      case .cancelled: return "minus.circle.fill"
      }
    }
  }

  init(
    id: String = UUID().uuidString,
    title: String,
    status: Status = .pending,
    createdAt: Date = Date(),
    updatedAt: Date = Date(),
    agentName: String? = nil,
    description: String? = nil,
    output: String? = nil
  ) {
    self.id = id
    self.title = title
    self.status = status
    self.createdAt = createdAt
    self.updatedAt = updatedAt
    self.agentName = agentName
    self.description = description
    self.output = output
  }

  func withStatus(_ newStatus: Status) -> AgentTask {
    AgentTask(
      id: id, title: title, status: newStatus,
      createdAt: createdAt, updatedAt: Date(),
      agentName: agentName, description: description, output: output
    )
  }
}
