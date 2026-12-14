<div align="center">

# DIBAR

### A dynamic island bar built with Quickshell for Hyprland

A clock at rest, a row of controls on hover, and seven tabs for media,
calendar, sound, Wi-Fi, Bluetooth, battery, and a timer, all in one surface
that morphs between them.

<p>
  <img src="https://img.shields.io/badge/Quickshell-0.3%2B-111111?style=flat-square" alt="Quickshell 0.3+">
  <img src="https://img.shields.io/badge/Hyprland-Wayland-111111?style=flat-square" alt="Hyprland and Wayland">
  <img src="https://img.shields.io/badge/UI-QML-111111?style=flat-square" alt="QML UI">
  <img src="https://img.shields.io/badge/Multi--monitor-ready-111111?style=flat-square" alt="Multi-monitor ready">
</p>

<p>
  <a href="#features">Features</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#recommended-bindings">Bindings</a> ·
  <a href="#lock-screen">Lock screen</a> ·
  <a href="#gallery">Gallery</a> ·
  <a href="#documentation">Documentation</a>
</p>

<img src="./Screenshots/demo.gif" alt="DIBAR moving between its tabs, the launcher, clipboard, wallpapers, and the hover bar" width="720">

<sub>Inspired by <strong>@saneAspect</strong> and <strong>@Gakuseei</strong>.</sub>

</div>

## Features

<table>
  <tr>
    <td width="50%">
      <strong>At rest and on hover</strong><br>
      A clock with one state icon (low battery, muted, power profile) and one
      activity (a running timer, playing music). Hovering reveals workspaces,
      media, volume, network, Bluetooth, and battery; each opens its tab.
    </td>
    <td width="50%">
      <strong>Seven tabs</strong><br>
      Media, Calendar, Sound &amp; Display, Wi-Fi, Bluetooth, Battery, and
      Timer, opened with one shortcut and switched with <code>1</code>–<code>7</code>.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Sound and displays</strong><br>
      Choose the audio output (speakers, HDMI, Bluetooth), volume up to 150%,
      microphone, laptop brightness, and external monitors over DDC/CI.
    </td>
    <td width="50%">
      <strong>Network and devices</strong><br>
      Connect to Wi-Fi networks with an inline password field, and pair,
      connect, and see the battery of Bluetooth devices.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Media and timer</strong><br>
      MPRIS controls with artwork, seeking, and player switching. A timer with
      presets, typed or scrolled times, and a "Time's up" alert with sound.
    </td>
    <td width="50%">
      <strong>Search and clipboard</strong><br>
      App launcher, cliphist history with full text and image previews, and a
      wallpaper carousel, switched from one search header.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Session and power</strong><br>
      Its own lock screen (the island becomes a padlock), suspend, restart,
      and power off (asking twice for the last two), power profiles, and keep
      awake.
    </td>
    <td width="50%">
      <strong>Screenshots</strong><br>
      The screen freezes first, menus and hover states included; then pick a
      region, a window, or a screen. Saved and copied at once.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Notifications</strong><br>
      DIBAR is the notification daemon: notices enter the island and leave
      on their own, never over a fullscreen window. Do not disturb, and a
      notice with Go when a window asks for attention.
    </td>
    <td width="50%">
      <strong>Desktop integration</strong><br>
      A PolicyKit prompt, volume, brightness, and workspace notices that also
      show over fullscreen windows, focus restoration, and multi-monitor
      behavior.
    </td>
    </td>
  </tr>
</table>

Everything works from the keyboard, including vim keys (`h` `j` `k` `l`,
`Shift+H` / `Shift+L` between tabs, `q` to close), and the mouse wheel adjusts
any slider, month, profile, or carousel.

## Quick start

Install the packaged shell with Nix:

```bash
nix profile install github:SergioM26/dynamic-island-bar
dibar
```

This installs the stable `dibar` command used both to start the shell and to
address its IPC endpoints. Avoid starting it while another DIBAR instance is
running. The profile package uses the bundled defaults; clone the source when
you want to edit `Config/Settings.qml` directly.

For a configurable Home Manager installation, add DIBAR as a flake input:

