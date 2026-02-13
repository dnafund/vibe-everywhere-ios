import SwiftUI

struct TaskRow: View {
  let task: AgentTask

  var body: some View {
    HStack(spacing: 12) {
      statusIcon

      VStack(alignment: .leading, spacing: 4) {
        Text(task.title)
          .font(AppTypography.bodyMedium)
          .foregroundStyle(AppColors.text)
          .lineLimit(2)

        HStack(spacing: 8) {
          if let agent = task.agentName {
            Label(agent, systemImage: "cpu")
              .font(AppTypography.caption)
              .foregroundStyle(AppColors.textMuted)
          }

          Text(task.updatedAt, style: .relative)
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textMuted.opacity(0.7))
        }
      }

      Spacer()

      StatusBadge(label: task.status.label, kind: badgeKind)
    }
    .padding(.vertical, 4)
  }

  private var statusIcon: some View {
    Image(systemName: task.status.icon)
      .font(.system(size: 18))
      .foregroundStyle(statusColor)
      .frame(width: 28, height: 28)
  }

  private var statusColor: Color {
    switch task.status {
    case .completed: return AppColors.success
    case .inProgress: return AppColors.accentSecondary
    case .failed: return AppColors.error
    case .pending: return AppColors.textMuted
    case .cancelled: return AppColors.warning
    }
  }

  private var badgeKind: StatusBadge.Kind {
    switch task.status {
    case .completed: return .completed
    case .inProgress: return .running
    case .failed: return .error
    case .pending: return .pending
    case .cancelled: return .disconnected
    }
  }
}
