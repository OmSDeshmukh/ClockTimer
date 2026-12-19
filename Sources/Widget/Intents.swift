import AppIntents

// Buttons in the widget run these directly from the side panel; the app does not open.

struct StartCountdownIntent: AppIntent {
    static let title: LocalizedStringResource = "Start countdown"
    @Parameter(title: "Minutes") var minutes: Int

    init() {}
    init(minutes: Int) { self.minutes = minutes }

    func perform() async throws -> some IntentResult {
        TimerActions.startCountdown(minutes: minutes)
        return .result()
    }
}

struct StartStopwatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Start stopwatch"
    func perform() async throws -> some IntentResult {
        TimerActions.startStopwatch()
        return .result()
    }
}

struct TogglePauseIntent: AppIntent {
    static let title: LocalizedStringResource = "Pause or resume timer"
    func perform() async throws -> some IntentResult {
        TimerActions.togglePause()
        return .result()
    }
}

struct ResetTimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Reset timer"
    func perform() async throws -> some IntentResult {
        TimerActions.reset()
        return .result()
    }
}
