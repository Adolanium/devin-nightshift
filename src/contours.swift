import CoreGraphics
import Foundation
import ImageIO

// Build-time geometry only. The helper never needs the portrait or screen pixels.
let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: "src/team.png") as CFURL, nil)!
let portrait = CGImageSourceCreateImageAtIndex(source, 0, nil)!
precondition(portrait.width == 2000 && portrait.height == 667)
let w = 1000
let h = 334
let size = w * h
var rgba = [UInt8](repeating: 0, count: size * 4)
rgba.withUnsafeMutableBytes { buf in
  let g = CGContext(
    data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  g.interpolationQuality = .high
  g.draw(portrait, in: CGRect(x: 0, y: 0, width: w, height: h))
}
// Chamfer distance in quarter cells, saturated beyond the interaction feather.
var d = [Int](repeating: 255, count: size)
for i in 0..<size where i / w < 298 {
  let c = i * 4
  if max(rgba[c], rgba[c + 1], rgba[c + 2]) > 76 { d[i] = 0 }
}
func distances(_ d: inout [Int]) {
  for i in 0..<size {
    let x = i % w
    if x > 0 { d[i] = min(d[i], d[i - 1] + 4) }
    if i >= w {
      d[i] = min(d[i], d[i - w] + 4)
      if x > 0 { d[i] = min(d[i], d[i - w - 1] + 6) }
      if x < w - 1 { d[i] = min(d[i], d[i - w + 1] + 6) }
    }
  }
  for i in (0..<size).reversed() {
    let x = i % w
    if x < w - 1 { d[i] = min(d[i], d[i + 1] + 4) }
    if i < size - w {
      d[i] = min(d[i], d[i + w] + 4)
      if x > 0 { d[i] = min(d[i], d[i + w - 1] + 6) }
      if x < w - 1 { d[i] = min(d[i], d[i + w + 1] + 6) }
    }
  }
}
distances(&d)
// Fill enclosed dark visors, glasses and screw heads. Leave external gaps open.
var air = [Bool](repeating: false, count: size)
var stack = [0]
air[0] = true
while let i = stack.popLast() {
  for j in [i - 1, i + 1, i - w, i + w] where j >= 0 && j < size && !air[j] && d[j] > 9 {
    air[j] = true
    stack.append(j)
  }
}
// Negative distances keep the screen texture off the crew and dark visors.
var depth = air.map { $0 ? 0 : 255 }
distances(&depth)
let map = Data((0..<size).map { air[$0] ? UInt8(128 + d[$0] / 2) : UInt8(128 - depth[$0] / 2) })
try map.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
