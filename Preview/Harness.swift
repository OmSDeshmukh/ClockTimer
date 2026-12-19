import SwiftUI
import WidgetKit
import AppKit

// Renders widget views to PNG at Notification Center sizes for design review.
// Not shipped: compiled only by Preview/render.sh with -D HARNESS.

struct Frame: View {
    let size: CGSize
    let dark: Bool
    let content: AnyView
    var body: some View {
        content
            .padding(16)   // WidgetKit's default content margins on macOS
            .frame(width: size.width, height: size.height)
            .background(dark ? Color(white: 0.17) : Color(white: 0.96))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .environment(\.colorScheme, dark ? .dark : .light)
    }
}

func entry(_ state: TimerState, at now: Date) -> ClockEntry {
    let c = Calendar.current.dateComponents([.hour, .minute, .second], from: now)
    let secs = TimeInterval((c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0))
    return ClockEntry(date: now, clockReference: now.addingTimeInterval(-secs), timer: state)
}

@MainActor func render(_ view: some View, _ size: CGSize, _ dark: Bool, _ name: String) {
    let r = ImageRenderer(content: Frame(size: size, dark: dark, content: AnyView(view)))
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) else { return }
    try? png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(name + ".png"))
}

@main struct Harness {
    @MainActor static func main() {
        let now = Calendar.current.date(bySettingHour: 14, minute: 37, second: 22, of: Date())!
        let states: [(String, TimerState)] = [
            ("idle", TimerState()),
            ("countdown", TimerState(mode: .countdown, anchor: now.addingTimeInterval(4 * 60 + 12), duration: 25 * 60)),
            ("paused", TimerState(mode: .countdown, anchor: nil, pausedValue: 9 * 60 + 41, duration: 25 * 60)),
            ("done", TimerState(mode: .countdown, anchor: now.addingTimeInterval(-3), duration: 5 * 60)),
            ("stopwatch", TimerState(mode: .stopwatch, anchor: now.addingTimeInterval(-(12 * 60 + 5)))),
        ]
        let sizes: [(String, CGSize, (ClockEntry) -> AnyView)] = [
            ("small", CGSize(width: 164, height: 164), { AnyView(SmallView(entry: $0)) }),
            ("medium", CGSize(width: 344, height: 164), { AnyView(MediumView(entry: $0)) }),
            ("large", CGSize(width: 344, height: 354), { AnyView(LargeView(entry: $0)) }),
        ]
        for (sName, size, make) in sizes {
            for (stName, st) in states {
                for dark in [true, false] {
                    render(make(entry(st, at: now)), size, dark, "\(sName)-\(stName)-\(dark ? "dark" : "light")")
                }
            }
        }
    }
}
