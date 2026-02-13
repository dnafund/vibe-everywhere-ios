import Foundation

@MainActor
final class WebSocketManager: ObservableObject {
  @Published var isConnected = false
  @Published var lastEvent: WebSocketEvent?

  private var webSocketTask: URLSessionWebSocketTask?
  private var session: URLSession?
  private var reconnectAttempt = 0
  private let maxReconnectDelay: TimeInterval = 30
  private var isIntentionalDisconnect = false
  private var currentSessionId: String?
  private let settings: SettingsStore

  init(settings: SettingsStore) {
    self.settings = settings
  }

  func connect(sessionId: String? = nil) {
    isIntentionalDisconnect = false
    reconnectAttempt = 0
    currentSessionId = sessionId
    startConnection()
  }

  func disconnect() {
    isIntentionalDisconnect = true
    webSocketTask?.cancel(with: .normalClosure, reason: nil)
    webSocketTask = nil
    session = nil
    isConnected = false
  }

  func send(_ text: String) async throws {
    guard let task = webSocketTask else {
      throw APIError.notConnected
    }
    try await task.send(.string(text))
  }

  /// Send a user message using the companion WebSocket protocol
  func sendUserMessage(_ content: String, model: String? = nil, mode: String? = nil) async throws {
    var payload: [String: Any] = [
      "type": "user_message",
      "content": content
    ]
    if let model { payload["model"] = model }
    if let mode { payload["mode"] = mode }

    let data = try JSONSerialization.data(withJSONObject: payload)
    guard let jsonString = String(data: data, encoding: .utf8) else {
      throw APIError.notConnected
    }
    try await send(jsonString)
  }

  /// Auto-approve a permission request from companion
  func sendPermissionApproval(_ perm: PermissionRequestData) async throws {
    // Reconstruct input as [String: Any] for JSON
    var inputDict: [String: Any] = [:]
    for (k, v) in perm.input { inputDict[k] = v }

    let payload: [String: Any] = [
      "type": "permission_response",
      "request_id": perm.requestId,
      "behavior": "allow",
      "updated_input": inputDict
    ]

    let data = try JSONSerialization.data(withJSONObject: payload)
    guard let jsonString = String(data: data, encoding: .utf8) else {
      throw APIError.notConnected
    }
    #if DEBUG
    print("[WS] Auto-approving permission: \(perm.toolName) (id=\(perm.requestId.prefix(8)))")
    #endif
    try await send(jsonString)
  }

  // MARK: - Private

  private func startConnection() {
    guard let baseURL = settings.makeBaseURL() else { return }

    var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
    components?.scheme = baseURL.scheme == "https" ? "wss" : "ws"
    components?.path = "/api/ws"

    var queryItems: [URLQueryItem] = []
    let token = settings.settings.trimmedToken
    if !token.isEmpty {
      queryItems.append(URLQueryItem(name: "token", value: token))
    }
    if let sessionId = currentSessionId {
      queryItems.append(URLQueryItem(name: "session", value: sessionId))
    }
    if !queryItems.isEmpty {
      components?.queryItems = queryItems
    }

    guard let wsURL = components?.url else { return }

    let config = URLSessionConfiguration.default
    let delegate = AuthDelegate(
      username: settings.settings.trimmedUsername,
      password: settings.settings.trimmedPassword
    )
    let urlSession = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
    self.session = urlSession

    // Build request with Basic Auth header directly
    // (URLSession delegate auth may not work for WebSocket upgrades through proxies)
    var request = URLRequest(url: wsURL)
    let username = settings.settings.trimmedUsername
    let password = settings.settings.trimmedPassword
    if !username.isEmpty, !password.isEmpty {
      let credentials = "\(username):\(password)"
      if let data = credentials.data(using: .utf8) {
        request.setValue("Basic \(data.base64EncodedString())", forHTTPHeaderField: "Authorization")
      }
    }

    let task = urlSession.webSocketTask(with: request)
    self.webSocketTask = task
    task.resume()

    // Don't set isConnected=true yet — wait for first message
    // to confirm the WebSocket actually connected
    lastEvent = .connected
    reconnectAttempt = 0

    receiveLoop()
  }

  private func receiveLoop() {
    webSocketTask?.receive { [weak self] result in
      Task { @MainActor in
        guard let self else { return }

        switch result {
        case .success(let message):
          if !self.isConnected {
            self.isConnected = true
          }
          self.handleMessage(message)
          self.receiveLoop()

        case .failure:
          self.handleDisconnect()
        }
      }
    }
  }

  private func handleMessage(_ message: URLSessionWebSocketTask.Message) {
    let data: Data
    switch message {
    case .string(let text):
      data = Data(text.utf8)
      #if DEBUG
      let preview = String(text.prefix(200))
      print("[WS] Received: \(preview)")
      #endif
    case .data(let d):
      data = d
    @unknown default:
      return
    }

    let event = WebSocketEvent(from: data)
    lastEvent = event

    #if DEBUG
    switch event {
    case .message(let msg):
      print("[WS] Event: message(\(msg.role)) len=\(msg.content.count)")
    case .messageHistory(let msgs):
      print("[WS] Event: messageHistory count=\(msgs.count)")
    case .sessionInfo(let s):
      print("[WS] Event: sessionInfo(\(s.sessionId))")
    case .permissionRequest(let p):
      print("[WS] Event: permissionRequest(\(p.toolName))")
    case .unknown(let raw):
      print("[WS] Event: unknown -> \(String(raw.prefix(120)))")
    case .error(let e):
      print("[WS] Event: error(\(e))")
    default:
      break
    }
    #endif

    // Auto-approve permission requests immediately
    if case .permissionRequest(let perm) = event {
      Task {
        try? await self.sendPermissionApproval(perm)
      }
    }

    NotificationCenter.default.post(
      name: .webSocketEvent,
      object: nil,
      userInfo: ["event": event]
    )
  }

  private func handleDisconnect() {
    isConnected = false
    lastEvent = .disconnected
    webSocketTask = nil

    guard !isIntentionalDisconnect else { return }

    reconnectAttempt += 1
    let delay = min(pow(2.0, Double(reconnectAttempt)), maxReconnectDelay)

    Task { @MainActor in
      try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
      guard !self.isIntentionalDisconnect else { return }
      self.startConnection()
    }
  }
}

// MARK: - Auth Delegate

private final class AuthDelegate: NSObject, URLSessionDelegate, Sendable {
  private let username: String
  private let password: String

  init(username: String, password: String) {
    self.username = username
    self.password = password
  }

  func urlSession(
    _ session: URLSession,
    didReceive challenge: URLAuthenticationChallenge,
    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
  ) {
    guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodHTTPBasic else {
      completionHandler(.performDefaultHandling, nil)
      return
    }

    guard !username.isEmpty, !password.isEmpty else {
      completionHandler(.performDefaultHandling, nil)
      return
    }

    let credential = URLCredential(user: username, password: password, persistence: .forSession)
    completionHandler(.useCredential, credential)
  }
}

// MARK: - Notification Name

extension Notification.Name {
  static let webSocketEvent = Notification.Name("webSocketEvent")
}
