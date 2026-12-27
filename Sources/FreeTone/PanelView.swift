import DisplayKit
import SwiftUI

struct PanelView: View {
  @ObservedObject var model: DisplayModel

  var body: some View {
    VStack(spacing: 12) {
      GlassEffectContainer(spacing: 12) {
        VStack(spacing: 12) {
          ForEach(model.displays) { DisplayCard(model: model, display: $0) }
        }
      }
      Text("night.shift.note")
        .font(.caption2)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
      HStack {
        Button("settings.button") { SettingsController.shared.show(model: model) }
        Spacer()
        Button("quit") { NSApp.terminate(nil) }
      }
      .buttonStyle(.glass)
    }
    .padding(14)
    .frame(width: 320)
    .onAppear { model.refreshBuiltin() }
  }
}