```nix
inputs.dibar = {
  url = "github:SergioM26/dynamic-island-bar";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then import and configure its module in your Home Manager configuration:

```nix
{
  imports = [ inputs.dibar.homeManagerModules.default ];

  programs.dibar = {
    enable = true;

    settings = {
      internalMonitorName = "eDP-1";
      uiScale = 1.0;
      displayFontFamily = "Inter";
      bodyFontFamily = "monospace";
      reduceMotion = false;
      enableMediaPlayer = true;
      enableWallpaperSwitcher = true;
      wallpaperDirectories = [ "~/Pictures/Wallpapers" ];
      enableWorkspaceFeedback = true;
      maximumVolume = 1.5;
      terminalCommand = [ "ghostty" "-e" ];
      useBuiltinLock = true;
    };

    # Optional; DIBAR can instead be started from Hyprland.
    systemd.enable = false;
  };
}
```

The module builds a package with the selected settings and installs the
command-line tools required by enabled clipboard, brightness, wallpaper, and
lock features. It does not create keyboard bindings.

To preview DIBAR without installing it:

```bash
nix run github:SergioM26/dynamic-island-bar
```

To develop or customize the source configuration:

```bash
git clone https://github.com/SergioM26/dynamic-island-bar.git
cd dynamic-island-bar
nix develop
qs -p .
```

The development shell provides Quickshell and the optional command-line tools
used by the current features. Leaving it with `exit` does not modify the
system globally.

You can also build the immutable package without running it:

```bash
nix build .
./result/bin/dibar
```

For a traditional setup, place the project in your Quickshell configuration
directory and run:

```bash
qs -p ~/.config/quickshell/shell.qml
```

> [!IMPORTANT]
> DIBAR includes its own graphical PolicyKit agent. Disable other agents such
> as `hyprpolkitagent` before starting it.

<details>
<summary><strong>Requirements</strong></summary>

Required for a manual source installation (the Nix package provides
Quickshell automatically):

- Quickshell 0.3 or newer with PipeWire, UPower, Hyprland, Wayland, and
  PolicyKit support.

Optional, depending on the enabled features:

- PipeWire for volume control and output switching; `pw-play` and the
  freedesktop sound theme for the timer's alarm.
- NetworkManager for Wi-Fi and BlueZ for Bluetooth.
- The Papirus-Dark icon theme for application icons (other themes work as a
  fallback).
- `brightnessctl` for laptop brightness.
- `ddcutil` for external-monitor brightness.
- `power-profiles-daemon` for power modes.
- `cliphist` and `wl-clipboard` for clipboard history.
- `awww` and a running `awww-daemon` for wallpaper selection.
- `grim` and `wl-clipboard` for screenshots.
- No other notification daemon (mako, swaync, dunst) running, unless
  `enableNotifications` is off.
- A PolicyKit daemon for authentication prompts.
- `hyprlock` only if you turn off the built-in lock (`useBuiltinLock`).
- A terminal emulator for desktop entries marked as terminal applications
  (Ghostty by default).

</details>

For clipboard watchers, PolicyKit, DDC/CI, and dependency notes, see
[Setup and system integration](docs/SETUP.md).

Common behavior such as workspace feedback, terminal and lock commands,
maximum volume, UI scale, and brightness step can be changed in
`Config/Settings.qml`.

## Recommended bindings

The following examples use Hyprland's Lua configuration and the packaged
`dibar` command. A traditional `~/.config/quickshell` installation can replace
`dibar` with `qs`; another source location must also pass its `-p` path.

```lua
hl.bind(mainMod .. " + Z",
    hl.dsp.exec_cmd("dibar ipc call tabs last"))

hl.bind(mainMod .. " + R",
    hl.dsp.exec_cmd("dibar ipc call appLauncher toggle"))

hl.bind(mainMod .. " + SHIFT + V",
    hl.dsp.exec_cmd("dibar ipc call clipboard toggle"))

hl.bind(mainMod .. " + W",
    hl.dsp.exec_cmd("dibar ipc call wallpaperSwitcher toggle"))

hl.bind(mainMod .. " + Escape",
    hl.dsp.exec_cmd("dibar ipc call powerMenu toggle"))

hl.bind(mainMod .. " + L",
    hl.dsp.exec_cmd("dibar ipc call session lock"))

