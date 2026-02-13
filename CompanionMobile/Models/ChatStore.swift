import Foundation

@MainActor
final class ChatStore: ObservableObject {
  @Published var messages: [Message] = []
  @Published var isLoading = false
  @Published var error: String?

  /// Track the last assistant content we appended to deduplicate
  /// companion "assistant" vs "result" events for the same turn.
  private var lastAssistantContent: String?

  /// Send a message via WebSocket (preferred — companion protocol)
  func sendViaWebSocket(
    _ text: String,
    webSocket: WebSocketManager,
    model: ChatModel = .sonnet,
    mode: ChatMode = .code
  ) async {
    let userMessage = Message(role: .user, content: text)
    messages = messages + [userMessage]
    isLoading = true
    error = nil
    lastAssistantContent = nil

    do {
      try await webSocket.sendUserMessage(text, model: model.rawValue, mode: mode.rawValue)
      // Response will arrive via WebSocket events → handleWebSocketEvent
    } catch {
      self.error = error.localizedDescription
      let errorMessage = Message(
        role: .system,
        content: "Failed to send: \(error.localizedDescription)"
      )
      messages = messages + [errorMessage]
      isLoading = false
    }
  }

  /// Send a message via REST API (fallback when WebSocket not connected)
  func send(_ text: String, via client: APIClient) async {
    let userMessage = Message(role: .user, content: text)
    messages = messages + [userMessage]
    isLoading = true
    error = nil
    lastAssistantContent = nil

    do {
      let response = try await client.sendPrompt(text)
      messages = messages + [response]
    } catch {
      self.error = error.localizedDescription
      let errorMessage = Message(role: .system, content: "Failed to send: \(error.localizedDescription)")
      messages = messages + [errorMessage]
    }

    isLoading = false
  }

  func clearMessages() {
    messages = []
    lastAssistantContent = nil
    isLoading = false
    error = nil
  }

  func loadHistory(via client: APIClient) async {
    do {
      let history = try await client.listMessages()
      messages = history
    } catch {
      self.error = error.localizedDescription
    }
  }

  func handleWebSocketEvent(_ event: WebSocketEvent) {
    #if DEBUG
    print("[ChatStore] handleWebSocketEvent: \(event.debugLabel)")
    #endif

    switch event {
    case .message(let message):
      #if DEBUG
      print("[ChatStore] .message role=\(message.role) streaming=\(message.isStreaming) len=\(message.content.count)")
      #endif
      if message.isStreaming {
        // Streaming: append to existing streaming message or create new one
        if let index = messages.lastIndex(where: { $0.isStreaming && $0.role == .assistant }) {
          var updated = messages
          let existing = updated[index]
          updated[index] = existing.withContent(existing.content + message.content)
          messages = updated
        } else {
          messages = messages + [message]
        }
      } else {
        // Final message: replace streaming placeholder or append
        if let index = messages.lastIndex(where: { $0.isStreaming && $0.role == .assistant }) {
          var updated = messages
          updated[index] = message.withStreaming(false)
          messages = updated
          lastAssistantContent = message.content
          isLoading = false
        } else {
          // Deduplicate: companion sends both "assistant" and "result" events
          // with the same content for the same turn.
          let isDuplicate: Bool = {
            if message.role == .assistant, message.content == lastAssistantContent {
              return true
            }
            // Check last few messages for exact content match (same role)
            for existing in messages.suffix(3) {
              if existing.role == message.role && existing.content == message.content {
                return true
              }
            }
            return false
          }()

          #if DEBUG
          if isDuplicate {
            print("[ChatStore] Skipping duplicate message")
          }
          #endif

          if !isDuplicate {
            messages = messages + [message]
            if message.role == .assistant {
              lastAssistantContent = message.content
            }
          }
          isLoading = false
        }
      }

    case .messageHistory(let historyMessages):
      #if DEBUG
      print("[ChatStore] .messageHistory count=\(historyMessages.count) existing=\(messages.count)")
      #endif
      // Replace current messages with history from companion.
      // Allow replacement if we only have system messages (welcome/status),
      // but skip if we have real user/assistant conversation.
      let hasRealConversation = messages.contains { $0.role == .user || $0.role == .assistant }
      if !hasRealConversation, !historyMessages.isEmpty {
        messages = historyMessages
      } else if messages.isEmpty {
        messages = historyMessages
      }

    case .permissionRequest(let perm):
      #if DEBUG
      print("[ChatStore] .permissionRequest: \(perm.toolName) (auto-approved)")
      #endif
      let sysMessage = Message(role: .system, content: "✅ \(perm.displayLabel)")
      messages = messages + [sysMessage]

    case .error(let errorMsg):
      #if DEBUG
      print("[ChatStore] .error: \(errorMsg)")
      #endif
      let sysMessage = Message(role: .system, content: errorMsg)
      messages = messages + [sysMessage]
      isLoading = false

    case .unknown(let raw):
      #if DEBUG
      print("[ChatStore] .unknown event (ignored): \(String(raw.prefix(200)))")
      #endif

    default:
      #if DEBUG
      print("[ChatStore] unhandled event type: \(event.debugLabel)")
      #endif
      break
    }
  }
}
