import SwiftUI

struct EmptyStateView: View {
  let icon: String
  let title: String
  let subtitle: String
  let actionTitle: String?
  let action: (() -> Void)?

  init(
    icon: String,
    title: String,
    subtitle: String,
    actionTitle: String? = nil,
    action: (() -> Void)? = nil
  ) {
    self.icon = icon
    self.title = title
    self.subtitle = subtitle
    self.actionTitle = actionTitle
    self.action = action
  }

  var body: some View {
    VStack(spacing: 16) {
      Image(systemName: icon)
        .font(.system(size: 48))
        .foregroundStyle(AppColors.textMuted.opacity(0.5))

      VStack(spacing: 6) {
        Text(title)
          .font(AppTypography.heading)
          .foregroundStyle(AppColors.text)
        Text(subtitle)
          .font(AppTypography.caption)
          .foregroundStyle(AppColors.textMuted)
          .multilineTextAlignment(.center)
      }

      if let actionTitle, let action {
        GradientButton(actionTitle, action: action)
          .frame(width: 200)
      }
    }
    .padding(32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
