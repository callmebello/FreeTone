// Gera Resources/AppIcon.png (1024). Uso: swift Scripts/make-icon.swift
import AppKit

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func shadow(_ alpha: CGFloat, _ blur: CGFloat, _ y: CGFloat) {
  let s = NSShadow()
  s.shadowColor = NSColor.black.withAlphaComponent(alpha)
  s.shadowBlurRadius = blur
  s.shadowOffset = NSSize(width: 0, height: y)
  s.set()
}

let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
NSGraphicsContext.saveGraphicsState()
shadow(0.3, 28, -12)
NSColor.white.setFill()
tile.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(starting: NSColor(white: 0.94, alpha: 1), ending: .white)!.draw(in: tile, angle: 90)

let pill = NSBezierPath(roundedRect: NSRect(x: 176, y: 224, width: 672, height: 288), xRadius: 144, yRadius: 144)
NSGraphicsContext.saveGraphicsState()
shadow(0.25, 18, -10)
NSColor(srgbRed: 0.77, green: 0.95, blue: 0.36, alpha: 1).setFill()
pill.fill()
NSGraphicsContext.restoreGraphicsState()
NSGradient(starting: NSColor(srgbRed: 0.73, green: 0.92, blue: 0.30, alpha: 1), ending: NSColor(srgbRed: 0.82, green: 1, blue: 0.43, alpha: 1))!.draw(in: pill, angle: 90)

/// Desenha o texto em itálico, centrado, ocupando exatamente a largura e altura pedidas.
func word(_ text: String, center: NSPoint, width: CGFloat, height: CGFloat) {
  let font = NSFont.systemFont(ofSize: 300, weight: .black) as CTFont
  let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
  let path = CGMutablePath()
  for run in CTLineGetGlyphRuns(line) as! [CTRun] {
    for i in 0 ..< CTRunGetGlyphCount(run) {
      var glyph = CGGlyph()
      var position = CGPoint()
      CTRunGetGlyphs(run, CFRange(location: i, length: 1), &glyph)
      CTRunGetPositions(run, CFRange(location: i, length: 1), &position)
      if let g = CTFontCreatePathForGlyph(font, glyph, nil) {
        path.addPath(g, transform: CGAffineTransform(translationX: position.x, y: position.y))
      }
    }
  }
  var skew = CGAffineTransform(a: 1, b: 0, c: 0.21, d: 1, tx: 0, ty: 0)
  let italic = path.copy(using: &skew)!
  let box = italic.boundingBoxOfPath
  let context = NSGraphicsContext.current!.cgContext
  context.saveGState()
  context.translateBy(x: center.x, y: center.y)
  context.scaleBy(x: width / box.width, y: height / box.height)
  context.translateBy(x: -box.midX, y: -box.midY)
  context.addPath(italic)
  context.setFillColor(CGColor(gray: 0.04, alpha: 1))
  context.fillPath()
  context.restoreGState()
}

word("FREE", center: NSPoint(x: 512, y: 660), width: 632, height: 190)
word("TONE", center: NSPoint(x: 512, y: 368), width: 544, height: 176)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "Resources/AppIcon.png"))
