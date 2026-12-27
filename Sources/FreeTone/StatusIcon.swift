import AppKit

/// Círculo metade cheio (duas telas, um tom), alinhado a pontos inteiros para ficar nítido em tela 1x.
enum StatusIcon {
  static let image: NSImage = {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
      let ring = NSBezierPath(ovalIn: NSRect(x: 2, y: 2, width: 14, height: 14))
      ring.lineWidth = 2
      NSColor.black.set()
      ring.stroke()
      let half = NSBezierPath()
      half.appendArc(withCenter: NSPoint(x: 9, y: 9), radius: 7, startAngle: -90, endAngle: 90)
      half.close()
      half.fill()
      return true
    }
    image.isTemplate = true
    return image
  }()
}
