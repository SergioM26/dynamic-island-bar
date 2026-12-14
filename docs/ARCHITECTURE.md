# DIBAR architecture

This document describes how DIBAR is organized and how its views coordinate.
The main [README](../README.md) remains focused on features and usage.

## Project structure

```text
shell.qml
├── ScreenCorners.qml
└── Island.qml
    ├── Controllers/IslandController.qml
    └── IslandSurface.qml
        ├── Components/
        ├── Controls/
        └── Views/

lock.qml                 (a separate Quickshell instance)
└── Lock/
    ├── LockContext.qml
    ├── LockSurface.qml
    └── Padlock.qml
```

- `shell.qml` is the Quickshell entry point.
- `ScreenCorners.qml` rounds the four corners of each screen with small,
  input-transparent layer surfaces (`Settings.roundedScreenCorners`).
- `Island.qml` creates one panel window per screen, owns the modal background,
  and connects services to the correct monitor.
- `IslandSurface.qml` renders the island and loads the active content.
- `Controllers/IslandController.qml` owns the overlay registry, view priority,
  target dimensions, transient timers, and transition sequencing.
- `Config/Theme.qml` centralizes geometry, semantic surface and interaction
  colors, typography roles, view-aware shadows, and motion durations.
- `Config/Settings.qml` contains user-facing behavioral preferences such as
  optional workspace feedback and system-control limits.
