import Foundation
import SwiftUI
import WidgetKit

@MainActor
final class TimerModel: ObservableObject {
    @Published private(set) var state: TimerState
    @Published var now = Date()
    @AppStorage("ambience") var ambience = false {
        didSet { Sounds.shared.setAmbience(ambience && state.isRunning && state.phase == .focus) }
    }
    @AppStorage("autoContinue") var autoContinue = true

    private var ticker: Timer?

    init() {
        var s = SharedStore.load()
        // If a phase ended while the app was closed, land on it finished rather than negative.
        if let end = s.endDate, end < .now { s.endDate = nil; s.remaining = 0 }
        state = s
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    var secondsLeft: TimeInterval { state.secondsLeft(at: now) }
    var progress: Double { state.progress(at: now) }

    private func tick() {
        now = .now
        if let end = state.endDate, end <= now { finishPhase() }
    }

    func toggle() {
        if state.isRunning {
            state.remaining = state.secondsLeft()
            state.endDate = nil
        } else {
            if state.remaining <= 0 { state.remaining = state.phaseDuration }
            state.endDate = .now.addingTimeInterval(state.remaining)
        }
        commit()
    }

    func reset() {
        state.endDate = nil
        state.remaining = state.phaseDuration
        commit()
    }

    func skip() { advance(play: false) }

    func setFocus(_ minutes: Int) {
        state.focusMinutes = min(max(minutes, 1), 120)
        if state.phase == .focus && !state.isRunning { state.remaining = state.phaseDuration }
        commit()
    }

    func setBreak(_ minutes: Int) {
        state.breakMinutes = min(max(minutes, 1), 60)
        if state.phase == .rest && !state.isRunning { state.remaining = state.phaseDuration }
        commit()
    }

    private func finishPhase() { advance(play: true) }

    private func advance(play: Bool) {
        let wasRunning = state.isRunning
        if state.phase == .focus && play { state.completedFocusSessions += 1 }
        state.phase = state.phase == .focus ? .rest : .focus
        state.remaining = state.phaseDuration
        state.endDate = (wasRunning && autoContinue) ? .now.addingTimeInterval(state.remaining) : nil
        if play { Sounds.shared.chime(rising: state.phase == .focus) }
        commit()
    }

    private func commit() {
        now = .now
        Sounds.shared.setAmbience(ambience && state.isRunning && state.phase == .focus)
        SharedStore.save(state)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
