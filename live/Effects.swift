import AppKit

// The build tool measures only sky connected to the outside of the artwork.
// Each byte stores signed distance to the crew in portrait pixels, biased by 128.
private let contours: [UInt8] = {
  let url = Bundle.main.url(forResource: "contours", withExtension: "bin")!
  let data = try! Data(contentsOf: url)
  precondition(data.count == 1000 * 334)
  return Array(data)
}()
// All portrait coordinates are in the supplied 2000 x 667 reference.
let crewRects = [
  CGRect(x: 202, y: 350, width: 264, height: 238), CGRect(x: 454, y: 298, width: 293, height: 292),
  CGRect(x: 748, y: 232, width: 505, height: 367), CGRect(x: 1254, y: 270, width: 322, height: 311),
  CGRect(x: 1575, y: 313, width: 228, height: 277), CGRect(x: 665, y: 15, width: 538, height: 267),
]
let petCenters = [(340.0, 480.0), (620, 445), (1000, 430), (1400, 445), (1680, 480), (1050, 143)]
struct Placement {
  let w: CGFloat, h: CGFloat, rail: CGFloat
  var cx: CGFloat { (w + rail - 6) / 2 }
  var cover: CGFloat { max(w / 1332, (h - 46) / 794) }
  var scale: CGFloat { cover * 544 / 2000 }
  var top: CGFloat { (h + 34) / 2 - 297 * cover }
  func pixel(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
    CGPoint(x: cx + (x - 1000) * scale, y: top + y * scale)
  }
  func local(_ p: CGPoint) -> CGPoint {
    CGPoint(x: (p.x - cx) / scale + 1000, y: (p.y - top) / scale)
  }
  func clearDistance(_ p: CGPoint) -> CGFloat {
    let t = local(p)
    let x = min(999, max(0, Int(t.x / 2)))
    let y = min(333, max(0, Int(t.y / 2)))
    let edge = CGFloat(contours[y * 1000 + x]) - 128
    let beyond = max(0, -t.x, t.x - 1999, -t.y, t.y - 666)
    return (beyond > 0 ? max(edge, beyond) : edge) * scale
  }
  // Round off and feather the boundary around the actual controls.
  func room(_ p: CGPoint) -> CGFloat {
    let frame = min(p.x - rail - 4, w - 9 - p.x, p.y - 44, h - 8 - p.y)
    func rounded(_ x: CGFloat, _ y: CGFloat, _ hw: CGFloat, _ hh: CGFloat, _ radius: CGFloat)
      -> CGFloat
    {
      let dx = abs(p.x - x) - hw + radius
      let dy = abs(p.y - y) - hh + radius
      return hypot(max(0, dx), max(0, dy)) + min(0, max(dx, dy)) - radius
    }
    let header = h * 0.5 - 102
    let controls = rounded(cx, header + 232, 353, 204, 20)
    let wordmark = rounded(cx - 298, header, 46, 16, 10)
    let mode = rounded(cx + 276, header, 66, 18, 17)
    return min(frame, controls, wordmark, mode)
  }
  func hit(_ p: CGPoint) -> Int? {
    guard clearDistance(p) < 2.2 else { return nil }
    let t = local(p)
    if crewRects[5].contains(t) && (t.y <= 239 || t.x < 758) { return 5 }
    for i in 0..<5 where crewRects[i].insetBy(dx: -4, dy: -4).contains(t) { return i }
    return nil
  }
  func homeLink(_ p: CGPoint) -> Bool {
    CGRect(x: 8, y: 44, width: 36, height: 37).contains(p)
      || (rail > 100 && CGRect(x: 60, y: 85, width: rail - 68, height: 32).contains(p))
  }
  func leavesHome(_ p: CGPoint, navigationCursor: Bool = true) -> Bool {
    // Title bar double clicks, zoom, dragging and window edges are layout actions.
    if !navigationCursor || p.y < 41 || p.x < 6 || p.x > w - 8 || p.y > h - 8 || homeLink(p) {
      return false
    }
    if p.x < 52 { return true }
    if p.x < rail { return p.x < rail - 6 && p.y >= 151 }
    let x = p.x - cx
    let y = p.y - h / 2
    if abs(x) < 350 && y >= 156 && y < 308 { return true }
    if x > 275 && x < 350 && y > 120 && y < 153 { return true }
    return abs(x - 305) < 19 && abs(y - 30) < 18
  }
  func openSpace(_ p: CGPoint) -> Bool {
    room(p) > 0
  }
  func backgroundMenu(_ p: CGPoint) -> CGRect {
    // The Home popup opens two points from the press, flips horizontally
    // and slides up to keep five points clear of the bottom.
    let x = p.x + 222 > w - 5 ? p.x - 222 : p.x + 2
    let y = max(5, min(h - 217, p.y - 5))
    return CGRect(x: x, y: y, width: 220, height: 212)
  }
}
let tones: [NSColor] = [0x53edd8, 0xff6348, 0x63bfff, 0xffd450, 0xd279ff, 0xff8cac].map {
  NSColor(
    srgbRed: CGFloat(($0 >> 16) & 255) / 255, green: CGFloat(($0 >> 8) & 255) / 255,
    blue: CGFloat($0 & 255) / 255, alpha: 1)
}
let cyan = NSColor(srgbRed: 0.41, green: 0.94, blue: 1, alpha: 1)
let black = NSColor(srgbRed: 0.015, green: 0.023, blue: 0.03, alpha: 1)
let chalk = NSColor(white: 0.946, alpha: 1)
let heart = ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
let star = ["00100", "00100", "11111", "00100", "00100"]
let eyes = [
  ["00100", "01110", "11111", "01110", "00100"],
  ["01010", "11111", "11111", "01110", "00100"],
  ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"],
  ["00000", "00000", "11111", "01110", "00000"],
  ["10001", "01010", "00100", "01010", "10001"],
]
let faces: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
  (319, 369, 480, 5), (581, 662, 450, 8), (933, 1066, 425, 10), (1355, 1440, 451, 8),
  (1648, 1697, 480, 5),
]
struct Pet {
  let id: Int
  let time: Double
  let variant: Int
}
final class Effects: NSView {
  override var isFlipped: Bool { true }
  override var isOpaque: Bool { false }
  var rail: CGFloat = 353
  var extended = false
  var chat = false
  var clearMenu = CGRect.null
  var horizonOpacity: CGFloat = 1
  var place: Placement { Placement(w: bounds.width, h: bounds.height, rail: rail) }
  var events: [Int: Pet] = [:]
  var hover: Int?
  func pet(_ id: Int, _ time: Double) {
    if let e = events[id], abs(time - e.time) < 0.12 { return }
    count += 1
    events[id] = Pet(id: id, time: time, variant: count % 2)
    needsDisplay = true
  }
  let field = ScreenField()
  var tilt = CGPoint.zero
  var settling = false
  var mouse = CGPoint(x: -1000, y: -1000)
  var reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  var now: Double = 0
  var count = 0
  var lastFrame = false
  func reset() {
    hover = nil
    tilt = .zero
    settling = false
    now = 0
    events.removeAll()
    mouse = CGPoint(x: -1000, y: -1000)
    lastFrame = false
    needsDisplay = true
  }
  @discardableResult func step(_ p: CGPoint, _ pressed: Bool, _ time: Double) -> Int? {
    let dt = now > 0 ? min(0.10, max(0, time - now)) : 1.0 / 30.0
    now = time
    mouse = p
    let z = place
    let oldHover = hover
    hover = (!chat && !clearMenu.contains(p) && z.openSpace(p)) ? z.hit(p) : nil
    let hideArt = p.x < rail + 20 && p.y > z.h - 291 && p.x > 0 && p.y < z.h
    let target: CGFloat = hideArt ? 0 : 1
    let oldOpacity = horizonOpacity
    if reduced || abs(target - horizonOpacity) < 0.01 {
      horizonOpacity = target
    } else {
      horizonOpacity += (target - horizonOpacity) * (1 - exp(-dt / (hideArt ? 0.065 : 0.24)))
    }
    let hit = pressed ? hover : nil
    let old = tilt
    // Smooth the steering input independently from continuous motion.
    let onCanvas = p.x > rail && p.x < bounds.width - 7 && p.y > 40 && p.y < bounds.height - 6
    if !reduced {
      let targetX = onCanvas ? max(-1, min(1, (p.x - z.cx) * 2 / (z.w - rail - 6))) : 0
      let targetY = onCanvas ? max(-1, min(1, (p.y - (z.h + 34) / 2) * 2 / (z.h - 46))) : 0
      let response = 1 - exp(-dt / 0.31)
      func follow(_ current: Double, _ target: Double) -> Double {
        abs(target - current) < 0.004 ? target : current + (target - current) * response
      }
      tilt.x = follow(tilt.x, targetX)
      tilt.y = follow(tilt.y, targetY)
      settling = tilt.x != targetX || tilt.y != targetY
    } else {
      tilt = .zero
      settling = false
    }
    let hadPets = !events.isEmpty
    let wasVisible = lastFrame
    if let id = hit, pressed {
      pet(id, time)
    }
    events = events.filter { time - $0.value.time < 1.52 }
    lastFrame = true
    if (!reduced && !chat) || oldHover != hover || !wasVisible || old != tilt
      || oldOpacity != horizonOpacity || hadPets || !events.isEmpty
    {
      needsDisplay = true
    }
    return hit
  }
  func pattern(_ lines: [String], _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ c: NSColor) {
    let w = CGFloat(lines[0].count) * size
    let h = CGFloat(lines.count) * size
    c.setFill()
    for (r, row) in lines.enumerated() {
      for (i, v) in row.enumerated() where v == "1" {
        NSRect(
          x: x - w / 2 + CGFloat(i) * size, y: y - h / 2 + CGFloat(r) * size, width: size * 0.92,
          height: size * 0.92
        ).fill()
      }
    }
  }
  func express(_ ev: Pet, context: CGContext) {
    let i = ev.id
    let t = now - ev.time
    let a = reduced ? 1 : min(1, (1.52 - t) * 5)
    let look = max(-1, min(1, (place.local(mouse).x - 1050) / 200))
    context.saveGState()
    context.setAlpha(a)
    var x: CGFloat = 0
    var y: CGFloat = 0
    if i == 5 {
      x = 1051
      y = 52
      let open = reduced ? 1 : min(1, min(t * 7, (1.5 - t) * 6))
      let blink = !reduced && (0.84...0.93).contains(t)
      for (j, ex) in [1000.0, 1104.0].enumerated() {
        let ey: Double = j == 0 ? 150 : 147
        chalk.setFill()
        NSBezierPath(ovalIn: CGRect(x: ex - 23, y: ey - 16, width: 46, height: 32)).fill()
        black.setFill()
        let xx = ex + (reduced ? 0 : look * 5)
        let hh = blink ? 4 : max(4, open * 26)
        NSBezierPath(ovalIn: CGRect(x: xx - 10, y: ey - hh / 2 - 3, width: 20, height: hh)).fill()
        if hh > 15 {
          NSColor.white.setFill()
          NSBezierPath(ovalIn: CGRect(x: xx - 6, y: ey - hh / 2 + 1, width: 7, height: 7)).fill()
        }
      }
      for ex in [966.0, 1146.0] {
        NSColor(srgbRed: 1, green: 0.55, blue: 0.6, alpha: 0.8).setFill()
        NSBezierPath(ovalIn: CGRect(x: ex - 12, y: 177, width: 24, height: 9)).fill()
      }
    } else {
      let f = faces[i]
      x = (f.0 + f.1) / 2
      y = [362, 308, 283, 280, 345][i]
      let expression = (i == 2 || ev.variant == 1 && i == 4) ? heart : eyes[i]
      for ex in [f.0, f.1] {
        black.setFill()
        let w = f.3 * 8.8
        NSRect(x: ex - w / 2, y: f.2 - w / 2, width: w, height: w).fill()
        context.saveGState()
        let openness = reduced ? 1 : max(0.12, min(1, min(t * 9, (1.5 - t) * 7)))
        context.translateBy(x: ex, y: f.2)
        context.scaleBy(x: 1, y: openness)
        pattern(expression, 0, 0, f.3, expression == heart ? tones[5] : cyan)
        context.restoreGState()
      }
    }
    if !reduced {
      let v = min(1, t / 1.5)
      let rise = 1 - pow(1 - v, 2.5)
      // The otter sleeps directly above blue. Give both hearts their own
      // space beside its ears, clear of the glasses, paws and tail.
      let anchorX: CGFloat = i == 2 ? 762 : (i == 5 ? 1230 : (i == 1 ? 568 : x))
      let anchorY: CGFloat = i == 2 || i == 5 ? 108 : y - 24
      let px = anchorX + sin(v * 5) * 17
      let py = anchorY - rise * 75
      pattern(heart, px, py, 7.6, tones[5])
      pattern(star, px + 43, py + 13 + cos(v * 6) * 14, 4, cyan)
      pattern(star, px - 43, py - 9 + sin(v * 6) * 12, 4, tones[3])
    }
    context.restoreGState()
  }
  override func draw(_ dirtyRect: NSRect) {
    guard let g = NSGraphicsContext.current?.cgContext else { return }
    g.clear(dirtyRect)
    g.saveGState()
    // Fade the panel's own pixels only. Devin draws the menu and shadow.
    defer {
      g.restoreGState()
      if !clearMenu.isNull {
        g.saveGState()
        g.setShouldAntialias(true)
        g.setBlendMode(.destinationOut)
        g.setFillColor(CGColor(gray: 1, alpha: 1))
        for pad in stride(from: 14, through: 0, by: -1) {
          let d = CGFloat(pad)
          g.setAlpha(1 / (d + 1))
          g.addPath(
            CGPath(
              roundedRect: clearMenu.insetBy(dx: -d, dy: -d),
              cornerWidth: 10 + d, cornerHeight: 10 + d, transform: nil))
          g.fillPath()
        }
        g.restoreGState()
      }
    }
    if extended { Horizon.draw(g, place, horizonOpacity) }
    if chat {
      if extended { field.draw(g, place, tilt, 0, chat: true) }
      return
    }
    g.clip(
      to: CGRect(
        x: rail + 5, y: 44, width: max(0, bounds.width - rail - 14),
        height: max(0, bounds.height - 53)))
    g.setShouldAntialias(false)
    field.draw(g, place, tilt, reduced ? 0 : now)
    g.translateBy(x: place.cx - 1000 * place.scale, y: place.top)
    g.scaleBy(x: place.scale, y: place.scale)
    g.setShouldAntialias(true)
    if let id = hover, events[id] == nil {
      let pos = [(338.0, 310.0), (583, 251), (825, 289), (1368, 228), (1680, 293), (1251, 103)][id]
      let outline = ["0110110", "1001001", "1000001", "0100010", "0010100", "0001000"]
      pattern(outline, pos.0, pos.1, 6.2, tones[id])
    }
    for e in events.values { express(e, context: g) }
  }
}
