import AppKit
import DisplayKit
import SwiftUI

@MainActor final class SettingsController {
  static let shared = SettingsController()
  private var window: NSWindow?

  func show(model: DisplayModel) {
    if window == nil {
      let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
      w.styleMask = [.titled, .closable]
      w.title = NSLocalizedString("settings.title", comment: "")
      w.isReleasedWhenClosed = false
      w.center()
      window = w
    }
    window?.makeKeyAndOrderFront(nil)
    NSApp.activate()
  }
}

struct SettingsView: View {
  @ObservedObject var model: DisplayModel

  var body: some View {
    Form {
      Section("schedule.section") {
        Toggle("schedule.enabled", isOn: field(\.enabled))
        DatePicker("schedule.start", selection: time(\.start), displayedComponents: .hourAndMinute)
        DatePicker("schedule.end", selection: time(\.end), displayedComponents: .hourAndMinute)
        Slider(value: field(\.warmth), in: 0 ... 1) { Text("warmth") }
        Slider(value: field(\.dim), in: 0 ... 0.5) { Text("schedule.dim") }
        Text("schedule.note").font(.caption).foregroundStyle(.secondary)
      }
      Section("colors.section") {
        Button("match.button") { MatchController.shared.start(model: model) }
          .disabled(model.displays.count < 2)
      }
    }
    .formStyle(.grouped)
    .frame(width: 400)
    .fixedSize(horizontal: false, vertical: true)
  }

  private func field<T>(_ path: WritableKeyPath<Schedule, T>) -> Binding<T> {
    Binding(get: { model.schedule[keyPath: path] }, set: { new in
      var s = model.schedule
      s[keyPath: path] = new
      model.setSchedule(s)
    })
  }

  private func time(_ path: WritableKeyPath<Schedule, Int>) -> Binding<Date> {
    let minutes = field(path)
    return Binding(get: {
      Calendar.current.date(bySettingHour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60, second: 0, of: Date()) ?? Date()
    }, set: { date in
      let c = Calendar.current.dateComponents([.hour, .minute], from: date)
      minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
    })
  }
}
