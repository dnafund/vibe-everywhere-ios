import Foundation

@MainActor
final class SessionStore: ObservableObject {
  @Published var sessions: [Session] = []
  @Published var selectedSessionId: String?
  @Published var isLoading = false
  @Published var showArchived = false
  @Published private(set) var archivedSessionIds: Set<String>

  private static let archivedKey = "archived_session_ids"

  init() {
    let saved = UserDefaults.standard.stringArray(forKey: Self.archivedKey) ?? []
    archivedSessionIds = Set(saved)
  }

  var selectedSession: Session? {
    guard let id = selectedSessionId else { return nil }
    return sessions.first(where: { $0.sessionId == id })
  }

  var activeSessions: [Session] {
    sessions.filter { !archivedSessionIds.contains($0.sessionId) }
  }

  var archivedSessions: [Session] {
    sessions.filter { archivedSessionIds.contains($0.sessionId) }
  }

  var groupedSessions: [SessionGroup] {
    let source = showArchived ? sessions : activeSessions
    let grouped = Dictionary(grouping: source) { $0.projectDirectory }
    return grouped.map { SessionGroup(projectPath: $0.key, sessions: $0.value) }
      .sorted { $0.sessions.count > $1.sessions.count }
  }

  var groupedArchivedSessions: [SessionGroup] {
    let grouped = Dictionary(grouping: archivedSessions) { $0.projectDirectory }
    return grouped.map { SessionGroup(projectPath: $0.key, sessions: $0.value) }
      .sorted { $0.sessions.count > $1.sessions.count }
  }

  func toggleArchive(_ sessionId: String) {
    if archivedSessionIds.contains(sessionId) {
      archivedSessionIds = archivedSessionIds.subtracting([sessionId])
    } else {
      archivedSessionIds = archivedSessionIds.union([sessionId])
    }
    persistArchived()
  }

  func isArchived(_ sessionId: String) -> Bool {
    archivedSessionIds.contains(sessionId)
  }

  func refresh(via client: APIClient) async {
    isLoading = true
    do {
      let fetched = try await client.listSessions()
      sessions = fetched
      // Auto-select first active (non-archived) session if none selected
      if selectedSessionId == nil || !sessions.contains(where: { $0.sessionId == selectedSessionId }) {
        selectedSessionId = activeSessions.first(where: { $0.isActive })?.sessionId
          ?? activeSessions.first?.sessionId
      }
    } catch {
      // Keep existing sessions on error
    }
    isLoading = false
  }

  func select(_ sessionId: String) {
    selectedSessionId = sessionId
  }

  func addAndSelect(_ session: Session) {
    // Add to list if not already present (immutable pattern)
    if !sessions.contains(where: { $0.sessionId == session.sessionId }) {
      sessions = [session] + sessions
    }
    selectedSessionId = session.sessionId
  }

  func handleWebSocketEvent(_ event: WebSocketEvent) {
    switch event {
    case .sessionInfo(let session):
      // Upsert: replace existing or append
      if let idx = sessions.firstIndex(where: { $0.sessionId == session.sessionId }) {
        var updated = sessions
        updated[idx] = session
        sessions = updated
      } else {
        sessions = sessions + [session]
      }
      // Auto-select if none selected
      if selectedSessionId == nil {
        selectedSessionId = session.sessionId
      }
    default:
      break
    }
  }

  private func persistArchived() {
    UserDefaults.standard.set(Array(archivedSessionIds), forKey: Self.archivedKey)
  }
}
