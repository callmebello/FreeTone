public struct Correction: Codable, Equatable {
  public var temperature: Float
  public var tint: Float
  public var level: Float
  public init(temperature: Float = 0, tint: Float = 0, level: Float = 1) {
    self.temperature = temperature
    self.tint = tint
    self.level = level
  }
  public static let neutral = Correction()
}

public struct Gains: Equatable {
  public var r, g, b: Float
}

public struct GammaTable: Equatable {
  public var r, g, b: [Float]
  public init(r: [Float], g: [Float], b: [Float]) {
    self.r = r
    self.g = g
    self.b = b
  }
  public func applying(_ k: Gains) -> GammaTable {
    GammaTable(r: r.map { $0 * k.r }, g: g.map { $0 * k.g }, b: b.map { $0 * k.b })
  }
}

private func clamp(_ v: Float, _ lo: Float, _ hi: Float) -> Float { min(max(v, lo), hi) }

public func gains(warmth: Float, correction: Correction, softwareBrightness: Float) -> Gains {
  let w = clamp(warmth, 0, 1)
  let t = clamp(correction.temperature, -1, 1)
  let m = clamp(correction.tint, -1, 1)
  // Piso de 0.15 para o slider nunca apagar a tela.
  let k = clamp(correction.level, 0.5, 1) * (0.15 + 0.85 * clamp(softwareBrightness, 0, 1))
  let magenta = 1 + min(m, 0) * 0.15
  return Gains(
    r: k * (1 + min(t, 0) * 0.2) * magenta,
    g: k * (1 - 0.25 * w) * (1 - max(m, 0) * 0.15),
    b: k * (1 - 0.55 * w) * (1 - max(t, 0) * 0.2) * magenta
  )
}
