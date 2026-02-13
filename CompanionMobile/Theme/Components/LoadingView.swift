import SwiftUI

struct LoadingView: View {
  let message: String

  init(_ message: String = "Loading...") {
    self.message = message
  }

  var body: some View {
    VStack(spacing: 12) {
      ProgressView()
        .tint(AppColors.accent)
      Text(message)
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textMuted)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppColors.background)
  }
}
