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

final class ScheduleTests: XCTestCase {
  let s = Schedule(enabled: true, start: 19 * 60, end: 7 * 60, warmth: 0.6, dim: 0.2)
  func testCrossesMidnight() {
    XCTAssertTrue(s.isActive(minute: 19 * 60))
    XCTAssertTrue(s.isActive(minute: 2 * 60))
    XCTAssertFalse(s.isActive(minute: 7 * 60))
    XCTAssertFalse(s.isActive(minute: 12 * 60))
  }
  func testSameDayAndDisabled() {
    var d = Schedule(enabled: true, start: 60, end: 120)
    XCTAssertTrue(d.isActive(minute: 90))
    XCTAssertFalse(d.isActive(minute: 120))
    d.enabled = false
    XCTAssertFalse(d.isActive(minute: 90))
  }
}

@MainActor final class ScheduleModelTests: XCTestCase {
  func testAppliesInsideWindowAndRevertsAfter() {
    let d = UserDefaults(suiteName: "freetone.schedule")!
    d.removePersistentDomain(forName: "freetone.schedule")
    let hw = FakeHardware()
    var minute = 12 * 60
    let m = DisplayModel(hardware: hw, store: Store(defaults: d), minuteOfDay: { minute })
    m.setSchedule(Schedule(enabled: true, start: 19 * 60, end: 7 * 60, warmth: 1, dim: 0.5))
    XCTAssertEqual(hw.written[2]!.b.last!, 1, accuracy: 0.001)
    minute = 20 * 60
    m.tick()
    XCTAssertEqual(hw.written[2]!.r.last!, 0.5, accuracy: 0.001)
    XCTAssertEqual(hw.written[2]!.b.last!, 0.225, accuracy: 0.001)
    XCTAssertEqual(m.settings("ext").warmth, 0)
    minute = 8 * 60
    m.tick()
    XCTAssertEqual(hw.written[2]!.b.last!, 1, accuracy: 0.001)
    XCTAssertEqual(Store(defaults: d).schedule.start, 19 * 60)
  }
}
