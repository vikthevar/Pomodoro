import SwiftUI

@main
struct PomodoroApp: App {
    @StateObject private var model = TimerModel()

    var body: some Scene {
        Window("Pomodoro", id: "main") {
            ContentView()
                .environmentObject(model)
                .frame(width: 300, height: 380)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)

        MenuBarExtra {
            Button(model.state.isRunning ? "Pause" : "Start") { model.toggle() }
            Button("Skip") { model.skip() }
            Divider()
            Button("Quit") { NSApp.terminate(nil) }
        } label: {
            Text(model.state.isRunning ? formatClock(model.secondsLeft) : "◐")
                .monospacedDigit()
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var model: TimerModel
    private let showSettings = State(initialValue: false)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.13), .black], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                Text(model.state.phase.title.uppercased())
                    .font(.system(size: 11, weight: .medium))
                    .tracking(3)
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.top, 18)

                ZStack {
                    Circle().stroke(.white.opacity(0.07), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: model.progress)
                        .stroke(.white.opacity(model.state.phase == .focus ? 0.85 : 0.45),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.25), value: model.progress)
                    Text(formatClock(model.secondsLeft))
                        .font(.system(size: 44, weight: .ultraLight, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.92))
                }
                .frame(width: 180, height: 180)

                HStack(spacing: 28) {
                    IconButton(symbol: "arrow.counterclockwise", action: model.reset)
                    IconButton(symbol: model.state.isRunning ? "pause.fill" : "play.fill", size: 20, action: model.toggle)
                        .keyboardShortcut(.space, modifiers: [])
                    IconButton(symbol: "forward.end", action: model.skip)
                }

                Spacer(minLength: 0)

                HStack {
                    Text(String(repeating: "• ", count: min(model.state.completedFocusSessions, 8)))
                        .foregroundStyle(.white.opacity(0.3))
                    Spacer()
                    IconButton(symbol: model.ambience ? "speaker.wave.2" : "speaker.slash", size: 12) {
                        model.ambience.toggle()
                    }
                    .help("Soft brown noise during focus")
                    IconButton(symbol: "slider.horizontal.3", size: 12) { showSettings.wrappedValue.toggle() }
                        .popover(isPresented: showSettings.projectedValue, arrowEdge: .bottom) { SettingsView().environmentObject(model) }
                }
                .font(.system(size: 9))
                .padding(.horizontal, 18)
                .padding(.bottom, 14)
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct IconButton: View {
    let symbol: String
    var size: CGFloat = 15
    let action: () -> Void
    private let hover = State(initialValue: false)

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .light))
                .frame(width: size * 2.4, height: size * 2.4)
                .foregroundStyle(.white.opacity(hover.wrappedValue ? 0.95 : 0.6))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hover.wrappedValue = $0 }
    }
}

struct SettingsView: View {
    @EnvironmentObject var model: TimerModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Stepper("Focus  \(model.state.focusMinutes) min",
                    value: Binding(get: { model.state.focusMinutes }, set: model.setFocus), in: 1...120)
            Stepper("Break  \(model.state.breakMinutes) min",
                    value: Binding(get: { model.state.breakMinutes }, set: model.setBreak), in: 1...60)
            Toggle("Auto-start next phase", isOn: $model.autoContinue)
            Toggle("Brown noise during focus", isOn: $model.ambience)
            Button("Preview chime") { Sounds.shared.chime() }
        }
        .font(.system(size: 12))
        .padding(14)
        .frame(width: 220)
    }
}
