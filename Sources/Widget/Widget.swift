import WidgetKit
import SwiftUI

struct ClockEntry: TimelineEntry {
    let date: Date
    /// `date` minus the wall-clock seconds since midnight. Rendering this with
    /// `.timer` style makes the system tick a live HH:MM:SS clock with no refreshes.
    let clockReference: Date
    let timer: TimerState
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ClockEntry { makeEntry(Date(), TimerState()) }

    func getSnapshot(in context: Context, completion: @escaping (ClockEntry) -> Void) {
        completion(makeEntry(Date(), SharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ClockEntry>) -> Void) {
        let now = Date()
        let state = SharedStore.load()
        let cal = Calendar.current
        var dates: [Date] = [now]
        // One entry per hour re-anchors the clock (handles midnight and DST).
        if let nextHour = cal.nextDate(after: now, matching: DateComponents(minute: 0, second: 0),
                                       matchingPolicy: .nextTime) {
            for i in 0..<24 { dates.append(nextHour.addingTimeInterval(Double(i) * 3600)) }
        }
        if state.mode == .countdown, let end = state.anchor, end > now { dates.append(end) }
        dates.sort()
        completion(Timeline(entries: dates.map { makeEntry($0, state) }, policy: .atEnd))
    }

    private func makeEntry(_ date: Date, _ state: TimerState) -> ClockEntry {
        let c = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        let h: Int = c.hour ?? 0, m: Int = c.minute ?? 0, s: Int = c.second ?? 0
        let secs = TimeInterval(h * 3600 + m * 60 + s)
        return ClockEntry(date: date, clockReference: date.addingTimeInterval(-secs), timer: state)
    }
}

// MARK: - Views

/// One accent, like Apple's Timers widget. Everything else stays on system label colours.
private let accent = Color.orange

struct TimerText: View {
    let state: TimerState
    let date: Date

    var body: some View {
        switch state.mode {
        case .idle:
            Text("0:00")
        case .stopwatch:
            if let start = state.anchor { Text(start, style: .timer) }
            else { Text(formatDuration(state.pausedValue ?? 0)) }
        case .countdown:
            if let end = state.anchor {
                if end <= date { Text("Done") }
                else { Text(timerInterval: date...end, countsDown: true) }
            } else {
                Text(formatDuration(state.pausedValue ?? 0))
            }
        }
    }
}

extension TimerState {
    /// The one line under the timer that says what is going on.
    @ViewBuilder func status(at date: Date) -> some View {
        switch mode {
        case .idle:
            Text("Timer")
        case .stopwatch:
            Text(isPaused ? "Stopwatch · Paused" : "Stopwatch")
        case .countdown:
            if let end = anchor {
                if end <= date { Text("Finished ") + Text(end, style: .time) }
                else { Text("Ends ") + Text(end, style: .time) }
            } else {
                Text("Paused")
            }
        }
    }