- `Components/` contains low-level reusable visual primitives.
- `Controls/` combines primitives into reusable interactive controls.
- `Views/` contains the content for each island state.
- `Services/` owns system integration and shared state.
- `lock.qml` and `Lock/` are the lock screen. They run as their own
  Quickshell instance and reuse `Config/`, `Components/`, and the icons; see
  [Lock screen](#lock-screen).

## State model

The island is state driven:

```text
System event or user input
           ↓
        Service
           ↓
   IslandController
           ↓
Shape, size, and active Loader
```

Volume, brightness, and workspace feedback are transient. The most recent
event replaces the previous transient state and restarts its display timer.

PolicyKit, the application launcher, clipboard history, and the session menu
are modal. Modal states acquire keyboard focus, dim every screen, and take
priority over transient feedback. The tabbed views (Media, Calendar, Sound &
Display, Wi-Fi, Bluetooth, Battery, Timer) and the wallpaper switcher are
interactive overlays: they acquire keyboard focus and appear above fullscreen
windows, but deliberately do not dim the desktop. A click outside the island
closes them. The screenshot strip is the exception: its frozen screens take
every click, so it closes only with `Esc` or a right click. The timer's
"Time's up" alert and the padlock shown before
locking are small non-modal overlays.

At rest, `StatusService.qml` picks what shows beside the clock: one state on
the left (low battery, muted, a power profile other than Balanced) and one
activity on the right (a running timer, then playing media).

## Overlay registry

Every interactive view is an entry in the controller's `overlays` registry.
Each entry declares its service, whether it is open, how to close it, which
monitor hosts it, whether it is modal, whether it is a large panel, its radius,
and its target size. The controller keeps a single state for all of them:

- `activeOverlay`: the engaged overlay, from its request until its exit ends.
- `shapedOverlay`: the overlay whose shape the island currently has.
- `overlayContentVisible`: whether that overlay's content is revealed.

Only one overlay can be engaged at a time. When a service opens, the controller
asks every other service to close, then starts the shared transition. PolicyKit
takes priority: other overlays refuse to open while authentication is active.

Adding a view means adding its registry entry and its `Component` to
`overlayComponents` in `Island.qml`. The surface, scrim, input mask, and layer
are derived from the registry, so they need no per-view changes.

`currentView` uses strings (`"idle"`, `"volume"`, `"brightness"`,
`"workspace"`, `"overlay"`) rather than a QML enum, because Quickshell's hot
reload does not register new enum values.

## Morphing sequence

Large state changes use three phases so content does not stretch with the
surface:

```text
Current content fades out
          ↓
The empty island morphs
          ↓
New content fades in
```

Closing performs the same sequence in reverse. If an overlay closes before the
island has morphed, it returns to idle immediately. One controller timer steps
through these phases for every overlay; views only expose their content and
interactions.

## Surface and loaders

`IslandSurface.qml` keeps one loader for every view; overlay loaders are created
by a `Repeater` over the registry. Opacity determines which
content is visible, while `IslandController.targetSize` drives the animated
width and height. Keeping shape state in the controller prevents individual
views from controlling the panel geometry independently.

`IslandForm.qml` draws the black surface, battery border, radius, and shadow.
Compact states and large panels use different shadow tokens so the same
surface retains suitable depth as it morphs. `Settings.reduceMotion` scales
the shared duration tokens and disables decorative spring feedback without
removing confirmation timing.
Large rectangular states use a fixed maximum radius; compact states use half
their height to remain pill shaped.

## Services

Notable services include:

- `VolumeService.qml`: reactive PipeWire volume and mute state.
- `BrightnessService.qml`: selects `brightnessctl` or `ddcutil` from the
  focused Hyprland monitor. DDC writes are delayed to avoid flooding a display
  while dragging the slider.
- `WorkspaceService.qml`: reports focused-workspace changes and their monitor.
- `PolkitService.qml`: implements the graphical authentication agent.
- `AppLauncherService.qml`: controls launcher visibility and desktop-entry
  execution.
- `ClipboardService.qml`: reads `cliphist`, restores entries through
  `wl-copy`, and decodes visible image thumbnails into Quickshell's cache.
- `PowerMenuService.qml`: delays destructive session actions until their
  confirmation animation has closed, and hands Lock to `LockService.qml`.
- `LockService.qml`: turns the island into a padlock, then starts `lock.qml`
  unless a lock already answers on its IPC (`session lock`).
- `PowerProfileService.qml`: reads and sets the power profile through
  Quickshell's UPower service; its IPC opens the Battery tab.
- `TabsService.qml`: the tab list, the current and last tab, and the `tabs`
  IPC.
- `StatusService.qml`: the state and activity shown at rest.
- `TimerService.qml`: the countdown, its alarm sound, and the `timer` IPC.
- `KeepAwakeService.qml`: an idle inhibitor toggled from the Battery tab.
- `NotificationService.qml`: the notification daemon (Quickshell's
  `NotificationServer`), the queue of notices (grouped by app), do not
  disturb, and windows
  that asked for attention (Hyprland's `urgent` event, cleared when the
  window is focused or closed). The controller shows its notice as the
  `notice` base view when the island is otherwise at rest, on a monitor
  without a fullscreen window.
- `ScreenshotService.qml`: freezes every monitor with `grim` (uncompressed,
  about 60 ms), reads window and monitor geometry, and saves and copies the
  shot. `Views/ScreenshotCanvas.qml` shows one monitor's frozen image inside
  that monitor's island window, under the island, and cuts the shot from it
  with `grabToImage`.
- `MediaService.qml`: exposes connected MPRIS players, selects the active
  player, and forwards playback actions.
- `TimeService.qml`: the clock and date, always formatted in English.
- `WallpaperService.qml`: discovers images recursively, records monitor scope,
  and invokes `awww` after the island finishes its closing morph.
- `FocusService.qml`: releases keyboard focus held by modal layer-shell views.

## Focus restoration

The island's panel remains mapped permanently, unlike standalone launchers
such as Wofi. Merely asking Hyprland to focus the previous window can leave the
layer-shell surface holding the real keyboard focus, which appears as a hollow
cursor in terminal applications.

Before a modal opens, `FocusService.qml` stores its host monitor. After the
closing animation it briefly lowers only that panel from the top layer to the
bottom layer. This releases layer-shell keyboard focus without removing the
panel's exclusive zone, so tiled windows do not move. Hyprland then naturally
returns keyboard focus according to its normal focus policy, without forcing a
window or moving the pointer.

Session actions that replace the current interaction, such as locking,
suspending, restarting, or powering off, discard the saved focus instead.

## Fullscreen windows

Under a fullscreen window the island at rest is unmapped on that monitor, and
mapped again for anything it has to show (volume, brightness, an overlay).
Hyprland stops requesting frames from a covered surface, and a layer-shell
layer change only applies with the next frame, so an island that stayed
mapped could never rise from the top layer to the overlay layer. A newly
mapped surface starts on its layer, above the fullscreen window. Unmapping
also leaves nothing over fullscreen games and video.

## Multi-monitor behavior

`Island.qml` creates one panel for every `Quickshell.screens` entry. Services
record the focused monitor when opening a modal, and only the matching
controller becomes its host. The scrim appears on every monitor, but content
and exclusive keyboard focus remain on the host.

Brightness also uses monitor context: internal displays are mapped to
`brightnessctl`, while discovered external DDC/CI displays are addressed by
their I²C bus. Workspace feedback is shown on the monitor affected by the
workspace event.

## Option strips

The session menu uses `Controls/AnimatedOptionStrip.qml`. It provides mouse
selection, arrow, Tab, and vim navigation, labels, pressed feedback, and the
centered confirmation sequence. Destructive options (Restart, Power off) ask
to be pressed twice. An `immediate` option (Lock) skips the confirmation and
runs at once, since its own animation replaces it. Services execute the
selected action only after the visual closing transition completes. Power
profiles are a `SegmentedControl` in the Battery tab.

## Lock screen

`lock.qml` is started as its own Quickshell instance rather than living in
DIBAR. With the `ext-session-lock` protocol the compositor keeps the session
locked if the locking client dies, so a hot reload or a QML error in DIBAR
must never be able to take the lock down with it.

- `LockService.qml` (in DIBAR) morphs the island into a padlock through a
  `locking` overlay and closes its shackle, then runs
  `qs -p <shellDir>/lock.qml`, or the packaged Quickshell from `DIBAR_QS`.
  It first asks `lock ping` over IPC, so a running lock is never doubled.
- `LockContext.qml` holds the state shared by every monitor's surface: the
  password, the PAM check (`login` service), Caps Lock (read from
  `hyprctl devices`, as Qt's modifiers do not carry it), each monitor's
  wallpaper (from `awww query`), the music player, and the power commands.
- `LockSurface.qml` draws one monitor: the blurred wallpaper over a sharp
  copy (so unlocking clears to the desktop), the clock, the field, the pills
  along the bottom, and the padlock island in the same place DIBAR left it.
  The blur is rendered once at a quarter of the screen size and frozen into
  a texture; a live blur redid the whole effect on every animated frame.
- `lock.qml` engages the session lock only once `LockContext` knows the
  wallpapers (or after 0.8 s), and loads them synchronously, so the first
  locked frame is the final one. `DIBAR_LOCK_INSTANT=1` (from `session
  lockNow`, used before suspend) also skips the entrance fade.
- On success the padlock opens, the blur clears, and the island widens back
  to the clock width before the lock is released.
- `DIBAR_LOCK_PREVIEW=1` shows the surface in a window without locking, and
  the power buttons only log what they would run.

