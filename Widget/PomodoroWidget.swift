import SwiftUI
import WidgetKit

struct PomodoroEntry: TimelineEntry {
    let date: Date
    let state: TimerState
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PomodoroEntry { PomodoroEntry(date: .now, state: TimerState()) }

    func getSnapshot(in context: Context, completion: @escaping (PomodoroEntry) -> Void) {
        completion(PomodoroEntry(date: .now, state: SharedStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PomodoroEntry>) -> Void) {
        let state = SharedStore.load()
        var entries = [PomodoroEntry(date: .now, state: state)]
        if let end = state.endDate, end > .now {
            // Refresh at the phase end; the app reloads timelines on every change anyway.
            var done = state
            done.endDate = nil
            done.remaining = 0
            entries.append(PomodoroEntry(date: end, state: done))
        }
        completion(Timeline(entries: entries, policy: .never))
    }
}

struct PomodoroWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: PomodoroEntry

    var body: some View {
        let s = entry.state
        VStack(spacing: 6) {
            Text(s.phase.title.uppercased())
                .font(.system(size: 9, weight: .medium))
                .tracking(2.5)
                .foregroundStyle(.white.opacity(0.45))

            Group {
                if let end = s.endDate, end > entry.date {
                    Text(end, style: .timer)
                } else {
                    Text(s.remaining <= 0 ? "Done" : formatClock(s.remaining))
                }
            }
            .font(.system(size: family == .systemSmall ? 34 : 44, weight: .ultraLight, design: .rounded))
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .foregroundStyle(.white.opacity(0.92))

            if let end = s.endDate, end > entry.date {
                ProgressView(timerInterval: end.addingTimeInterval(-s.phaseDuration)...end, countsDown: false) {
                    EmptyView()
                } currentValueLabel: { EmptyView() }
                .progressViewStyle(.linear)
                .tint(.white.opacity(0.7))
                .padding(.horizontal, 8)
            } else {
                Text(s.remaining <= 0 ? "open app to continue" : "paused")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color(white: 0.13), .black], startPoint: .top, endPoint: .bottom)
        }
        .environment(\.colorScheme, .dark)
    }
}

@main
struct PomodoroWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PomodoroWidget", provider: Provider()) { entry in
            PomodoroWidgetView(entry: entry)
        }
        .configurationDisplayName("Pomodoro")
        .description("Your current focus or break timer.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