hl.bind(mainMod .. " + SHIFT + S",
    hl.dsp.exec_cmd("dibar ipc call screenshot open"))

hl.bind("XF86MonBrightnessUp",
    hl.dsp.exec_cmd("dibar ipc call brightness increase"),
    { locked = true, repeating = true })

hl.bind("XF86MonBrightnessDown",
    hl.dsp.exec_cmd("dibar ipc call brightness decrease"),
    { locked = true, repeating = true })
```

<details>
<summary><strong>Additional IPC actions</strong></summary>

```bash
# Tabs: media, calendar, sound, wifi, bluetooth, battery, timer
dibar ipc call tabs open calendar
dibar ipc call tabs toggle media
dibar ipc call tabs last
dibar ipc call tabs close

# Media
dibar ipc call media playPause
dibar ipc call media previous
dibar ipc call media next

# Timer: 5m, 90s, 1h30m, or a bare number of minutes
dibar ipc call timer start 25m
dibar ipc call timer toggle
dibar ipc call timer cancel
dibar ipc call timer remaining

# Power profile: power-saver, balanced, performance
dibar ipc call powerProfiles set performance
dibar ipc call powerProfiles get

# Keep awake
dibar ipc call keepAwake toggle

# Lock (the island turns into a padlock first); lockNow skips the animation,
# for before_sleep_cmd; dibar-lock locks without DIBAR
dibar ipc call session lock
dibar ipc call session lockNow

# Screenshot: open (Region), or straight into one mode
dibar ipc call screenshot open
dibar ipc call screenshot window
dibar ipc call screenshot screen

# Notifications
dibar ipc call notifications toggleDnd
dibar ipc call notifications dismiss
dibar ipc call notifications clear

