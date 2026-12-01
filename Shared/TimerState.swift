import Foundation

enum Phase: String, Codable {
    case focus, rest

    var title: String { self == .focus ? "Focus" : "Break" }
}

/// Snapshot of the timer, shared between the app and the widget via a small JSON file.
struct TimerState: Codable, Equatable {
    var phase: Phase = .focus
    var focusMinutes: Int = 30
    var breakMinutes: Int = 5
    /// Set while running: the moment the current phase ends.
    var endDate: Date? = nil
    /// Seconds left while paused / idle.
    var remaining: TimeInterval = 30 * 60
    var completedFocusSessions: Int = 0

    var isRunning: Bool { endDate != nil }

    var phaseDuration: TimeInterval {
        TimeInterval((phase == .focus ? focusMinutes : breakMinutes) * 60)
    }

    func secondsLeft(at now: Date = .now) -> TimeInterval {
        if let endDate { return max(0, endDate.timeIntervalSince(now)) }
        return remaining
    }

    func progress(at now: Date = .now) -> Double {
        guard phaseDuration > 0 else { return 0 }
        return 1 - secondsLeft(at: now) / phaseDuration
    }
}

enum SharedStore {
    /// ~/Library/Application Support/LightPomodoro/state.json
    /// The widget is sandboxed and reads this through a home-relative read-only entitlement.
    static var url: URL {
        let home: String
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            home = String(cString: dir) // real home, even inside the sandbox
        } else {
            home = NSHomeDirectory()
        }
        return URL(fileURLWithPath: home)
            .appendingPathComponent("Library/Application Support/LightPomodoro/state.json")
    }

    static func load() -> TimerState {
        guard let data = try? Data(contentsOf: url),
              let state = try? JSONDecoder().decode(TimerState.self, from: data) else { return TimerState() }
        return state
    }

    static func save(_ state: TimerState) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(state) { try? data.write(to: url, options: .atomic) }
    }
}

func formatClock(_ seconds: TimeInterval) -> String {
    let s = Int(seconds.rounded(.up))
    return String(format: "%02d:%02d", s / 60, s % 60)
}
