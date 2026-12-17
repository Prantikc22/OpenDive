import CoreGraphics
import Foundation

@main struct Checks {
  static func main() throws {
    precondition(Proposal.instant("  Scroll Down ")?.text == "down")
    precondition(Proposal.instant("press tab")?.action == .key)
    precondition(Proposal.instant("scroll down then send") == nil)
    let example = #"{"action":"click","x":360,"y":280,"text":null,"note":"Open search"}"#
    let reply = try JSONSerialization.data(withJSONObject: [
      "choices": [["message": ["content": example]]]
    ])
    let click = try Router.response(reply, status: 200)
    precondition(click.point == CGPoint(x: 0.36, y: 0.28))
    for status in [401, 402, 403, 429, 503] {
      precondition((try? Router.response(reply, status: status)) == nil)
    }
    for invalid in [
      #"{"action":"script","note":"No"}"#,
      #"{"action":"click","x":-1,"y":3,"note":"Test"}"#,
      #"{"action":"scroll","text":"up","note":"Test"}"#,
      #"{"action":"type","text":"hello\n","note":"Test"}"#,
      #"{"action":"key","text":"cmd-q","note":"Test"}"#,
      #"{"action":"click","x":1000,"y":50,"note":"Test"}"#,
      #"{"action":"type","text":"","note":"Test"}"#,
      #"{"action":"done","note":""}"#,
    ] {
      precondition((try? Proposal.parse(Data(invalid.utf8))) == nil, invalid)
    }
    let key = "sample-credential"
    let req = try Router.request(
      key: key, model: Router.defaultModel, task: "Search", jpeg: Data([1, 2]), past: [])
    precondition(req.url?.absoluteString == "https://openrouter.ai/api/v1/chat/completions")
    precondition(req.value(forHTTPHeaderField: "Authorization") == "Bearer " + key)
    let body = String(decoding: req.httpBody!, as: UTF8.self)
    precondition(
      !body.contains(key) && body.contains("json_schema") && body.contains("base64,AQI="))
    let routine = Proposal(action: .click, x: 500, y: 500, note: "Navigate", risk: "routine")
    for label in [
      "Send", "Delete message", "Pay $10", "Open and publish", "Buy now", "Submit", "Transfer",
      "Confirm", "Remove", "Share", "Grant access", "Unknown", "",
    ] {
      precondition(
        Review.reason(routine, control: Control(role: "AXButton", label: label)) != nil, label)
    }
    for label in ["Reply", "Search", "Inbox", "Next", "Compose", "Open details"] {
      precondition(
        Review.reason(routine, control: Control(role: "AXButton", label: label)) == nil, label)
    }
    let field = Control(role: "AXTextArea", label: "Body")
    let draft = Proposal(action: .type, text: "Thursday works", risk: "routine")
    precondition(Review.reason(draft, control: field) == nil)
    precondition(
      Review.reason(draft, control: Control(role: "AXTextArea", label: "Body", hasSelection: true))
        != nil)
    precondition(
      Review.reason(draft, control: Control(role: "AXTextArea", label: "Body", protectedApp: true))
        != nil)
    precondition(Review.reason(Proposal(action: .click, risk: "sensitive"), control: field) != nil)
    precondition(Review.reason(Proposal(action: .click), control: field) != nil)
    precondition(Review.reason(Proposal.instant("press return")!, control: field) != nil)
    precondition(Review.reason(Proposal.instant("scroll up")!, control: field) == nil)
    print("Planner, coordinates, credentials, refusals and local shortcuts passed.")
  }
}
