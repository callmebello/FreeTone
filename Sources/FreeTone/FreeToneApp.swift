import AppKit
import DisplayKit
import SwiftUI

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
  let model = DisplayModel(hardware: SystemHardware(), store: Store())
  private var reloadTask: Task<Void, Never>?
  private var previewWindow: NSWindow?

  func applicationDidFinishLaunching(_: Notification) {
    NSApp.setActivationPolicy(.accessory)
    Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [model] _ in
      MainActor.assumeIsolated { model.tick() }
    }
    if CommandLine.arguments.contains("--settings") { SettingsController.shared.show(model: model) }
    NotificationCenter.default.addObserver(self, selector: #selector(scheduleReload), name: NSApplication.didChangeScreenParametersNotification, object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(scheduleReload), name: NSWorkspace.didWakeNotification, object: nil)
    // Abre o painel numa janela comum, para desenvolvimento e capturas de tela.
    if CommandLine.arguments.contains("--window") {
      let window = NSWindow(contentViewController: NSHostingController(rootView: PanelView(model: model)))
      window.title = "Free Tone"
      window.center()
      window.makeKeyAndOrderFront(nil)
      NSApp.activate()
      previewWindow = window
    }
  }

  @objc private func scheduleReload() {
    reloadTask?.cancel()
    reloadTask = Task {
      try? await Task.sleep(for: .seconds(1))
      if Task.isCancelled { return }
      MatchController.shared.finish(save: false)
      model.reload()
    }
  }

  func applicationWillTerminate(_: Notification) {
    MatchController.shared.finish(save: false)
    model.shutdown()
  }
}

@main struct FreeToneApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

  var body: some Scene {
    MenuBarExtra {
      PanelView(model: delegate.model)
    } label: {
      Image(nsImage: StatusIcon.image)
    }
    .menuBarExtraStyle(.window)
  }
}
