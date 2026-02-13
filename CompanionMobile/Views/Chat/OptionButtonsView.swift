import SwiftUI

struct OptionButtonsView: View {
  let questions: [MessageQuestion]
  let onSelect: (String) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      ForEach(Array(questions.enumerated()), id: \.offset) { _, question in
        questionSection(question)
      }
    }
  }

  private func questionSection(_ question: MessageQuestion) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      if !question.question.isEmpty {
        Text(question.question)
          .font(.system(size: 14, weight: .medium))
          .foregroundStyle(AppColors.text)
          .fixedSize(horizontal: false, vertical: true)
      }

      ForEach(Array(question.options.enumerated()), id: \.offset) { _, option in
        optionButton(option)
      }
    }
  }

  private func optionButton(_ option: MessageOption) -> some View {
    Button {
      UIImpactFeedbackGenerator(style: .light).impactOccurred()
      onSelect(option.label)
    } label: {
      HStack(spacing: 10) {
        VStack(alignment: .leading, spacing: 2) {
          Text(option.label)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(AppColors.accentSecondary)
            .lineLimit(2)

          if !option.description.isEmpty {
            Text(option.description)
              .font(.system(size: 12))
              .foregroundStyle(AppColors.textMuted)
              .lineLimit(3)
              .fixedSize(horizontal: false, vertical: true)
          }
        }

        Spacer()

        Image(systemName: "chevron.right")
          .font(.system(size: 12, weight: .semibold))
          .foregroundStyle(AppColors.accentSecondary.opacity(0.6))
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 10)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .stroke(AppColors.accentSecondary.opacity(0.3), lineWidth: 1)
      )
    }
    .buttonStyle(.plain)
  }
}
