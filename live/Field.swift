import AppKit

// The ordered screen defines material coordinates. The dots themselves move
// in screen space. Mouse position only steers the two scene-wide axes.
struct Grain {
  let base: Double, dx: Double, dy: Double, threshold: Double
  static func sample(_ x: Int, _ y: Int) -> Grain {
    let u = (Double(x) - 846) / 666
    let v = (Double(y) - 107) / 794
    let a = 6.9 * v + 1.85 * u + 0.57 * sin(4.4 * u - 2.2 * v) + 0.34 * cos(5.5 * v + u)
    let b = 4.1 * u - 4.65 * v + 0.85 * sin(5.9 * v + 2.5 * u)
    let c = 12.1 * v + 2.6 * u + 0.94 * sin(3.1 * u + 4.0 * v)
    let fold = 0.139 * sin(a - 1.48) + 0.103 * cos(b + 0.4) + 0.058 * sin(c + 1.6)
    let thread = 0.021 * cos(19 * u + 9 * v + sin(c)) + 0.012 * sin(29 * v - 12 * u + cos(b))
    let bias = 0.165 + v * 0.126 + u * 0.035
    // A quiet center lets native translucent controls keep a flat reading surface.
    func smooth(_ t: Double) -> Double {
      let f = min(1, max(0, t))
      return f * f * (3 - 2 * f)
    }
    let side = smooth((abs(Double(x) - 846) - 312 + 18 * cos(6 * v + u)) / 123)
    let upper = smooth((414 - Double(y) + 13 * sin(8 * u)) / 93)
    let lower = smooth((Double(y) - 776 + 12 * cos(6 * u)) / 102)
    let quiet = 0.045 + 0.955 * (1 - (1 - side) * (1 - upper) * (1 - lower))
    let density = max(0.012, min(0.61, bias + fold + thread)) * quiet
    let dx = (0.075 * cos(a - 1.48) + 0.040 * sin(b + 0.4) + 0.019 * cos(c + 1.6)) * quiet
    let dy = (0.045 * cos(a + 0.2) - 0.072 * sin(b + 0.4) + 0.029 * cos(c - 0.2)) * quiet
    var index = 0
    for k in 1...3 {
      let i = (x >> k) & 1
      let j = (y >> k) & 1
      index = index * 4 + ((i ^ j) * 2 + j)
    }
    return Grain(base: density, dx: dx, dy: dy, threshold: (Double(index) + 0.5) / 64)
  }
  func ink(_ amount: Double) -> Double {
    let t = min(1, max(0, (amount - threshold) * 22 + 0.5))
    return t * t * (3 - 2 * t)
  }
  static let reference = Placement(w: 1692, h: 840, rail: 353)
  static func sky(_ p: CGPoint, _ z: Placement) -> Double {
    let d = z.clearDistance(p)
    let f = min(1, max(0, (d - 1.0) / 5.0))
    return f * f * (3 - 2 * f)
  }
  static func writeBase() throws {
    var bitmap = [UInt8](repeating: 0, count: 846 * 504)
    for y in stride(from: 0, to: 1008, by: 2) {
      for x in stride(from: 0, to: 1692, by: 2) {
        let p = CGPoint(x: x + 173, y: y - 67)
        let g = sample(x, y)
        bitmap[(y / 2) * 846 + x / 2] = UInt8((255 * g.ink(g.base) * sky(p, reference)).rounded())
      }
    }
    try Data(bitmap).write(to: URL(fileURLWithPath: "build/ground.bin"))
  }
}
// Slow travelling waves move the individual ink samples. The same spatial phase
// is shared by neighbours so the Bayer lattice flexes as a sheet.
private struct Cell {
  let x: Double, y: Double, grain: Grain
  let a: Double, b: Double, c: Double, d: Double
}
final class ScreenField {
  var strong = false
  private var margins = false
  private var cells = [Cell]()
  private var cached: Placement?
  private var w = 0, h = 0, x0 = 0
  private var cover = [UInt8]()
  private func prepare(_ z: Placement, _ chat: Bool) {
    if let prior = cached,
      prior.w == z.w && prior.h == z.h && prior.rail == z.rail && margins == chat
    {
      return
    }
    margins = chat
    cached = z
    cells.removeAll(keepingCapacity: true)
    x0 = Int(z.rail)
    w = Int(z.w) - x0
    h = Int(z.h)
    cover = [UInt8](repeating: 0, count: w * h)
    // Cache the occlusion once, then sample it at the displaced positions.
    for y in 44..<(h - 8) {
      for x in 4..<(w - 9) {
        let p = CGPoint(x: x + x0, y: y)
        if chat {
          // Never carry artwork, pet hit targets or the crew silhouette
          // into the central reading column. Narrow panes stay plain.
          let edge = min(p.x - z.rail - 10, z.w - p.x - 19)
          let flank = min(abs(p.x - z.cx) - 470, 230 - edge)
          let fade = max(0, min(1, min(edge / 36, flank / 115)))
          let ends = max(0, min(1, min((p.y - 108) / 142, (z.h - 100 - p.y) / 150)))
          cover[y * w + x] = UInt8(134 * fade * ends)
          continue
        }
        let room = z.room(p)
        if room <= 2 { continue }
        let fade = min(1, (room - 2) / 18) * Grain.sky(p, z)
        cover[y * w + x] = UInt8(212 * fade)
      }
    }
    let ratio = z.cover / Grain.reference.cover
    let origin = CGPoint(x: floor(z.cx) - 846 * ratio, y: (z.h + 34) / 2 - 504 * ratio)
    // Constant pitch even when the user changes the window size.
    for y in stride(from: 16, to: h + 36, by: 2) {
      for x in stride(from: -46, to: w + 46, by: 2) {
        let sx = Int((Double(x + x0) - origin.x) / ratio)
        let sy = Int((Double(y) - origin.y) / ratio)
        let shape = Grain.sample(sx, sy)
        let ordered = Grain.sample(x, y)
        let g = Grain(base: shape.base, dx: shape.dx, dy: shape.dy, threshold: ordered.threshold)
        if g.threshold > g.base + 0.6 * (abs(g.dx) + abs(g.dy)) + 0.023 { continue }
        let phase = Double(y) * 0.0062 + Double(x) * 0.0028
        let cross = Double(x) * 0.0051 - Double(y) * 0.0033
        cells.append(
          Cell(
            x: Double(x), y: Double(y), grain: g, a: sin(phase), b: cos(phase), c: sin(cross),
            d: cos(cross)))
      }
    }
  }
  func draw(_ ctx: CGContext, _ z: Placement, _ tilt: CGPoint, _ time: Double, chat: Bool = false) {
    prepare(z, chat)
    let time = time * (strong ? 1 : 0.37)
    let s = sin(time * 0.41)
    let c = cos(time * 0.41)
    let r = sin(time * 0.29)
    let q = cos(time * 0.29)
    let steer = strong ? 1.0 : 0.50
    let mx = tilt.x * steer
    let my = tilt.y * steer
    // Subpixel area coverage preserves the brightness of each drifting dot.
    // Single-channel, no screenshot or full-colour image is read or warped.
    let alphaPlane = NSMutableData(length: w * h)!
    let mask = alphaPlane.mutableBytes.assumingMemoryBound(to: UInt8.self)
    for cell in cells {
      let g = cell.grain
      let value = g.ink(g.base + 0.52 * (g.dx * mx + g.dy * my))
      if value < 0.005 { continue }
      let east = cell.a * c + cell.b * s
      let north = cell.c * q - cell.d * r
      let px = cell.x + 11.6 * east + 4.5 * north + (15 + 6 * cell.d) * mx + 3.5 * cell.a * my
      let py = cell.y + 7.8 * north - 3.7 * east + (10 + 4 * cell.b) * my - 3.5 * cell.c * mx
      let x = Int(px)
      let y = Int(py)
      if x < 1 || y < 1 || x >= w - 1 || y >= h - 1 { continue }
      let k = y * w + x
      let center = abs(px - Double(w) * 0.5) / Double(w)
      let restraint = strong ? 1.0 : min(0.69, 0.38 + 0.78 * center)
      let alpha = Double(cover[k]) * value * restraint
      if alpha < 1 { continue }
      let fx = px - Double(x)
      let fy = py - Double(y)
      let lo = alpha * (1 - fy)
      let hi = alpha * fy
      mask[k] = UInt8(lo * (1 - fx))
      mask[k + 1] = UInt8(lo * fx)
      mask[k + w] = UInt8(hi * (1 - fx))
      mask[k + w + 1] = UInt8(hi * fx)
    }
    guard let provider = CGDataProvider(data: alphaPlane as CFData),
      let image = CGImage(
        width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: w,
        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
        provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    else { return }
    ctx.saveGState()
    ctx.translateBy(x: CGFloat(x0), y: CGFloat(h))
    ctx.scaleBy(x: 1, y: -1)
    let rect = CGRect(x: 0, y: 0, width: w, height: h)
    ctx.interpolationQuality = .none
    ctx.clip(to: rect, mask: image)
    ctx.setFillColor(red: 0.36, green: 0.83, blue: 0.73, alpha: 1)
    ctx.fill(rect)
    ctx.restoreGState()
  }
}
