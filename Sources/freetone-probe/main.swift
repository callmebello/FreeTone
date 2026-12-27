import AppKit
import DisplayKit

let displays = onlineDisplays()
let services = Arm64DDC.getServiceMatches(displayIDs: displays.map(\.id))
for d in displays {
  print("tela \(d.id) \(d.name) interna=\(d.isBuiltin) key=\(d.key)")
  guard !d.isBuiltin else { continue }
  let service = services.first { $0.displayID == d.id }?.service
  if let v = Arm64DDC.read(service: service, command: 0x10) {
    print("  DDC brilho \(v.current)/\(v.max)")
    let ok = Arm64DDC.write(service: service, command: 0x10, value: UInt16(Double(v.current) * 0.4))
    print("  escrita 40%: \(ok)")
    sleep(3)
    print("  restaurado: \(Arm64DDC.write(service: service, command: 0x10, value: v.current))")
  } else {
    print("  DDC sem resposta")
  }
  var r = [CGGammaValue](repeating: 0, count: 256), g = r, b = r
  var n: UInt32 = 0
  CGGetDisplayTransferByTable(d.id, 256, &r, &g, &b, &n)
  let result = CGSetDisplayTransferByTable(d.id, n, r, g.map { $0 * 0.8 }, b.map { $0 * 0.45 })
  print("  gamma quente: \(result == .success)")
  sleep(3)
  CGDisplayRestoreColorSyncSettings()
}
