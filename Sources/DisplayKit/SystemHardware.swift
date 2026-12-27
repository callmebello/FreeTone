import CDisplayPrivate
import CoreGraphics
import Foundation

public protocol DisplayHardware: AnyObject {
  func list() -> [DisplayInfo]
  func baseTable(_ id: CGDirectDisplayID) -> GammaTable
  func write(_ table: GammaTable, to id: CGDirectDisplayID)
  func restoreAll()
  func builtinBrightness(_ id: CGDirectDisplayID) -> Float?
  func setBuiltinBrightness(_ value: Float, _ id: CGDirectDisplayID) -> Bool
  /// Procura monitores com DDC. Chama `done` na fila principal com os que responderam.
  func probeDDC(_ ids: [CGDirectDisplayID], done: @escaping @MainActor (Set<CGDirectDisplayID>) -> Void)
  func setDDCBrightness(_ value: Float, _ id: CGDirectDisplayID)
}

public extension DisplayHardware {
  func probeDDC(_: [CGDirectDisplayID], done _: @escaping @MainActor (Set<CGDirectDisplayID>) -> Void) {}
  func setDDCBrightness(_: Float, _: CGDirectDisplayID) {}
}

public final class SystemHardware: DisplayHardware {
  // Toda conversa DDC acontece nesta fila: é lenta e não pode travar a interface.
  private let queue = DispatchQueue(label: "freetone.ddc")
  private var services: [CGDirectDisplayID: (service: IOAVService?, max: UInt16)] = [:]
  private var pending: [CGDirectDisplayID: Float] = [:]

  public init() {}

  public func list() -> [DisplayInfo] { onlineDisplays() }

  public func baseTable(_ id: CGDirectDisplayID) -> GammaTable {
    var r = [CGGammaValue](repeating: 0, count: 256), g = r, b = r
    var n: UInt32 = 0
    CGGetDisplayTransferByTable(id, 256, &r, &g, &b, &n)
    return GammaTable(r: Array(r.prefix(Int(n))), g: Array(g.prefix(Int(n))), b: Array(b.prefix(Int(n))))
  }

  public func write(_ t: GammaTable, to id: CGDirectDisplayID) {
    guard !t.r.isEmpty else { return }
    CGSetDisplayTransferByTable(id, UInt32(t.r.count), t.r, t.g, t.b)
  }

  public func restoreAll() { CGDisplayRestoreColorSyncSettings() }

  public func builtinBrightness(_ id: CGDirectDisplayID) -> Float? {
    var v: Float = 0
    return DisplayServicesGetBrightness(id, &v) == 0 ? v : nil
  }

  public func setBuiltinBrightness(_ value: Float, _ id: CGDirectDisplayID) -> Bool {
    DisplayServicesSetBrightness(id, value) == 0
  }

  public func probeDDC(_ ids: [CGDirectDisplayID], done: @escaping @MainActor (Set<CGDirectDisplayID>) -> Void) {
    queue.async {
      self.services = [:]
      for match in Arm64DDC.getServiceMatches(displayIDs: ids) {
        if let v = Arm64DDC.read(service: match.service, command: 0x10), v.max > 0 {
          self.services[match.displayID] = (match.service, v.max)
        }
      }
      let found = Set(self.services.keys)
      DispatchQueue.main.async { MainActor.assumeIsolated { done(found) } }
    }
  }

  public func setDDCBrightness(_ value: Float, _ id: CGDirectDisplayID) {
    DispatchQueue.main.async {
      let busy = self.pending[id] != nil
      self.pending[id] = value
      guard !busy else { return }
      self.queue.asyncAfter(deadline: .now() + 0.05) {
        let latest = DispatchQueue.main.sync { self.pending.removeValue(forKey: id) }
        guard let latest, let s = self.services[id] else { return }
        _ = Arm64DDC.write(service: s.service, command: 0x10, value: UInt16(latest * Float(s.max)))
      }
    }
  }
}
