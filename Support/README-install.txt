CLOCK TIMER — a clock and timer widget for the macOS side panel
Needs macOS 14 Sonoma or later. Works on Apple Silicon and Intel Macs.


INSTALL

1. Drag "ClockTimer" onto the "Applications" folder in this window.

2. Open Terminal and paste this line, then press Return:

       xattr -dr com.apple.quarantine /Applications/ClockTimer.app

   Why: this app isn't notarized by Apple, so macOS blocks it on first
   open. This line tells macOS you trust it. You only do this once.
   (Alternative: try to open it, then go to System Settings → Privacy &
   Security, scroll down, and click "Open Anyway".)

3. Open ClockTimer from Applications once. When it asks
   "Allow notifications?", click Allow. That's how you get a banner
   when a countdown ends. You can close the window afterwards.


ADD THE WIDGET

1. Click the date and time in the menu bar to open the side panel.
2. Scroll to the bottom and click "Edit Widgets".
3. Search "Clock Timer" and drag Small, Medium or Large into the panel.


USE IT

- Tap a preset (5m, 25m...) to start a countdown right from the panel.
- Tap the stopwatch icon to start a stopwatch.
- The orange round button pauses and resumes; the ✕ resets.
- Click anywhere else on the widget to open the app for a custom time.
- When a countdown ends you get a silent banner.


REMOVE IT

Remove the widget from the panel, then drag ClockTimer from
Applications to the Bin.
