# Architecture

Two targets share `Sources/Shared/Shared.swift`:

- **ClockTimer** (`app.clocktimer.mac`): the companion app. Not sandboxed.
- **ClockTimerWidget** (`app.clocktimer.mac.widget`): the WidgetKit extension. Sandboxed, as widgets must be.

## Timer state

Both targets read and write one `TimerState` in `~/Library/Application Support/ClockTimer/state.json`.

| State | Stopwatch | Countdown |
| --- | --- | --- |
| Running: `anchor` is set | Start time | End time |
| Paused: `pausedValue` is set | Seconds elapsed | Seconds remaining |

Storing dates rather than a ticking count means a timer stays correct when nothing is running.

The widget reaches the file through a sandbox exception for that one folder, in `Support/Widget.entitlements`. This avoids an App Group. `SharedStore.realHome` uses `getpwuid` because the normal home folder API returns the sandbox container inside the widget.

## What happens on a tap

1. A widget button runs an App Intent from `Intents.swift`, or the app calls `TimerActions` directly.
2. `TimerActions.commit` saves the state, reloads the widget timelines and replaces the pending notification.
3. The system delivers the countdown banner, so neither target needs to stay running.

If macOS has not been given an answer about notifications, the banner cannot be scheduled. The app therefore stays open until the permission prompt is answered, because quitting withdraws the prompt, and then schedules the banner for any countdown already running.

The app rereads the file when it becomes active, so it picks up changes made in the widget.

## Ticking without refreshes

WidgetKit does not allow a refresh every second. The clock is therefore a system timer text counting from local midnight, which macOS animates itself. The timeline adds an entry at each of the next 24 hours to re-anchor the clock, which handles midnight and daylight saving, and one when a countdown ends to show "Done".

## Constraints

- Keep a normal reverse-domain bundle ID. macOS silently refuses notifications for IDs starting with `local.`.
- The widget's bundle ID must start with the app's bundle ID.
- Keep the version numbers the same in both Info.plists.
- Xcode generates the App Intents metadata that the widget buttons need. `Support/Metadata.appintents` is a saved copy for builds without Xcode. Replace it from an Xcode build whenever `Intents.swift` changes.
