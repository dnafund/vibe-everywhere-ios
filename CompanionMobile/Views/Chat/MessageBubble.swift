import SwiftUI

struct MessageBubble: View {
  let message: Message
  var onOptionSelected: ((String) -> Void)?

  private var isUser: Bool { message.role == .user }
  private var isSystem: Bool { message.role == .system }

  var body: some View {
    if isSystem {
      systemBubble
    } else {
      chatBubble
    }
  }

  private var chatBubble: some View {
    HStack {
      if isUser { Spacer(minLength: 60) }

      VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
        if isUser {
          Text(message.content)
            .font(AppTypography.body)
            .foregroundStyle(AppColors.background)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(bubbleBackground)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else {
          assistantContent
        }

        if message.isStreaming {
          StreamingDotsView()
            .padding(.horizontal, 14)
        }

        Text(message.timestamp, style: .time)
          .font(AppTypography.caption)
          .foregroundStyle(AppColors.textMuted.opacity(0.6))
          .padding(.horizontal, 4)
      }

      if !isUser { Spacer(minLength: 60) }
    }
  }

  @ViewBuilder
  private var assistantContent: some View {
    VStack(alignment: .leading, spacing: 8) {
      if !message.content.isEmpty {
        markdownContent
          .padding(.horizontal, 14)
          .padding(.vertical, 10)
          .background(bubbleBackground)
          .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
      }

      if message.hasOptions, let callback = onOptionSelected {
        OptionButtonsView(questions: message.questions, onSelect: callback)
          .padding(.top, message.content.isEmpty ? CGFloat(0) : CGFloat(4))
      }
    }
  }

  private var markdownContent: some View {
    let attributed = Self.parseMarkdown(message.content)
    return Text(attributed)
      .font(AppTypography.body)
      .foregroundStyle(AppColors.text)
      .textSelection(.enabled)
  }

  @ViewBuilder
  private var bubbleBackground: some View {
    if isUser {
      AppColors.gradientPrimary
    } else {
      AppColors.surface
    }
  }

  private var systemBubble: some View {
    Text(message.content)
      .font(AppTypography.caption)
      .foregroundStyle(AppColors.textMuted)
      .multilineTextAlignment(.center)
      .padding(.horizontal, 20)
      .padding(.vertical, 8)
      .frame(maxWidth: .infinity)
  }

  // MARK: - Markdown Parsing

  private static func parseMarkdown(_ text: String) -> AttributedString {
    guard let result = try? AttributedString(
      markdown: text,
      options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    ) else {
      return AttributedString(text)
    }
    return result
  }
}
