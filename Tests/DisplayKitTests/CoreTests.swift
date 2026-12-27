import CoreGraphics
import XCTest
@testable import DisplayKit

final class ColorTests: XCTestCase {
  func testNeutralIsIdentity() {
    XCTAssertEqual(gains(warmth: 0, correction: .neutral, softwareBrightness: 1), Gains(r: 1, g: 1, b: 1))
  }
  func testFullWarmth() {
    let g = gains(warmth: 1, correction: .neutral, softwareBrightness: 1)
    XCTAssertEqual(g.g, 0.75, accuracy: 0.001)
    XCTAssertEqual(g.b, 0.45, accuracy: 0.001)
  }
  func testSoftwareFloor() {
    XCTAssertEqual(gains(warmth: 0, correction: .neutral, softwareBrightness: 0).r, 0.15, accuracy: 0.001)
  }
  func testClampsOutOfRange() {
    XCTAssertEqual(gains(warmth: 2, correction: .neutral, softwareBrightness: 1), gains(warmth: 1, correction: .neutral, softwareBrightness: 1))
  }
}

final class StoreTests: XCTestCase {
  var defaults: UserDefaults!
  override func setUp() {
    defaults = UserDefaults(suiteName: "freetone.tests")
    defaults.removePersistentDomain(forName: "freetone.tests")
  }
  func testPersists() {
    Store(defaults: defaults).set(DisplaySettings(brightness: 0.5, warmth: 0.2), for: "a")
    XCTAssertEqual(Store(defaults: defaults).settings(for: "a").brightness, 0.5)
  }
  func testSceneKeepsCorrection() {
    let store = Store(defaults: defaults)
    let c = Correction(temperature: 0.4, tint: 0, level: 0.9)
    store.set(DisplaySettings(correction: c), for: "a")
    store.apply(sceneID: "night", keys: ["a"])
    XCTAssertEqual(store.settings(for: "a").correction, c)
    XCTAssertEqual(store.settings(for: "a").warmth, 0.7)
  }
  func testCaptureOverridesDefault() {
    let store = Store(defaults: defaults)
    store.set(DisplaySettings(brightness: 0.42, warmth: 0.1), for: "a")
    store.capture(sceneID: "day", keys: ["a"])
    store.set(DisplaySettings(), for: "a")
    store.apply(sceneID: "day", keys: ["a"])
    XCTAssertEqual(store.settings(for: "a").brightness, 0.42)
  }
  func testCorruptDataFallsBack() {
    defaults.set(Data("x".utf8), forKey: "settings")
    XCTAssertEqual(Store(defaults: defaults).settings(for: "a"), DisplaySettings())
  }
}

final class FakeHardware: DisplayHardware {
  var displays = [DisplayInfo(id: 1, key: "in", name: "in", isBuiltin: true), DisplayInfo(id: 2, key: "ext", name: "ext", isBuiltin: false)]
  var written: [CGDirectDisplayID: GammaTable] = [:]
  var builtin: Float = 1
  var restores = 0
  func list() -> [DisplayInfo] { displays }
  func baseTable(_: CGDirectDisplayID) -> GammaTable { GammaTable(r: [0, 1], g: [0, 1], b: [0, 1]) }
  func write(_ t: GammaTable, to id: CGDirectDisplayID) { written[id] = t }
  func restoreAll() { restores += 1; written = [:] }
  func builtinBrightness(_: CGDirectDisplayID) -> Float? { builtin }
  func setBuiltinBrightness(_ v: Float, _: CGDirectDisplayID) -> Bool { builtin = v; return true }
}

@MainActor final class ModelTests: XCTestCase {
  func make() -> (DisplayModel, FakeHardware) {
    let d = UserDefaults(suiteName: "freetone.model")!
    d.removePersistentDomain(forName: "freetone.model")
    let hw = FakeHardware()
    return (DisplayModel(hardware: hw, store: Store(defaults: d)), hw)
  }
  func testRepeatedApplyDoesNotStack() {
    let (m, hw) = make()
    m.update("ext") { $0.brightness = 0.5 }
    let first = hw.written[2]
    m.update("ext") { $0.brightness = 0.5 }
    XCTAssertEqual(hw.written[2], first)
  }
  func testBuiltinUsesSystemBrightness() {
    let (m, hw) = make()
    m.update("in") { $0.brightness = 0.3 }
    XCTAssertEqual(hw.builtin, 0.3)
    XCTAssertEqual(hw.written[1]?.r.last, 1)
  }
  func testReapplyAfterReconfigure() {
    let (m, hw) = make()
    m.update("ext") { $0.warmth = 1 }
    hw.written = [:]
    m.reload()
    XCTAssertEqual(hw.written[2]!.b.last!, 0.45, accuracy: 0.001)
  }
  func testCaptureUsesCurrentBuiltinBrightness() {
    let (m, hw) = make()
    hw.builtin = 0.4
    m.refreshBuiltin()
    m.captureScene("day")
    hw.builtin = 1
    m.applyScene("day")
    XCTAssertEqual(hw.builtin, 0.4)
  }
  func testShutdownRestores() {
    let (m, hw) = make()
    let before = hw.restores
    m.shutdown()
    XCTAssertEqual(hw.restores, before + 1)
  }
  func testMatchModeSuspendsWarmthAndCancelRestores() {
    let (m, hw) = make()
    m.update("ext") { $0.warmth = 1 }
    m.beginMatch()
    XCTAssertEqual(hw.written[2]!.b.last!, 1, accuracy: 0.001)
    m.update("ext") { $0.correction.temperature = 1 }
    m.endMatch(save: false)
    XCTAssertEqual(m.settings("ext").correction, .neutral)
    XCTAssertEqual(hw.written[2]!.b.last!, 0.45, accuracy: 0.001)
  }
}
