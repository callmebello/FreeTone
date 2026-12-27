import DisplayKit
import SwiftUI

struct DisplayCard: View {
  @ObservedObject var model: DisplayModel
  let display: DisplayInfo

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Label(display.name, systemImage: display.isBuiltin ? "laptopcomputer" : "display")
        .font(.headline)
      SettingSlider(model: model, key: display.key, path: \.brightness, icon: "sun.max", label: "brightness")
      SettingSlider(model: model, key: display.key, path: \.warmth, icon: "thermometer.sun", label: "warmth", tint: .orange)
    }
    .padding(12)
    .glassEffect(.regular, in: .rect(cornerRadius: 18))
  }
}

struct SettingSlider: View {
  @ObservedObject var model: DisplayModel
  let key: String
  let path: WritableKeyPath<DisplaySettings, Float>
  let icon: String
  let label: LocalizedStringKey
  var range: ClosedRange<Float> = 0 ... 1
  var tint: Color = .accentColor

  var body: some View {
    let value = model.settings(key)[keyPath: path]
    HStack(spacing: 8) {
      Image(systemName: icon).frame(width: 18)
      Slider(value: Binding(get: { value }, set: { new in model.update(key) { $0[keyPath: path] = new } }), in: range) {
        Text(label)
      }
      .labelsHidden()
      .tint(tint)
      Text("\(Int((value * 100).rounded()))")
        .font(.caption.monospacedDigit())
        .frame(width: 32, alignment: .trailing)
    }
    .help(Text(label))
  }
}