    func numberColor(at date: Date) -> Color {
        if mode == .idle || isPaused { return .secondary }
        return accent
    }
}

/// "THU 17 DEC": weekday in the accent, like Calendar.
struct DateHeader: View {
    let date: Date
    var body: some View {
        HStack(spacing: 4) {
            Text(date, format: .dateTime.weekday(.abbreviated)).foregroundStyle(accent)
            Text(date, format: .dateTime.day().month(.abbreviated)).foregroundStyle(.secondary)
        }
        .font(.caption.weight(.semibold))
        .textCase(.uppercase)
        .lineLimit(1)
    }
}

/// "India Standard Time · GMT+5:30", so the big clock reads as a clock, not a number.
struct TimeZoneLine: View {
    var body: some View {
        let tz = TimeZone.current
        let name = tz.localizedName(for: tz.isDaylightSavingTime() ? .daylightSaving : .standard,
                                    locale: .current) ?? tz.identifier
        let secs = tz.secondsFromGMT()
        let offset = String(format: "GMT%@%d%@", secs >= 0 ? "+" : "-", abs(secs) / 3600,
                            abs(secs) % 3600 == 0 ? "" : String(format: ":%02d", abs(secs) % 3600 / 60))
        Text("\(name) · \(offset)")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }
}

struct ClockText: View {
    let entry: ClockEntry
    let size: CGFloat
    var body: some View {
        Text(entry.clockReference, style: .timer)
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .tracking(-0.5)
            .multilineTextAlignment(.leading)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TimerNumber: View {
    let entry: ClockEntry
    let size: CGFloat
    var body: some View {
        TimerText(state: entry.timer, date: entry.date)
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .multilineTextAlignment(.leading)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(entry.timer.numberColor(at: entry.date))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct CountdownBar: View {
    let entry: ClockEntry
    var body: some View {
        if entry.timer.mode == .countdown, let end = entry.timer.anchor, end > entry.date {
            ProgressView(timerInterval: end.addingTimeInterval(-entry.timer.duration)...end,
                         countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
                .progressViewStyle(.linear)
                .tint(accent)
        }
    }
}

// MARK: Controls

struct PresetButton: View {
    let minutes: Int
    var body: some View {
        Button(intent: StartCountdownIntent(minutes: minutes)) {
            Text("\(minutes)m").frame(maxWidth: .infinity)
        }
        .accessibilityLabel("Start \(minutes) minute timer")
    }
}

struct StopwatchButton: View {
    var body: some View {
        Button(intent: StartStopwatchIntent()) {
            Image(systemName: "stopwatch").frame(maxWidth: .infinity)
        }
        .accessibilityLabel("Start stopwatch")
    }
}

/// Pause/resume (filled, primary) and reset (plain), as round icon buttons.
struct RunningControls: View {
    let entry: ClockEntry
    var body: some View {
        HStack(spacing: 6) {
            if !entry.timer.isFinished(at: entry.date) {
                Button(intent: TogglePauseIntent()) {
                    Image(systemName: entry.timer.isPaused ? "play.fill" : "pause.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
                .accessibilityLabel(entry.timer.isPaused ? "Resume" : "Pause")
            }
            Button(intent: ResetTimerIntent()) { Image(systemName: "xmark") }
                .buttonStyle(.bordered)
                .tint(.secondary)
                .accessibilityLabel("Reset")
        }
        .buttonBorderShape(.circle)
        .font(.footnote.weight(.bold))
    }
}

extension View {
    /// Tinted capsule buttons: the native look for widget actions.
    func pillStyle() -> some View {
        self.buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .tint(accent)
            .font(.callout.weight(.semibold))
    }
}

// MARK: Families

struct SmallView: View {
    let entry: ClockEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DateHeader(date: entry.date)
            ClockText(entry: entry, size: 30)
            Spacer(minLength: 6)
            if entry.timer.mode == .idle {
                HStack(spacing: 5) {
                    PresetButton(minutes: 5)
                    PresetButton(minutes: 25)
                }
                .pillStyle()
            } else {
                HStack(alignment: .bottom, spacing: 6) {
                    VStack(alignment: .leading, spacing: 0) {
                        entry.timer.status(at: entry.date)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        TimerNumber(entry: entry, size: 22)
                    }
                    RunningControls(entry: entry)
                        .controlSize(.small)
                }
            }
        }
    }
}

struct MediumView: View {
    let entry: ClockEntry
    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 0) {
                DateHeader(date: entry.date)
                Spacer(minLength: 0)
                ClockText(entry: entry, size: 38)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 0) {
                entry.timer.status(at: entry.date)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if entry.timer.mode == .idle {
                    Spacer(minLength: 6)
                    Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                        GridRow { PresetButton(minutes: 5); PresetButton(minutes: 15) }
                        GridRow { PresetButton(minutes: 25); StopwatchButton() }
                    }
                    .pillStyle()
                } else {
                    TimerNumber(entry: entry, size: 30)
                    CountdownBar(entry: entry)
                    Spacer(minLength: 6)
                    RunningControls(entry: entry)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }
}

struct LargeView: View {
    let entry: ClockEntry
    private let presets = [1, 2, 3, 5, 10, 15, 20, 25, 30, 45, 60]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DateHeader(date: entry.date)
            ClockText(entry: entry, size: 64)
            TimeZoneLine()
            Spacer(minLength: 14)
            entry.timer.status(at: entry.date)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.bottom, 8)
            if entry.timer.mode == .idle {
                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(presets, id: \.self) { PresetButton(minutes: $0) }
                    StopwatchButton()
                }
                .pillStyle()
                .controlSize(.large)
            } else {
                TimerNumber(entry: entry, size: 52)
                CountdownBar(entry: entry)
                    .padding(.top, 2)
                Spacer(minLength: 10)
                RunningControls(entry: entry)
                    .controlSize(.large)
            }
        }
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ClockEntry
    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumView(entry: entry)
            case .systemLarge: LargeView(entry: entry)
            default: SmallView(entry: entry)
            }
        }
        .widgetURL(URL(string: "clocktimer://open"))
    }
}

struct ClockTimerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ClockTimerWidget", provider: Provider()) { entry in
            WidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Clock & Timer")
        .description("Live clock with seconds. Start, pause and reset a timer right here.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

#if !HARNESS
@main
#endif
struct ClockTimerWidgetBundle: WidgetBundle {
    var body: some Widget { ClockTimerWidget() }
}
