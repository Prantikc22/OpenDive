<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
    <img src="docs/logo-light.png" alt="OpenDive" width="335">
  </picture>
</h1>

<p align="center">
  <a href="https://github.com/Prantikc22/OpenDive/actions/workflows/checks.yml"><img src="https://github.com/Prantikc22/OpenDive/actions/workflows/checks.yml/badge.svg" alt="Swift checks"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2362dc" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111931?logo=apple" alt="macOS 14 or later">
  <a href="https://github.com/Prantikc22/OpenDive/releases/latest"><img src="https://img.shields.io/badge/Apple-notarized-008464" alt="Apple notarized"></a>
</p>

<p align="center"><b>Open-source alternative to OpenAI Skydive for Mac. One window. Your call.</b></p>
<p align="center">Speak or type a task. Auto handles routine steps and pauses at sensitive controls.</p>

<p align="center">
  <a href="https://prantikc22.github.io/OpenDive/#demo"><img src="docs/demo.gif" width="720" alt="Illustrated example of drafting a reply and reviewing a proposed click"></a><br>
  <sub>Illustrated workflow with sample mail · <a href="https://prantikc22.github.io/OpenDive/">Explore the interactive demo</a></sub>
</p>

<p align="center">
  <a href="https://github.com/Prantikc22/OpenDive/releases/latest/download/OpenDive.dmg"><img src="https://img.shields.io/badge/Download_OpenDive-for_Mac-1b51cf?style=for-the-badge&logo=apple&logoColor=white" alt="Download OpenDive for Mac"></a>
</p>

OpenDive is a native Swift menu bar app for voice control and AI computer use on macOS. Pick one window, connect your own **OpenRouter** API key, and choose a vision model. The agent can suggest clicks, type text into a focused field, scroll and press a small set of keys. Auto runs routine steps and asks before sensitive or uncertain actions.

[Install](#install) · [Examples](#try-it) · [Models](#models) · [Privacy](#privacy-and-control) · [Build](#build-from-source) · [Contribute](CONTRIBUTING.md)

## Install

**Apple silicon · macOS 14 or later · Developer ID signed and Apple notarized**

1. [Download the DMG](https://github.com/Prantikc22/OpenDive/releases/latest/download/OpenDive.dmg), drag OpenDive into Applications and open it. Look for the blue manta ray in the menu bar.
2. Open the gear menu. Paste [your OpenRouter key](https://openrouter.ai/keys) into the app and select **Check and save**. The app stores it in macOS Keychain.
3. Choose a window. Allow Screen Recording when prompted and reopen the app if macOS asks. Start in **Guide** to preview a step.
4. To send input, switch to **Auto** and grant Accessibility. Keep the target window in front, with the proposed click uncovered. Move the OpenDive panel out of the way if needed.

To check your download, compare the output of this command with [SHA256SUMS](https://github.com/Prantikc22/OpenDive/releases/latest/download/SHA256SUMS).

```sh
shasum -a 256 ~/Downloads/OpenDive.dmg
```

## Try it

| Your request | What happens |
| --- | --- |
| “Scroll down” | Scroll locally without a model key in Auto. |
| “Where do I change the font?” | Guide shows the model’s proposed next step for the selected window. |
| “Draft a reply saying Thursday at two works.” | Auto can open Reply and draft text. Review before sending. |
| “Press Tab” | Send one local keystroke in the selected window. |

**Voice input** uses on-device Apple Speech recognition where supported. Click the microphone, speak, stop and check the transcript. Typing is always available.

**Guide** previews one action without posting input. **Auto** checks the foreground window, compares the target to the latest screenshot and inspects the control with macOS Accessibility. It can navigate, scroll and draft without waiting for every click. It shares a new image after each AI step. A run stops after 16 actions, when you press Stop, or when the model finishes.

### When does Auto ask?

OpenDive checks the model’s risk assessment alongside [local review rules](Sources/Review.swift). Recognized Send, Delete and Pay controls require confirmation, even if the model labels a click routine. Unrecognized buttons, Return, selected text replacement and sensitive app contexts can also prompt. Approval covers a single action. The task can continue afterward.

**Supervise Auto.** A model or a misleading control label can cause mistakes. The checks cannot guarantee every sensitive action will be caught.

## Models

The default is `anthropic/claude-haiku-5.5`. To try a different OpenRouter model, enter its full ID in Settings. It must accept images and JSON schema responses. Availability, response time, price and accuracy depend on the provider. OpenDive has no subscription. Your OpenRouter usage may cost money.

Local commands include `scroll up`, `scroll down`, `press tab`, `press escape` and `press return`. These exact shortcuts run without a model request.

### OpenRouter smoke test

The [live fixture](Tests/Live.swift) draws fake buttons, checks predicted coordinates and verifies the review decision without executing input. In a small run on 17 December 2026, Claude Haiku 5.5 located Reply, Delete, Send and Pay. The local decision allowed Reply and paused on the other three. Model requests took 2.95–3.87 seconds. This is a four-request check on synthetic images. Real desktop performance varies.

## Privacy and control

- **Stop / Reset** cancels the run. Escape works while the panel is focused. An action already sent cannot be recalled.
- AI requests share a snapshot of the selected window, your task and the completed action history with OpenRouter and the model provider. Sensitive information visible in the window may be included.
- Watch the task. A model can pick the wrong control or misinterpret text on screen. Keep credentials, purchases and destructive operations out of your tasks.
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
