import SwiftUI

@MainActor final class Session: ObservableObject {
  @Published var targets: [Target] = []
  @Published var selected: CGWindowID = 0
  @Published var input = ""
  @Published var model = UserDefaults.standard.string(forKey: "planner") ?? Router.defaultModel
  @Published var connected = !Vault.read().isEmpty
  @Published var busy = false
  @Published var speaking = false
  @Published var status = "Pick a window and enter a task."
  @Published var image: CGImage?
  @Published var step: Proposal?
  @Published var history: [String] = []
  @Published var local = false
  @Published var guide = false
  private var pending: Control?
  private var lastStep = ""
  private var worker: Task<Void, Never>?
  private let voice = Voice()
  private let network = URLSession(configuration: .ephemeral)
  private var original: Target?
  private var current: Target? { targets.first { $0.id == selected } }
  var locked: Bool { busy || step != nil || speaking }
  func stop(_ message: String = "Stopped.") {
    worker?.cancel()
    voice.stop()
    speaking = false
    busy = false
    image = nil
    step = nil
    original = nil
    pending = nil
    status = message
  }
  func microphone() {
    if speaking {
      voice.stop()
      speaking = false
      status = "Check the transcript before continuing."
      return
    }
    speaking = true
    status = "Listening on this Mac…"
    worker = Task {
      do {
        try await voice.start { value, finished in
          if !value.isEmpty { self.input = value }
          if finished {
            self.speaking = false
            self.status = "Check your request."
          }
        }
      } catch { if !Task.isCancelled { stop(error.localizedDescription) } }
    }
  }
  func perform(_ job: @escaping @MainActor () async throws -> Void) {
    worker?.cancel()
    busy = true
    worker = Task {
      do {
        try await job()
        if !Task.isCancelled { busy = false }
      } catch {
        if !Task.isCancelled { stop(error.localizedDescription) }
      }
    }
  }
  func connect(_ raw: String) {
    let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !value.isEmpty, !value.contains(where: { $0.isWhitespace }) else {
      status = "Paste your OpenRouter key."
      return
    }
    status = "Checking with OpenRouter…"
    perform {
      var test = URLRequest(
        url: URL(string: "https://openrouter.ai/api/v1/key")!, timeoutInterval: 12)
      test.setValue("Bearer " + value, forHTTPHeaderField: "Authorization")
      let (_, reply) = try await self.network.data(for: test)
      try Task.checkCancellation()
      guard (reply as? HTTPURLResponse)?.statusCode == 200 else {
        throw Problem("OpenRouter did not accept this key.")
      }
      try Vault.save(value)
      self.connected = true
      self.status = "Key saved in Keychain."
    }
  }
  func refresh() {
    status = "Reading window list…"
    perform {
      guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
        throw Problem("Allow Screen Recording in System Settings, then reopen OpenDive.")
      }
      let list = try await Target.list()
      try Task.checkCancellation()
      self.targets = list
      if self.current == nil { self.selected = list.first?.id ?? 0 }
      self.status =
        list.isEmpty
        ? "No visible windows. Open an app first." : "Check the selected window before continuing."
    }
  }
  func start() {
    guard let target = current else {
      status = "Refresh and select a window first."
      return
    }
    history = []
    lastStep = ""
    pending = nil
    original = target
    local = Proposal.instant(input) != nil
    UserDefaults.standard.set(model, forKey: "planner")
    perform { try await self.plan(target) }
  }
  private func plan(_ target: Target) async throws {
    try Task.checkCancellation()
    status = "Capturing selected window…"
    guard
      let fresh = try await Target.list().first(where: {
        $0.id == target.id && $0.pid == target.pid
      }),
      fresh.frame == target.frame
    else { throw Problem("Window changed. Refresh the list and try again.") }
    let screenshot = try await fresh.capture()
    try Task.checkCancellation()
    image = screenshot
    let result: Proposal
    if let instant = Proposal.instant(input) {
      result = instant
    } else {
      status = "Waiting for your model…"
      guard let jpeg = screenshot.jpeg else {
        throw Problem("Could not encode the selected window.")
      }
      let req = try Router.request(
        key: Vault.read(), model: model.trimmingCharacters(in: .whitespacesAndNewlines),
        task: input, jpeg: jpeg, past: history)
      let (data, response) = try await network.data(for: req)
      try Task.checkCancellation()
      result = try Router.response(data, status: (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
    status = result.note
    if guide || result.action == .done || result.action == .explain {
      step = result
      return
    }
    let signature =
      "\(result.action.rawValue) \(result.x ?? 0) \(result.y ?? 0) \(result.text ?? "")"
    if signature == lastStep && result.action != .scroll
      && !(result.action == .key && result.text == "tab")
    {
      throw Problem("The same step was proposed twice. Check the window before retrying.")
    }
    lastStep = signature
    let control = try target.inspect(result)
    if let reason = Review.reason(result, control: control) {
      pending = control
      step = result
      let name = control.label.isEmpty ? control.role : String(control.label.prefix(100))
      status = "Review required · " + name + "\n" + reason + "\n" + result.note
      return
    }
    try await execute(result, on: target, prior: screenshot, expected: control)
  }

  func approve() {
    guard !busy, !guide, let action = step, let target = original, let prior = image,
      let expected = pending
    else { return }
    pending = nil
    step = nil
    perform { try await self.execute(action, on: target, prior: prior, expected: expected) }
  }

  private func execute(_ action: Proposal, on target: Target, prior: CGImage, expected: Control)
    async throws
  {
    try Task.checkCancellation()
    status = "Checking the target…"
    try target.validate()
    let now = try await target.capture()
    try Task.checkCancellation()
    let before = prior.fingerprint(around: action.point)
    let after = now.fingerprint(around: action.point)
    let delta = zip(before, after).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
    guard delta < 6 * before.count, try target.inspect(action) == expected else {
      throw Problem("The target changed. Start again to review the new window.")
    }
    try Task.checkCancellation()
    try target.send(action)
    let detail = action.action == .type ? action.text ?? "" : String(expected.label.prefix(60))
    history.append(action.label + (detail.isEmpty ? "" : " — " + detail))
    image = nil
    if local || history.count >= 16 {
      status =
        local
        ? "Command sent locally." : "Stopped at 16 actions. Check the result before continuing."
      return
    }
    status = "Checking the result…"
    try await Task.sleep(for: .milliseconds(action.action == .type ? 180 : 300))
    try await plan(target)
  }
}
