import AppKit
import DisplayKit
import SwiftUI

/// Mostra branco e cinza em duas telas para igualar a cor de uma à outra.
@MainActor final class MatchController {
  static let shared = MatchController()
  private var windows: [NSWindow] = []
  private weak var model: DisplayModel?

  func start(model: DisplayModel) {
    guard windows.isEmpty, model.displays.count >= 2 else { return }
    self.model = model
    model.beginMatch()
    let reference = model.displays.first { $0.isBuiltin } ?? model.displays[0]
    show(reference: reference)
  }

  func show(reference: DisplayInfo) {
    guard let model, let target = model.displays.first(where: { $0.id != reference.id }) else { return }
    closeWindows()
    for display in [reference, target] {
      guard let screen = NSScreen.screens.first(where: { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == display.id }) else { continue }
      let window = KeyWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
      window.level = .floating
      window.isReleasedWhenClosed = false
      window.contentView = NSHostingView(rootView: MatchView(model: model, reference: reference, target: target, isTarget: display.id == target.id))
      window.setFrame(screen.frame, display: true)
      window.makeKeyAndOrderFront(nil)
      windows.append(window)
    }
    NSApp.activate()
  }

  func finish(save: Bool) {
    closeWindows()
    model?.endMatch(save: save)
  }

  private func closeWindows() {
    windows.forEach { $0.close() }
    windows = []
  }
}

private final class KeyWindow: NSWindow {
  override var canBecomeKey: Bool { true }
}

struct MatchView: View {
  @ObservedObject var model: DisplayModel
  let reference: DisplayInfo
  let target: DisplayInfo
  let isTarget: Bool

  var body: some View {
    ZStack {
      VStack(spacing: 0) {
        Color.white
        Color(white: 0.5)
      }
      .ignoresSafeArea()
      if isTarget { controls } else {
        Text("match.reference").font(.title2).padding(20).glassEffect()
      }
    }
  }

  private var controls: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("match.title").font(.title2.bold())
      Text("match.instructions").fixedSize(horizontal: false, vertical: true)
      row("match.temperature", "thermometer.medium", \.correction.temperature, -1 ... 1)
      row("match.tint", "drop.halffull", \.correction.tint, -1 ... 1)
      row("brightness", "sun.max", \.correction.level, 0.5 ... 1)
      HStack {
        Button("match.swap") { MatchController.shared.show(reference: target) }
        Button("match.reset") { model.update(target.key) { $0.correction = .neutral } }
        Spacer()
        Button("cancel") { MatchController.shared.finish(save: false) }.keyboardShortcut(.cancelAction)
        Button("save") { MatchController.shared.finish(save: true) }.keyboardShortcut(.defaultAction)
      }
      .buttonStyle(.glass)
    }
    .padding(22)
    .frame(width: 460)
    .glassEffect(.regular, in: .rect(cornerRadius: 24))
  }

  private func row(_ label: LocalizedStringKey, _ icon: String, _ path: WritableKeyPath<DisplaySettings, Float>, _ range: ClosedRange<Float>) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(label).font(.caption)
      SettingSlider(model: model, key: target.key, path: path, icon: icon, label: label, range: range)
    }
  }
}
