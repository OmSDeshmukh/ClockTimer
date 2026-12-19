#!/bin/zsh
# Builds Clock Timer (app + side-panel widget) with Xcode, for Apple Silicon and Intel.
#
#   ./build.sh                  build into ./build/dd
#   ./build.sh install          build, copy to /Applications, register the widget
#   ./build.sh dmg              build, then make dist/ClockTimer.dmg to share
#
# Signing: set TEAM to your Apple ID team (Xcode → Settings → Accounts) to sign with it.
# Without TEAM it is signed to run locally, which is enough on your own Mac.
#   TEAM=ABCDE12345 ./build.sh install
set -euo pipefail
cd "$(dirname "$0")"

SIGN=(CODE_SIGN_IDENTITY="-")
if [[ -n "${TEAM:-}" ]]; then
  SIGN=(-allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_IDENTITY="Apple Development")
fi

xcodebuild -project ClockTimer.xcodeproj -scheme ClockTimer -configuration Release \
  -derivedDataPath build/dd ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  "${SIGN[@]}" build | grep -E "error:|\*\* BUILD"

APP=build/dd/Build/Products/Release/ClockTimer.app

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
