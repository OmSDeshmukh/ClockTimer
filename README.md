# Clock Timer

A live clock with seconds, plus a countdown timer and stopwatch, as a widget for the macOS side panel (Notification Center).

![Small, medium and large widgets](docs/preview.png)

## Why I made this

I wanted to focus on a single task for a set time, say 25 minutes, and be able to see the time left whenever I glance at the widget. Pick one task, tap **25m**, and work until the banner appears.

## Features

- Start, pause and reset directly in the widget; the app does not open.
- Small, medium and large sizes, in light and dark mode.
- Silent banner when a countdown ends.
- Small companion app for custom countdowns (1 to 600 minutes).
- No network code and no third-party dependencies.

Requires macOS 14 or later. Builds for Apple Silicon and Intel.

## Install

### From a DMG

Download `ClockTimer.dmg` from the [latest release](https://github.com/OmSDeshmukh/ClockTimer/releases/latest) and follow [Support/README-install.txt](Support/README-install.txt), which is also in the DMG as "Read me first". The app is not notarized by Apple, so macOS blocks the first launch until you approve it.

### From source

Needs Xcode or the free Command Line Tools (`xcode-select --install`).

```bash
./build.sh install
```

This builds the app, **replaces** `/Applications/ClockTimer.app`, registers the widget and opens the app. It is ad-hoc signed, so it contains no name or email. To sign with your Apple ID instead (needs Xcode, and puts that email in the app):

```bash
TEAM=<your team ID> ./build.sh install
```

### Add the widget

1. Open Clock Timer once and allow notifications.
2. Click the date and time in the menu bar, then **Edit Widgets**.
3. Search for "Clock Timer" and drag a size into the panel.

## Use

| Action | How |
| --- | --- |
| Start a countdown | Tap a preset, such as 5m or 25m |
| Start the stopwatch | Tap the stopwatch icon (medium and large) |
| Pause or resume | Orange round button |
| Reset | ✕ button |
| Set a custom time | Click elsewhere on the widget to open the app |

Only one timer runs at a time. Starting another replaces it.

## Develop

| Command | Result |
| --- | --- |
| `./build.sh` | Release build in `build/dd` |
| `./build.sh install` | Build and install on this Mac |
| `./build.sh dmg` | Build `dist/ClockTimer.dmg` |
| `Preview/render.sh` | Render 30 widget previews to `Preview/out/current` (Apple Silicon; works with only the Command Line Tools) |

Running countdowns show a yellow placeholder in the previews because the offline renderer cannot draw the live progress bar.

There are no automated tests. Use the previews to check layout, and an installed build to check buttons and notifications.

```
Sources/Shared/    timer state, storage, actions, notification
Sources/Widget/    timeline, views and button intents
Sources/App/       companion window
Support/           Info.plists, widget entitlements, install notes
Preview/           widget preview renderer
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how it works, and [CHANGELOG.md](CHANGELOG.md) for versions.

## Troubleshooting

- **macOS blocks the app:** see the DMG install notes above.
- **Widget is not listed:** open the app once from `/Applications`, then reopen Edit Widgets.
- **No banner:** allow Clock Timer in System Settings → Notifications, and check that a Focus mode is not hiding it.
- **Old design after an update:** raise `CFBundleVersion` in both `Support/*-Info.plist` files and reinstall.

## Uninstall

Remove the widget and move Clock Timer to the Bin. To remove the saved timer too, delete `~/Library/Application Support/ClockTimer`.

## License

[MIT](LICENSE)
