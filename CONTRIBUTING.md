# Contributing

Run `make test` and `make app` on an Apple silicon Mac with Xcode Command Line Tools. Planner tests run offline. Use fabricated text and images for test fixtures.

For changes to capture or input, try a disposable TextEdit document first. Verify that Guide sends no input, Auto runs routine controls and pauses before sensitive actions, changing the frontmost window cancels dispatch, and Stop cancels a pending request. Document the macOS version and any steps you could not test.

The static website lives in `docs/`. Preview it with any local file server. Check the mode buttons, sample demo, FAQ and download link on a narrow screen as well as desktop.

Maintainers with a Developer ID certificate and a Keychain notary profile can set `SIGN_ID` and `NOTARY_PROFILE` locally and run `make release`. Never commit credentials or certificates.

## Optional live model check

Compile the synthetic fixture with `swiftc -parse-as-library Sources/Plan.swift Sources/Review.swift Tests/Live.swift -o .build/live` after running `make test`. Supply a limited OpenRouter key over standard input from a secret manager. Model calls can incur charges. Pass the model ID as the first argument and optionally `--payment` as the second to check Pay. The fixture never injects events or captures the desktop.
