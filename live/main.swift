import AppKit

final class Air: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
}
final class Helper: NSObject, NSApplicationDelegate {
  var status: NSStatusItem!
  let overlay = Air(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let effect = Effects(frame: .zero)
  let crew = CrewPanel()
  var needLayout = true
  enum Layout { case home, chat, off }
  var layout = Layout.home
  var lastRoute = 0.0
  var priorRight: UInt32?
  var menuStarted = 0.0
  var mouseMonitor: Any?
  func startClicks() {
    guard mouseMonitor == nil else { return }
    // Observe only mouse-down while the selected Devin window has focus.
    // No taps are swallowed or reposted. Use the event's location even
    // when a very quick click fits between two display frames.
    mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) {
      [weak self] e in
      guard NSWorkspace.shared.frontmostApplication?.bundleIdentifier == devinID else { return }
      self?.tick(e)
    }
  }
  var previousPoint: CGPoint?
  var previousHand = false
  func clearPopup() {
    if !effect.clearMenu.isNull {
      effect.clearMenu = .null
      effect.needsDisplay = true
    }
  }
  func switchLayout(_ to: Layout) {
    guard to != layout else { return }
    lastRoute = ProcessInfo.processInfo.systemUptime
    layout = to
    wave = nil
    crew.hide()
    effect.reset()
    effect.chat = to == .chat
    clearPopup()
  }
  let label = NSMenuItem(title: "Waiting for Agents Home", action: nil, keyEquivalent: "")
  var clock: Timer?
  var target: Surface?
  var pid: pid_t = 0
  var nextCheck: Double = 0
  var paused = false
  // macOS can omit another app's window title. Only pin the one window
  // the user chose on launch or from the menu. Never request capture access.
  var pin: Int?
  func allowed(_ w: Surface) -> Bool { layout == .home && (w.home ?? (pin == w.number)) }
  @objc func enable() {
    paused = false
    status?.menu?.item(withTitle: "Resume reactions")?.title = "Pause reactions"
    if let pid = NSRunningApplication.runningApplications(withBundleIdentifier: devinID).first?
      .processIdentifier,
      let w = surface(pid), w.home != false, w.frame.width > 850, w.frame.height >= 600
    {
      pin = w.number
      switchLayout(.home)
      needLayout = true
    } else {
      pin = nil
    }
    nextCheck = 0
    tick()
  }
  @objc func chatView() {
    guard
      let process = NSRunningApplication.runningApplications(withBundleIdentifier: devinID).first,
      let win = surface(process.processIdentifier)
    else { return }
    pin = win.number
    switchLayout(.chat)
    needLayout = true
    change()
  }
  @objc func extend(_ sender: NSMenuItem) {
    effect.extended.toggle()
    sender.state = effect.extended ? .on : .off
    UserDefaults.standard.set(!effect.extended, forKey: "homeOnly")
    effect.needsDisplay = true
    change()
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    enable()
    return false
  }
  var wave: Double?
  var nextFace = 0
  var wasDown = false
  @objc func replay() {
    enable()
    guard let w = target, allowed(w) else { return }
    effect.reset()
    nextFace = 0
    wave = ProcessInfo.processInfo.systemUptime
    tick()
  }
  var prior: UInt32?
  // With no window title, only infer navigation from an actual link or
  // button. Empty space, disabled Send and menu selections can occupy the
  // same screen coordinates. Inspect the public cursor only on a click.
  func navigationCursor() -> Bool {
    guard let cursor = NSCursor.currentSystem else { return true }
    let hand = NSCursor.pointingHand
    return cursor.hotSpot == hand.hotSpot && cursor.image.size == hand.image.size
  }
  var interval = 0.0
  let diagnostic = CommandLine.arguments.contains("--test-events")
  func update(_ text: String) {
    if label.title != text {
      label.title = text
      if diagnostic {
        print(text)
        fflush(stdout)
      }
    }
  }
  func applicationDidFinishLaunching(_ note: Notification) {
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    status.button?.image = NSImage(
      systemSymbolName: "eyes", accessibilityDescription: "Nightshift Live")
    if status.button?.image == nil { status.button?.title = "◉◉" }
    status.button?.toolTip = "Nightshift Live • Agents Home"
    let m = NSMenu()
    m.addItem(label)
    m.addItem(.separator())
    for (name, sel) in [
      ("Enable on current Home", #selector(enable)), ("Use chat layout", #selector(chatView)),
      ("Wake the crew", #selector(replay)), ("Sidebar and chat artwork", #selector(extend(_:))),
      ("Stronger dither", #selector(strength(_:))), ("Pause reactions", #selector(toggle(_:))),
      ("Compact sidebar (hidden)", #selector(slim(_:))), ("Quit Nightshift Live", #selector(quit)),
    ] {
      let item = NSMenuItem(title: name, action: sel, keyEquivalent: "")
      item.target = self
      m.addItem(item)
    }
    status.menu = m
    effect.extended = !UserDefaults.standard.bool(forKey: "homeOnly")
    m.item(withTitle: "Sidebar and chat artwork")?.state = effect.extended ? .on : .off
    effect.field.strong = UserDefaults.standard.bool(forKey: "strong")
    m.item(withTitle: "Stronger dither")?.state = effect.field.strong ? .on : .off
    crew.view.onPress = { [weak self] id in
      guard let self = self, !self.paused, let win = self.target, self.allowed(win),
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == devinID
      else { return }
      self.wave = nil
      self.effect.pet(id, ProcessInfo.processInfo.systemUptime)
      if self.diagnostic {
        print("Direct pet", id)
        fflush(stdout)
      }
    }
    overlay.backgroundColor = .clear
    overlay.isOpaque = false
    overlay.hasShadow = false
    overlay.hidesOnDeactivate = false
    overlay.ignoresMouseEvents = true
    overlay.isReleasedWhenClosed = false
    overlay.collectionBehavior = [
      .canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient,
    ]
    overlay.isMovable = false
    overlay.animationBehavior = .none
    overlay.level = .floating
    overlay.contentView = effect
    overlay.setAccessibilityLabel("Nightshift crew")
    overlay.setAccessibilityChildren(crew.view.targets)
    crew.window.setAccessibilityLabel("Pet the crew")
    crew.window.setAccessibilityChildren(crew.view.targets)
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(change), name: NSWorkspace.didActivateApplicationNotification,
      object: nil)
    rate(0.17)
    enable()
    if CommandLine.arguments.contains("--replay") { replay() }
  }
  @objc func change() {
    nextCheck = 0
    tick()
  }
  @objc func toggle(_ item: NSMenuItem) {
    paused.toggle()
    item.title = paused ? "Resume reactions" : "Pause reactions"
    change()
  }
  @objc func strength(_ item: NSMenuItem) {
    effect.field.strong.toggle()
    item.state = effect.field.strong ? .on : .off
    UserDefaults.standard.set(effect.field.strong, forKey: "strong")
    effect.needsDisplay = true
  }
  @objc func slim(_ item: NSMenuItem) {
    item.state = item.state == .on ? .off : .on
    effect.rail = item.state == .on ? 52 : 353
    needLayout = true
    change()
  }
  @objc func quit() { NSApp.terminate(nil) }
  func rate(_ seconds: Double) {
    if seconds == interval { return }
    clock?.invalidate()
    interval = seconds
    let t = Timer(timeInterval: seconds, repeats: true) { [weak self] _ in self?.tick() }
    t.tolerance = seconds * 0.14
    RunLoop.main.add(t, forMode: .common)
    clock = t
  }
  func hide(_ message: String) {
    if let monitor = mouseMonitor {
      NSEvent.removeMonitor(monitor)
      mouseMonitor = nil
    }
    crew.hide()
    if overlay.isVisible { overlay.orderOut(nil) }
    wave = nil
    wasDown = false
    priorRight = nil
    previousPoint = nil
    clearPopup()
    if prior != nil || effect.lastFrame {
      effect.reset()
      prior = nil
    }
    rate(0.25)
    update(message)
  }
  func tick(_ click: NSEvent? = nil) {
    guard !paused else {
      hide("Nightshift paused")
      return
    }
    guard let active = NSWorkspace.shared.frontmostApplication, active.bundleIdentifier == devinID
    else {
      target = nil
      nextCheck = 0
      hide("Waiting for Devin (Next)")
      return
    }
    let t = ProcessInfo.processInfo.systemUptime
    if t >= nextCheck || pid != active.processIdentifier {
      pid = active.processIdentifier
      target = surface(pid)
      nextCheck = t + 0.12
      effect.reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    guard let window = target else {
      hide("Waiting for Devin window")
      return
    }
    // Ignore transient sheets and zoom transitions. Never discard the chosen
    // window simply because another window was briefly in front.
    if window.home == true && layout != .home && click == nil && t >= lastRoute + 0.45 {
      switchLayout(.home)
    }
    if window.home != true && pin != window.number {
      hide("Open Home and enable below")
      return
    }
    let rect = window.frame
    guard rect.width > 850, rect.height >= 600 else {
      hide("Waiting for wider window")
      return
    }
    let frame = CGRect(
      x: rect.minX, y: (NSScreen.screens.first?.frame.maxY ?? 0) - rect.maxY, width: rect.width,
      height: rect.height)
    if needLayout || overlay.frame != frame {
      overlay.setFrame(frame, display: false)
      effect.frame = CGRect(origin: .zero, size: rect.size)
      effect.reset()
      prior = nil
      clearPopup()
      previousPoint = nil
      crew.place(effect.place, frame)
      needLayout = false
      if diagnostic {
        print("Layout", rect.size)
        fflush(stdout)
      }
    }
    startClicks()
    let m = NSEvent.mouseLocation
    var p = CGPoint(x: m.x - frame.minX, y: frame.maxY - m.y)
    // Sample only while the selected Devin window is frontmost. The transparent
    // panel never receives or redirects the underlying app's mouse input.
    let n = CGEventSource.counterForEventType(.combinedSessionState, eventType: .leftMouseDown)
    let down = (NSEvent.pressedMouseButtons & 1) != 0
    let tracking = prior != nil
    var pressed =
      click?.type == .leftMouseDown
      || (mouseMonitor == nil && ((tracking && prior != n) || (down && !wasDown)))
    wasDown = down
    prior = n
    let right = CGEventSource.counterForEventType(.combinedSessionState, eventType: .rightMouseDown)
    let context =
      click?.type == .rightMouseDown
      || (mouseMonitor == nil && priorRight != nil && priorRight != right)
      || (pressed && (click?.modifierFlags ?? NSEvent.modifierFlags).contains(.control))
    priorRight = right
    // A short click can finish between timer samples. The last settled
    // pointer is useful when the mouse has already jumped back afterwards.
    let last = previousPoint ?? p
    let jumped = hypot(last.x - p.x, last.y - p.y) > 100 && !down
    var hit = jumped ? last : p
    if let location = click?.cgEvent?.location {
      hit = CGPoint(x: location.x - rect.minX, y: location.y - rect.minY)
      if !effect.bounds.contains(hit) { return }
      p = hit
    }
    // Escape dismisses web menus without a mouse click. Only consult
    // elapsed system activity while a menu is open. No keys are read.
    if !effect.clearMenu.isNull
      && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) < t
        - menuStarted
    {
      clearPopup()
    }
    let z = effect.place
    let hand = previousHand
    if previousPoint != p {
      previousHand = z.leavesHome(p) && navigationCursor()
      previousPoint = p
    }
    if context && effect.bounds.contains(hit) {
      wave = nil
      pressed = false
      // Agent View menus are painted inside the Electron window. Leave
      // room for a flipped popup near the bottom/right of the screen.
      menuStarted = t
      if layout == .home && hit.x > z.rail && z.openSpace(hit) {
        effect.clearMenu = z.backgroundMenu(hit)
      } else {
        let x = hit.x + 305 < z.w ? hit.x : hit.x - 305
        let y = max(2, min(hit.y - 8, z.h - 410))
        effect.clearMenu = CGRect(x: x, y: y, width: 305, height: 408)
      }
      effect.needsDisplay = true
      crew.hide()
    }
    if pressed && effect.bounds.contains(hit) {
      wave = nil
      guard let current = surface(pid), current.number == window.number,
        current.frame == window.frame
      else {
        nextCheck = 0
        hide("Waiting for Agents Home")
        return
      }
      let inMenu = effect.clearMenu.contains(hit)
      clearPopup()
      if inMenu {
        pressed = false
      } else if tracking {
        if CGRect(x: 6, y: 41, width: 40, height: 38).contains(hit) {
          switchLayout(.home)
        } else if CGRect(x: 6, y: 81, width: 40, height: 38).contains(hit) {
          switchLayout(.chat)
        } else if hit.x > 6 && hit.x < 49 && hit.y >= 120 && hit.y < z.h - 6 {
          switchLayout(.off)
        } else if layout != .chat && z.homeLink(hit) {
          switchLayout(.home)
        } else if layout == .home && z.leavesHome(hit) && (hand || navigationCursor()) {
          switchLayout(.chat)
        }
      }
    }
    if window.home == false && layout == .home && !pressed && t >= lastRoute + 0.45 {
      switchLayout(.off)
    }
    if layout == .off || (layout == .chat && !effect.extended) {
      if overlay.isVisible { overlay.orderOut(nil) }
      crew.hide()
      update("Artwork off • select Home or Bots")
      rate(1 / 18)
      return
    }
    let ready =
      layout == .chat
      ? "Chat • margins only"
      : (window.home == nil ? "Home enabled manually" : "Agents Home • ready")
    if let start = wave {
      // Replay uses only our own drawing code, never synthetic system events.
      let age = t - start
      let taps: [(CGFloat, CGFloat)] = [
        (1050, 143), (1000, 430), (620, 445), (1400, 445), (340, 480), (1680, 480),
      ]
      let beat = effect.reduced ? 0.0 : 0.23
      if nextFace < taps.count && age >= Double(nextFace) * beat {
        let tap = taps[nextFace]
        nextFace += 1
        p = effect.place.pixel(tap.0, tap.1)
        pressed = true
      } else {
        pressed = false
        p = effect.place.pixel(1050, 143)
        if age > 1.25 && age < 2.12 && !effect.reduced {
          p = CGPoint(
            x: effect.rail + 105 + sin(age * 8) * 55, y: rect.height * (0.4 + (age - 1.25) * 0.51))
        }
      }
      if age > (effect.reduced ? 1.9 : 2.85) { wave = nil }
    } else if !frame.contains(m) {
      pressed = false
    }
    let id = effect.step(p, pressed, t)
    if diagnostic, let id = id {
      print("Home reaction", id)
      fflush(stdout)
    }
    if effect.lastFrame {
      if !overlay.isVisible {
        overlay.orderFrontRegardless()
        if diagnostic {
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { [weak self] in
            guard let self = self,
              let info = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
                as? [[String: Any]]
            else { return }
            let ids = info.compactMap { $0[kCGWindowNumber as String] as? Int }
            let top = ids.firstIndex(of: self.overlay.windowNumber)
            let base = ids.firstIndex(of: window.number)
            print(
              "Overlay above Devin", (top ?? Int.max) < (base ?? -1), "visible",
              self.overlay.isVisible, "aligned", self.overlay.frame == frame, "ignores clicks",
              self.overlay.ignoresMouseEvents)
            fflush(stdout)
          }
        }
      }
      if layout == .home && effect.clearMenu.isNull {
        crew.show(wave == nil ? effect.hover : nil)
      } else {
        crew.hide()
      }
      let idleFPS: Double = ProcessInfo.processInfo.isLowPowerModeEnabled ? 10 : 15
      rate(effect.events.isEmpty ? (effect.settling ? 1 / 30 : 1 / idleFPS) : 1 / 36)
    } else {
      if overlay.isVisible {
        overlay.orderOut(nil)
        if diagnostic {
          print("Overlay dismissed")
          fflush(stdout)
        }
      }
      rate(1 / 24)
    }
    update(ready)
  }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let helper = Helper()
if CommandLine.arguments.contains("--ground") {
  try Grain.writeBase()
} else if CommandLine.arguments.contains("--check") {
  if let pid = NSRunningApplication.runningApplications(withBundleIdentifier: devinID).first?
    .processIdentifier,
    let x = surface(pid)
  {
    print("Home detection", x.home as Any, "frame", x.frame.size)
  }
  for (w, h, pts) in [
    (1920, 960, [(874, 257), (985, 246), (1133, 235), (1289, 245), (1397, 256), (1154, 121)]),
    (1692, 840, [(791, 225), (887, 214), (1018, 206), (1156, 215), (1251, 225), (1035, 107)]),
  ] {
    let layout = Placement(w: CGFloat(w), h: CGFloat(h), rail: 353)
    precondition(
      !layout.leavesHome(CGPoint(x: 64, y: 20)) && !layout.leavesHome(CGPoint(x: 575, y: 18)))
    precondition(
      layout.homeLink(CGPoint(x: 25, y: 60)) && layout.leavesHome(CGPoint(x: 26, y: 102)))
    let session = CGPoint(x: 133, y: 263)
    let bot = CGPoint(x: layout.cx - 200, y: layout.h / 2 + 180)
    for p in [session, bot, CGPoint(x: layout.cx + 305, y: layout.h / 2 + 30)] {
      precondition(layout.leavesHome(p) && !layout.leavesHome(p, navigationCursor: false))
    }
    for p in [
      CGPoint(x: 133, y: 135), CGPoint(x: 350, y: 220),
      CGPoint(x: layout.cx, y: layout.h / 2 + 133),
      CGPoint(x: layout.cx + 277, y: layout.h / 2 + 30), layout.pixel(1050, 143),
    ] {
      precondition(!layout.leavesHome(p))
    }
    let frame = CGRect(x: 100, y: 80, width: w, height: h)
    let test = helper.crew
    test.place(layout, frame)
    var tapped = [Int]()
    test.view.onPress = { tapped.append($0) }
    for (id, p) in pts.enumerated() {
      let point = CGPoint(x: p.0, y: p.1)
      precondition(layout.hit(point) == id)
      let local = CGPoint(x: point.x - test.view.offset.x, y: point.y - test.view.offset.y)
      let parent = test.view.convert(local, to: test.view.superview)
      precondition(test.view.hitTest(parent) === test.view.targets[id])
      precondition(test.view.targets[id].accessibilityPerformPress())
    }
    precondition(tapped == Array(0...5))
    print("AppKit hit regions and button callbacks", w, h, tapped)
  }
  let fx = Effects(frame: NSRect(x: 0, y: 0, width: 1692, height: 840))
  fx.reduced = false
  for (j, p) in [
    CGPoint(x: 791, y: 225), CGPoint(x: 887, y: 214), CGPoint(x: 1018, y: 206),
    CGPoint(x: 1156, y: 215), CGPoint(x: 1251, y: 225), CGPoint(x: 1035, y: 107),
  ].enumerated() {
    precondition(fx.step(p, true, 1) == j)
  }
  precondition(fx.step(CGPoint(x: 1023, y: 431), true, 1.02) == nil)
  _ = fx.step(CGPoint(x: 524, y: 640), false, 1.37)
  precondition(fx.tilt != .zero && fx.lastFrame && fx.events.count == 6)
  precondition(fx.place.openSpace(CGPoint(x: 1520, y: 520)))
  precondition(!fx.place.openSpace(CGPoint(x: 130, y: 213)))
  precondition(!fx.place.openSpace(CGPoint(x: 1220, y: 650)))
  func snapshot(_ fx: Effects, _ name: String) throws {
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 1692, pixelsHigh: 840, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let gc = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = gc
    gc.cgContext.translateBy(x: 0, y: 840)
    gc.cgContext.scaleBy(x: 1, y: -1)
    fx.draw(fx.bounds)
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "build/\(name).png"))
  }
  try snapshot(fx, "reactions")
  let sky = Effects(frame: fx.frame)
  sky.reduced = false
  let z = sky.place
  precondition(z.clearDistance(z.pixel(989, 429)) < 0)
  precondition(z.clearDistance(z.pixel(761, 157)) > 0)
  var when = 1.0
  for (i, p) in [
    CGPoint(x: 400, y: 440), CGPoint(x: 1620, y: 440), CGPoint(x: 938, y: 72),
    CGPoint(x: 938, y: 805),
  ].enumerated() {
    for _ in 0..<80 {
      when += 1.0 / 30
      _ = sky.step(p, false, when)
    }
    precondition(!sky.settling && sky.events.isEmpty)
    let stable = sky.tilt
    _ = sky.step(p, true, when + 0.01)
    precondition(stable == sky.tilt && sky.events.isEmpty)
    try snapshot(sky, "field-\(i)")
  }
  _ = fx.step(CGPoint(x: 524, y: 640), false, 3.1)
  precondition(fx.events.isEmpty)
  fx.reduced = true
  _ = fx.step(CGPoint(x: 521, y: 632), false, 4.0)
  precondition(fx.tilt == .zero)
  precondition(fx.step(CGPoint(x: 1035, y: 107), true, 4.2) == 5 && fx.tilt == .zero)
  precondition(fx.step(CGPoint(x: 1035, y: 107), false, 6.1) == nil && fx.events.isEmpty)
  precondition(fx.hover == 5)
  _ = fx.step(CGPoint(x: 528, y: 480), false, 6.3)
  try snapshot(fx, "still-a")
  _ = fx.step(CGPoint(x: 1580, y: 240), false, 9.1)
  try snapshot(fx, "still-b")
  sky.reset()
  _ = sky.step(CGPoint(x: 1019.5, y: 437), false, 1.0)
  try snapshot(sky, "drift-a")
  _ = sky.step(CGPoint(x: 1019.5, y: 437), false, 2.0)
  try snapshot(sky, "drift-b")
  sky.tilt = CGPoint(x: 0.9, y: 0)
  try snapshot(sky, "steered")
  print("Ambient flow, steering, six pets, blank click exclusion and reduced motion rendered")
} else {
  app.delegate = helper
  app.run()
}
