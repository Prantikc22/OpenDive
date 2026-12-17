import Foundation

struct Control: Equatable {
  var role: String
  var label: String
  var subrole = ""
  var protectedApp = false
  var hasSelection = false
}

enum Review {
  static let fields = ["AXTextArea", "AXTextField", "AXComboBox", "AXSearchField"]
  static func reason(_ action: Proposal, control: Control) -> String? {
    if control.protectedApp { return "This app can run commands or change system settings." }
    if action.action == .scroll { return nil }
    if action.action == .key && action.text == "tab" { return nil }
    if action.action == .key { return "This key may submit or dismiss a dialog." }
    guard action.risk == "routine" else {
      return "This step may have consequences. Check the window before continuing."
    }
    let label = control.label.folding(
      options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive],
      locale: Locale(identifier: "en_US_POSIX")
    ).lowercased()
    let danger = [
      "send", "submit", "post", "publish", "share", "invite", "delete", "trash", "erase", "remove",
      "discard", "pay", "charge", "checkout", "buy", "purchase", "order", "subscribe", "transfer",
      "donate", "book", "confirm", "accept", "allow", "authorize", "grant", "install", "upload",
      "download", "save", "replace", "overwrite", "password", "credit card", "card number",
      "secret", "sign in", "login", "log in", "sign out", "close", "quit", "unsubscribe",
      "permanent", "approve", "merge", "deploy", "execute", "run script", "enviar", "eliminar",
      "pagar", "supprimer", "envoyer", "senden", "löschen", "发送", "删除", "支付",
    ]
    if danger.contains(where: label.contains) { return "Check this control before continuing." }
    if action.action == .type {
      if control.hasSelection { return "Typing could replace selected text." }
      guard fields.contains(control.role) else { return "Unrecognized text field." }
      let content = (action.text ?? "").lowercased().trimmingCharacters(in: .whitespaces)
      if ["javascript:", "data:", "file:", "sudo ", "/", "ssh ", "curl "].contains(
        where: content.hasPrefix)
      {
        return "Check this input before typing."
      }
      return nil
    }
    if fields.contains(control.role)
      || ["AXRow", "AXTab", "AXOutlineRow", "AXDisclosureTriangle"].contains(control.role)
    {
      return nil
    }
    let words = label.split(whereSeparator: { !$0.isLetter }).map(String.init)
    let navigation = [
      "search", "find", "reply", "compose", "inbox", "back", "forward", "next", "previous", "view",
      "show", "expand", "filter", "sort", "menu", "more", "open", "edit", "calendar", "home",
      "details", "folder", "drafts", "new", "select", "settings", "format", "zoom", "help",
      "backward", "preview", "options",
    ]
    if [
      "AXButton", "AXLink", "AXMenuItem", "AXStaticText", "AXPopUpButton", "AXGroup",
      "AXRadioButton",
    ].contains(control.role),
      let first = words.first, navigation.contains(first)
    {
      return nil
    }
    return "The control could not be classified as routine."
  }
}
