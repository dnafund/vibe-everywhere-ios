import SwiftUI

struct SessionListView: View {
  @EnvironmentObject private var appState: AppState
  @Environment(\.dismiss) private var dismiss
  @State private var showNewSession = false
  /// Set by NewSessionView via onDismiss to signal session was created
  @State private var shouldDismissAfterCreate = false

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          newSessionButton

          if appState.sessionStore.sessions.isEmpty && !appState.sessionStore.isLoading {
            emptyState
          } else {
            // Active sessions
            ForEach(appState.sessionStore.groupedSessions) { group in
              sessionGroup(group)
            }

            // Archived section
            if !appState.sessionStore.archivedSessions.isEmpty {
              archivedSection
            }
          }
        }
        .padding(16)
      }
      .background(AppColors.background)
      .navigationTitle("Sessions")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button("Done") { dismiss() }
            .foregroundStyle(AppColors.accentSecondary)
        }
      }
      .task {
        await appState.sessionStore.refresh(via: appState.apiClient)
      }
      .sheet(isPresented: $showNewSession, onDismiss: {
        // After NewSessionView dismisses, check if we should close SessionListView too
        if shouldDismissAfterCreate {
          shouldDismissAfterCreate = false
          dismiss()
        }
      }) {
        NewSessionView(onSessionCreated: {
          shouldDismissAfterCreate = true
        })
        .environmentObject(appState)
      }
    }
  }

  // MARK: - New Session Button

  private var newSessionButton: some View {
    Button {
      showNewSession = true
    } label: {
      HStack {
        Image(systemName: "plus")
          .font(.system(size: 14, weight: .semibold))
        Text("New Session")
          .font(.system(size: 15, weight: .semibold))
      }
      .foregroundStyle(.white)
      .frame(maxWidth: .infinity)
      .padding(.vertical, 12)
      .background(AppColors.accent)
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
  }

  // MARK: - Session Group

  private func sessionGroup(_ group: SessionGroup) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 6) {
        Image(systemName: "chevron.down")
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(AppColors.textMuted)
        Text(group.projectPath)
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(AppColors.textMuted)
          .lineLimit(1)
          .truncationMode(.middle)
        Text("\(group.sessions.count)")
          .font(.system(size: 11))
          .foregroundStyle(AppColors.textMuted.opacity(0.6))
        Spacer()
      }

      ForEach(group.sessions) { session in
        sessionRow(session)
      }
    }
  }

  // MARK: - Session Row

  private func sessionRow(_ session: Session) -> some View {
    let isSelected = session.sessionId == appState.sessionStore.selectedSessionId
    let isArchived = appState.sessionStore.isArchived(session.sessionId)

    return Button {
      appState.sessionStore.select(session.sessionId)
      appState.reconnectWebSocket(toSession: session.sessionId)
      let welcomeMsg = Message(
        role: .system,
        content: "Switched to \(session.displayName). Send a message to continue."
      )
      appState.chatStore.clearMessages()
      appState.chatStore.messages = [welcomeMsg]
      appState.selectedTab = .chat
      dismiss()
    } label: {
      HStack(spacing: 10) {
        RoundedRectangle(cornerRadius: 2)
          .fill(isSelected ? AppColors.accent : Color.clear)
          .frame(width: 3, height: 32)

        Circle()
          .fill(session.isActive ? AppColors.success : AppColors.textMuted.opacity(0.4))
          .frame(width: 8, height: 8)

        Text(session.displayName)
          .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
          .foregroundStyle(isArchived ? AppColors.textMuted : AppColors.text)

        if let model = session.model {
          Text(modelBadge(model))
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(AppColors.accentSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(AppColors.accentSecondary.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        }

        Spacer()

        // Archive button
        Button {
          withAnimation(.easeInOut(duration: 0.2)) {
            appState.sessionStore.toggleArchive(session.sessionId)
          }
        } label: {
          Image(systemName: isArchived ? "tray.and.arrow.up" : "archivebox")
            .font(.system(size: 13))
            .foregroundStyle(AppColors.textMuted)
            .frame(width: 28, height: 28)
        }
        .buttonStyle(.plain)
      }
      .padding(.vertical, 6)
      .padding(.horizontal, 8)
      .background(isSelected ? AppColors.surface : Color.clear)
      .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
  }

  // MARK: - Archived Section

  private var archivedSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      Button {
        withAnimation(.easeInOut(duration: 0.25)) {
          appState.sessionStore.showArchived.toggle()
        }
      } label: {
        HStack(spacing: 6) {
          Image(systemName: appState.sessionStore.showArchived ? "chevron.down" : "chevron.right")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(AppColors.textMuted)
          Image(systemName: "archivebox")
            .font(.system(size: 12))
            .foregroundStyle(AppColors.textMuted)
          Text("Archived")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(AppColors.textMuted)
          Text("\(appState.sessionStore.archivedSessions.count)")
            .font(.system(size: 11))
            .foregroundStyle(AppColors.textMuted.opacity(0.6))
          Spacer()
        }
        .padding(.top, 8)
      }
      .buttonStyle(.plain)

      if appState.sessionStore.showArchived {
        ForEach(appState.sessionStore.groupedArchivedSessions) { group in
          sessionGroup(group)
        }
        .transition(.opacity.combined(with: .move(edge: .top)))
      }
    }
  }

  // MARK: - Empty State

  private var emptyState: some View {
    VStack(spacing: 12) {
      Spacer().frame(height: 40)
      Image(systemName: "bolt.horizontal.circle")
        .font(.system(size: 36))
        .foregroundStyle(AppColors.textMuted.opacity(0.3))
      Text("No sessions found")
        .font(AppTypography.heading)
        .foregroundStyle(AppColors.textMuted)
      Text("Start Claude Companion on your machine")
        .font(AppTypography.caption)
        .foregroundStyle(AppColors.textMuted.opacity(0.7))
    }
    .frame(maxWidth: .infinity)
  }

  // MARK: - Helpers

  private func modelBadge(_ model: String) -> String {
    let lower = model.lowercased()
    if lower.contains("claude") { return "Claude" }
    if lower.contains("opus") { return "Opus" }
    if lower.contains("sonnet") { return "Sonnet" }
    if lower.contains("haiku") { return "Haiku" }
    return "Claude"
  }
}
