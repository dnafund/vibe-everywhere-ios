import SwiftUI

struct AgentCard: View {
  let agent: Agent
  @State private var isPulsing = false

  var body: some View {
    CardView {
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Image(systemName: agent.typeIcon)
            .font(.system(size: 22))
            .foregroundStyle(AppColors.accentSecondary)
            .frame(width: 36, height: 36)
            .background(AppColors.accentSecondary.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

          Spacer()

          StatusBadge(label: agent.status.label, kind: badgeKind)
        }

        Text(agent.name)
          .font(AppTypography.bodyMedium)
          .foregroundStyle(AppColors.text)
          .lineLimit(1)

        Text(agent.type)
          .font(AppTypography.caption)
          .foregroundStyle(AppColors.textMuted)

        if let task = agent.currentTask {
          Text(task)
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.accentSecondary)
            .lineLimit(2)
        }
      }
    }
    .opacity(agent.status == .running && isPulsing ? 0.85 : 1.0)
    .onAppear {
      if agent.status == .running {
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
          isPulsing = true
        }
      }
    }
  }

  private var badgeKind: StatusBadge.Kind {
    switch agent.status {
    case .running: return .running
    case .idle: return .idle
    case .stopped: return .disconnected
    case .error: return .error
    }
  }
}
