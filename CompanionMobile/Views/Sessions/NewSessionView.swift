import SwiftUI

struct NewSessionView: View {
  @EnvironmentObject private var appState: AppState
  @Environment(\.dismiss) private var dismiss
  @State private var projects: [Project] = []
  @State private var activeSessions: [Session] = []
  @State private var isLoading = true
  @State private var isCreating = false
  @State private var creatingStatus: String = "Starting Claude session..."
  @State private var errorMessage: String?

  var onSessionCreated: (() -> Void)?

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
            headerText
            ForEach(projects) { project in
              projectRow(project)
            }
          }
        }
        .padding(16)
      }
      .background(AppColors.background)
      .navigationTitle("New Session")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Cancel") { dismiss() }
            .foregroundStyle(AppColors.textMuted)
        }
      }
      .task {
        await loadProjects()
      }
      .allowsHitTesting(!isCreating)
      .overlay {
        if isCreating {
          creatingOverlay
        }
      }
    }
  }

  private var headerText: some View {
    Text("Select a project folder. Green dot = active Claude session on PC.")
      .font(.system(size: 13))
      .foregroundStyle(AppColors.textMuted)
      .padding(.horizontal, 4)
      .padding(.bottom, 8)
  }

  private func hasActiveSession(for project: Project) -> Bool {
    let folderName = (project.path as NSString).lastPathComponent.lowercased()
    return activeSessions.contains { session in
      let sessionPath = (session.projectPath ?? "").replacingOccurrences(of: "\\", with: "/").lowercased()
      return sessionPath.hasSuffix("/" + folderName) || sessionPath == project.path.lowercased()
    }
  }

  private func projectRow(_ project: Project) -> some View {
    let isActive = hasActiveSession(for: project)
    return Button {
      Task { await createSession(project: project) }
    } label: {
      HStack(spacing: 12) {
        ZStack(alignment: .topTrailing) {
          Image(systemName: project.icon)
            .font(.system(size: 16))
            .foregroundStyle(project.isGit ? AppColors.accentSecondary : AppColors.textMuted)
            .frame(width: 24)

          if isActive {
            Circle()
              .fill(Color.green)
              .frame(width: 8, height: 8)
              .offset(x: 4, y: -2)
          }
        }

        VStack(alignment: .leading, spacing: 2) {
          Text(project.displayName)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(AppColors.text)
            .lineLimit(1)

          Text(isActive ? "Session active" : project.path)
            .font(.system(size: 12))
            .foregroundStyle(isActive ? Color.green : AppColors.textMuted)
            .lineLimit(1)
            .truncationMode(.middle)
        }

        Spacer()

        Image(systemName: isActive ? "arrow.right.circle.fill" : "plus.circle")
          .font(.system(size: 16))
          .foregroundStyle(isActive ? Color.green : AppColors.accent)
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 10)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
  }

  private var creatingOverlay: some View {
    ZStack {
      Color.black.opacity(0.3)
        .ignoresSafeArea()
      VStack(spacing: 12) {
        ProgressView()
          .tint(.white)
        Text(creatingStatus)
          .font(.system(size: 14, weight: .medium))
          .foregroundStyle(.white)
          .multilineTextAlignment(.center)
      }
      .padding(24)
      .background(.ultraThinMaterial)
      .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
      async let fetchedProjects = appState.apiClient.listProjects()
      async let fetchedSessions = appState.apiClient.listSessions()
      projects = try await fetchedProjects
      activeSessions = (try? await fetchedSessions) ?? []
    } catch {
      projects = []
      errorMessage = error.localizedDescription
    }
    isLoading = false
  }

  private func createSession(project: Project) async {
    isCreating = true
    creatingStatus = "Starting Claude session..."
    errorMessage = nil

    // Fetch fresh session list to snapshot ALL existing IDs before creating
    let freshSessions = (try? await appState.apiClient.listSessions()) ?? activeSessions
    let existingIds: [String] = freshSessions.map(\.sessionId)

    // Always force a brand-new session (skip reusing existing)
    do {
      let response = try await appState.apiClient.createSession(
        projectPath: project.path, forceNew: true
      )
      connectToSession(response, project: project)
      return
    } catch APIError.serverError(504, let body) {
      // Claude spawned but not detected yet — poll without re-spawning
      print("[NewSession] 504 - will poll: \(body)")
    } catch APIError.serverError(502, _) {
      errorMessage = "Cannot reach PC (502).\n\nMake sure companion is running and tunnel is active."
      isCreating = false
      return
    } catch APIError.serverError(500, let body) {
      errorMessage = "Failed to start Claude (500).\n\n\(body.prefix(200))"
      isCreating = false
      return
    } catch APIError.serverError(let statusCode, let body) {
      errorMessage = "Server error (\(statusCode)).\n\n\(body.prefix(200))"
      isCreating = false
      return
    } catch APIError.networkError(let underlying) {
      errorMessage = "Network error.\n\n\(underlying.localizedDescription)"
      isCreating = false
      return
    } catch {
      errorMessage = "Error: \(error.localizedDescription)"
      isCreating = false
      return
    }

    // Poll-only retries (no new spawn) — exclude old sessions so we only find the new one
    let maxPolls = 3
    for attempt in 0..<maxPolls {
      creatingStatus = "Waiting for Claude to connect...\n(\(attempt + 1)/\(maxPolls))"
      do {
        let response = try await appState.apiClient.pollSession(
          projectPath: project.path,
          excludeSessionIds: existingIds
        )
        connectToSession(response, project: project)
        return
      } catch let APIError.serverError(statusCode, _) where statusCode == 504 {
        if attempt < maxPolls - 1 { continue }
      } catch {
        break
      }
    }

    errorMessage = "Claude session is starting but taking longer than usual for \"\(project.displayName)\".\n\nWait a moment and try again."
    isCreating = false
  }

  private func connectToSession(_ response: NewSessionResponse, project: Project) {
    let newSession = Session(
      sessionId: response.sessionId,
      name: response.name ?? project.displayName,
      projectPath: response.projectPath ?? project.path,
      state: response.state ?? "active",
      model: nil,
      archived: false,
      createdAt: response.createdAt ?? ISO8601DateFormatter().string(from: Date())
    )
    appState.sessionStore.addAndSelect(newSession)
    appState.reconnectWebSocket(toSession: response.sessionId)

    // Show welcome message so the chat isn't empty
    let welcomeMsg = Message(
      role: .system,
      content: "Connected to \(project.displayName). Send a message to start."
    )
    appState.chatStore.clearMessages()
    appState.chatStore.messages = [welcomeMsg]

    // Signal parent, switch to chat, then dismiss
    isCreating = false
    onSessionCreated?()
    appState.selectedTab = .chat
    dismiss()
  }
}
