# Screen Timer

Screen Timer is a lightweight macOS menu bar app for timed focus cycles and short screen breaks. It stays out of the Dock, counts down your current work interval, and presents a full-screen break overlay when it is time to step away.

## Current Features

- Menu bar app with no Dock icon
- Configurable work interval
- Configurable break duration
- Pause and resume controls
- Start break manually at any time
- Full-screen break overlay across your displays
- Optional compact break panel below the notch or at the top center of each display
- Optional locally bundled break video and focus soundtrack
- Gentle notification when a timed break ends
- Local settings storage with `UserDefaults`
- Native macOS visual style using SwiftUI and AppKit

## How It Works

- The timer counts down in the menu bar popover.
- When the work interval ends, the app opens a borderless full-screen overlay with a break prompt and countdown.
- Compact break mode can show the same prompt in a top-center panel without taking over the display.
- You can pause the timer, resume it, open settings, or end a break early.

## Development

### Open in Xcode

1. Open `Package.swift` in Xcode.
2. Select the `ScreenTimer` target.
3. Build and run the app.

### Build from Terminal

```sh
swift build
```

## Project Notes

- The app runs as a menu bar utility rather than a standard Dock app.
- The break overlay is shown through a dedicated AppKit window controller.
- Settings are stored only on the local machine and are not synced.

## App Icon

The app icon is defined in `Sources/Resources/Assets.xcassets/AppIcon.appiconset`.

## Roadmap

Planned and possible upgrades:

- Presence-aware timer: pause or reset the focus timer when the user walks away, then start a fresh cycle when they return.
- Smarter break policy: optional grace period before a break starts if the user is in the middle of input activity.
- Per-display behavior: choose which screens show the break overlay.
- Session stats: total focused time, completed cycles, skipped breaks.
- Startup and launch options: launch at login, restore previous state, optional auto-resume rules.
- Better prompts: rotate between distant-focus, posture, hydration, and stretch reminders.

## Compact Break Experience

For video calls and screen sharing, breaks should be noticeable without taking over the entire display.

- `Compact break mode` is disabled by default. Enable it to use a fluid top-center panel instead of the full-screen overlay.
- `Show break video` plays the referenced Claude FM YouTube video with sound in the full-screen presentation. The app requests autoplay, but YouTube or WebKit may require a click before unmuted playback. If `break-video.mp4`, `.mov`, or `.m4v` is added to `Sources/Resources`, that local clip takes precedence and can also appear in compact mode without YouTube branding.
- `Focus soundtrack` loops `focus-soundtrack.m4a`, `.mp3`, `.wav`, or `.aiff` from `Sources/Resources` while the focus timer is running.
- A gentle system sound announces when a timed break finishes. Ending a break early does not play it.
- The YouTube fallback requires an internet connection. Both presentation modes continue to work if it cannot load.

The fallback video is [Claude FM's ambient YouTube video](https://www.youtube.com/watch?v=tRsQsTMvPNg), streamed through YouTube's embedded player. The app does not download or bundle that copyrighted video or audio. Any local media shipped with Screen Timer must be supplied separately as small assets with appropriate usage rights.

## Presence Detection Idea

Using a BenQ monitor sensor to detect whether you are present is a strong product idea because it matches the actual goal better than keyboard or mouse activity alone.

That said, this should be treated as an exploratory integration first:

- The app needs a reliable way to read presence state from the monitor on macOS.
- That may depend on BenQ exposing the sensor through monitor software, USB/HID communication, or another vendor-specific channel.
- Until that path is verified, the feature should stay in the roadmap rather than be described as supported behavior.

If the integration is possible, the intended behavior would be:

- User leaves desk: pause the current cycle and reset it.
- User returns: begin a new focus cycle from the start instead of resuming partial time.