# Search views and session
dibar ipc call appLauncher open
dibar ipc call clipboard open
dibar ipc call wallpaperSwitcher refresh
dibar ipc call powerMenu open
```

Every view with `open` also has `close` and `toggle`.

</details>

## Controls

| Key | Action |
| :--- | :--- |
| `1`–`7` | Jump to a tab |
| `Ctrl+Tab` / `Shift+H` / `Shift+L` | Previous or next tab |
| Arrows or `h` `j` `k` `l` | Move between rows; adjust sliders and choices |
| `Tab` / `Shift+Tab` | Move forward or backward |
| `Enter` / `Space` | Activate the selected option |
| `Esc` / `q` | Close (`Esc` first leaves a text field) |

Per view:

- **Media:** `Space` plays or pauses, `h` / `l` change track, `j` / `k`
  change player.
- **Sound & Display:** `Space` or `m` mutes the row; on the output chooser
  `h` / `l` switch the output, and `o` does it from any row.
- **Timer:** `Enter` or a click types the time like a microwave (`1 2 0 0` is
  12:00), `Space` starts or pauses, `j` / `k` change it by a minute, `x`
  cancels.
- **Clipboard:** `Delete` removes an entry; `Space` on an empty search or
  `Ctrl+P` expands it to show all of it.
- **Wallpapers:** move through the carousel and `Enter` applies the image to
  every display.
- **Power menu:** Restart and Power off ask to be pressed twice.
- **Screenshot:** `h` / `l` or `1`–`3` choose Region, Window, or Screen;
  `Enter` captures the window or screen under the pointer; `Esc` or a right
  click cancels.

The mouse works throughout: hover, click, and the wheel over sliders, months,
profiles, players, and the wallpaper carousel.

## Lock screen

<p align="center">
  <img src="./Screenshots/lock.png" alt="DIBAR lock screen: blurred wallpaper, clock, password field, music, power buttons, and battery" width="820">
</p>

DIBAR has its own lock screen. Locking turns the island into a padlock, and
the lock takes over with the padlock in the same place.

- The wallpaper blurred and dimmed, the clock and date, and the password
  field, checked with PAM's `login` service.
- The padlock follows the field: gray at rest, amber while typing, red after
  a wrong password, which also shakes the field. It opens when you unlock.
- A line under the field warns when Caps Lock is on.
- The music (only with a player), Suspend / Restart / Power off (the last two
  ask twice), and the battery.
- It runs as its own Quickshell instance (`lock.qml`), so a reload or an
  error in DIBAR can never leave you locked out.

Lock with `dibar ipc call session lock` (the power menu does the same), or
with `dibar-lock` when DIBAR is not running. For hypridle, lock instantly
before suspending and wait until the lock is up, or the desktop or the lock's
entrance shows on wake:

```ini
general {
    lock_cmd = dibar ipc call session lock || dibar-lock
    before_sleep_cmd = dibar ipc call session lockNow || DIBAR_LOCK_INSTANT=1 dibar-lock
    inhibit_sleep = 3
}
```

`lockNow` locks at once, without the padlock animation, so the lock screen is
already still when the machine sleeps; idle locking and shortcuts keep the
animation.

`useBuiltinLock = false` goes back to `lockCommand` (hyprlock by default).

## Gallery

<table>
  <tr>
    <td colspan="2" align="center">
      <img src="./Screenshots/hover.png" alt="Hover bar"><br>
      <sub><strong>Hover</strong> — search, keep awake, clock and date, media, volume, network, Bluetooth, battery, power</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/idle.png" alt="Clock at rest with media bars"><br>
      <sub><strong>At rest</strong> — clock and the music playing</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/idle-timer.png" alt="Clock at rest with a timer ring"><br>
      <sub><strong>At rest</strong> — a running timer</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/volume.png" alt="Volume notice"><br>
      <sub><strong>Volume</strong> — notice while changing it</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/brightness.png" alt="Brightness notice"><br>
      <sub><strong>Brightness</strong> — notice while changing it</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/media.png" alt="Media tab"><br>
      <sub><strong>Media</strong> — artwork, seeking, and players</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/calendar.png" alt="Calendar tab"><br>
      <sub><strong>Calendar</strong> — today and the month</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/sound.png" alt="Sound and Display tab"><br>
      <sub><strong>Sound &amp; Display</strong> — output, volume, microphone, brightness</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/bluetooth.png" alt="Bluetooth tab"><br>
      <sub><strong>Bluetooth</strong> — devices and their battery</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/battery.png" alt="Battery tab"><br>
      <sub><strong>Battery</strong> — charge, power profile, keep awake</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/timer.png" alt="Timer tab"><br>
      <sub><strong>Timer</strong> — presets, typed or scrolled times</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/launcher.png" alt="Application launcher"><br>
      <sub><strong>Apps</strong> — search installed applications</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/clipboard.png" alt="Clipboard history"><br>
      <sub><strong>Clipboard</strong> — text and image history</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/wallpapers.png" alt="Wallpaper carousel"><br>
      <sub><strong>Wallpapers</strong> — pick and apply a wallpaper</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/power.png" alt="Power menu"><br>
      <sub><strong>Power</strong> — lock, suspend, restart, power off</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/authentication.png" alt="PolicyKit prompt"><br>
      <sub><strong>Authentication</strong> — the PolicyKit prompt</sub>
    </td>
    <td width="50%"></td>
  </tr>
</table>

## Documentation

<table>
  <tr>
    <td width="50%">
      <a href="docs/SETUP.md"><strong>Setup and system integration</strong></a><br>
      Dependencies, PolicyKit, clipboard recording, DDC/CI, IPC, and
      troubleshooting.
    </td>
    <td width="50%">
      <a href="docs/ARCHITECTURE.md"><strong>Architecture</strong></a><br>
      Project structure, state priority, transitions, services, focus
      restoration, and multi-monitor behavior.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <a href="docs/DESIGN.md"><strong>Design</strong></a><br>
      Design direction: presentations, color, motion, and keyboard and mouse
      input.
    </td>
    <td width="50%"></td>
  </tr>
</table>

## Credits

Interface icons are provided by [Lucide](https://lucide.dev/) under the ISC
License. The corresponding license is included in
`Assets/Icons/lucide/LICENSE`.

## License

DIBAR is released under the [MIT License](LICENSE).

Lucide icons retain their respective license, included in
[`Assets/Icons/lucide/LICENSE`](Assets/Icons/lucide/LICENSE).

<div align="center">
  <sub>Built with Quickshell, QML, and Hyprland.</sub>
</div>
