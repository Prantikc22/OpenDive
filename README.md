<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.svg">
    <img src="docs/logo-light.svg" alt="OpenDive" width="335">
  </picture>
</h1>

<p align="center">
  <a href="https://github.com/Prantikc22/OpenDive/actions/workflows/checks.yml"><img src="https://github.com/Prantikc22/OpenDive/actions/workflows/checks.yml/badge.svg" alt="Swift checks"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2362dc" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111931?logo=apple" alt="macOS 14 or later">
  <a href="https://github.com/Prantikc22/OpenDive/releases/latest"><img src="https://img.shields.io/badge/Apple-notarized-008464" alt="Apple notarized"></a>
</p>

<p align="center"><b>Open-source alternative to OpenAI Skydive for Mac. One window. Your call.</b></p>
<p align="center">Speak or type a task. See the next click. Approve it when you’re ready.</p>

<p align="center">
  <a href="https://prantikc22.github.io/OpenDive/#demo"><img src="docs/demo.gif" width="720" alt="Illustrated example of drafting a reply and reviewing a proposed click"></a><br>
  <sub>Illustrated workflow with sample mail · <a href="https://prantikc22.github.io/OpenDive/">Explore the interactive demo</a></sub>
</p>

<p align="center">
  <a href="https://github.com/Prantikc22/OpenDive/releases/latest/download/OpenDive.dmg"><img src="https://img.shields.io/badge/Download_OpenDive-for_Mac-1b51cf?style=for-the-badge&logo=apple&logoColor=white" alt="Download OpenDive for Mac"></a>
</p>

OpenDive is a native Swift menu bar app for voice control and AI computer use on macOS. Pick one window, connect your own **OpenRouter** API key, and choose a vision model. The agent can suggest clicks, type text into a focused field, scroll and press a small set of keys. Every input needs your approval.

[Install](#install) · [Examples](#try-it) · [Models](#models) · [Privacy](#privacy-and-control) · [Build](#build-from-source) · [Contribute](CONTRIBUTING.md)

## Install

**Apple silicon · macOS 14 or later · Developer ID signed and Apple notarized**

1. [Download the DMG](https://github.com/Prantikc22/OpenDive/releases/latest/download/OpenDive.dmg), drag OpenDive into Applications and open it. Look for the folded wing in the menu bar.
2. Open the gear menu. Paste [your OpenRouter key](https://openrouter.ai/keys) into the app and select **Check and save**. The app stores it in macOS Keychain.
3. Choose a window. Allow Screen Recording when prompted and reopen the app if macOS asks. Start in **Guide** to preview a step.
4. To send input, switch to **Act with approval** and grant Accessibility. Keep the target window in front, with the proposed click uncovered. Move the OpenDive panel out of the way if needed.

To check your download, compare the output of this command with [SHA256SUMS](https://github.com/Prantikc22/OpenDive/releases/latest/download/SHA256SUMS).

```sh
shasum -a 256 ~/Downloads/OpenDive.dmg
```

## Try it

| Your request | What happens |
| --- | --- |
| “Scroll down” | Preview a local shortcut without a model key. |
| “Where do I change the font?” | Guide shows the model’s proposed next step for the selected window. |
| “Draft a reply saying Thursday at two works.” | Review the proposed click and text separately. Stop before sending. |
| “Press Tab” | Approve one local keystroke in the selected window. |

**Voice input** uses on-device Apple Speech recognition where supported. Click the microphone, speak, stop and check the transcript. Typing is always available.

**Guide** previews one action without posting input. **Act with approval** checks the target window before dispatch, then shares a fresh image to plan the next step. Runs stop after ten approvals or when you stop them.

## Models

The default is `anthropic/claude-haiku-5.5`. To try a different OpenRouter model, enter its full ID in Settings. It must accept images and JSON schema responses. Availability, response time, price and accuracy depend on the provider. OpenDive has no subscription. Your OpenRouter usage may cost money.

Local commands include `scroll up`, `scroll down`, `press tab`, `press escape` and `press return`. These exact shortcuts run without a model request.

## Privacy and control

- **Stop / Reset** cancels the run. Escape works while the panel is focused. An action already sent cannot be recalled.
- AI requests share a snapshot of the selected window, your task and the approved action history with OpenRouter and the model provider. Sensitive information visible in the window may be included.
- Check every suggestion. A model can pick the wrong control or misinterpret text on screen. Keep credentials, purchases and destructive operations out of your tasks.
- No unattended mode or shell tools. See the [security guide](SECURITY.md) for limitations.

## Build from source

On an Apple silicon Mac with Xcode Command Line Tools, run

```sh
git clone https://github.com/Prantikc22/OpenDive.git
cd OpenDive
make test
make app
open dist/OpenDive.dmg
```

Local builds use ad hoc signing by default. The [packaging script](scripts/package.sh) also supports Developer ID signing, Apple notarization, stapling and mounted image checks.

| Component | Implementation |
| --- | --- |
| Menu bar and review panel | [AppKit and SwiftUI](Sources/OpenDive.swift) |
| Window capture and input | [ScreenCaptureKit and Accessibility](Sources/Desktop.swift) |
| Model requests and action validation | [OpenRouter planner](Sources/Plan.swift) |
| Voice and credentials | [Speech and Keychain](Sources/Services.swift) |
| Approval and cancellation | [Session controller](Sources/Session.swift) |

If OpenDive helps you, star the project or [share an issue](https://github.com/Prantikc22/OpenDive/issues). Bug reports with a reproducible example and the model ID are especially useful.

[MIT license](LICENSE) · Independent project. No affiliation with Apple, OpenAI or OpenRouter.
