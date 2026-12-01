# Pomodoro

A light, minimal macOS pomodoro timer with a desktop widget, built in SwiftUI.

- **30 min focus / 5 min break** by default, adjustable (sliders icon → steppers)
- **Gentle sounds**: a soft synthesised bowl chime when a phase ends, plus optional brown-noise ambience during focus (speaker icon)
- **Black gradient, minimal UI**: progress ring, play/pause (Space), reset, skip
- **Desktop / Notification Center widget** (small + medium) with a live countdown
- **Menu bar** countdown with start/pause/skip
- Auto-starts the next phase (toggle in settings)

## Build

Only needs the Xcode Command Line Tools (no full Xcode):

```bash
./build.sh install
```

This builds `build/Pomodoro.app`, copies it to `/Applications`, and launches it.
Then right-click the desktop → **Edit Widgets** → search "Pomodoro".

## How the widget gets its data

The app writes its state to `~/Library/Application Support/LightPomodoro/state.json` and asks WidgetKit to reload.
The sandboxed widget reads that file through a read-only home-relative entitlement, so no Apple developer team or
app group is needed for a local ad-hoc build. The countdown itself is rendered by the system (`Text(date, style: .timer)`),
so it ticks live without the app pushing updates every second.
