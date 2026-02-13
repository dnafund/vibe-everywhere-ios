import SwiftUI

struct SettingsView: View {
  @EnvironmentObject private var appState: AppState
  @State private var showWebView = false
  @State private var connectionTestResult: ConnectionTestResult?
  @FocusState private var focusedField: Field?

  private enum Field { case baseURL, token, username, password }

  enum ConnectionTestResult {
    case testing
    case success
    case failure(String)
  }

  var body: some View {
    NavigationStack {
      Form {
        serverSection
        authSection
        notificationSection
        actionsSection
        aboutSection
      }
      .scrollContentBackground(.hidden)
      .background(AppColors.background)
      .navigationTitle("Settings")
      .toolbar {
        ToolbarItemGroup(placement: .keyboard) {
          Spacer()
          Button("Done") { focusedField = nil }
        }
      }
      .sheet(isPresented: $showWebView) {
        WebViewScreen(settings: appState.settingsStore)
      }
    }
  }

  // MARK: - Server

  private var serverSection: some View {
    Section {
      TextField("https://companion.example.com", text: $appState.settingsStore.settings.baseURL)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .keyboardType(.URL)
        .focused($focusedField, equals: .baseURL)
        .foregroundStyle(AppColors.text)

      testConnectionButton
    } header: {
      Text("Server")
    } footer: {
      Text("Enter your Companion server URL")
    }
  }

  private var testConnectionButton: some View {
    Button {
      testConnection()
    } label: {
      HStack {
        Text("Test Connection")
        Spacer()
        connectionTestIndicator
      }
    }
  }

  @ViewBuilder
  private var connectionTestIndicator: some View {
    switch connectionTestResult {
    case .none:
      EmptyView()
    case .testing:
      ProgressView()
        .tint(AppColors.accentSecondary)
    case .success:
      Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(AppColors.success)
    case .failure:
      Image(systemName: "xmark.circle.fill")
        .foregroundStyle(AppColors.error)
    }
  }

  // MARK: - Auth

  private var authSection: some View {
    Section {
      TextField("Access token (optional)", text: $appState.settingsStore.settings.token)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .focused($focusedField, equals: .token)

      TextField("Username (optional)", text: $appState.settingsStore.settings.username)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .focused($focusedField, equals: .username)

      SecureField("Password (optional)", text: $appState.settingsStore.settings.password)
        .focused($focusedField, equals: .password)
    } header: {
      Text("Authentication")
    } footer: {
      Text("Token or Basic Auth credentials for your server")
    }
  }

  // MARK: - Notifications

  private var notificationSection: some View {
    Section {
      Toggle("Task Completed", isOn: $appState.settingsStore.settings.notifyTaskComplete)
        .tint(AppColors.accent)
      Toggle("Agent Reply", isOn: $appState.settingsStore.settings.notifyAgentReply)
        .tint(AppColors.accent)
      Toggle("Build Status", isOn: $appState.settingsStore.settings.notifyBuildStatus)
        .tint(AppColors.accent)
      Toggle("Errors", isOn: $appState.settingsStore.settings.notifyErrors)
        .tint(AppColors.accent)
    } header: {
      Text("Notifications")
    }
  }

  // MARK: - Actions

  private var actionsSection: some View {
    Section {
      Button {
        showWebView = true
      } label: {
        Label("Open Web UI", systemImage: "globe")
      }

      Button {
        Task { await appState.connectIfNeeded() }
      } label: {
        Label("Reconnect", systemImage: "arrow.triangle.2.circlepath")
      }
    } header: {
      Text("Actions")
    }
  }

  // MARK: - About

  private var aboutSection: some View {
    Section {
      HStack {
        Text("Version")
        Spacer()
        Text("1.0")
          .foregroundStyle(AppColors.textMuted)
      }
      HStack {
        Text("Status")
        Spacer()
        Text(appState.connectionStatus.label)
          .foregroundStyle(AppColors.textMuted)
      }
    } header: {
      Text("About")
    }
  }

  // MARK: - Logic

  private func testConnection() {
    connectionTestResult = .testing
    Task {
      do {
        let health = try await appState.apiClient.checkHealth()
        connectionTestResult = health.ok ? .success : .failure("Server not healthy")
      } catch {
        connectionTestResult = .failure(error.localizedDescription)
      }
    }
  }
}
