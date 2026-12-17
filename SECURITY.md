# Security and privacy

Report vulnerabilities using [private security advisories](https://github.com/Prantikc22/OpenDive/security/advisories/new). Remove keys, personal information and real screenshots from reports.

OpenDive reads the list of visible windows locally for selection. AI requests send an image of the chosen window, the task and completed actions to OpenRouter and the model provider. Treat all visible information as shared. No image redaction is guaranteed. The on-device speech recognizer transcribes voice to editable task text. The application uses Keychain for the OpenRouter credential.

The model proposes one structured action. Auto runs recognized routine actions without prompting. It checks model risk, control labels, roles and app context. Sensitive or uncertain steps require one-time review. Guide posts no input. A foreground check, geometry comparison and sampled image comparison help detect changes. These checks can miss focus changes, moving content, or overlays. App-specific event handling may differ. Supervise each run and do not use the app with sensitive content, payments, privileged tools or irreversible tasks.

Press Stop / Reset to cancel further processing. Requests already transmitted or inputs already dispatched cannot be reversed. Remove the key in Settings and revoke access in OpenRouter if a credential has been exposed.
