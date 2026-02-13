import SwiftUI

struct StreamingDotsView: View {
  @State private var phase = 0.0

  var body: some View {
    HStack(spacing: 4) {
      ForEach(0..<3, id: \.self) { index in
        Circle()
          .fill(AppColors.textMuted)
          .frame(width: 6, height: 6)
          .opacity(dotOpacity(for: index))
      }
    }
    .onAppear {
      withAnimation(.easeInOut(duration: 0.8).repeatForever()) {
        phase = 1.0
      }
    }
  }

  private func dotOpacity(for index: Int) -> Double {
    let offset = Double(index) * 0.3
    let value = sin((phase * .pi * 2) + offset)
    return 0.3 + (value + 1) * 0.35
  }
}
