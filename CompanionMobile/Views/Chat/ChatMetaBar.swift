import SwiftUI

struct ChatMetaBar: View {
  let repoName: String
  let sessionName: String?
  let isConnected: Bool
  let onRepoTap: () -> Void
  let onSessionTap: () -> Void

  var body: some View {
    HStack(spacing: 8) {
      repoChip
      if let sessionName {
        sessionChip(sessionName)
      }
      Spacer()
    }
  }

  private var repoChip: some View {
    Button(action: onRepoTap) {
      HStack(spacing: 6) {
        Image(systemName: "folder.fill")
          .font(.system(size: 11))
          .foregroundStyle(AppColors.textMuted)
        Text(repoName)
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(AppColors.text.opacity(0.8))
          .lineLimit(1)
        Circle()
          .fill(isConnected ? AppColors.success : AppColors.error)
          .frame(width: 6, height: 6)
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 5)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 8, style: .continuous)
          .stroke(AppColors.surfaceBorder, lineWidth: 1)
      )
    }
  }

  private func sessionChip(_ name: String) -> some View {
    Button(action: onSessionTap) {
      HStack(spacing: 5) {
        Image(systemName: "bolt.fill")
          .font(.system(size: 10))
          .foregroundStyle(AppColors.accentSecondary)
        Text(name)
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(AppColors.text.opacity(0.8))
          .lineLimit(1)
        Image(systemName: "chevron.down")
          .font(.system(size: 8, weight: .bold))
          .foregroundStyle(AppColors.textMuted)
      }
      .padding(.horizontal, 10)
      .padding(.vertical, 5)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 8, style: .continuous)
          .stroke(AppColors.surfaceBorder, lineWidth: 1)
      )
    }
  }
}
