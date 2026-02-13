import Foundation

struct ServerHealth: Codable, Equatable {
  let ok: Bool
  let proxyPort: Int
  let companionPort: Int
}
