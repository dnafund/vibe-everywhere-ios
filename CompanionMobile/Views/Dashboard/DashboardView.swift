import SwiftUI

struct DashboardView: View {
  @EnvironmentObject private var appState: AppState

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 16) {
          connectionCard
          quickActions
          summaryCards
          recentActivity
        }
        .padding(16)
      }
      .background(AppColors.background)
      .navigationTitle("Vibe Everywhere")
      .refreshable {
        await appState.refreshAll()
      }
    }
  }

  // MARK: - Connection Card

  private var connectionCard: some View {
    CardView {
      HStack {
        VStack(alignment: .leading, spacing: 6) {
          Text("Server Status")
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textMuted)

          Text(serverDisplayURL)
            .font(AppTypography.mono)
            .foregroundStyle(AppColors.text)
            .lineLimit(1)
        }

        Spacer()

        connectionBadge
      }
    }
  }

  private var connectionBadge: some View {
    let badge: StatusBadge
    switch appState.connectionStatus {
    case .connected:
      badge = StatusBadge(label: "Online", kind: .connected)
    case .connecting:
      badge = StatusBadge(label: "Connecting", kind: .running)
    case .disconnected:
      badge = StatusBadge(label: "Offline", kind: .disconnected)
    case .error:
      badge = StatusBadge(label: "Error", kind: .error)
    }
    return badge
  }

  private var serverDisplayURL: String {
    let url = appState.settingsStore.settings.baseURL
    return url.isEmpty ? "Not configured" : url
  }

  // MARK: - Quick Actions

  private var quickActions: some View {
    HStack(spacing: 12) {
      QuickActionButton(icon: "bubble.left.fill", label: "Chat") {
        appState.selectedTab = .chat
      }
      QuickActionButton(icon: "checklist", label: "Tasks") {
        appState.selectedTab = .tasks
      }
      QuickActionButton(icon: "globe", label: "Web UI") {
        // Will open WebView
      }
    }
  }

  // MARK: - Summary Cards

  private var summaryCards: some View {
    HStack(spacing: 12) {
      SummaryCard(
        icon: "checklist",
        value: "\(appState.taskStore.tasks.filter { $0.status == .inProgress }.count)",
        label: "Active Tasks",
        color: AppColors.accentSecondary
      )
      SummaryCard(
        icon: "cpu",
        value: "\(appState.agentStore.runningAgents.count)",
        label: "Running Agents",
        color: AppColors.accent
      )
    }
  }

  // MARK: - Recent Activity

  private var recentActivity: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("Recent Activity")
        .font(AppTypography.heading)
        .foregroundStyle(AppColors.text)

      if appState.chatStore.messages.isEmpty && appState.taskStore.tasks.isEmpty {
        CardView {
          HStack {
            Image(systemName: "clock")
              .foregroundStyle(AppColors.textMuted)
            Text("No recent activity")
              .font(AppTypography.body)
              .foregroundStyle(AppColors.textMuted)
            Spacer()
          }
        }
      } else {
        ForEach(recentItems.prefix(5), id: \.id) { item in
          ActivityRow(item: item)
        }
      }
    }
  }

  private var recentItems: [ActivityItem] {
    let taskItems: [ActivityItem] = appState.taskStore.tasks.prefix(3).map { task in
      ActivityItem(
        id: task.id,
        icon: task.status.icon,
        title: task.title,
        subtitle: task.status.label,
        color: statusColor(for: task.status),
        timestamp: task.updatedAt
      )
    }

    let messageItems: [ActivityItem] = appState.chatStore.messages.suffix(2).map { msg in
      ActivityItem(
        id: msg.id,
        icon: msg.role == .user ? "person.fill" : "sparkles",
        title: msg.role == .user ? "You" : "Claude",
        subtitle: String(msg.content.prefix(60)),
        color: msg.role == .user ? AppColors.accentSecondary : AppColors.accent,
        timestamp: msg.timestamp
      )
    }

    return (taskItems + messageItems).sorted { $0.timestamp > $1.timestamp }
  }

  private func statusColor(for status: AgentTask.Status) -> Color {
    switch status {
    case .completed: return AppColors.success
    case .inProgress: return AppColors.accentSecondary
    case .failed: return AppColors.error
    case .pending: return AppColors.textMuted
    case .cancelled: return AppColors.warning
    }
  }
}

// MARK: - Subviews

struct QuickActionButton: View {
  let icon: String
  let label: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      CardView {
        VStack(spacing: 8) {
          Image(systemName: icon)
            .font(.system(size: 24))
            .foregroundStyle(AppColors.accentSecondary)
          Text(label)
            .font(AppTypography.captionMedium)
            .foregroundStyle(AppColors.text)
        }
        .frame(maxWidth: .infinity)
      }
    }
    .buttonStyle(.plain)
  }
}

struct SummaryCard: View {
  let icon: String
  let value: String
  let label: String
  let color: Color

  var body: some View {
    CardView {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text(value)
            .font(AppTypography.title)
            .foregroundStyle(color)
          Text(label)
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textMuted)
        }
        Spacer()
        Image(systemName: icon)
          .font(.system(size: 28))
          .foregroundStyle(color.opacity(0.3))
      }
    }
  }
}

struct ActivityItem: Identifiable {
  let id: String
  let icon: String
  let title: String
  let subtitle: String
  let color: Color
  let timestamp: Date
}

struct ActivityRow: View {
  let item: ActivityItem

  var body: some View {
    CardView {
      HStack(spacing: 12) {
        Image(systemName: item.icon)
          .font(.system(size: 16))
          .foregroundStyle(item.color)
          .frame(width: 32, height: 32)
          .background(item.color.opacity(0.12))
          .clipShape(Circle())

        VStack(alignment: .leading, spacing: 2) {
          Text(item.title)
            .font(AppTypography.bodyMedium)
            .foregroundStyle(AppColors.text)
          Text(item.subtitle)
            .font(AppTypography.caption)
            .foregroundStyle(AppColors.textMuted)
            .lineLimit(1)
        }

        Spacer()

        Text(item.timestamp, style: .relative)
          .font(AppTypography.caption)
          .foregroundStyle(AppColors.textMuted)
      }
    }
  }
}
