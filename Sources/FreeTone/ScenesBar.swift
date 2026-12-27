import DisplayKit
import SwiftUI

struct ScenesBar: View {
  @ObservedObject var model: DisplayModel
  private let icons = ["day": "sun.max.fill", "night": "moon.fill", "focus": "scope"]

  var body: some View {
    HStack(spacing: 8) {
      ForEach(model.scenes) { scene in
        Button { model.applyScene(scene.id) } label: {
          Label(LocalizedStringKey("scene.\(scene.id)"), systemImage: icons[scene.id] ?? "circle")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .contextMenu { Button("scene.save") { model.captureScene(scene.id) } }
        .help(Text("scene.help"))
      }
    }
  }
}
