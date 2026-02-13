import SwiftUI

struct AgentDetailView: View {
  let agent: Agent

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        headerCard
        infoCard
      }
      .padding(16)
    }
    .background(AppColors.background)
    .navigationTitle(agent.name)
    .navigationBarTitleDisplayMode(.inline)
  }

  private var headerCard: some View {
    CardView {
      HStack(spacing: 16) {
        Image(systemName: agent.typeIcon)
          .font(.system(size: 32))
          .foregroundStyle(AppColors.accentSecondary)
          .frame(width: 56, height: 56)
          .background(AppColors.accentSecondary.opacity(0.12))
          .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

        VStack(alignment: .leading, spacing: 6) {
          Text(agent.name)
            .font(AppTypography.heading)
            .foregroundStyle(AppColors.text)

          Text(agent.type)
            .font(AppTypography.body)
            .foregroundStyle(AppColors.textMuted)

          StatusBadge(label: agent.status.label, kind: badgeKind)
        }

        Spacer()
      }
    }
  }

  private var infoCard: some View {
    CardView {
      VStack(spacing: 10) {
        if let task = agent.currentTask {
          infoRow(label: "Current Task", value: task)
        }
        if let started = agent.startedAt {
          infoRow(label: "Started", value: started.formatted())
        }
        infoRow(label: "ID", value: agent.id)
      }
    }
  }

  private func infoRow(label: String, value: String) -> some View {
    HStack {
      Text(label)
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textMuted)
      Spacer()
      Text(value)
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.text)
        .lineLimit(1)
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
