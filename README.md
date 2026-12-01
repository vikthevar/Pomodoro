# Pomodoro

A light, non subscription, claude 1 shot macOS pomodoro timer with a desktop widget, built in SwiftUI.

- **30 min focus / 5 min break** by default, adjustable (sliders icon → steppers)
- **Gentle sounds**: a soft synthesised bowl chime when a phase ends, plus optional brown-noise ambience during focus (speaker icon)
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


