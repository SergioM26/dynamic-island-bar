# Setup and system integration

This guide covers the system services used by DIBAR. For features and common
bindings, see the main [README](../README.md).

## Dependencies

DIBAR itself requires:

- Quickshell 0.3 or newer with PipeWire, UPower, Hyprland, Wayland, MPRIS,
  Bluetooth, Networking, PAM, and PolicyKit modules.

The remaining runtime dependencies are optional and only support their
corresponding features:

- PipeWire for volume control, output switching, and feedback; `pw-play` and
  the freedesktop sound theme for the timer's alarm.
- NetworkManager for the Wi-Fi tab and BlueZ for the Bluetooth tab.
- The Papirus-Dark icon theme for application icons (other themes are used
  as a fallback).
- `brightnessctl` for internal display brightness.
- `ddcutil` for external DDC/CI displays.
- `power-profiles-daemon` for power modes.
- `cliphist` and `wl-clipboard` for clipboard history.
- `awww` and a running `awww-daemon` for wallpaper selection.
- `grim` and `wl-clipboard` for screenshots.
- No other notification daemon, since DIBAR registers as one; turn off
  `enableNotifications` to keep mako, swaync, or dunst. `notify-send`
  (libnotify) is handy for scripts.
- A running PolicyKit daemon for authentication prompts.
- `hyprlock` only when `useBuiltinLock` is off and `lockCommand` uses it.
- A terminal emulator for terminal desktop entries. Ghostty is the default.

Package names and service setup vary by distribution.

## Home Manager

The flake exports `homeManagerModules.default`. Import it from your Home
Manager configuration and enable DIBAR:

```nix
programs.dibar = {
  enable = true;
  settings = {
    internalMonitorName = "eDP-1";
    uiScale = 1.0;
    enablePolkit = true;
    enableWorkspaceFeedback = false;
  };
};
```

The module translates its typed Nix options into `Config/Settings.qml` during
the package build. It installs `brightnessctl`, and conditionally installs
`ddcutil`, `cliphist`, `wl-clipboard`, `awww`, and the default Hyprlock command when
their corresponding settings require them. Additional runtime tools can be
declared explicitly:

```nix
programs.dibar.extraPackages = [ pkgs.ghostty ];
```

`programs.dibar.systemd.enable` is disabled by default. Start `dibar` from
Hyprland, or enable the user service only when your session activates and
exports its environment to `graphical-session.target`.

## User settings

Behavioral preferences live in `Config/Settings.qml`, separately from visual
values in `Config/Theme.qml`:

```qml
readonly property bool enableApplicationLauncher: true
readonly property bool enableClipboard: true
readonly property bool enablePowerMenu: true
readonly property bool enablePowerProfiles: true
readonly property bool enableMediaPlayer: true
readonly property bool enableWallpaperSwitcher: true
readonly property bool enablePolkit: true
readonly property bool enableExternalBrightness: true
readonly property bool enableScreenshots: true
readonly property bool enableNotifications: true

readonly property bool enableVolumeFeedback: true
readonly property bool enableBrightnessFeedback: true
readonly property bool enableWorkspaceFeedback: true

readonly property string internalMonitorName: "eDP-1"
readonly property real uiScale: 1.0
readonly property string displayFontFamily: "Inter"
readonly property string bodyFontFamily: "monospace"
readonly property bool reduceMotion: false
readonly property var terminalCommand: ["ghostty", "-e"]
readonly property var wallpaperDirectories: ["~/Pictures/Wallpapers"]
readonly property string wallpaperTransition: "grow"
readonly property real wallpaperTransitionDuration: 1.35
readonly property int wallpaperTransitionStep: 24
readonly property bool useBuiltinLock: true
readonly property var lockCommand: ["hyprlock"]
readonly property real maximumVolume: 1.5
readonly property real brightnessStep: 0.05
```

The first group enables complete features. A disabled IPC feature remains a
registered target but its actions become no-ops, so existing bindings do not
need to be removed. Disabling PolicyKit prevents DIBAR from registering its
authentication agent, and disabling external brightness prevents `ddcutil`
discovery and writes.

The feedback group controls only transient island views. For example, keep
workspace handling active without showing the workspace dots notice:

```qml
readonly property bool enableWorkspaceFeedback: false
```

Set `internalMonitorName` to the Hyprland name of the laptop display. You can
find it with `hyprctl monitors`; external displays continue to be discovered
through `ddcutil`.

Use `uiScale` to resize DIBAR independently from the compositor. Wayland and
Qt already account for the monitor scale configured in Hyprland, so this value
is a personal size adjustment rather than the monitor's scale factor. For
example, `0.9` makes the interface 10% smaller and `1.15` makes it 15% larger.
Panels are also limited to the logical space available on each monitor.

`displayFontFamily` controls clocks, values, and prominent labels, while
`bodyFontFamily` controls search fields and supporting text.
`displayFontFamily` defaults to Inter, which the Home Manager module installs
when it is selected; if Inter is missing, Qt falls back to another sans-serif
font. `bodyFontFamily` defaults to the generic monospace family. Set either to
an installed font family name to change it.

