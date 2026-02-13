import Foundation

struct PermissionRequestData: Equatable {
  let requestId: String
  let toolName: String
  let input: [String: String]
  let toolUseId: String?
  let description: String?

  /// Short display label for the tool call (e.g. "Bash: git status")
  var displayLabel: String {
    if toolName == "Bash", let cmd = input["command"] {
      let short = cmd.count > 60 ? String(cmd.prefix(60)) + "…" : cmd
      return "Bash: \(short)"
    }
    if toolName == "Edit", let file = input["file_path"] {
      let name = (file as NSString).lastPathComponent
      return "Edit: \(name)"
    }
    if toolName == "Write", let file = input["file_path"] {
      let name = (file as NSString).lastPathComponent
      return "Write: \(name)"
    }
    if toolName == "Read", let file = input["file_path"] {
      let name = (file as NSString).lastPathComponent
      return "Read: \(name)"
    }
    return toolName
  }
}

enum WebSocketEvent {
  case message(Message)
  case messageHistory([Message])
  case sessionInfo(Session)
  case taskUpdate(AgentTask)
  case agentUpdate(Agent)
  case permissionRequest(PermissionRequestData)
  case connected
  case disconnected
  case error(String)
  case unknown(String)

  init(from jsonData: Data) {
    guard
      let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
      let type = json["type"] as? String
    else {
      self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      return
    }

    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601

    switch type {
    // ── Companion protocol: assistant message from Claude ──
    case "assistant":
      let parsed = Self.parseAssistantContent(from: json)
      if !parsed.text.isEmpty || !parsed.questions.isEmpty {
        let displayText = parsed.text.isEmpty && !parsed.questions.isEmpty
          ? parsed.questions.map(\.question).joined(separator: "\n")
          : parsed.text
        let msg = Message(role: .assistant, content: displayText, isStreaming: false, questions: parsed.questions)
        self = .message(msg)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    // ── Companion protocol: result (turn completed) ──
    case "result":
      if let data = json["data"] as? [String: Any] {
        let isError = data["is_error"] as? Bool ?? false
        let resultContent = Self.extractResultContent(from: data)
        if !resultContent.isEmpty {
          let role: Message.Role = isError ? .system : .assistant
          let msg = Message(role: role, content: resultContent, isStreaming: false)
          self = .message(msg)
        } else {
          self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
        }
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    // ── Companion protocol: stream event (partial text) ──
    case "stream_event":
      if let event = json["event"] as? [String: Any],
         let eventType = event["type"] as? String,
         eventType == "content_block_delta",
         let delta = event["delta"] as? [String: Any],
         let text = delta["text"] as? String {
        let msg = Message(role: .assistant, content: text, isStreaming: true)
        self = .message(msg)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    // ── Companion protocol: message history replay on connect ──
    case "message_history":
      if let rawMessages = json["messages"] as? [[String: Any]] {
        var parsed: [Message] = []
        var lastAssistantText: String?
        for rawMsg in rawMessages {
          let msgType = rawMsg["type"] as? String ?? ""
          switch msgType {
          case "user_message":
            if let content = rawMsg["content"] as? String, !content.isEmpty {
              parsed.append(Message(role: .user, content: content))
              lastAssistantText = nil
            }
          case "assistant":
            let parsedContent = Self.parseAssistantContent(from: rawMsg)
            let content = parsedContent.text.isEmpty && !parsedContent.questions.isEmpty
              ? parsedContent.questions.map(\.question).joined(separator: "\n")
              : parsedContent.text
            if !content.isEmpty || !parsedContent.questions.isEmpty {
              parsed.append(Message(role: .assistant, content: content, questions: parsedContent.questions))
              lastAssistantText = content
            }
          case "result":
            if let data = rawMsg["data"] as? [String: Any] {
              let resultContent = Self.extractResultContent(from: data)
              let isError = data["is_error"] as? Bool ?? false
              if !resultContent.isEmpty {
                let role: Message.Role = isError ? .system : .assistant
                // Skip if this result duplicates the preceding assistant message
                let isDup = (role == .assistant && resultContent == lastAssistantText)
                  || parsed.last.map({ $0.role == role && $0.content == resultContent }) == true
                if !isDup {
                  parsed.append(Message(role: role, content: resultContent))
                }
                if role == .assistant { lastAssistantText = resultContent }
              }
            }
          default:
            break
          }
        }
        if !parsed.isEmpty {
          self = .messageHistory(parsed)
        } else {
          self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
        }
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    // ── Companion protocol: session init — extract session metadata ──
    case "session_init":
      let sessionId = json["sessionId"] as? String
      let projectPath = json["cwd"] as? String ?? json["projectPath"] as? String
      let sessionName = json["name"] as? String
      let model = json["model"] as? String
      if let sid = sessionId {
        let session = Session(
          sessionId: sid,
          name: sessionName,
          projectPath: projectPath,
          state: "active",
          model: model,
          archived: false,
          createdAt: nil
        )
        self = .sessionInfo(session)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    // ── Companion protocol: permission request from Claude ──
    case "permission_request":
      if let request = json["request"] as? [String: Any],
         let requestId = request["request_id"] as? String,
         let toolName = request["tool_name"] as? String {
        // Flatten input to [String: String] for display
        let rawInput = request["input"] as? [String: Any] ?? [:]
        var stringInput: [String: String] = [:]
        for (k, v) in rawInput {
          if let s = v as? String { stringInput[k] = s }
        }
        let perm = PermissionRequestData(
          requestId: requestId,
          toolName: toolName,
          input: stringInput,
          toolUseId: request["tool_use_id"] as? String,
          description: request["description"] as? String
        )
        self = .permissionRequest(perm)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    // ── Companion protocol: other session/status events ──
    case "session_update", "status_change",
         "cli_connected", "cli_disconnected",
         "permission_cancelled", "session_name_update",
         "tool_progress", "tool_use_summary", "auth_status":
      self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")

    // ── Original iOS protocol ──
    case "message":
      if let data = try? JSONSerialization.data(withJSONObject: json["data"] ?? json),
         let msg = try? decoder.decode(Message.self, from: data) {
        self = .message(msg)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    case "task_update":
      if let data = try? JSONSerialization.data(withJSONObject: json["data"] ?? json),
         let task = try? decoder.decode(AgentTask.self, from: data) {
        self = .taskUpdate(task)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    case "agent_update":
      if let data = try? JSONSerialization.data(withJSONObject: json["data"] ?? json),
         let agent = try? decoder.decode(Agent.self, from: data) {
        self = .agentUpdate(agent)
      } else {
        self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
      }

    case "error":
      let msg = json["message"] as? String ?? "Unknown error"
      self = .error(msg)

    default:
      self = .unknown(String(data: jsonData, encoding: .utf8) ?? "")
    }
  }

  // MARK: - Content Extraction Helpers

  /// Extract text content from a companion assistant message
  /// The message field contains { role: "assistant", content: [...blocks...] }
  private static func extractAssistantContent(from json: [String: Any]) -> String {
    guard let message = json["message"] as? [String: Any] else { return "" }
    return extractContentFromMessage(message)
  }

  /// Extract text + structured questions from a companion assistant message
  private static func parseAssistantContent(from json: [String: Any]) -> ParsedContent {
    guard let message = json["message"] as? [String: Any] else {
      return ParsedContent(text: "", questions: [])
    }
    return parseMessageContent(message)
  }

  /// Extract text content from a companion result message data
  private static func extractResultContent(from data: [String: Any]) -> String {
    // Result has a result field which is another message-like object
    if let result = data["result"] as? String {
      return result
    }
    // Or it could be in the message field
    if let message = data["message"] as? [String: Any] {
      return extractContentFromMessage(message)
    }
    // Try subresult
    if let subresult = data["subresult"] as? String {
      return subresult
    }
    return ""
  }

  /// Parsed result from extracting content from a message
  struct ParsedContent {
    let text: String
    let questions: [MessageQuestion]
  }

  /// Extract text from a message's content field (string or content blocks array)
  private static func extractContentFromMessage(_ message: [String: Any]) -> String {
    return parseMessageContent(message).text
  }

  /// Extract text and structured questions from a message's content field
  private static func parseMessageContent(_ message: [String: Any]) -> ParsedContent {
    // Content can be a plain string
    if let content = message["content"] as? String {
      return ParsedContent(text: content, questions: [])
    }
    // Or an array of content blocks
    if let blocks = message["content"] as? [[String: Any]] {
      var texts: [String] = []
      var questions: [MessageQuestion] = []
      for block in blocks {
        let blockType = block["type"] as? String ?? ""
        if blockType == "text", let text = block["text"] as? String {
          texts.append(text)
        } else if blockType == "tool_use" {
          let toolName = block["name"] as? String ?? ""
          if toolName == "AskUserQuestion" {
            let parsed = parseAskUserQuestion(block)
            questions.append(contentsOf: parsed.questions)
            if !parsed.text.isEmpty { texts.append(parsed.text) }
          } else {
            let rendered = renderToolUse(block)
            if !rendered.isEmpty { texts.append(rendered) }
          }
        } else if blockType == "tool_result" {
          // Skip tool_result blocks
        }
      }
      return ParsedContent(text: texts.joined(separator: "\n"), questions: questions)
    }
    return ParsedContent(text: "", questions: [])
  }

  /// Parse AskUserQuestion tool_use block into structured questions + display text
  private static func parseAskUserQuestion(_ block: [String: Any]) -> (text: String, questions: [MessageQuestion]) {
    guard let input = block["input"] as? [String: Any],
          let rawQuestions = input["questions"] as? [[String: Any]] else {
      return ("", [])
    }
    var textParts: [String] = []
    var parsed: [MessageQuestion] = []
    for q in rawQuestions {
      let questionText = q["question"] as? String ?? ""
      if !questionText.isEmpty { textParts.append("❓ \(questionText)") }
      var options: [MessageOption] = []
      if let rawOpts = q["options"] as? [[String: Any]] {
        for opt in rawOpts {
          let label = opt["label"] as? String ?? ""
          let desc = opt["description"] as? String ?? ""
          options.append(MessageOption(label: label, description: desc))
        }
      }
      if !questionText.isEmpty || !options.isEmpty {
        parsed.append(MessageQuestion(question: questionText, options: options))
      }
    }
    return (textParts.joined(separator: "\n"), parsed)
  }

  /// Render a non-AskUserQuestion tool_use block into user-readable text
  private static func renderToolUse(_ block: [String: Any]) -> String {
    let toolName = block["name"] as? String ?? ""
    guard let input = block["input"] as? [String: Any] else { return "" }

    // TodoWrite — show task list
    if toolName == "TodoWrite" {
      if let todos = input["todos"] as? [[String: Any]] {
        var lines: [String] = ["📋 Tasks:"]
        for todo in todos {
          let content = todo["content"] as? String ?? ""
          let status = todo["status"] as? String ?? "pending"
          let icon = status == "completed" ? "✅" : (status == "in_progress" ? "🔄" : "⬜")
          lines.append("\(icon) \(content)")
        }
        return lines.joined(separator: "\n")
      }
      return ""
    }

    // Other tools — show tool name as indicator
    return "🔧 \(toolName)"
  }

  /// Debug label for logging
  var debugLabel: String {
    switch self {
    case .message(let m): return "message(\(m.role.rawValue), streaming=\(m.isStreaming), len=\(m.content.count))"
    case .messageHistory(let msgs): return "messageHistory(count=\(msgs.count))"
    case .sessionInfo(let s): return "sessionInfo(\(s.sessionId))"
    case .taskUpdate: return "taskUpdate"
    case .agentUpdate: return "agentUpdate"
    case .permissionRequest(let p): return "permissionRequest(\(p.toolName), id=\(p.requestId.prefix(8)))"
    case .connected: return "connected"
    case .disconnected: return "disconnected"
    case .error(let e): return "error(\(e))"
    case .unknown(let raw): return "unknown(\(String(raw.prefix(100))))"
    }
  }
}
