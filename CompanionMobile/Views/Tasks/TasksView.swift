import SwiftUI

struct TasksView: View {
  @EnvironmentObject private var appState: AppState

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        filterPicker
        taskList
      }
      .background(AppColors.background)
      .navigationTitle("Tasks")
      .refreshable {
        await appState.taskStore.refresh(via: appState.apiClient)
      }
    }
  }

  private var filterPicker: some View {
    Picker("Filter", selection: $appState.taskStore.filter) {
      ForEach(TaskStore.TaskFilter.allCases, id: \.self) { filter in
        Text(filter.rawValue).tag(filter)
      }
    }
    .pickerStyle(.segmented)
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
  }

  private var taskList: some View {
    Group {
      if appState.taskStore.filteredTasks.isEmpty {
        EmptyStateView(
          icon: "checklist.unchecked",
          title: "No Tasks",
          subtitle: "Tasks will appear here when agents start working"
        )
      } else {
        List {
          ForEach(appState.taskStore.filteredTasks) { task in
            NavigationLink(destination: TaskDetailView(task: task)) {
              TaskRow(task: task)
            }
            .listRowBackground(AppColors.surface)
          }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
      }
    }
  }
}
