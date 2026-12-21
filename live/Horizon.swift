import AppKit

// A 2-point screen print. The moon, three ridgelines and lake share the
// same ordered screen as the Home field. Build the artwork only once.
enum Horizon {
  static let width = 300, height = 244
  static let landscape: CGImage = {
    let w = width
    let h = height
    let ctx = CGContext(
      data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setShouldAntialias(false)
    func dot(_ x: Int, _ y: Int, _ s: Int, _ c: Int, _ a: Double) {
      ctx.setFillColor(
        red: Double(c >> 16) / 255, green: Double(c >> 8 & 255) / 255, blue: Double(c & 255) / 255,
        alpha: a)
      ctx.fill(CGRect(x: x, y: h - y - s, width: s, height: s))
    }
    func noise(_ i: Int) -> Double {
      let f = sin(Double(i) * 317.618) * 687.47
      return f - floor(f)
    }
    func crags(_ x: Double, _ seed: Double) -> Double {
      var a = 0.0
      for (k, amp) in [15.0, 7, 4, 1.9, 1.1].enumerated() {
        let u = (x + seed) / amp * 0.4
        let j = Int(floor(u))
        let t = u - floor(u)
        a += amp * ((1 - t) * noise(j) + t * noise(j + 1) - 0.5)
      }
      return a
    }
    for x in stride(from: 0, to: w, by: 2) {
      let u = Double(x)
      let dx = u - 193
      let far = 143 - abs(u - 185) * 0.29 + crags(u, 312)
      let mid = 157 - abs(u - 142) * 0.32 + crags(u, 1340)
      let near = 180 - abs(u - 171) * 0.27 + crags(u, 490)
      for y in stride(from: 0, to: h, by: 2) {
        let v = Double(y)
        let dy = v - 91
        let d = hypot(dx, dy)
        let rank = Double(Grain.sample(x, y).threshold)
        var ink = 0x51d3c4
        var alpha = 0.38
        var size = 1
        var density = 0.31 * exp(-d * d / 8000) + 0.21 * exp(-pow((v - 125) / 26, 2))
        if d < 35 {
          density = 0.87 + dy * 0.008
          ink = 0x84f4dd
          alpha = 0.78
          size = 2
          if hypot(dx - 14, dy + 11) < 30 {
            density = 0.18
            alpha = 0.45
            size = 1
          }
        }
        if v >= far {
          density = 0.74 - 0.025 * (v - far)
          ink = 0x4caebc
          alpha = 0.57
          size = 2
        }
        if v >= mid {
          density = 0.64 - 0.021 * (v - mid)
          ink = 0x477db5
          alpha = 0.57
          size = 2
        }
        if v >= near {
          density = 0.16 - 0.016 * (v - near)
          ink = 0x6bdac4
          alpha = 0.75
          if v - near < 2.5 { density = 0.88 }
        }
        if v >= 178 {
          let z = v - 178
          let flicker = noise(y)
          let shine = exp(-pow((dx + 16 * sin(v * 1.7)) / (18 + z * 0.49), 2))
          density = (0.24 * flicker + 0.8 * shine * flicker) * (1 - z / 68)
          size = 1
          ink = shine > 0.46 ? 0x7cf0d0 : 0x559aca
          alpha = 0.70
          if abs(u - 166) > 127 - z * 0.68 + crags(z, 470) { density = 0.02 }
          if shine > 0.50 && flicker > 0.53 && rank < 0.77 - z / 104 {
            dot(x, y, 1, ink, alpha)
            dot(x + 1, y, 1, ink, alpha)
          }
        }
        if rank < density { dot(x, y, size, ink, alpha) }
      }
    }
    for k in 0..<65 {
      let x = Int(294 * noise(k + 8))
      let y = 13 + Int(noise(k + 139) * 102)
      if hypot(Double(x) - 193, Double(y) - 91) > 40 {
        dot(x, y, 1, 0x9ccfdb, 0.4 + 0.46 * noise(k))
      }
    }
    for (x, y, tint) in [
      (28, 68, 0x62cbf6), (113, 84, 0xffd57a), (259, 40, 0x7ff2df), (74, 29, 0x87eddb),
    ] {
      for i in -1...1 {
        dot(x + 2 * i, y, 2, tint, 0.80)
        dot(x, y + 2 * i, 2, tint, 0.80)
      }
    }
    return ctx.makeImage()!
  }()
  static func draw(_ g: CGContext, _ z: Placement, _ alpha: CGFloat) {
    guard z.rail > 300, alpha > 0.005 else { return }
    g.saveGState()
    g.translateBy(x: z.rail - 301, y: z.h - 8)
    g.scaleBy(x: 1, y: -1)
    g.setAlpha(alpha)
    g.interpolationQuality = .none
    g.draw(landscape, in: CGRect(x: 0, y: 0, width: width, height: height))
    g.restoreGState()
  }
}
