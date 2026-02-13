import SwiftUI

enum AppTypography {
  static let largeTitle: Font = .system(size: 28, weight: .bold, design: .default)
  static let title: Font = .system(size: 24, weight: .bold, design: .default)
  static let heading: Font = .system(size: 18, weight: .semibold, design: .default)
  static let body: Font = .system(size: 16, weight: .regular, design: .default)
  static let bodyMedium: Font = .system(size: 16, weight: .medium, design: .default)
  static let caption: Font = .system(size: 13, weight: .regular, design: .default)
  static let captionMedium: Font = .system(size: 13, weight: .medium, design: .default)
  static let mono: Font = .system(size: 14, weight: .regular, design: .monospaced)
  static let monoSmall: Font = .system(size: 12, weight: .regular, design: .monospaced)
}
