import AppKit
import ApplicationServices
import ScreenCaptureKit

struct Target: Identifiable {
  let window: SCWindow
  let title: String
  var id: CGWindowID { window.windowID }
  var pid: pid_t { window.owningApplication?.processID ?? -1 }
  var frame: CGRect { window.frame }
  static func list() async throws -> [Target] {
    let contents = try await SCShareableContent.excludingDesktopWindows(
      true, onScreenWindowsOnly: true)
    return contents.windows.compactMap { w in
      guard let app = w.owningApplication, app.processID != getpid(), w.windowLayer == 0,
        w.frame.width > 80, w.frame.height > 60, w.isOnScreen
      else { return nil }
      let caption = (w.title ?? "").prefix(72)
      return Target(
        window: w,
        title: app.applicationName + (caption.isEmpty ? " #\(w.windowID)" : " — \(caption)"))
    }
  }

  func capture() async throws -> CGImage {
    let filter = SCContentFilter(desktopIndependentWindow: window)
    let settings = SCStreamConfiguration()
    let ratio = min(CGFloat(filter.pointPixelScale), 1440 / max(frame.width, frame.height))
    settings.width = Int((frame.width * ratio).rounded())
    settings.height = Int((frame.height * ratio).rounded())
    settings.showsCursor = false
    settings.ignoreShadowsSingleWindow = true
    return try await SCScreenshotManager.captureImage(
      contentFilter: filter, configuration: settings)
  }

  // Require the same frontmost window and geometry immediately before dispatch.
  @MainActor func validate() throws {
    let windows =
      CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
      as? [[String: Any]]
    guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid,
      let front = windows?.first(where: {
        $0[kCGWindowOwnerPID as String] as? pid_t == pid
          && $0[kCGWindowLayer as String] as? Int == 0
      }), front[kCGWindowNumber as String] as? CGWindowID == id,
      let bounds = front[kCGWindowBounds as String] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: bounds), rect.equalTo(frame)
    else {
      throw Problem("Bring the selected window to the front and try again. Nothing was sent.")
    }
  }

  @MainActor func send(_ step: Proposal) throws {
    guard AXIsProcessTrusted() else {
      let options =
        [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
      _ = AXIsProcessTrustedWithOptions(options)
      throw Problem("Enable Accessibility for OpenDive in System Settings, then retry.")
    }
    try validate()
    let error = Problem("Could not verify the target. Nothing was sent.")
    let app = AXUIElementCreateApplication(pid)
    if step.action == .type || step.action == .key {
      var element: CFTypeRef?
      guard
        AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &element)
          == .success,
        let element
      else { throw error }
      let focused = element as! AXUIElement
      var subrole: CFTypeRef?
      let result = AXUIElementCopyAttributeValue(focused, kAXSubroleAttribute as CFString, &subrole)
      guard result == .success || result == .attributeUnsupported || result == .noValue,
        subrole as? String != kAXSecureTextFieldSubrole
      else { throw error }
      if step.action == .type {
        var role: CFTypeRef?
        guard
          AXUIElementCopyAttributeValue(focused, kAXRoleAttribute as CFString, &role) == .success,
          ["AXTextField", "AXTextArea", "AXComboBox"].contains(role as? String ?? "")
        else {
          throw Problem("Focus an editable, non-password field first.")
        }
      }
    }
    var events: [CGEvent] = []
    func keyboard(_ code: CGKeyCode, _ text: String? = nil) throws {
      guard let down = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true),
        let up = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: false)
      else { throw error }
      for event in [down, up] {
        event.flags = []
        if let text {
          let units = Array(text.utf16)
          event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
        }
        events.append(event)
      }
    }
    switch step.action {
    case .click, .scroll:
      guard let p = step.point else { throw error }
      let xy = CGPoint(x: frame.minX + p.x * frame.width, y: frame.minY + p.y * frame.height)
      var hit: AXUIElement?
      var hitPID: pid_t = 0
      guard
        AXUIElementCopyElementAtPosition(
          AXUIElementCreateSystemWide(), Float(xy.x), Float(xy.y), &hit) == .success,
        let hit, AXUIElementGetPid(hit, &hitPID) == .success, hitPID == pid
      else { throw error }
      if step.action == .click {
        for kind in [CGEventType.leftMouseDown, .leftMouseUp] {
          guard
            let event = CGEvent(
              mouseEventSource: nil, mouseType: kind, mouseCursorPosition: xy, mouseButton: .left)
          else { throw error }
          event.flags = []
          events.append(event)
        }
      } else {
        guard
          let event = CGEvent(
            scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1,
            wheel1: step.text == "up" ? 420 : -420, wheel2: 0, wheel3: 0)
        else { throw error }
        event.location = xy
        event.flags = []
        events.append(event)
      }
    case .key:
      guard let code = ["return": 36, "tab": 48, "escape": 53][step.text ?? ""] else { throw error }
      try keyboard(CGKeyCode(code))
    case .type:
      guard let text = step.text else { throw error }
      for char in text {
        guard String(char).utf16.count <= 20 else { throw error }
        try keyboard(0, String(char))
      }
    default: throw error
    }
    try validate()
    for e in events { e.postToPid(pid) }
  }
}

extension CGImage {
  var jpeg: Data? {
    NSBitmapImageRep(cgImage: self).representation(
      using: .jpeg, properties: [.compressionFactor: 0.82])
  }
  func fingerprint(around p: CGPoint?) -> [UInt8] {
    let source: CGImage
    if let p {
      let region = CGRect(
        x: p.x * CGFloat(width) - 50, y: p.y * CGFloat(height) - 35, width: 100, height: 70)
      source = cropping(to: region) ?? self
    } else {
      source = self
    }
    var bytes = [UInt8](repeating: 0, count: 40 * 30)
    bytes.withUnsafeMutableBytes { buffer in
      let context = CGContext(
        data: buffer.baseAddress, width: 40, height: 30, bitsPerComponent: 8, bytesPerRow: 40,
        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
      context?.draw(source, in: CGRect(x: 0, y: 0, width: 40, height: 30))
    }
    return bytes
  }
}
