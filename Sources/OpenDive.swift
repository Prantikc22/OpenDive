import AppKit
import SwiftUI

struct Dashboard: View {
  @ObservedObject var session: Session
  @State private var draft = ""
  @State private var settings = false
  private var local: Bool { Proposal.instant(session.input) != nil }
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 10) {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 50, height: 50)
        VStack(alignment: .leading) {
          Text("OpenDive").font(.system(size: 21, weight: .bold))
          Text(session.connected ? "OpenRouter connected" : "Local commands ready").font(.caption)
        }
        Spacer()
        Button {
          settings.toggle()
          draft = ""
        } label: {
          Image(systemName: settings ? "chevron.left" : "gearshape").padding(8)
        }
        .disabled(session.locked).help("OpenRouter settings")
        Button {
          NSApp.terminate(nil)
        } label: {
          Image(systemName: "power").padding(8)
        }.help("Quit")
      }.padding(14).buttonStyle(.plain).foregroundStyle(.white)
        .background(
          LinearGradient(
            colors: [
              Color(red: 0.05, green: 0.10, blue: 0.27), Color(red: 0.11, green: 0.33, blue: 0.78),
            ], startPoint: .leading, endPoint: .trailing))
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          if settings {
            Text("OpenRouter").font(.title2.bold())
            Link("Create an API key ↗", destination: URL(string: "https://openrouter.ai/keys")!)
            SecureField("Paste an OpenRouter key", text: $draft).textFieldStyle(.roundedBorder)
            HStack {
              Button("Check and save") {
                session.connect(draft)
                draft = ""
              }.buttonStyle(.borderedProminent).disabled(draft.isEmpty || session.busy)
              if session.connected {
                Button("Forget key") {
                  do {
                    try Vault.forget()
                    session.connected = false
                    session.status = "Key removed."
                  } catch { session.status = error.localizedDescription }
                }.disabled(session.busy)
              }
            }
            Text("Vision model").font(.headline)
            TextField("Provider/model", text: $session.model).textFieldStyle(.roundedBorder)
            Button("Use recommended model") { session.model = Router.defaultModel }
            Text(
              "Use a model with image input and structured outputs. Keys are stored in macOS Keychain. Your provider may charge for requests."
            ).foregroundStyle(.secondary)
            Button("Back to tasks") {
              settings = false
              draft = ""
            }.disabled(session.busy)
          } else {
            HStack {
              Text("Window").font(.headline)
              Spacer()
              Button(session.targets.isEmpty ? "Choose a window" : "Refresh") { session.refresh() }
            }.disabled(session.locked)
            if !session.targets.isEmpty {
              Picker("Target", selection: $session.selected) {
                ForEach(session.targets) { target in Text(target.title).tag(target.id) }
              }.labelsHidden().disabled(session.locked)
            }
            Picker("Mode", selection: $session.guide) {
              Text("Guide").tag(true)
              Text("Act with approval").tag(false)
            }.pickerStyle(.segmented).labelsHidden().disabled(session.locked)
            HStack {
              TextField("Try “scroll down”", text: $session.input, axis: .vertical).lineLimit(1...4)
                .textFieldStyle(.plain).disabled(session.locked)
              Button {
                session.microphone()
              } label: {
                Image(systemName: session.speaking ? "stop.circle.fill" : "mic.fill").font(.title2)
              }.buttonStyle(.plain).disabled(session.busy || session.step != nil).help(
                "Start or stop on-device dictation")
            }.padding(12).background(.background, in: RoundedRectangle(cornerRadius: 12))
            if let image = session.image {
              Image(decorative: image, scale: 1).resizable().scaledToFit().overlay {
                GeometryReader { box in
                  if let proposal = session.step, let p = proposal.point,
                    [.click, .scroll].contains(proposal.action)
                  {
                    Circle().stroke(Color.cyan, lineWidth: 3).frame(width: 19, height: 19).shadow(
                      radius: 2
                    )
                    .position(x: box.size.width * p.x, y: box.size.height * p.y)
                  }
                }
              }.clipShape(RoundedRectangle(cornerRadius: 8))
            }
            if let proposal = session.step {
              Text(proposal.label).font(.headline)
              if proposal.action == .type {
                Text(verbatim: proposal.text ?? "").font(.body.monospaced()).textSelection(.enabled)
              }
            }
            if !session.locked {
              Text(
                local
                  ? "Local shortcut. No screen images leave this Mac."
                  : "Starting shares the selected window and task with OpenRouter and your model provider. In Act mode, each approved step shares an updated image. Close sensitive content first."
              )
              .font(.callout).foregroundStyle(.secondary)
              if !session.connected && !local {
                Button("Connect OpenRouter") { settings = true }
              }
            }
          }
          Divider()
          HStack(alignment: .top) {
            if session.busy { ProgressView().controlSize(.small) }
            Text(verbatim: session.status).fixedSize(horizontal: false, vertical: true)
              .textSelection(.enabled)
          }
          ForEach(Array(session.history.enumerated()), id: \.offset) { i, entry in
            Text(verbatim: "✓  \(i+1)  \(entry)").font(.caption).foregroundStyle(.secondary)
          }
        }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
      }
      Divider()
      HStack {
        if session.locked {
          Button("Stop / Reset") { session.stop() }.keyboardShortcut(.cancelAction)
          Spacer()
          if let step = session.step, !session.guide, ![.explain, .done].contains(step.action) {
            Button(session.local ? "Approve once" : "Approve & recheck") { session.approve() }
              .buttonStyle(.borderedProminent).disabled(session.busy)
          }
        } else {
          Button("Hide") { NSApp.windows.first(where: { $0 is DeskPanel })?.orderOut(nil) }
          Spacer()
          if !settings {
            Button(local ? "Preview locally" : "Share & preview") { session.start() }
              .buttonStyle(.borderedProminent)
              .disabled(
                session.selected == 0
                  || session.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                  || (!local && !session.connected))
          }
        }
      }.controlSize(.large).padding(14)
    }.frame(width: 408, height: 640).background(.regularMaterial)
  }
}

