import AppKit
import CoreGraphics

public struct DisplayInfo: Identifiable, Equatable {
  public let id: CGDirectDisplayID
  public let key: String
  public let name: String
  public let isBuiltin: Bool

  public init(id: CGDirectDisplayID, key: String, name: String, isBuiltin: Bool) {
    self.id = id
    self.key = key
    self.name = name
    self.isBuiltin = isBuiltin
  }
}

public func onlineDisplays() -> [DisplayInfo] {
  var ids = [CGDirectDisplayID](repeating: 0, count: 16)
  var count: UInt32 = 0
  CGGetOnlineDisplayList(16, &ids, &count)
  return ids.prefix(Int(count)).filter { CGDisplayMirrorsDisplay($0) == kCGNullDirectDisplay }.map { id in
    let builtin = CGDisplayIsBuiltin(id) != 0
    let screen = NSScreen.screens.first { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id }
    return DisplayInfo(
      id: id,
      key: "\(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))-\(CGDisplaySerialNumber(id))",
      name: screen.map(\.localizedName).flatMap { $0.isEmpty ? nil : $0 } ?? (builtin ? "Tela interna" : "Monitor externo"),
      isBuiltin: builtin
    )
  }
}
