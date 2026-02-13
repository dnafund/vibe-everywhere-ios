import SwiftUI

struct TaskDetailView: View {
  let task: AgentTask

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        headerCard
        if let description = task.description, !description.isEmpty {
          descriptionCard(description)
        }
        if let output = task.output, !output.isEmpty {
          outputCard(output)
        }
        metadataCard
      }
      .padding(16)
    }
    .background(AppColors.background)
    .navigationTitle("Task Detail")
    .navigationBarTitleDisplayMode(.inline)
  }

  private var headerCard: some View {
    CardView {
      VStack(alignment: .leading, spacing: 12) {
        Text(task.title)
          .font(AppTypography.heading)
          .foregroundStyle(AppColors.text)

        HStack {
          StatusBadge(label: task.status.label, kind: badgeKind)
          Spacer()
          if let agent = task.agentName {
            Label(agent, systemImage: "cpu")
              .font(AppTypography.captionMedium)
              .foregroundStyle(AppColors.accentSecondary)
          }
        }
      }
    }
  }

  private func descriptionCard(_ text: String) -> some View {
    CardView {
      VStack(alignment: .leading, spacing: 8) {
        Text("Description")
          .font(AppTypography.captionMedium)
          .foregroundStyle(AppColors.textMuted)
        Text(text)
          .font(AppTypography.body)
          .foregroundStyle(AppColors.text)
      }
    }
  }

  private func outputCard(_ text: String) -> some View {
    CardView {
      VStack(alignment: .leading, spacing: 8) {
        Text("Output")
          .font(AppTypography.captionMedium)
          .foregroundStyle(AppColors.textMuted)
        ScrollView(.horizontal, showsIndicators: false) {
          Text(text)
            .font(AppTypography.mono)
            .foregroundStyle(AppColors.text)
        }
      }
    }
  }

  private var metadataCard: some View {
    CardView {
      VStack(spacing: 8) {
        metadataRow(label: "Created", value: task.createdAt.formatted())
        metadataRow(label: "Updated", value: task.updatedAt.formatted())
        metadataRow(label: "ID", value: task.id)
      }
    }
  }

  private func metadataRow(label: String, value: String) -> some View {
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
    switch task.status {
    case .completed: return .completed
    case .inProgress: return .running
    case .failed: return .error
    case .pending: return .pending
    case .cancelled: return .disconnected
    }
  }
}
