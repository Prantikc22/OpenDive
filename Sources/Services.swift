import AVFoundation
import Foundation
import Security
import Speech

enum Vault {
  static let query: [String: Any] = [
    kSecClass as String: kSecClassGenericPassword,
    kSecAttrService as String: "com.prantikc22.opendive",
    kSecAttrAccount as String: "OpenRouter",
  ]
  static func read() -> String {
    var item: CFTypeRef?
    var search = query
    search[kSecReturnData as String] = true
    guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess,
      let data = item as? Data
    else { return "" }
    return String(decoding: data, as: UTF8.self)
  }
  static func save(_ value: String) throws {
    let bytes = [kSecValueData as String: Data(value.utf8)]
    var status = SecItemUpdate(query as CFDictionary, bytes as CFDictionary)
    if status == errSecItemNotFound {
      status = SecItemAdd(query.merging(bytes) { _, new in new } as CFDictionary, nil)
    }
    guard status == errSecSuccess else { throw Problem("Could not save to Keychain.") }
  }
  static func forget() throws {
    let status = SecItemDelete(query as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw Problem("Could not remove the Keychain item.")
    }
  }
}

@MainActor final class Voice {
  private let audio = AVAudioEngine()
  private var recognition: SFSpeechRecognitionTask?
  private var token = UUID()
  func stop() {
    token = UUID()
    if audio.isRunning {
      audio.stop()
      audio.inputNode.removeTap(onBus: 0)
    }
    recognition?.cancel()
    recognition = nil
  }
  func start(update: @escaping (String, Bool) -> Void) async throws {
    stop()
    let current = token
    let permission = await withCheckedContinuation { continuation in
      SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
    }
    guard permission == .authorized, await AVCaptureDevice.requestAccess(for: .audio) else {
      throw Problem(
        "Allow Speech Recognition and Microphone in System Settings, or type a request.")
    }
    guard current == token else { return }
    guard let recognizer = SFSpeechRecognizer(), recognizer.isAvailable,
      recognizer.supportsOnDeviceRecognition
    else {
      throw Problem(
        "On-device recognition is unavailable for this language. Type your request instead.")
    }
    let request = SFSpeechAudioBufferRecognitionRequest()
    request.requiresOnDeviceRecognition = true
    request.shouldReportPartialResults = true
    let node = audio.inputNode
    let format = node.outputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0 else {
      throw Problem("No microphone found.")
    }
    node.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
      request.append(buffer)
    }
    do { try audio.start() } catch {
      node.removeTap(onBus: 0)
      throw error
    }
    recognition = recognizer.recognitionTask(with: request) { [weak self] result, error in
      let value = result?.bestTranscription.formattedString ?? ""
      let finished = result?.isFinal == true || error != nil
      Task { @MainActor in
        guard let self, self.token == current else { return }
        update(value, finished)
        if finished { self.stop() }
      }
    }
    Task {
      try? await Task.sleep(for: .seconds(45))
      if token == current {
        stop()
        update("", true)
      }
    }
  }
}
