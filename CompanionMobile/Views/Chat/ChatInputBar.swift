import SwiftUI

struct ChatInputBar: View {
  @Binding var text: String
  @Binding var mode: ChatMode
  @Binding var model: ChatModel
  let isLoading: Bool
  let isConnected: Bool
  let sessionName: String?
  let repoName: String
  var isFocused: FocusState<Bool>.Binding
  let onSend: () -> Void
  let onRepoTap: () -> Void
  let onSessionTap: () -> Void
  let onPhotoPicked: (UIImage) -> Void
  let onFilePicked: (URL) -> Void

  var body: some View {
    VStack(spacing: 0) {
      Rectangle()
        .fill(AppColors.surfaceBorder)
        .frame(height: 0.5)

      VStack(spacing: 6) {
        // Text input + send button
        HStack(alignment: .bottom, spacing: 10) {
          TextField("Send a message to Claude...", text: $text, axis: .vertical)
            .font(AppTypography.body)
            .foregroundStyle(AppColors.text)
            .lineLimit(1...5)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .focused(isFocused)

          sendButton
        }

        // Toolbar row: +, mode, model
        ChatToolbar(
          mode: $mode,
          model: $model,
          onAttach: pasteFromClipboard,
          onPhotoPicked: onPhotoPicked,
          onFilePicked: onFilePicked
        )

        // Meta bar: repo + session chips
        ChatMetaBar(
          repoName: repoName,
          sessionName: sessionName,
          isConnected: isConnected,
          onRepoTap: onRepoTap,
          onSessionTap: onSessionTap
        )
      }
      .padding(.horizontal, 12)
      .padding(.top, 8)
      .padding(.bottom, 4)
      .background(AppColors.surface.opacity(0.5))
    }
  }

  private var sendButton: some View {
    Button(action: onSend) {
      Image(systemName: isLoading ? "stop.circle.fill" : "arrow.up.circle.fill")
        .font(.system(size: 32))
        .foregroundStyle(canSend ? AppColors.accentSecondary : AppColors.textMuted.opacity(0.3))
    }
    .disabled(!canSend)
  }

  private var canSend: Bool {
    !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading
  }

  private func pasteFromClipboard() {
    guard let clipboard = UIPasteboard.general.string, !clipboard.isEmpty else { return }
    if text.isEmpty {
      text = clipboard
    } else {
      text = text + "\n" + clipboard
    }
    isFocused.wrappedValue = true
  }
}
