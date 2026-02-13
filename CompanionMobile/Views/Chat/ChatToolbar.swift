import SwiftUI
import PhotosUI

struct ChatToolbar: View {
  @Binding var mode: ChatMode
  @Binding var model: ChatModel
  let onAttach: () -> Void
  let onPhotoPicked: (UIImage) -> Void
  let onFilePicked: (URL) -> Void

  @State private var showPhotoPicker = false
  @State private var showFilePicker = false
  @State private var selectedPhotoItem: PhotosPickerItem?

  var body: some View {
    HStack(spacing: 8) {
      attachMenu
      modePicker
      modelPicker
      Spacer()
    }
    .photosPicker(
      isPresented: $showPhotoPicker,
      selection: $selectedPhotoItem,
      matching: .images
    )
    .onChange(of: selectedPhotoItem) { newItem in
      guard let newItem else { return }
      Task {
        if let data = try? await newItem.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
          onPhotoPicked(image)
        }
        selectedPhotoItem = nil
      }
    }
    .sheet(isPresented: $showFilePicker) {
      DocumentPickerView(onPicked: onFilePicked)
    }
  }

  private var attachMenu: some View {
    Menu {
      Button {
        showPhotoPicker = true
      } label: {
        Label("Photo Library", systemImage: "photo")
      }

      Button {
        showFilePicker = true
      } label: {
        Label("Choose File", systemImage: "doc")
      }

      Button {
        onAttach()
      } label: {
        Label("Paste from Clipboard", systemImage: "doc.on.clipboard")
      }
    } label: {
      Image(systemName: "plus")
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(AppColors.textMuted)
        .frame(width: 28, height: 28)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
          RoundedRectangle(cornerRadius: 6, style: .continuous)
            .stroke(AppColors.surfaceBorder, lineWidth: 1)
        )
    }
  }

  private var modePicker: some View {
    Menu {
      ForEach(ChatMode.allCases) { m in
        Button {
          mode = m
        } label: {
          if m == mode {
            Label(m.label, systemImage: "checkmark")
          } else {
            Text(m.label)
          }
        }
      }
    } label: {
      HStack(spacing: 4) {
        Image(systemName: mode.icon)
          .font(.system(size: 11))
        Text(mode.label)
          .font(.system(size: 13, weight: .medium))
        Image(systemName: "chevron.down")
          .font(.system(size: 8, weight: .bold))
      }
      .foregroundStyle(AppColors.text)
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 6, style: .continuous)
          .stroke(AppColors.surfaceBorder, lineWidth: 1)
      )
    }
  }

  private var modelPicker: some View {
    Menu {
      ForEach(ChatModel.allCases) { m in
        Button {
          model = m
        } label: {
          if m == model {
            Label(m.label, systemImage: "checkmark")
          } else {
            Text(m.label)
          }
        }
      }
    } label: {
      HStack(spacing: 4) {
        Text(model.label)
          .font(.system(size: 13, weight: .medium))
        Image(systemName: "chevron.down")
          .font(.system(size: 8, weight: .bold))
      }
      .foregroundStyle(AppColors.text)
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(AppColors.surface)
      .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 6, style: .continuous)
          .stroke(AppColors.surfaceBorder, lineWidth: 1)
      )
    }
  }
}

// MARK: - Document Picker

struct DocumentPickerView: UIViewControllerRepresentable {
  let onPicked: (URL) -> Void

  func makeCoordinator() -> Coordinator {
    Coordinator(onPicked: onPicked)
  }

  func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item])
    picker.delegate = context.coordinator
    picker.allowsMultipleSelection = false
    return picker
  }

  func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

  final class Coordinator: NSObject, UIDocumentPickerDelegate {
    let onPicked: (URL) -> Void
    init(onPicked: @escaping (URL) -> Void) { self.onPicked = onPicked }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
      guard let url = urls.first else { return }
      onPicked(url)
    }
  }
}
