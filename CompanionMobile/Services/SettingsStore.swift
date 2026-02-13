import Foundation

struct CompanionSettings: Codable {
  var baseURL: String = ""
  var token: String = ""
  var username: String = ""
  var password: String = ""
  var notifyTaskComplete: Bool = true
  var notifyAgentReply: Bool = true
  var notifyBuildStatus: Bool = true
  var notifyErrors: Bool = true
}

extension CompanionSettings {
  var trimmedToken: String {
    token.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  var trimmedUsername: String {
    username.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  var trimmedPassword: String {
    password.trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

@MainActor
final class SettingsStore: ObservableObject {
  @Published var settings: CompanionSettings {
    didSet {
      persist()
    }
  }

  private let defaults = UserDefaults.standard
  private let key = "companion.mobile.settings.v1"

  init() {
    if
      let data = defaults.data(forKey: key),
      let decoded = try? JSONDecoder().decode(CompanionSettings.self, from: data)
    {
      settings = decoded
    } else {
      settings = CompanionSettings()
    }
  }

  func makeLaunchURL(path: String) -> URL? {
    guard
      var components = normalizedBaseComponents(),
      let normalizedPath = normalizePath(path)
    else {
      return nil
    }

    components.path = normalizedPath
    components.fragment = nil

    if !settings.trimmedToken.isEmpty {
      var items = components.queryItems ?? []
      if let index = items.firstIndex(where: { $0.name == "token" }) {
        items[index].value = settings.trimmedToken
      } else {
        items.append(URLQueryItem(name: "token", value: settings.trimmedToken))
      }
      components.queryItems = items
    }

    return components.url
  }

  private func normalizePath(_ path: String) -> String? {
    let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    return trimmed.hasPrefix("/") ? trimmed : "/\(trimmed)"
  }

  private func normalizedBaseComponents() -> URLComponents? {
    let raw = settings.baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !raw.isEmpty else { return nil }

    let candidate = raw.contains("://") ? raw : "https://\(raw)"
    guard var components = URLComponents(string: candidate), components.host != nil else {
      return nil
    }

    if components.scheme == nil {
      components.scheme = "https"
    }

    return components
  }

  var hasValidConfiguration: Bool {
    !settings.baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  func makeBaseURL() -> URL? {
    guard let components = normalizedBaseComponents() else { return nil }
    return components.url
  }

  func makeAuthHeaders() -> [String: String] {
    var headers: [String: String] = [:]
    let username = settings.trimmedUsername
    let password = settings.trimmedPassword
    if !username.isEmpty, !password.isEmpty {
      let credentials = "\(username):\(password)"
      if let data = credentials.data(using: .utf8) {
        headers["Authorization"] = "Basic \(data.base64EncodedString())"
      }
    }
    return headers
  }

  private func persist() {
    guard let data = try? JSONEncoder().encode(settings) else { return }
    defaults.set(data, forKey: key)
  }
}
