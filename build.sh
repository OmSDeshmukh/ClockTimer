#!/bin/zsh
# Builds Clock Timer (app + side-panel widget) for Apple Silicon and Intel.
# Uses Xcode if installed, otherwise the Command Line Tools (xcode-select --install).
#
#   ./build.sh                  build into ./build/dd
#   ./build.sh install          build, copy to /Applications, register the widget
#   ./build.sh dmg              build, then make dist/ClockTimer.dmg to share
#
# Signing: set TEAM to your Apple ID team (Xcode → Settings → Accounts) to sign with it.
# Without TEAM it is ad-hoc signed: no name or email in the app. TEAM needs Xcode.
#   TEAM=ABCDE12345 ./build.sh install
set -euo pipefail
cd "$(dirname "$0")"

APP=build/dd/Build/Products/Release/ClockTimer.app

# Same result as the Xcode build, except that Xcode normally generates the App Intents
# metadata the widget's buttons need. Support/Metadata.appintents is a saved copy of it:
# replace it from an Xcode build whenever Sources/Widget/Intents.swift changes.
build_without_xcode() {
  local sdk=$(xcrun --sdk macosx --show-sdk-path) obj=build/clt appex="$APP/Contents/PlugIns/ClockTimerWidget.appex"
  local arch job; local -a jobs
  rm -rf "$obj" "$APP"
  mkdir -p "$obj" "$APP/Contents/MacOS" "$appex/Contents/MacOS" "$appex/Contents/Resources"
  for arch in arm64 x86_64; do
    local flags=(-O -wmo -swift-version 5 -parse-as-library -sdk "$sdk" -target $arch-apple-macos14.0)
    xcrun swiftc $flags -module-name ClockTimer Sources/Shared/*.swift Sources/App/*.swift -o "$obj/app-$arch" & jobs+=($!)
    xcrun swiftc $flags -module-name ClockTimerWidget -application-extension Sources/Shared/*.swift Sources/Widget/*.swift \
      -Xlinker -e -Xlinker _NSExtensionMain -o "$obj/widget-$arch" & jobs+=($!)
  done
  for job in $jobs; do wait $job; done
  lipo -create "$obj"/app-* -output "$APP/Contents/MacOS/ClockTimer"
  lipo -create "$obj"/widget-* -output "$appex/Contents/MacOS/ClockTimerWidget"
  cp Support/App-Info.plist "$APP/Contents/Info.plist"
  cp Support/Widget-Info.plist "$appex/Contents/Info.plist"
  cp -R Support/Metadata.appintents "$appex/Contents/Resources/"
  codesign --force --sign - --entitlements Support/Widget.entitlements "$appex"
  codesign --force --sign - "$APP"
}

SIGN=(CODE_SIGN_IDENTITY="-")
if [[ -n "${TEAM:-}" ]]; then
  SIGN=(-allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_IDENTITY="Apple Development")
fi

if xcodebuild -version >/dev/null 2>&1; then
  xcodebuild -project ClockTimer.xcodeproj -scheme ClockTimer -configuration Release \
    -derivedDataPath build/dd ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
    "${SIGN[@]}" build | grep -E "error:|\*\* BUILD"
elif [[ -n "${TEAM:-}" ]]; then
  echo "TEAM needs Xcode" >&2; exit 1
else
  build_without_xcode
fi

case "${1:-}" in
  install)
    LSR=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    DEST=/Applications/ClockTimer.app
    pkill -x ClockTimer 2>/dev/null || true
    pkill -f "ClockTimerWidget.appex/Contents/MacOS/ClockTimerWidget" 2>/dev/null || true
    rm -rf "$DEST"
    cp -R "$APP" "$DEST"
    $LSR -f "$DEST"
    pluginkit -a "$DEST/Contents/PlugIns/ClockTimerWidget.appex"
    open "$DEST"
    ;;
  dmg)
    STAGE=build/dmg
    rm -rf "$STAGE" dist/ClockTimer.dmg
    mkdir -p "$STAGE" dist
    cp -R "$APP" "$STAGE/"
    ln -s /Applications "$STAGE/Applications"
    cp Support/README-install.txt "$STAGE/Read me first.txt"
    hdiutil create -volname "Clock Timer" -srcfolder "$STAGE" -ov -format UDZO dist/ClockTimer.dmg >/dev/null
    echo "→ dist/ClockTimer.dmg"
    ;;
esac
echo "✓ done"
