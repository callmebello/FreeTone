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

public struct SceneValue: Codable, Equatable {
  public var brightness: Float
  public var warmth: Float
}

public struct LightScene: Codable, Identifiable, Equatable {
  public let id: String
  public var defaultValue: SceneValue
  public var values: [String: SceneValue] = [:]

  public static let defaults = [
    LightScene(id: "day", defaultValue: SceneValue(brightness: 1, warmth: 0)),
    LightScene(id: "night", defaultValue: SceneValue(brightness: 0.35, warmth: 0.7)),
    LightScene(id: "focus", defaultValue: SceneValue(brightness: 0.6, warmth: 0.2)),
  ]
}

public final class Store {
  private let defaults: UserDefaults
  private var all: [String: DisplaySettings]
  public private(set) var scenes: [LightScene]

  public init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    func load<T: Decodable>(_ key: String) -> T? {
      defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
    all = load("settings") ?? [:]
    scenes = load("scenes") ?? LightScene.defaults
  }

  public func settings(for key: String) -> DisplaySettings { all[key] ?? DisplaySettings() }

  public func set(_ value: DisplaySettings, for key: String) {
    all[key] = value
    defaults.set(try? JSONEncoder().encode(all), forKey: "settings")
  }

  public func capture(sceneID: String, keys: [String]) {
    guard let i = scenes.firstIndex(where: { $0.id == sceneID }) else { return }
    for key in keys {
      let s = settings(for: key)
      scenes[i].values[key] = SceneValue(brightness: s.brightness, warmth: s.warmth)
    }
    defaults.set(try? JSONEncoder().encode(scenes), forKey: "scenes")
  }

  /// A cena muda brilho e calor, nunca a correção de cor.
  public func apply(sceneID: String, keys: [String]) {
    guard let scene = scenes.first(where: { $0.id == sceneID }) else { return }
    for key in keys {
      var s = settings(for: key)
      let v = scene.values[key] ?? scene.defaultValue
      s.brightness = v.brightness
      s.warmth = v.warmth
      set(s, for: key)
    }
  }
}
