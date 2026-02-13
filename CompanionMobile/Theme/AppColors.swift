import SwiftUI

enum AppColors {
  static let background = Color(hex: "050505")
  static let surface = Color(hex: "111111")
  static let surfaceElevated = Color(hex: "1a1a1a")
  static let surfaceBorder = Color(hex: "2a2a2a")
  static let text = Color(hex: "f0f0f0")
  static let textMuted = Color(hex: "888888")
  static let accent = Color(hex: "c87f5a")
  static let accentSecondary = Color(hex: "d4946e")
  static let success = Color(hex: "22c55e")
  static let warning = Color(hex: "f59e0b")
  static let error = Color(hex: "ef4444")

  static let gradientPrimary = LinearGradient(
    colors: [accent, accentSecondary],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
  )

  static let gradientSubtle = LinearGradient(
    colors: [surface, surfaceElevated],
    startPoint: .top,
    endPoint: .bottom
  )
}

extension Color {
  init(hex: String) {
    let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    var int: UInt64 = 0
    Scanner(string: cleaned).scanHexInt64(&int)

    let r, g, b, a: UInt64
    switch cleaned.count {
    case 6:
      (r, g, b, a) = (int >> 16, int >> 8 & 0xFF, int & 0xFF, 255)
    case 8:
      (r, g, b, a) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
    default:
      (r, g, b, a) = (0, 0, 0, 255)
    }

    self.init(
      .sRGB,
      red: Double(r) / 255,
      green: Double(g) / 255,
      blue: Double(b) / 255,
      opacity: Double(a) / 255
    )
  }
}
