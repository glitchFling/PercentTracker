# PercentTrack

Reads a plain-number text file (e.g. a file containing just `42` or `42%`),
shows it as a progress bar, and updates while the app is open — no network
required, since it reads the file straight off disk each poll.

## Features
- Pick any plain-text file via the Files picker (iCloud Drive, On My iPhone, etc.)
- 11 bar styles (linear, circular, chunky, capsule stack, gradient wave,
  dashed segments, battery, radial gauge, liquid fill, minimal line, retro
  LCD) — with a color picker
- Configurable poll interval: 5s / 15s / 30s / 1m / 5m / 15m / custom
  milliseconds
- Auto-refresh on/off toggle, plus a manual "Refresh Now"
- Below 20% battery, auto-refresh is automatically held to at least 30s to
  save power — reverts on its own once battery goes back above 20%
- Rough (not exact) estimated time remaining, based on a smoothed rate of
  change between readings
- Optional local notification when the value hits 100%
- **Live Activity** — auto-starts on the Lock Screen / Dynamic Island as
  soon as a file is being tracked, updates live as the file changes, and
  ends automatically at 100%
- Best-effort background refresh via `BGTaskScheduler` (see note below)

## Important: background limitation
iOS does **not** allow apps to run arbitrary timers in the background.
While the app is open/foregrounded, polling is exact (your chosen interval).
While backgrounded, it registers a `BGAppRefreshTask` — iOS decides *if and
when* to actually run it based on your usage patterns, battery, etc. The
Live Activity helps here too: once started it keeps showing on the Lock
Screen, but its *content* only updates when the app actually runs a poll
(foreground timer or a lucky background refresh) — it isn't itself a
background execution mechanism.

## Two targets now
This project has two targets:
- `PercentTrack` — the app
- `PercentTrackWidgetExtension` — hosts the Live Activity UI (WidgetKit +
  ActivityKit)

They share code via `Sources/Shared/` (the `BarStyle` enum, the
`PercentTrackAttributes` ActivityKit type, and the `Color(hex:)` helper),
and share data via an App Group: `group.com.glitch.percenttrack`.

## Build (matches your FaceGate/OSOS-Dev pipeline)
1. Push this repo to GitHub.
2. GitHub Actions (`macos-26` runner) runs `xcodegen generate`, builds an
   **unsigned** `.app` (with the widget extension embedded via the target
   dependency), zips it into `PercentTrack.ipa`, and uploads it as
   a build artifact.
3. Download the artifact, sign + install with **Sideloadly** like your other
   sideloaded apps.

### A note on sideloading with an App Group
Signing an app that uses an App Group entitlement generally works fine with
a free/personal Apple ID through Sideloadly, but multi-target apps
(app + extension) can be pickier to sign than a single-target app — if
Sideloadly complains about the entitlement or the extension specifically,
the usual fix is making sure both the app and the widget extension get
signed with provisioning profiles from the *same* Apple ID/team, since the
App Group only resolves if both sides agree on it.

## Local project generation (if you ever get Xcode access)
```
brew install xcodegen
xcodegen generate
open PercentTrack.xcodeproj
```

## File format
Two formats are supported, detected by file extension:

**Plain text (`.txt` or anything else)** — just a number, optionally with a
trailing `%`, e.g.:
```
42
```
Values are clamped to 0–100.

**`.ptk`** — a custom multi-stage format:
```
<stage1>
<loaderPercentage>20%</loaderPercentage>
<description>Downloading…</description>
</stage1>
<stage2>
<loaderPercentage>47%</loaderPercentage>
<description>Preparing…</description>
</stage2>
<end>
```
- Add as many `<stageN>` blocks as you want; the highest-numbered one is
  shown as current.
- The file **must end with `<end>`** (or `<end/>`) — this is how the app
  tells a finished write apart from one a writer process is still in the
  middle of appending to. If `<end>` isn't there yet, PercentTrack keeps
  showing the last good reading and quietly waits rather than showing a
  half-written stage.
- The description shows in the app and in the Live Activity alongside the
  bar.
- Parsing is lenient about whitespace and stray characters inside
  `<loaderPercentage>` (so `47%>` still parses as `47`).
