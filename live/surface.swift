import AppKit

let devinID = "com.exafunction.windsurfNext"
struct Surface {
  let frame: CGRect
  let home: Bool?
  let number: Int
}
func surface(_ pid: pid_t) -> Surface? {
  guard
    let windows = CGWindowListCopyWindowInfo(
      [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
  else { return nil }
  for w in windows
  where (w[kCGWindowOwnerPID as String] as? Int) == Int(pid)
    && (w[kCGWindowLayer as String] as? Int) == 0
  {
    guard let box = w[kCGWindowBounds as String] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: box),
      let id = w[kCGWindowNumber as String] as? Int, rect.width > 30, rect.height > 30
    else { continue }
    let name = w[kCGWindowName as String] as? String
    return Surface(
      frame: rect, home: name.map { $0 == "Home" || $0.hasPrefix("Home ") }, number: id)
  }
  return nil
}
