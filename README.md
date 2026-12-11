<div align="center">

# DIBAR

### A dynamic island bar built with Quickshell for Hyprland

DIBAR morphs between compact views for system controls, search,
authentication, media, and desktop feedback.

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
  <a href="#gallery">Gallery</a> ·
  <a href="#documentation">Documentation</a>
</p>

<img src="./Screenshots/launcher.png" alt="DIBAR application launcher" width="900">

<sub>Inspired by <strong>@saneAspect</strong> and <strong>@Gakuseei</strong>.</sub>

</div>

## Features

<table>
  <tr>
    <td width="50%">
      <strong>System controls</strong><br>
      PipeWire volume up to 150%, mute state, contextual laptop brightness,
      and external DDC/CI display control.
    </td>
    <td width="50%">
      <strong>Search and clipboard</strong><br>
      Native desktop-entry search plus cliphist text history, image previews,
      filtering, restoration, and deletion.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Session and power</strong><br>
      Lock, suspend, restart, power off, and reactive power-profile selection.
    </td>
    <td width="50%">
      <strong>Desktop integration</strong><br>
      PolicyKit authentication, workspace feedback, battery state, focus
      restoration, and multi-monitor modal behavior.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Media playback</strong><br>
      On-demand controls for MPRIS-compatible apps such as Spotify and web
      browsers, with artwork, scrolling metadata, and player switching.
    </td>
    <td width="50%">
      <strong>Adaptive interface</strong><br>
      A shared island surface with compact layouts, wallpaper selection, and
      sequential content → shape → content transitions between views.
    </td>
  </tr>
</table>

The media player opens only when requested and never interrupts playback
automatically.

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
      displayFontFamily = "monospace";
      bodyFontFamily = "monospace";
      reduceMotion = false;
      enableMediaPlayer = true;
      enableWallpaperSwitcher = true;
      wallpaperDirectories = [ "~/Pictures/Wallpapers" ];
      enableWorkspaceFeedback = false;
      maximumVolume = 1.5;
      terminalCommand = [ "ghostty" "-e" ];
      lockCommand = [ "hyprlock" ];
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

- PipeWire for volume control.
- `brightnessctl` for laptop brightness.
- `ddcutil` for external-monitor brightness.
- `power-profiles-daemon` for power modes.
- `cliphist` and `wl-clipboard` for clipboard history.
- `awww` and a running `awww-daemon` for wallpaper selection.
- A PolicyKit daemon for authentication prompts.
- `hyprlock` for the default lock action.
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
hl.bind(mainMod .. " + R",
    hl.dsp.exec_cmd("dibar ipc call appLauncher toggle"))

hl.bind(mainMod .. " + SHIFT + V",
    hl.dsp.exec_cmd("dibar ipc call clipboard toggle"))

hl.bind(mainMod .. " + Escape",
    hl.dsp.exec_cmd("dibar ipc call powerMenu toggle"))

hl.bind(mainMod .. " + P",
    hl.dsp.exec_cmd("dibar ipc call powerProfiles toggle"))

hl.bind(mainMod .. " + M",
    hl.dsp.exec_cmd("dibar ipc call media toggle"))

hl.bind(mainMod .. " + W",
    hl.dsp.exec_cmd("dibar ipc call wallpaperSwitcher toggle"))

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
dibar ipc call appLauncher open
dibar ipc call appLauncher close
dibar ipc call clipboard open
dibar ipc call clipboard close
dibar ipc call powerMenu open
dibar ipc call powerMenu close
dibar ipc call powerProfiles open
dibar ipc call powerProfiles close
dibar ipc call media open
dibar ipc call media close
dibar ipc call media playPause
dibar ipc call media previous
dibar ipc call media next
dibar ipc call wallpaperSwitcher open
dibar ipc call wallpaperSwitcher close
dibar ipc call wallpaperSwitcher refresh
```

</details>

## Controls

| Key | Action |
| :--- | :--- |
| `Arrow keys` | Move through available options or results |
| `Tab` / `Shift+Tab` | Move forward or backward |
| `Enter` / `Space` | Activate the selected option |
| `Escape` | Close the active interactive view |
| `Delete` | Remove the selected clipboard entry |

In the media player, `Ctrl+Left`/`Ctrl+Right` change tracks,
`Tab`/`Shift+Tab` switch players, and `Space` toggles playback.

In the wallpaper switcher, the arrow keys move through the gallery and `Enter`
applies the selected image to every display.

Mouse hover and click are supported throughout the interactive views.

## Gallery

<table>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/idle.png" alt="Idle clock"><br>
      <sub><strong>Idle</strong> — clock</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/idleHovered.png" alt="Expanded idle view"><br>
      <sub><strong>Idle + hover</strong> — clock and date</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/volume.png" alt="Volume control"><br>
      <sub><strong>Volume</strong> — level, percentage, and mute</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/brightness.png" alt="Brightness control"><br>
      <sub><strong>Brightness</strong> — contextual display control</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/clipboard.png" alt="Clipboard history"><br>
      <sub><strong>Clipboard</strong> — searchable text and images</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/authentication.png" alt="PolicyKit authentication"><br>
      <sub><strong>Authentication</strong> — integrated PolicyKit prompt</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="./Screenshots/session.png" alt="Session menu"><br>
      <sub><strong>Session</strong> — lock, suspend, restart, and power off</sub>
    </td>
    <td width="50%" align="center">
      <img src="./Screenshots/powerProfiles.png" alt="Power profiles"><br>
      <sub><strong>Power profiles</strong> — saver, balanced, and performance</sub>
    </td>
  </tr>
</table>

The application launcher is shown in the hero image at the top of this page.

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
      Design direction: presentations, color, motion, and keyboard, mouse,
      and controller input.
    </td>
    <td width="50%"></td>
  </tr>
</table>

## Roadmap

- Workspace selector in the expanded idle view.
- Battery percentage and Wi-Fi status in the expanded idle view.
- Calendar.
- Animated preview.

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
