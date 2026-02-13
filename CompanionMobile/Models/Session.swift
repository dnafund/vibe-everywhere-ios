import Foundation

struct Session: Identifiable, Codable, Equatable {
  let sessionId: String
  let name: String?
  let projectPath: String?
  let state: String?
  let model: String?
  let archived: Bool?
  let createdAt: String?

  var id: String { sessionId }

  var displayName: String {
    name ?? sessionId.prefix(8).description
  }

  var projectName: String {
    guard let path = projectPath else { return "Unknown" }
    // Extract last path component: "C:\Claude Work\foo" -> "foo"
    let cleaned = path.replacingOccurrences(of: "\\", with: "/")
    return URL(fileURLWithPath: cleaned).lastPathComponent
  }

  var projectDirectory: String {
    projectPath ?? "Unknown"
  }

  var isActive: Bool {
    let s = state ?? ""
    return s != "exited" && !(archived ?? false)
  }

  var stateColor: String {
    switch state {
    case "running", "active": return "success"
    case "idle", "paused": return "warning"
    default: return "textMuted"
    }
  }
}

struct SessionGroup: Identifiable {
  let projectPath: String
  let sessions: [Session]

  var id: String { projectPath }

  var projectName: String {
    let cleaned = projectPath.replacingOccurrences(of: "\\", with: "/")
    return URL(fileURLWithPath: cleaned).lastPathComponent
  }
}
