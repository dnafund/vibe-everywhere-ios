import Foundation

@MainActor
final class APIClient: ObservableObject {
  private let settings: SettingsStore
  private let session: URLSession
  private let decoder: JSONDecoder

  init(settings: SettingsStore) {
    self.settings = settings
    self.session = URLSession.shared

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    self.decoder = decoder
  }

  func checkHealth() async throws -> ServerHealth {
    let data = try await get(path: "/healthz")
    return try decoder.decode(ServerHealth.self, from: data)
  }

  func sendPrompt(_ text: String) async throws -> Message {
    let body: [String: Any] = ["message": text]
    let bodyData = try JSONSerialization.data(withJSONObject: body)
    let data = try await post(path: "/api/chat", body: bodyData)
    return try decoder.decode(Message.self, from: data)
  }

  func listMessages(limit: Int = 50) async throws -> [Message] {
    let data = try await get(path: "/api/messages?limit=\(limit)")
    let wrapper = try decoder.decode(MessagesResponse.self, from: data)
    return wrapper.messages
  }

  func listTasks(status: String? = nil) async throws -> [AgentTask] {
    var path = "/api/tasks"
    if let status { path += "?status=\(status)" }
    let data = try await get(path: path)
    let wrapper = try decoder.decode(TasksResponse.self, from: data)
    return wrapper.tasks
  }

  func listAgents() async throws -> [Agent] {
    let data = try await get(path: "/api/agents")
    let wrapper = try decoder.decode(AgentsResponse.self, from: data)
    return wrapper.agents
  }

  func cancelTask(id: String) async throws {
    _ = try await post(path: "/api/tasks/\(id)/cancel", body: nil)
  }

  func listSessions() async throws -> [Session] {
    let data = try await get(path: "/ios/sessions")
    let wrapper = try decoder.decode(SessionsResponse.self, from: data)
    return wrapper.sessions
  }

  func listProjects() async throws -> [Project] {
    let data = try await get(path: "/api/projects")
    let wrapper = try decoder.decode(ProjectsResponse.self, from: data)
    return wrapper.projects
  }

  func createSession(projectPath: String, forceNew: Bool = false) async throws -> NewSessionResponse {
    var body: [String: Any] = ["projectPath": projectPath]
    if forceNew { body["forceNew"] = true }
    let bodyData = try JSONSerialization.data(withJSONObject: body)
    let data = try await post(path: "/ios/sessions", body: bodyData, timeout: 25)
    return try decoder.decode(NewSessionResponse.self, from: data)
  }

  /// Poll for session without spawning a new Claude CLI
  func pollSession(projectPath: String, excludeSessionIds: [String] = []) async throws -> NewSessionResponse {
    var body: [String: Any] = ["projectPath": projectPath]
    if !excludeSessionIds.isEmpty {
      body["excludeSessionIds"] = excludeSessionIds
    }
    let bodyData = try JSONSerialization.data(withJSONObject: body)
    let data = try await put(path: "/ios/sessions", body: bodyData, timeout: 25)
    return try decoder.decode(NewSessionResponse.self, from: data)
  }

  // MARK: - Private

  private func get(path: String) async throws -> Data {
    let request = try makeRequest(path: path, method: "GET")
    return try await execute(request)
  }

  private func post(path: String, body: Data?, timeout: TimeInterval = 30) async throws -> Data {
    var request = try makeRequest(path: path, method: "POST", timeout: timeout)
    request.httpBody = body
    if body != nil {
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }
    return try await execute(request)
  }

  private func put(path: String, body: Data?, timeout: TimeInterval = 30) async throws -> Data {
    var request = try makeRequest(path: path, method: "PUT", timeout: timeout)
    request.httpBody = body
    if body != nil {
      request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    }
    return try await execute(request)
  }

  private func makeRequest(path: String, method: String, timeout: TimeInterval = 30) throws -> URLRequest {
    guard let baseURL = settings.makeBaseURL() else {
      throw APIError.invalidURL
    }

    guard let url = URL(string: path, relativeTo: baseURL) else {
      throw APIError.invalidURL
    }

    var finalURL = url
    let token = settings.settings.trimmedToken
    if !token.isEmpty {
      var components = URLComponents(url: url, resolvingAgainstBaseURL: true)
      var items = components?.queryItems ?? []
      items.append(URLQueryItem(name: "token", value: token))
      components?.queryItems = items
      if let built = components?.url {
        finalURL = built
      }
    }

    var request = URLRequest(url: finalURL, timeoutInterval: timeout)
    request.httpMethod = method

    let username = settings.settings.trimmedUsername
    let password = settings.settings.trimmedPassword
    if !username.isEmpty, !password.isEmpty {
      let credentials = "\(username):\(password)"
      if let data = credentials.data(using: .utf8) {
        request.setValue("Basic \(data.base64EncodedString())", forHTTPHeaderField: "Authorization")
      }
    }

    return request
  }

  private func execute(_ request: URLRequest) async throws -> Data {
    let (data, response): (Data, URLResponse)
    do {
      (data, response) = try await session.data(for: request)
    } catch {
      throw APIError.networkError(error)
    }

    guard let httpResponse = response as? HTTPURLResponse else {
      throw APIError.networkError(URLError(.badServerResponse))
    }

    switch httpResponse.statusCode {
    case 200...299:
      return data
    case 401:
      throw APIError.authFailed
    default:
      let body = String(data: data, encoding: .utf8) ?? ""
      throw APIError.serverError(httpResponse.statusCode, body)
    }
  }
}

// MARK: - Response Wrappers

private struct MessagesResponse: Codable {
  let messages: [Message]
}

private struct TasksResponse: Codable {
  let tasks: [AgentTask]
}

private struct AgentsResponse: Codable {
  let agents: [Agent]
}

private struct SessionsResponse: Codable {
  let sessions: [Session]
}

private struct ProjectsResponse: Codable {
  let projects: [Project]
}

struct NewSessionResponse: Codable {
  let sessionId: String
  let projectPath: String?
  let name: String?
  let state: String?
  let createdAt: String?
}
