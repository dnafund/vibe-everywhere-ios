import SwiftUI

struct ProjectPickerView: View {
  @EnvironmentObject private var appState: AppState
  @Environment(\.dismiss) private var dismiss
  @State private var projects: [Project] = []
  @State private var isLoading = true
  @State private var errorMessage: String?
  @State private var selectedPath: String?

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 8) {
          if isLoading {
            loadingState
          } else if let errorMessage {
            errorState(errorMessage)
          } else if projects.isEmpty {
            emptyState
          } else {
            Text("Recent")
              .font(.system(size: 13, weight: .medium))
              .foregroundStyle(AppColors.textMuted)
              .padding(.horizontal, 4)
              .padding(.top, 4)

            ForEach(projects) { project in
              projectRow(project)
            }
          }
        }
        .padding(16)
      }
      .background(AppColors.background)
      .navigationTitle("Projects")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Done") { dismiss() }
            .foregroundStyle(AppColors.accentSecondary)
        }
      }
      .task {
        await loadProjects()
      }
    }
  }

  private func projectRow(_ project: Project) -> some View {
    let isSelected = project.path == selectedPath

    return Button {
      selectedPath = project.path
      Task {
        // Reconnect WebSocket (companion auto-detects the active session)
        if !appState.webSocket.isConnected {
          await appState.connectIfNeeded()
        }
      }
      dismiss()
    } label: {
      HStack(spacing: 12) {
        Image(systemName: project.icon)
          .font(.system(size: 16))
          .foregroundStyle(project.isGit ? AppColors.accentSecondary : AppColors.textMuted)
          .frame(width: 24)

        VStack(alignment: .leading, spacing: 2) {
          Text(project.displayName)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(AppColors.text)
            .lineLimit(1)

          Text(project.path)
            .font(.system(size: 12))
            .foregroundStyle(AppColors.textMuted)
            .lineLimit(1)
            .truncationMode(.middle)
        }

        Spacer()

        if isSelected {
          Image(systemName: "checkmark")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(AppColors.accent)
        }
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 10)
      .background(isSelected ? AppColors.surface : Color.clear)
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
  }

  private var loadingState: some View {
    VStack(spacing: 12) {
      Spacer().frame(height: 40)
      ProgressView()
        .tint(AppColors.textMuted)
      Text("Loading projects...")
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textMuted)
    }
    .frame(maxWidth: .infinity)
  }

  private var emptyState: some View {
    VStack(spacing: 12) {
      Spacer().frame(height: 40)
      Image(systemName: "folder.badge.questionmark")
        .font(.system(size: 36))
        .foregroundStyle(AppColors.textMuted.opacity(0.3))
      Text("No projects found")
        .font(AppTypography.heading)
        .foregroundStyle(AppColors.textMuted)
      Text("Projects are scanned from your computer's working directories")
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textMuted.opacity(0.7))
        .multilineTextAlignment(.center)
      retryButton
    }
    .frame(maxWidth: .infinity)
  }

  private func errorState(_ message: String) -> some View {
    VStack(spacing: 12) {
      Spacer().frame(height: 40)
      Image(systemName: "exclamationmark.triangle")
        .font(.system(size: 36))
        .foregroundStyle(AppColors.error.opacity(0.5))
      Text("Failed to load")
        .font(AppTypography.heading)
        .foregroundStyle(AppColors.textMuted)
      Text(message)
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textMuted.opacity(0.7))
        .multilineTextAlignment(.center)
      retryButton
    }
    .frame(maxWidth: .infinity)
  }

  private var retryButton: some View {
    Button {
      Task { await loadProjects() }
    } label: {
      HStack(spacing: 6) {
        Image(systemName: "arrow.clockwise")
        Text("Retry")
      }
      .font(.system(size: 14, weight: .medium))
      .foregroundStyle(AppColors.accentSecondary)
      .padding(.horizontal, 16)
      .padding(.vertical, 8)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
    .padding(.top, 8)
  }

  private func loadProjects() async {
    isLoading = true
    errorMessage = nil
    do {
      projects = try await appState.apiClient.listProjects()
      if let currentProject = appState.sessionStore.selectedSession?.projectPath {
        selectedPath = currentProject
      }
    } catch {
      projects = []
      errorMessage = error.localizedDescription
    }
    isLoading = false
  }
}
