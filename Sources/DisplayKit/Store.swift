import Foundation

public struct DisplaySettings: Codable, Equatable {
  public var brightness: Float
  public var warmth: Float
  public var correction: Correction
  public init(brightness: Float = 1, warmth: Float = 0, correction: Correction = .neutral) {
    self.brightness = brightness
    self.warmth = warmth
    self.correction = correction
  }
}

public final class Store {
  private let defaults: UserDefaults
  private var all: [String: DisplaySettings]

  public var schedule: Schedule {
    get { defaults.data(forKey: "schedule").flatMap { try? JSONDecoder().decode(Schedule.self, from: $0) } ?? Schedule() }
    set { defaults.set(try? JSONEncoder().encode(newValue), forKey: "schedule") }
  }

  public init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    func load<T: Decodable>(_ key: String) -> T? {
      defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
    all = load("settings") ?? [:]
  }

  public func settings(for key: String) -> DisplaySettings { all[key] ?? DisplaySettings() }

  public func set(_ value: DisplaySettings, for key: String) {
    all[key] = value
    defaults.set(try? JSONEncoder().encode(all), forKey: "settings")
  }
}
