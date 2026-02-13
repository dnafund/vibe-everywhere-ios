import SwiftUI

struct StatusBadge: View {
  let label: String
  let kind: Kind

  enum Kind {
    case connected, disconnected, running, idle, error, pending, completed

    var color: Color {
      switch self {
      case .connected, .completed: return AppColors.success
      case .running: return AppColors.accentSecondary
      case .idle, .pending: return AppColors.textMuted
      case .disconnected: return AppColors.warning
      case .error: return AppColors.error
      }
    }
  }

  var body: some View {
    HStack(spacing: 6) {
      Circle()
        .fill(kind.color)
        .frame(width: 8, height: 8)
      Text(label)
        .font(AppTypography.caption)
        .foregroundStyle(kind.color)
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 5)
    .background(kind.color.opacity(0.12))
    .clipShape(Capsule())
  }
}