Set `reduceMotion` to `true` to shorten shape and content transitions and
disable the elastic selection feedback in the session menu. Confirmation delays remain in place so destructive actions do not
become easier to trigger accidentally.

To use Kitty for terminal desktop entries:

```qml
readonly property var terminalCommand: ["kitty", "-e"]
```

DIBAR has its own lock screen (`lock.qml`), used by default. Lock it from the
power menu, a shortcut, or hypridle with:

```bash
dibar ipc call session lock
```

so the island turns into the padlock first. `dibar-lock` starts the lock
directly, for when DIBAR is not running. In `hypridle.conf`:

```ini
general {
    lock_cmd = dibar ipc call session lock || dibar-lock
    # Before suspend: lock at once, without the padlock animation, which the
    # machine would interrupt by sleeping.
    before_sleep_cmd = dibar ipc call session lockNow || DIBAR_LOCK_INSTANT=1 dibar-lock
    # Wait until the lock is up before suspending; without it the desktop
    # shows for a moment on wake.
    inhibit_sleep = 3
}
```

To keep another locker, turn the built-in one off and set its command:

```qml
readonly property bool useBuiltinLock: false
readonly property var lockCommand: ["my-lock-command"]
```

## Starting DIBAR

Run the configuration directly while developing:

```bash
qs -p ~/.config/quickshell/shell.qml
```

Use your normal Hyprland startup configuration when you want DIBAR to start
with the session.

## PolicyKit

DIBAR is a graphical PolicyKit authentication agent; it does not replace the
system PolicyKit daemon. Only one graphical agent can be registered for a user
session.

Stop or remove the autostart entry for an existing agent such as
`hyprpolkitagent`. A basic manual check is:

```bash
systemctl --user stop hyprpolkitagent
pkexec true
```

The authentication prompt should appear inside the island. Password retries,
errors, cancellation, multi-monitor dimming, and focus restoration are handled
by DIBAR.

## Clipboard recording

`ClipboardService.qml` reads an existing `cliphist` database; it does not
record clipboard changes itself. Start one watcher for text and one for images:

```bash
wl-paste --type text --watch cliphist store
wl-paste --type image --watch cliphist store
```

Do not start duplicate watchers from multiple Hyprland configuration files.
The clipboard view decodes thumbnails only for visible image rows and stores
them in Quickshell's cache.

## Brightness

Internal displays use `brightnessctl`. Confirm that it detects a backlight
device and that the user has permission to change it.

External monitors use DDC/CI through `ddcutil`. Enable DDC/CI in the monitor's
on-screen settings, then verify discovery with:

```bash
ddcutil detect
```

The focused Hyprland monitor determines which backend receives a brightness
change. DDC displays are cached by I²C bus, and writes are delayed while
dragging to avoid excessive monitor communication.

## Power profiles

The power profile is chosen in the Battery tab, through Quickshell's UPower
integration, and expects `power-profiles-daemon` to be available. Performance
mode is displayed only when the system reports support for it. The
`powerProfiles` IPC target keeps `set` and `get`; its `open`, `close`, and
`toggle` open the Battery tab.

## Wallpapers

The wallpaper switcher recursively scans every directory listed in
`wallpaperDirectories`. Start `awww-daemon` with the Hyprland session before
using the view; DIBAR intentionally does not manage the daemon lifecycle.

Selecting an image applies it to every display. The default `grow` transition
begins at the center of the collapsed island after its closing morph, which
makes the wallpaper appear to expand out of DIBAR. Resize mode, transition,
duration, blending step, frame rate, and Bézier curve are configurable in
`Config/Settings.qml` or the corresponding Home Manager settings.

## IPC and bindings

Inspect the registered commands with:

```bash
qs ipc show
```

Common targets are:

```text
tabs                open <tab>, toggle <tab>, last, close
appLauncher
clipboard
wallpaperSwitcher
screenshot          open, region, window, screen, close
notifications       toggleDnd, enableDnd, disableDnd, dismiss, clear
powerMenu
session             lock, lockNow
media
timer               start <5m|90s|1h30m>, pause, resume, toggle, cancel
powerProfiles       set <profile>, get
keepAwake
brightness
```

The lock screen, a separate instance, answers `lock ping` when it runs.

The recommended Hyprland bindings are kept in the main
[README](../README.md).

## Troubleshooting

### PolicyKit reports that an agent already exists

Another graphical authentication agent is still running. Stop it and remove
its session autostart entry before restarting DIBAR.

### Clipboard history is empty

Confirm that the `wl-paste --watch cliphist store` processes are running and
that `cliphist list` returns entries.

### External brightness does not change

Run `ddcutil detect`, check that DDC/CI is enabled on the monitor, and verify
access to its I²C device.

### A terminal application does not launch

Desktop entries with `Terminal=true` use `terminalCommand` from
`Config/Settings.qml`. Confirm that the configured executable and its execute
argument are correct for the selected terminal.

