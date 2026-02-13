import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
  @EnvironmentObject private var appState: AppState
  @State private var inputText = ""
  @State private var chatMode: ChatMode = .code
  @State private var chatModel: ChatModel = .sonnet
  @State private var showSessionPicker = false
  @State private var attachedImage: UIImage?
  @FocusState private var isInputFocused: Bool

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        messagesList
        // Attached image preview
        if let image = attachedImage {
          HStack {
            Image(uiImage: image)
              .resizable()
              .scaledToFit()
              .frame(height: 60)
              .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
              .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                  .stroke(AppColors.surfaceBorder, lineWidth: 1)
              )
            Text("Image attached")
              .font(AppTypography.caption)
              .foregroundStyle(AppColors.textMuted)
            Spacer()
            Button {
              attachedImage = nil
            } label: {
              Image(systemName: "xmark.circle.fill")
                .foregroundStyle(AppColors.textMuted)
            }
          }
          .padding(.horizontal, 16)
          .padding(.vertical, 4)
          .background(AppColors.surface.opacity(0.3))
        }

        ChatInputBar(
          text: $inputText,
          mode: $chatMode,
          model: $chatModel,
          isLoading: appState.chatStore.isLoading,
          isConnected: appState.webSocket.isConnected,
          sessionName: appState.sessionStore.selectedSession?.displayName,
          repoName: appState.sessionStore.selectedSession?.projectName
            ?? (appState.webSocket.isConnected ? "Connected" : "Not connected"),
          isFocused: $isInputFocused,
          onSend: sendMessage,
          onRepoTap: {
            if !appState.webSocket.isConnected {
              autoConnectIfNeeded()
            }
          },
          onSessionTap: { showSessionPicker = true },
          onPhotoPicked: handlePhotoPicked,
          onFilePicked: handleFilePicked
        )
      }
      .background(AppColors.background)
      .navigationTitle("Chat")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            showSessionPicker = true
          } label: {
            Image(systemName: "sidebar.left")
              .foregroundStyle(AppColors.textMuted)
          }
        }
      }
      .sheet(isPresented: $showSessionPicker) {
        SessionListView()
          .environmentObject(appState)
      }
      .onAppear {
        autoConnectIfNeeded()
      }
    }
  }

  private func autoConnectIfNeeded() {
    guard !appState.webSocket.isConnected,
          appState.settingsStore.hasValidConfiguration else { return }
    Task {
      await appState.connectIfNeeded()
    }
  }

  private var messagesList: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(spacing: 8) {
          if appState.chatStore.messages.isEmpty {
            emptyState
          } else {
            ForEach(appState.chatStore.messages) { message in
              MessageBubble(message: message) { selectedOption in
                sendOptionResponse(selectedOption)
              }
              .id(message.id)
            }
          }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
      }
      .scrollDismissesKeyboard(.interactively)
      .onChange(of: appState.chatStore.messages) { _ in
        guard let lastID = appState.chatStore.messages.last?.id else { return }
        withAnimation(.easeOut(duration: 0.2)) {
          proxy.scrollTo(lastID, anchor: .bottom)
        }
      }
    }
  }

  private var emptyState: some View {
    VStack(spacing: 16) {
      Spacer()
        .frame(height: 100)

      if !appState.webSocket.isConnected {
        Image(systemName: "wifi.slash")
          .font(.system(size: 48))
          .foregroundStyle(AppColors.error.opacity(0.3))
        Text("Not connected")
          .font(AppTypography.heading)
          .foregroundStyle(AppColors.textMuted)
        Text("Tap to reconnect to Companion")
          .font(AppTypography.caption)
          .foregroundStyle(AppColors.textMuted.opacity(0.7))
        Button {
          autoConnectIfNeeded()
        } label: {
          HStack(spacing: 6) {
            Image(systemName: "arrow.clockwise")
            Text("Reconnect")
          }
          .font(.system(size: 14, weight: .medium))
          .foregroundStyle(AppColors.accentSecondary)
          .padding(.horizontal, 16)
          .padding(.vertical, 8)
          .background(AppColors.surface)
          .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
      } else {
        Image(systemName: "bubble.left.and.bubble.right")
          .font(.system(size: 48))
          .foregroundStyle(AppColors.textMuted.opacity(0.3))
        Text("Start a conversation")
          .font(AppTypography.heading)
          .foregroundStyle(AppColors.textMuted)
        Text("Send a message to Claude")
          .font(AppTypography.caption)
          .foregroundStyle(AppColors.textMuted.opacity(0.7))
      }
    }
  }

  private func sendOptionResponse(_ option: String) {
    let text = option.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return }

    UIImpactFeedbackGenerator(style: .medium).impactOccurred()

    let model = chatModel
    let mode = chatMode
    Task {
      if !appState.webSocket.isConnected {
        await appState.connectIfNeeded()
        try? await Task.sleep(nanoseconds: 500_000_000)
      }

      if appState.webSocket.isConnected {
        await appState.chatStore.sendViaWebSocket(
          text, webSocket: appState.webSocket, model: model, mode: mode
        )
      } else {
        await appState.chatStore.send(text, via: appState.apiClient)
      }
    }
  }

  private func sendMessage() {
    let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
    let image = attachedImage

    // Need either text or image
    guard !text.isEmpty || image != nil else { return }
    inputText = ""
    attachedImage = nil
    isInputFocused = false

    UIImpactFeedbackGenerator(style: .light).impactOccurred()

    let model = chatModel
    let mode = chatMode
    Task {
      // Build message with optional base64 image
      var messageText = text
      if let img = image {
        let base64 = imageToBase64(img, maxSize: 1024)
        if text.isEmpty {
          messageText = "[Attached image (base64)]\n\ndata:image/jpeg;base64,\(base64)"
        } else {
          messageText = "\(text)\n\n[Attached image (base64)]\n\ndata:image/jpeg;base64,\(base64)"
        }
      }

      // Auto-reconnect if WS is down
      if !appState.webSocket.isConnected {
        await appState.connectIfNeeded()
        try? await Task.sleep(nanoseconds: 500_000_000)
      }

      if appState.webSocket.isConnected {
        await appState.chatStore.sendViaWebSocket(
          messageText, webSocket: appState.webSocket, model: model, mode: mode
        )
      } else {
        await appState.chatStore.send(messageText, via: appState.apiClient)
      }
    }
  }

  private func handlePhotoPicked(_ image: UIImage) {
    attachedImage = image
    isInputFocused = true
  }

  private func handleFilePicked(_ url: URL) {
    guard url.startAccessingSecurityScopedResource() else { return }
    defer { url.stopAccessingSecurityScopedResource() }

    let filename = url.lastPathComponent
    let ext = url.pathExtension.lowercased()
    let textExts = ["txt", "md", "json", "csv", "swift", "ts", "js", "py",
                    "html", "css", "yaml", "yml", "xml", "sh", "bat", "log",
                    "env", "toml", "ini", "cfg", "sql", "rs", "go", "java",
                    "kt", "rb", "php", "c", "cpp", "h", "hpp", "m"]

    if textExts.contains(ext) {
      if let content = try? String(contentsOf: url, encoding: .utf8) {
        let truncated = String(content.prefix(8000))
        let attachment = "📎 File: \(filename)\n```\n\(truncated)\n```"
        if inputText.isEmpty {
          inputText = attachment
        } else {
          inputText = inputText + "\n\n" + attachment
        }
      }
    } else if ["png", "jpg", "jpeg", "gif", "webp", "heic"].contains(ext) {
      if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
        attachedImage = image
      }
    } else {
      inputText = inputText + (inputText.isEmpty ? "" : "\n") + "📎 File: \(filename) (binary file, cannot preview)"
    }
    isInputFocused = true
  }

  private func imageToBase64(_ image: UIImage, maxSize: CGFloat) -> String {
    let size = image.size
    let scale = min(maxSize / size.width, maxSize / size.height, 1.0)
    let newSize = CGSize(width: size.width * scale, height: size.height * scale)

    UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
    image.draw(in: CGRect(origin: .zero, size: newSize))
    let resized = UIGraphicsGetImageFromCurrentImageContext()
    UIGraphicsEndImageContext()

    let data = resized?.jpegData(compressionQuality: 0.7) ?? Data()
    return data.base64EncodedString()
  }
}
