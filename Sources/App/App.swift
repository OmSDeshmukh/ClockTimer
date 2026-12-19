import SwiftUI
import WidgetKit
import UserNotifications
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct ClockTimerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        Window("Clock Timer", id: "main") { ContentView() }
            .windowResizability(.contentSize)
    }
}

@MainActor
final class TimerModel: ObservableObject {
    @Published var state = SharedStore.load()
    @Published var customMinutes = 5

    func startStopwatch() { state = TimerActions.startStopwatch() }
    func startCountdown(minutes: Int) { state = TimerActions.startCountdown(minutes: minutes) }
    func pause() { state = TimerActions.pause() }
    func resume() { state = TimerActions.resume() }
    func reset() { state = TimerActions.reset() }
    /// Picks up changes made from the widget's buttons.
    func refresh() { state = SharedStore.load() }
}

struct ContentView: View {
    @StateObject private var model = TimerModel()
    private let presets = [1, 5, 10, 15, 25, 60]

    var body: some View {
        VStack(spacing: 14) {
            TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                VStack(spacing: 4) {
                    Text(model.state.isFinished(at: ctx.date) ? "Done" : formatDuration(model.state.value(at: ctx.date)))
                        .font(.system(size: 52, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(model.state.isFinished(at: ctx.date) ? .red : .primary)
                    Text(status(at: ctx.date))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                if model.state.isRunning && !model.state.isFinished(at: Date()) {
                    Button("Pause", action: model.pause).keyboardShortcut(.space, modifiers: [])
                } else if model.state.isPaused {
                    Button("Resume", action: model.resume).keyboardShortcut(.space, modifiers: [])
                }
                if model.state.mode != .idle {
                    Button("Reset", role: .destructive, action: model.reset)
                }
            }
            .controlSize(.large)

            Divider()

            Button {
                model.startStopwatch()
            } label: {
                Label("Start stopwatch", systemImage: "stopwatch").frame(maxWidth: .infinity)
            }
            .controlSize(.large)

            VStack(alignment: .leading, spacing: 8) {
                Text("Countdown").font(.headline)
                HStack {
                    ForEach(presets, id: \.self) { m in
                        Button("\(m)m") { model.startCountdown(minutes: m) }
                    }
                }
                HStack {
                    Stepper("\(model.customMinutes) min", value: $model.customMinutes, in: 1...600)
                    Spacer()
                    Button("Start") { model.startCountdown(minutes: model.customMinutes) }
                        .buttonStyle(.borderedProminent)
                }
            }

            Text("The widget keeps ticking on its own — you can close this window.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(width: 360)
        .onOpenURL { _ in model.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in model.refresh() }
        .task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) }
    }

    private func status(at date: Date) -> String {
        let s = model.state
        switch s.mode {
        case .idle: return "No timer running"
        case .stopwatch: return s.isPaused ? "Stopwatch paused" : "Stopwatch running"
        case .countdown:
            if s.isFinished(at: date) { return "Countdown finished" }
            if s.isPaused { return "Countdown paused" }
            if let end = s.anchor { return "Ends at \(end.formatted(date: .omitted, time: .shortened))" }
            return "Countdown"
        }
    }
}
