import Foundation

struct Agent: Identifiable, Codable, Equatable {
  let id: String
  let name: String
  let type: String
  let status: AgentStatus
  let currentTask: String?
  let startedAt: Date?

  enum AgentStatus: String, Codable {
    case idle
    case running
    case stopped
    case error

    var label: String {
      switch self {
      case .idle: return "Idle"
      case .running: return "Running"
      case .stopped: return "Stopped"
      case .error: return "Error"
      }
    }

    var icon: String {
      switch self {
      case .idle: return "moon.fill"
      case .running: return "bolt.fill"
      case .stopped: return "stop.circle.fill"
      case .error: return "exclamationmark.triangle.fill"
      }
    }
  }

  init(
    id: String = UUID().uuidString,
    name: String,
    type: String,
    status: AgentStatus = .idle,
    currentTask: String? = nil,
    startedAt: Date? = nil
  ) {
    self.id = id
    self.name = name
    self.type = type
    self.status = status
    self.currentTask = currentTask
    self.startedAt = startedAt
  }

  var typeIcon: String {
    switch type.lowercased() {
    case "coder": return "chevron.left.forwardslash.chevron.right"
    case "reviewer": return "magnifyingglass"
    case "tester": return "testtube.2"
    case "planner": return "map"
    case "researcher": return "book"
    case "security": return "shield.checkered"
    default: return "cpu"
    }
  }
}
