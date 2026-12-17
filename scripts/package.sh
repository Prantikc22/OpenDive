#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=.build/volume/OpenDive.app
identity="${SIGN_ID:--}"
profile="${NOTARY_PROFILE:-}"
signature=(--force --sign "$identity" --options runtime)
if [[ "$identity" != "-" ]]; then signature+=(--timestamp); fi
if [[ -n "$profile" && "$identity" == "-" ]]; then echo "Set SIGN_ID to a Developer ID Application certificate.";exit 1; fi
rm -rf .build/volume
mkdir -p "$app/Contents/"{MacOS,Resources} dist
swift scripts/icon.swift
iconutil -c icns .build/Ray.iconset -o "$app/Contents/Resources/Ray.icns"
cp Resources/Info.plist "$app/Contents/"
cp docs/ray.png "$app/Contents/Resources/RayMenu.png"
cp LICENSE "$app/Contents/Resources/"
swiftc -swift-version 5 -target arm64-apple-macos14 -O -whole-module-optimization -parse-as-library Sources/*.swift -o "$app/Contents/MacOS/OpenDive"
strip -S "$app/Contents/MacOS/OpenDive"
codesign "${signature[@]}" --entitlements Resources/App.entitlements "$app"
codesign --verify --deep --strict "$app"
"$app/Contents/MacOS/OpenDive" --self-test
ln -s /Applications .build/volume/Applications
notarize() {
  xcrun notarytool submit "$1" --keychain-profile "$profile" --wait --output-format json > .build/submission.json
  cat .build/submission.json
  test "$(plutil -extract status raw .build/submission.json)" = Accepted
  xcrun stapler staple "$2"
  xcrun stapler validate "$2"
}
if [[ -n "$profile" ]]; then
  ditto -c -k --keepParent "$app" .build/app.zip
  notarize .build/app.zip "$app"
fi
hdiutil create -ov -volname OpenDive -srcfolder .build/volume -format UDZO -fs HFS+ .build/OpenDive.dmg
codesign "${signature[@]}" .build/OpenDive.dmg
if [[ -n "$profile" ]]; then
  notarize .build/OpenDive.dmg .build/OpenDive.dmg
  spctl --assess --type open --context context:primary-signature .build/OpenDive.dmg
  spctl --assess --type execute "$app"
fi
hdiutil verify .build/OpenDive.dmg
mkdir -p .build/mounted
hdiutil attach -readonly -nobrowse -mountpoint "$PWD/.build/mounted" .build/OpenDive.dmg
trap 'hdiutil detach "$PWD/.build/mounted"' EXIT
codesign --verify --deep --strict .build/mounted/OpenDive.app
.build/mounted/OpenDive.app/Contents/MacOS/OpenDive --self-test
cp .build/OpenDive.dmg dist/
(cd dist && shasum -a 256 OpenDive.dmg > SHA256SUMS)
