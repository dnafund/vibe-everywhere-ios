import Foundation

struct MessageOption: Equatable {
  let label: String
  let description: String
}

struct MessageQuestion: Equatable {
  let question: String
  let options: [MessageOption]
}

struct Message: Identifiable, Codable, Equatable {
  let id: String
  let role: Role
  let content: String
  let timestamp: Date
  let isStreaming: Bool
  /// Structured questions from AskUserQuestion tool_use blocks
  let questions: [MessageQuestion]

  enum Role: String, Codable {
    case user
    case assistant
    case system
  }

  // MARK: - Codable (questions excluded — not from JSON)

  enum CodingKeys: String, CodingKey {
    case id, role, content, timestamp, isStreaming
  }

  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    id = try c.decode(String.self, forKey: .id)
    role = try c.decode(Role.self, forKey: .role)
    content = try c.decode(String.self, forKey: .content)
    timestamp = try c.decode(Date.self, forKey: .timestamp)
    isStreaming = try c.decode(Bool.self, forKey: .isStreaming)
    questions = []
  }

  func encode(to encoder: Encoder) throws {
    var c = encoder.container(keyedBy: CodingKeys.self)
    try c.encode(id, forKey: .id)
    try c.encode(role, forKey: .role)
    try c.encode(content, forKey: .content)
    try c.encode(timestamp, forKey: .timestamp)
    try c.encode(isStreaming, forKey: .isStreaming)
  }

  init(
    id: String = UUID().uuidString,
    role: Role,
    content: String,
    timestamp: Date = Date(),
    isStreaming: Bool = false,
    questions: [MessageQuestion] = []
  ) {
    self.id = id
    self.role = role
    self.content = content
    self.timestamp = timestamp
    self.isStreaming = isStreaming
    self.questions = questions
  }

  var hasOptions: Bool { !questions.isEmpty }

  func withContent(_ newContent: String) -> Message {
    Message(id: id, role: role, content: newContent, timestamp: timestamp, isStreaming: isStreaming, questions: questions)
  }

  func withStreaming(_ streaming: Bool) -> Message {
    Message(id: id, role: role, content: content, timestamp: timestamp, isStreaming: streaming, questions: questions)
  }

  func withQuestions(_ newQuestions: [MessageQuestion]) -> Message {
    Message(id: id, role: role, content: content, timestamp: timestamp, isStreaming: isStreaming, questions: newQuestions)
  }
}
