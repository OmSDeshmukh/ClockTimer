import Foundation

enum TimerMode: String, Codable { case idle, stopwatch, countdown }

/// Shared between the controller app (writes) and the widget (reads).
/// Running: `anchor` is set (stopwatch = start, countdown = end).
/// Paused:  `pausedValue` is set (stopwatch = elapsed, countdown = remaining).
struct TimerState: Codable, Equatable {
    var mode: TimerMode = .idle
    var anchor: Date? = nil
    var pausedValue: TimeInterval? = nil
    var duration: TimeInterval = 0

    var isRunning: Bool { mode != .idle && anchor != nil }
    var isPaused: Bool { mode != .idle && pausedValue != nil }

    func isFinished(at date: Date) -> Bool {
        guard mode == .countdown, let end = anchor else { return false }
        return end <= date
    }

    func value(at date: Date) -> TimeInterval {
        if let p = pausedValue { return p }
        guard let a = anchor else { return mode == .countdown ? duration : 0 }
        return mode == .stopwatch ? date.timeIntervalSince(a) : max(0, a.timeIntervalSince(date))
    }
}

enum SharedStore {
    /// Real home folder, even from inside the widget's sandbox container.
    static var realHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir))
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }
    static var directory: URL {
        realHome.appendingPathComponent("Library/Application Support/ClockTimer", isDirectory: true)
    }
    static var fileURL: URL { directory.appendingPathComponent("state.json") }

    static func load() -> TimerState {
        guard let data = try? Data(contentsOf: fileURL),
              let state = try? JSONDecoder().decode(TimerState.self, from: data) else { return TimerState() }
        return state
    }

    static func save(_ state: TimerState) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(state) { try? data.write(to: fileURL, options: .atomic) }
    }
}

func formatDuration(_ t: TimeInterval) -> String {
    let total = max(0, Int(t.rounded(.down)))
    let h = total / 3600, m = (total % 3600) / 60, s = total % 60
    return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
}

// MARK: - Actions (used by the app and by the widget's buttons)

import WidgetKit
import UserNotifications

enum TimerActions {
    @discardableResult
    static func startStopwatch() -> TimerState { commit(TimerState(mode: .stopwatch, anchor: Date())) }

    @discardableResult
    static func startCountdown(minutes: Int) -> TimerState {
        let secs = TimeInterval(minutes * 60)
        return commit(TimerState(mode: .countdown, anchor: Date().addingTimeInterval(secs), duration: secs))
    }

    /// Pause if running, resume if paused. A finished countdown is left alone.
    @discardableResult
    static func togglePause() -> TimerState {
        let s = SharedStore.load()
        if s.isFinished(at: Date()) { return s }
        if s.isRunning { return pause(s) }
        if s.isPaused { return resume(s) }
        return s
    }

    @discardableResult
    static func pause(_ current: TimerState? = nil) -> TimerState {
        let state = current ?? SharedStore.load()
        guard let a = state.anchor else { return state }
        var s = state
        s.anchor = nil
        s.pausedValue = state.mode == .stopwatch ? Date().timeIntervalSince(a) : max(0, a.timeIntervalSinceNow)
        return commit(s)
    }

    @discardableResult
    static func resume(_ current: TimerState? = nil) -> TimerState {
        let state = current ?? SharedStore.load()
        guard let v = state.pausedValue else { return state }
        var s = state
        s.pausedValue = nil
        s.anchor = state.mode == .stopwatch ? Date().addingTimeInterval(-v) : Date().addingTimeInterval(v)
        return commit(s)
    }

    @discardableResult
    static func reset() -> TimerState { commit(TimerState()) }

    private static func commit(_ s: TimerState) -> TimerState {
        SharedStore.save(s)
        WidgetCenter.shared.reloadAllTimelines()
        scheduleDoneNotification(for: s)
        return s
    }

    /// Banner only, no sound. Scheduled with the system, so it fires even if nothing is running.
    static func scheduleDoneNotification(for s: TimerState, completion: (@Sendable () -> Void)? = nil) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["countdown"])
        guard s.mode == .countdown, let end = s.anchor, end > Date() else { completion?(); return }
        let interval = end.timeIntervalSinceNow
        let body = "Your \(formatDuration(s.duration)) countdown finished."
        center.requestAuthorization(options: [.alert]) { granted, _ in
            guard granted else { completion?(); return }
            let content = UNMutableNotificationContent()
            content.title = "Timer done"
            content.body = body
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, interval), repeats: false)
            UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: "countdown", content: content, trigger: trigger)) { _ in completion?() }
        }
    }
}
