<div align="center">

<a href="https://prantikc22.github.io/OpenDive/"><img src="docs/preview.jpg" alt="OpenDive on macOS. A sample email reply pauses for review." width="100%"></a>

# OpenDive

**An open-source Mac agent that clicks, types, and scrolls from a voice or text request.**

[Download for Apple silicon](https://github.com/Prantikc22/OpenDive/releases/latest/download/OpenDive.dmg) · [Interactive demo](https://prantikc22.github.io/OpenDive/#demo) · [Setup](#start-in-dry-run) · [Contribute](CONTRIBUTING.md)

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-102349?logo=apple)
![Swift](https://img.shields.io/badge/Swift-native-285de8?logo=swift&logoColor=white)
[![License](https://img.shields.io/badge/license-MIT-078566)](LICENSE)
[![OpenRouter](https://img.shields.io/badge/OpenRouter-your%20key-6242c9)](https://openrouter.ai/keys)

</div>

OpenDive lives in your menu bar. Give it a task, watch the blue drop point to the next action, and review sensitive steps before they happen. Use your own **OpenRouter API key** and choose a vision model. The app is free. Your model provider may charge for usage.

## Try a task

| Ask OpenDive | Mode | What to expect |
| --- | --- | --- |
| “Show me where to turn on Focus.” | Guide | On-screen instructions while you do the clicking |
| “Scroll down a page.” | Dry-run | A preview without sending input |
| “Draft a reply confirming Thursday at two.” | Background | Input inside a supported app while your pointer stays put |
| “Open Calendar and switch to week view.” | Drive | Direct mouse and keyboard control after consent |

## Start in Dry-run

1. On an **Apple silicon Mac running macOS 14 or later**, download [OpenDive.dmg and SHA256SUMS](https://github.com/Prantikc22/OpenDive/releases/latest). Compare the release checksum with the output of `shasum -a 256 ~/Downloads/OpenDive.dmg`.
2. Drag OpenDive to Applications. This first release is Developer ID signed and **not notarized**. Gatekeeper may block it. If you trust the verified build, look in System Settings → Privacy & Security after the first launch attempt. You can also build from source below.
3. In the Agent step, select **OpenRouter** under **OpenRouter & other providers**. [Create a key](https://openrouter.ai/keys), paste it into the app, then check and save it to your login Keychain. Start with `anthropic/claude-haiku-5.5` or choose another vision-capable model. To try it offline, select Demo instead.
4. Review which providers receive your data. Grant only the requested permissions you need. Try “scroll down” in Dry-run before switching to a mode that can act.
5. For voice, install and select a local speech model in Settings → Voice. Hold **Control + Space** to talk, or use the shortcut shown in the menu bar if your keyboard layout differs. Typing works without a microphone.

## Safety

**Press Escape twice within one second to stop.** Keep confirmation prompts on and supervise the run. Models can misread labels, miss a warning, or choose the wrong control.

- The default capture can include the whole display. Use Private mode to limit capture to one app and close sensitive windows first.
- OpenRouter and the selected model provider receive prompts, app context and screen images. Speech and decision providers may receive additional data depending on configuration.
- Local history and logs may contain sensitive task text. Never post keys, private screenshots, or raw logs in issues.

Read the [security notes](SECURITY.md) and [report vulnerabilities privately](https://github.com/Prantikc22/OpenDive/security/advisories/new).

## Build on macOS

Install Xcode Command Line Tools and Python 3.11 or later. From Terminal, run

```sh
git clone https://github.com/Prantikc22/OpenDive.git
cd OpenDive
make app-adhoc
open app/build/OpenDive.app
```

| Command | Purpose |
| --- | --- |
| `make demo` | Run a scripted terminal task with no model key |
| `make test` | Run the Python and Swift suites |
| `make dmg` | Bundle a pinned Python runtime on Apple silicon |
| `make dmg-check` | Mount the image and run the disclosure and offline task checks |

## Under the hood

The [Swift app](app/Sources) handles capture, the menu bar, and input. The [Python runtime](src/opendive) plans steps over an authenticated local connection. The [safety checks](src/opendive/safety) evaluate commands before execution. Simple commands can take the local path without waiting for a model. For visual tasks, network latency, screen complexity and model choice all affect speed and accuracy.

The [inherited benchmark report](BENCHMARKS.md) describes Freefall fixture runs with a separate decision model. Those results do not measure this release or predict accuracy on your desktop.

## Built in the open

If OpenDive helps you, star the repository or [share a reproducible issue](https://github.com/Prantikc22/OpenDive/issues). Contributions to accessibility, model compatibility and safe task execution are especially welcome. See the [contributor guide](CONTRIBUTING.md).

OpenDive is an independent fork of [Freefall](https://github.com/walidboulanouar/freefall/tree/8fc22dd0255aebf05d1aa777dd2920ebdcdd472a). Thanks to the Freefall contributors for the original app, runtime, tests and benchmarks. Distributed under the [MIT license](LICENSE).
