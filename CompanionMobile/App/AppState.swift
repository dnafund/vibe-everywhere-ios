import Foundation
import Combine

enum ConnectionStatus: Equatable {
  case disconnected
  case connecting
  case connected
  case error(String)

  var label: String {
    switch self {
    case .disconnected: return "Disconnected"
    case .connecting: return "Connecting..."
    case .connected: return "Connected"
    case .error(let msg): return "Error: \(msg)"
    }
  }
}

enum AppTab: Int, CaseIterable {
  case dashboard = 0
  case chat
  case tasks
  case agents
  case settings
}

@MainActor
final class AppState: ObservableObject {
  @Published var connectionStatus: ConnectionStatus = .disconnected
  @Published var selectedTab: AppTab = .dashboard

  var settingsStore: SettingsStore
  var apiClient: APIClient
  var webSocket: WebSocketManager
  var chatStore: ChatStore
  var taskStore: TaskStore
  var agentStore: AgentStore
  var sessionStore: SessionStore
  var notificationService: NotificationService

  private var cancellables = Set<AnyCancellable>()

  init() {
    let settings = SettingsStore()
    self.settingsStore = settings
    self.apiClient = APIClient(settings: settings)
    self.webSocket = WebSocketManager(settings: settings)
    self.chatStore = ChatStore()
    self.taskStore = TaskStore()
    self.agentStore = AgentStore()
    self.sessionStore = SessionStore()
    self.notificationService = NotificationService(settings: settings)

    observeWebSocket()
  }

  func connectIfNeeded() async {
    guard settingsStore.hasValidConfiguration else { return }

    connectionStatus = .connecting
    do {
      let health = try await apiClient.checkHealth()
      if health.ok {
        connectionStatus = .connected
        webSocket.connect()
        await refreshAll()
      } else {
        connectionStatus = .error("Server not healthy")
      }
    } catch {
      connectionStatus = .error(error.localizedDescription)
    }
  }

  func refreshAll() async {
    async let a: Void = chatStore.loadHistory(via: apiClient)
    async let b: Void = taskStore.refresh(via: apiClient)
    async let c: Void = agentStore.refresh(via: apiClient)
    async let d: Void = sessionStore.refresh(via: apiClient)
    _ = await (a, b, c, d)
  }

  func disconnect() {
    webSocket.disconnect()
    connectionStatus = .disconnected
  }

  /// Reconnect WebSocket to a specific session
  func reconnectWebSocket(toSession sessionId: String) {
    webSocket.disconnect()
    chatStore.messages = []
    webSocket.connect(sessionId: sessionId)
  }

  // MARK: - Private

  private func observeWebSocket() {
    NotificationCenter.default.publisher(for: .webSocketEvent)
      .compactMap { notification -> WebSocketEvent? in
        guard let event = notification.userInfo?["event"] as? WebSocketEvent else {
          #if DEBUG
          print("[AppState] ⚠️ Failed to cast WebSocketEvent from notification userInfo")
          print("[AppState] userInfo keys: \(notification.userInfo?.keys.map { String(describing: $0) } ?? [])")
          #endif
          return nil
        }
        return event
      }
      .receive(on: DispatchQueue.main)
      .sink { [weak self] event in
        #if DEBUG
        print("[AppState] Routing event: \(event.debugLabel)")
        #endif
        self?.chatStore.handleWebSocketEvent(event)
        self?.taskStore.handleWebSocketEvent(event)
        self?.agentStore.handleWebSocketEvent(event)
        self?.sessionStore.handleWebSocketEvent(event)
      }
      .store(in: &cancellables)

    // Forward nested ObservableObject changes so SwiftUI redraws
    chatStore.objectWillChange
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in self?.objectWillChange.send() }
      .store(in: &cancellables)

    taskStore.objectWillChange
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in self?.objectWillChange.send() }
      .store(in: &cancellables)

    agentStore.objectWillChange
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in self?.objectWillChange.send() }
      .store(in: &cancellables)

    webSocket.objectWillChange
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in self?.objectWillChange.send() }
      .store(in: &cancellables)

    sessionStore.objectWillChange
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in self?.objectWillChange.send() }
      .store(in: &cancellables)
  }
}
