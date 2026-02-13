import Foundation
import UserNotifications

@MainActor
final class NotificationService: ObservableObject {
  @Published var isAuthorized = false

  private let center = UNUserNotificationCenter.current()
  private let settings: SettingsStore

  init(settings: SettingsStore) {
    self.settings = settings
    registerCategories()
    checkAuthorization()
    observeWebSocket()
  }

  func requestPermission() async {
    do {
      let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
      isAuthorized = granted
    } catch {
      isAuthorized = false
    }
  }

  // MARK: - Private

  private func checkAuthorization() {
    center.getNotificationSettings { [weak self] notifSettings in
      Task { @MainActor in
        self?.isAuthorized = notifSettings.authorizationStatus == .authorized
      }
    }
  }

  private func registerCategories() {
    let viewAction = UNNotificationAction(identifier: "VIEW", title: "View", options: [.foreground])

    let categories: [UNNotificationCategory] = [
      UNNotificationCategory(identifier: "task_complete", actions: [viewAction], intentIdentifiers: []),
      UNNotificationCategory(identifier: "agent_reply", actions: [viewAction], intentIdentifiers: []),
      UNNotificationCategory(identifier: "build_status", actions: [viewAction], intentIdentifiers: []),
      UNNotificationCategory(identifier: "error_alert", actions: [viewAction], intentIdentifiers: []),
    ]

    center.setNotificationCategories(Set(categories))
  }

  private func observeWebSocket() {
    NotificationCenter.default.addObserver(
      forName: .webSocketEvent,
      object: nil,
      queue: .main
    ) { [weak self] notification in
      guard let event = notification.userInfo?["event"] as? WebSocketEvent else { return }
      Task { @MainActor in
        self?.handleEvent(event)
      }
    }
  }

  private func handleEvent(_ event: WebSocketEvent) {
    guard isAuthorized else { return }

    let content = UNMutableNotificationContent()

    switch event {
    case .taskUpdate(let task) where task.status == .completed:
      guard settings.settings.notifyTaskComplete else { return }
      content.title = "Task Completed"
      content.body = task.title
      content.categoryIdentifier = "task_complete"
      content.sound = .default

    case .taskUpdate(let task) where task.status == .failed:
      guard settings.settings.notifyErrors else { return }
      content.title = "Task Failed"
      content.body = task.title
      content.categoryIdentifier = "error_alert"
      content.sound = .default

    case .message(let message) where message.role == .assistant:
      guard settings.settings.notifyAgentReply else { return }
      content.title = "Claude Responded"
      content.body = String(message.content.prefix(100))
      content.categoryIdentifier = "agent_reply"
      content.sound = .default

    case .error(let msg):
      guard settings.settings.notifyErrors else { return }
      content.title = "Error"
      content.body = msg
      content.categoryIdentifier = "error_alert"
      content.sound = .default

    default:
      return
    }

    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
    let request = UNNotificationRequest(
      identifier: UUID().uuidString,
      content: content,
      trigger: trigger
    )

    center.add(request)
  }
}
