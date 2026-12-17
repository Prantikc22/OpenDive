# Contributing

Run `make test` and `make app` on an Apple silicon Mac with Xcode Command Line Tools. Planner tests run offline. Use fabricated text and images for test fixtures.

For changes to capture or input, try a disposable TextEdit document first. Verify that Guide sends no input, approval executes only the displayed action, changing the frontmost window cancels dispatch, and Stop cancels a pending request. Document the macOS version and any steps you could not test.

The static website lives in `docs/`. Preview it with any local file server. Check the mode buttons, sample demo, FAQ and download link on a narrow screen as well as desktop.

Maintainers with a Developer ID certificate and a Keychain notary profile can set `SIGN_ID` and `NOTARY_PROFILE` locally and run `make release`. Never commit credentials or certificates.
