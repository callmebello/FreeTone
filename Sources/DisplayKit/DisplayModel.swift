import Combine
import CoreGraphics

@MainActor public final class DisplayModel: ObservableObject {
  @Published public private(set) var displays: [DisplayInfo] = []
  @Published public private(set) var values: [String: DisplaySettings] = [:]
  @Published public private(set) var isMatching = false

  private let hardware: DisplayHardware
  private let store: Store
  private var bases: [CGDirectDisplayID: GammaTable] = [:]
  private var ddc: Set<CGDirectDisplayID> = []
  private var beforeMatch: [String: Correction] = [:]

  public init(hardware: DisplayHardware, store: Store) {
    self.hardware = hardware
    self.store = store
    reload()
  }

  public var scenes: [LightScene] { store.scenes }

  public func settings(_ key: String) -> DisplaySettings { values[key] ?? store.settings(for: key) }

  /// Relê os monitores e reaplica tudo (início, despertar, reconexão).
  public func reload() {
    hardware.restoreAll()
    displays = hardware.list()
    bases = Dictionary(uniqueKeysWithValues: displays.map { ($0.id, hardware.baseTable($0.id)) })
    for d in displays {
      var s = store.settings(for: d.key)
      // Na tela interna vale o brilho que o sistema já está usando.
      if d.isBuiltin, let current = hardware.builtinBrightness(d.id) { s.brightness = current }
      values[d.key] = s
      apply(d, setBrightness: false)
    }
    ddc = []
    hardware.probeDDC(displays.filter { !$0.isBuiltin }.map(\.id)) { [weak self] found in
      guard let self else { return }
      self.ddc = found
      self.displays.forEach { self.apply($0) }
    }
  }

  public func update(_ key: String, _ change: (inout DisplaySettings) -> Void) {
    guard let d = displays.first(where: { $0.key == key }) else { return }
    var s = settings(key)
    change(&s)
    values[key] = s
    store.set(s, for: key)
    apply(d)
  }

  public func applyScene(_ id: String) {
    store.apply(sceneID: id, keys: displays.map(\.key))
    for d in displays {
      values[d.key] = store.settings(for: d.key)
      apply(d)
    }
  }

  public func captureScene(_ id: String) {
    store.capture(sceneID: id, keys: displays.map(\.key))
  }

  public func beginMatch() {
    beforeMatch = Dictionary(displays.map { ($0.key, settings($0.key).correction) }, uniquingKeysWith: { a, _ in a })
    isMatching = true
    displays.forEach { apply($0) }
  }

  public func endMatch(save: Bool) {
    guard isMatching else { return }
    isMatching = false
    if !save {
      for (key, correction) in beforeMatch { update(key) { $0.correction = correction } }
    }
    displays.forEach { apply($0) }
  }

  public func refreshBuiltin() {
    for d in displays where d.isBuiltin {
      guard let v = hardware.builtinBrightness(d.id) else { continue }
      var s = settings(d.key)
      s.brightness = v
      values[d.key] = s
      store.set(s, for: d.key)
    }
  }

  public func shutdown() { hardware.restoreAll() }

  private func apply(_ d: DisplayInfo, setBrightness: Bool = true) {
    let s = settings(d.key)
    var software = s.brightness
    if d.isBuiltin {
      if setBrightness { _ = hardware.setBuiltinBrightness(s.brightness, d.id) }
      software = 1
    } else if ddc.contains(d.id) {
      if setBrightness { hardware.setDDCBrightness(s.brightness, d.id) }
      software = 1
    }
    guard let base = bases[d.id] else { return }
    hardware.write(base.applying(gains(warmth: isMatching ? 0 : s.warmth, correction: s.correction, softwareBrightness: software)), to: d.id)
  }
}
