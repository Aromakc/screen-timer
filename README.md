# Screen Timer

Screen Timer is a simple macOS menu bar app that reminds you to look away from the screen at fixed intervals.

## Features

- Runs from the menu bar with no Dock icon
- Tracks a configurable work interval
- Dims the screen and shows a break prompt when it is time to rest your eyes
- Uses a dark, minimal visual style
- Stores settings locally with `UserDefaults`

## Open in Xcode

1. Open `Package.swift` in Xcode.
2. Select the `ScreenTimer` target.
3. Build and run the app.

The app appears in the macOS menu bar. It is meant to behave like a normal menu bar utility, not a full desktop window app.

## App Icon

The app icon is defined in `Sources/Resources/Assets.xcassets/AppIcon.appiconset`.
The logo source used to generate it is `Assets/screen-timer-logo.svg`.

## Notes

- The break overlay uses a borderless full-screen window so the screen can dim when the timer fires.
- Settings are saved locally on the machine and are not synced anywhere.
