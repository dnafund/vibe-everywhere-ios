import Foundation

struct Project: Identifiable, Codable, Equatable {
  let name: String
  let path: String
  let isGit: Bool
  let modifiedAt: String?

  var id: String { path }

  var displayName: String {
    // Show "owner/name" if path contains a recognizable owner pattern
    let components = path.replacingOccurrences(of: "\\", with: "/")
      .split(separator: "/")
    if components.count >= 2 {
      let parent = String(components[components.count - 2])
      let folder = String(components.last ?? Substring(name))
      // If parent looks like a user directory, just show the name
      let userDirs = ["Documents", "Downloads", "Desktop", "Projects", "Developer", "Code"]
      if userDirs.contains(parent) {
        return folder
      }
      return "\(parent)/\(folder)"
    }
    return name
  }

  var icon: String {
    isGit ? "arrow.triangle.branch" : "folder.fill"
  }
}
