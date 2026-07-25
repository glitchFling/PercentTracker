# PercentTrack

Reads a plain-number text file (e.g. a file containing just `42` or `42%`),
shows it as a progress bar, and updates while the app is open — no network
required, since it reads the file straight off disk each poll.

## Features
- Pick any plain-text file via the Files picker (iCloud Drive, On My iPhone, etc.)
- 4 bar styles: linear, circular, chunky, capsule stack — with a color picker
- Configurable poll interval: 5s / 15s / 30s / 1m / 5m / 15m
- Optional local notification when the value hits 100%
- Best-effort background refresh via `BGTaskScheduler` (see note below)

## Important: background limitation
iOS does **not** allow apps to run arbitrary timers in the background.
While the app is open/foregrounded, polling is exact (your chosen interval).
While backgrounded, it registers a `BGAppRefreshTask` — iOS decides *if and
when* to actually run it based on your usage patterns, battery, etc. This is
the only mechanism Apple allows for this without a paid push-notification
backend, so treat background updates as "sometimes, not guaranteed" — open
the app for a reliable live read.

## Build (matches your FaceGate/OSOS-Dev pipeline)
1. Push this repo to GitHub.
2. GitHub Actions (`macos-26` runner) runs `xcodegen generate`, builds an
   **unsigned** `.app`, zips it into `PercentTrack.ipa`, and uploads it as
   a build artifact.
3. Download the artifact, sign + install with **Sideloadly** like your other
   sideloaded apps.

## Local project generation (if you ever get Xcode access)
```
brew install xcodegen
xcodegen generate
open PercentTrack.xcodeproj
```

## File format
The watched file should contain just a number, optionally with a trailing
`%`, e.g.:
```
42
```
or
```
42%
```
Values are clamped to 0–100.
