# Focus Grid

Focus Grid is a native macOS focus timer. Its green squares represent the time you have left and drain in order as the countdown runs.

## Build and run

Use macOS 14 or later with the Xcode Command Line Tools installed. From the repository root:

```sh
./build.sh
open 'Focus Grid.app'
```

The script builds and ad-hoc signs an app for the architecture of your Mac. Focus Grid uses SwiftUI and AppKit with no third-party dependencies.

## Use it

- Name a task, choose a preset, or scroll over the duration dial in five-minute steps. Supported trackpads give a haptic tick at each step.
- Hold Option while scrolling to adjust by seconds, or click the dial to enter an exact duration such as `2:43`. Durations range from 1 minute to 4 hours.
- Use the pin to keep Focus Grid above other app windows. Drag the header to move it.
- Click the minus button for a compact view with just the grid and countdown. Click the compact countdown to expand it.
- Pause or resume a session, or take a five-minute break when it ends. Use the menu bar icon to restore the timer after hiding it.

The timer stores its settings and current session locally.

## License

MIT. See [LICENSE](LICENSE).
