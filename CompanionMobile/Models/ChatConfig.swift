import Foundation

enum ChatMode: String, CaseIterable, Identifiable {
  case code
  case chat
  case plan

  var id: String { rawValue }

  var label: String {
    switch self {
    case .code: return "Code"
    case .chat: return "Chat"
    case .plan: return "Plan"
    }
  }

  var icon: String {
    switch self {
    case .code: return "chevron.left.forwardslash.chevron.right"
    case .chat: return "bubble.left"
    case .plan: return "list.bullet.clipboard"
    }
  }
}

enum ChatModel: String, CaseIterable, Identifiable {
  case haiku
  case sonnet
  case opus

  var id: String { rawValue }

  var label: String {
    switch self {
    case .haiku: return "Haiku 4.5"
    case .sonnet: return "Sonnet 4.5"
    case .opus: return "Opus 4.6"
    }
  }
}
