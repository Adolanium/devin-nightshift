import AppKit

// The effects window always passes through. A separate, non-activating panel
// covers only the illustrated crew and takes clicks only over a silhouette.
final class PetButton: NSButton {
  var pet: () -> Void = {}
  override var acceptsFirstResponder: Bool { false }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func draw(_ dirtyRect: NSRect) {
    // WindowServer passes a completely transparent pixel to the window below.
    NSColor(white: 0, alpha: 0.012).setFill()
    dirtyRect.fill()
  }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
  override func mouseDown(with event: NSEvent) { pet() }
  override func accessibilityPerformPress() -> Bool {
    pet()
    return true
  }
}
final class CrewView: NSView {
  override var isFlipped: Bool { true }
  var targets = [PetButton]()
  var placement: Placement?
  var offset = CGPoint.zero
  override func hitTest(_ point: NSPoint) -> NSView? {
    guard let z = placement else { return nil }
    let local = convert(point, from: superview)
    let p = CGPoint(x: local.x + offset.x, y: local.y + offset.y)
    guard z.openSpace(p), let id = z.hit(p) else { return nil }
    return targets[id]
  }
  var onPress: ((Int) -> Void)?
  override init(frame: NSRect) {
    super.init(frame: frame)
    for (id, name) in [
      "mint bot", "red bot", "blue bot", "yellow bot", "purple bot", "sleeping otter",
    ].enumerated() {
      let button = PetButton(frame: .zero)
      button.title = "Pet " + name
      button.setAccessibilityLabel(button.title)
      button.isBordered = false
      button.pet = { [weak self] in self?.onPress?(id) }
      targets.append(button)
      addSubview(button)
    }
  }
  required init?(coder: NSCoder) { fatalError() }
}
final class CrewPanel {
  let window = Air(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
    defer: false)
  let view = CrewView(frame: .zero)
  init() {
    window.backgroundColor = .clear
    window.isOpaque = false
    window.hasShadow = false
    window.hidesOnDeactivate = false
    window.ignoresMouseEvents = true
    window.isReleasedWhenClosed = false
    window.collectionBehavior = [
      .canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient,
    ]
    window.isMovable = false
    window.animationBehavior = .none
    window.level = .floating
    window.contentView = view
  }
  func place(_ z: Placement, _ frame: CGRect) {
    let rects = crewRects.map { r in
      CGRect(
        origin: z.pixel(r.minX, r.minY),
        size: CGSize(width: r.width * z.scale, height: r.height * z.scale))
    }
    let area = rects.reduce(CGRect.null) { $0.union($1) }.integral
    window.setFrame(
      CGRect(
        x: frame.minX + area.minX, y: frame.maxY - area.maxY, width: area.width, height: area.height
      ), display: false)
    view.placement = z
    view.offset = area.origin
    view.frame = CGRect(origin: .zero, size: area.size)
    for (i, r) in rects.enumerated() {
      view.targets[i].frame = r.offsetBy(dx: -area.minX, dy: -area.minY)
    }
  }
  func show(_ hover: Int?) {
    // Keep every other pixel click-through even when the UI moves.
    if window.ignoresMouseEvents != (hover == nil) { window.ignoresMouseEvents = hover == nil }
    if !window.isVisible { window.orderFrontRegardless() }
  }
  func hide() {
    if window.isVisible { window.orderOut(nil) }
    window.ignoresMouseEvents = true
  }
}
