import Foundation

enum APIError: Error, LocalizedError {
  case notConnected
  case invalidURL
  case authFailed
  case serverError(Int, String)
  case networkError(Error)
  case decodingError(Error)

  var errorDescription: String? {
    switch self {
    case .notConnected:
      return "Not connected to server"
    case .invalidURL:
      return "Invalid server URL"
    case .authFailed:
      return "Authentication failed"
    case .serverError(let code, let message):
      return Self.friendlyServerError(code: code, body: message)
    case .networkError(let error):
      return "Network error: \(error.localizedDescription)"
    case .decodingError(let error):
      return "Data error: \(error.localizedDescription)"
    }
  }

  /// Produce a user-friendly error instead of dumping raw HTML / long bodies
  private static func friendlyServerError(code: Int, body: String) -> String {
    // Gateway errors from Cloudflare / reverse proxy
    if code == 502 {
      return "PC companion is not reachable (502). Make sure it's running."
    }
    if code == 504 {
      return "Request timed out (504). The server took too long to respond."
    }
    if code == 503 {
      return "Service unavailable (503). The server may be starting up."
    }
    // If body looks like HTML, don't show it
    let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.hasPrefix("<!") || trimmed.hasPrefix("<html") || trimmed.contains("<head>") {
      return "Server error (\(code))"
    }
    // Truncate long messages
    let maxLen = 200
    let display = body.count > maxLen ? String(body.prefix(maxLen)) + "…" : body
    return "Server error (\(code)): \(display)"
  }
}