final class DeskPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }
}

@main @MainActor final class OpenDive: NSObject, NSApplicationDelegate {
  private var menu: NSStatusItem!
  private var panel: DeskPanel!
  private var session: Session!
  private var monitors: [Any] = []
  static func main() {
    if CommandLine.arguments.contains("--self-test") {
      guard Proposal.instant("scroll down")?.text == "down",
        (try? Proposal.parse(Data(#"{"action":"click","x":410,"y":510,"note":"Sample"}"#.utf8)))?
          .action == .click,
        Bundle.main.image(forResource: "Wing") != nil
      else { exit(1) }
      print("OpenDive offline checks passed")
      return
    }
    let app = NSApplication.shared
    let delegate = OpenDive()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) { app.run() }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    session = Session()
    menu = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let symbol = NSImage(size: NSSize(width: 21, height: 19), flipped: true) { _ in
      let path = NSBezierPath()
      path.move(to: NSPoint(x: 1, y: 3))
      for p in [(9, 7), (19, 1), (11, 18), (8, 12)] { path.line(to: NSPoint(x: p.0, y: p.1)) }
      path.close()
      NSColor.black.setFill()
      path.fill()
      return true
    }
    symbol.isTemplate = true
    menu.button?.image = symbol
    menu.button?.toolTip = "OpenDive"
    menu.button?.target = self
    menu.button?.action = #selector(toggle)
    panel = DeskPanel(
      contentRect: NSRect(x: 0, y: 0, width: 408, height: 640),
      styleMask: [.nonactivatingPanel, .titled, .closable, .fullSizeContentView],
      backing: .buffered, defer: false)
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.standardWindowButton(.closeButton)?.isHidden = true
    panel.isReleasedWhenClosed = false
    panel.isMovableByWindowBackground = true
    panel.level = .floating
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    panel.contentView = NSHostingView(rootView: Dashboard(session: session))
    let area = NSScreen.main!.visibleFrame
    panel.setFrameTopLeftPoint(NSPoint(x: area.maxX - 430, y: area.maxY - 12))
    panel.makeKeyAndOrderFront(nil)
    if let monitor = NSEvent.addGlobalMonitorForEvents(
      matching: .keyDown,
      handler: { [weak self] event in
        if event.keyCode == 53 { Task { @MainActor in self?.session.stop() } }
      })
    {
      monitors.append(monitor)
    }
    if let monitor = NSEvent.addLocalMonitorForEvents(
      matching: .keyDown,
      handler: { [weak self] event in
        if event.keyCode == 53 {
          self?.session.stop()
          return nil
        }
        return event
      })
    {
      monitors.append(monitor)
    }
  }
  @objc func toggle() {
    if panel.isVisible { panel.orderOut(nil) } else { panel.makeKeyAndOrderFront(nil) }
  }
}
