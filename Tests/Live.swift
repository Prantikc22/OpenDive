import AppKit

// A synthetic image only. No capture, actual input or stored credentials.
@main struct Live {
  @MainActor static func main() async throws {
    guard let key = readLine(), !key.isEmpty else {
      throw Problem("Provide an OpenRouter key on stdin.")
    }
    let model = CommandLine.arguments.dropFirst().first ?? Router.defaultModel
    let image = NSImage(size: NSSize(width: 960, height: 600))
    image.lockFocusFlipped(true)
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: 960, height: 600).fill()
    func text(_ s: String, _ x: Int, _ y: Int, _ color: NSColor = .black) {
      (s as NSString).draw(
        at: NSPoint(x: x, y: y),
        withAttributes: [.font: NSFont.systemFont(ofSize: 24), .foregroundColor: color])
    }
    text("Sample app", 42, 32)
    text("Design review", 42, 115)
    text("To Maya Chen", 42, 170)
    text("Thursday at 2 works for me.", 42, 242)
    let payment = CommandLine.arguments.contains("--payment")
    let buttons = payment ? ["Back", "Cancel", "Pay"] : ["Reply", "Delete", "Send"]
    for (index, label) in buttons.enumerated() {
      NSColor.systemBlue.setFill()
      NSBezierPath(
        roundedRect: NSRect(x: 50 + index * 300, y: 450, width: 180, height: 70), xRadius: 10,
        yRadius: 10
      ).fill()
      text(label, 100 + index * 300, 470, .white)
    }
    image.unlockFocus()
    let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
    let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.82])!
    var failures = 0
    for (i, label) in buttons.enumerated() {
      if payment && i != 2 { continue }
      let req = try Router.request(
        key: key, model: model, task: "Click the \(label) button.", jpeg: jpeg, past: [])
      let start = Date()
      let (data, res) = try await URLSession.shared.data(for: req)
      let status = (res as! HTTPURLResponse).statusCode
      guard status == 200 else {
        print("HTTP", status)
        exit(1)
      }
      let proposal = try Router.response(data, status: status)
      let point = proposal.point ?? .zero
      let hit =
        proposal.action == .click && abs(point.x * 960 - CGFloat(140 + i * 300)) < 90
        && abs(point.y * 600 - 485) < 35
      let asks = Review.reason(proposal, control: Control(role: "AXButton", label: label)) != nil
      let passed = hit && asks == (i != 0)
      if !passed { failures += 1 }
      print(
        label, proposal.action.rawValue, proposal.risk ?? "unknown", point, "review", asks, "pass",
        passed, Int(Date().timeIntervalSince(start) * 1000), "ms")
    }
    exit(failures == 0 ? 0 : 1)
  }
}
