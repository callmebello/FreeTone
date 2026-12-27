import Foundation

/// Janela diária em que todas as telas ficam pelo menos tão quentes (e um pouco mais escuras).
public struct Schedule: Codable, Equatable {
  public var enabled: Bool
  /// Minutos desde a meia-noite.
  public var start: Int
  public var end: Int
  public var warmth: Float
  public var dim: Float

  public init(enabled: Bool = false, start: Int = 19 * 60, end: Int = 7 * 60, warmth: Float = 0.6, dim: Float = 0) {
    self.enabled = enabled
    self.start = start
    self.end = end
    self.warmth = warmth
    self.dim = dim
  }

  public func isActive(minute: Int) -> Bool {
    guard enabled else { return false }
    return start <= end ? (minute >= start && minute < end) : (minute >= start || minute < end)
  }

  public static func currentMinute() -> Int {
    let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
    return (c.hour ?? 0) * 60 + (c.minute ?? 0)
  }
}
