# DIBAR design

This document records the design direction for DIBAR: what the island shows,
how it moves, and how it is operated. It is the reference for new views and
for changes to existing ones. [ARCHITECTURE.md](ARCHITECTURE.md) covers how
the code is organized; this file covers what the result should look and feel
like.

Status: agreed direction, not yet fully implemented. The
[implementation order](#implementation-order) at the end tracks progress.

## Principles

1. **One surface.** Everything happens in a single island at the top center of
   the screen. There is no traditional bar and no separate popup windows.
2. **Calm at rest.** At rest the island shows the clock and, at most, one
   status icon and one activity. Anything else waits until the pointer
   hovers or a view is opened. Hidden information is never lost, only
   deferred.
3. **Every input is first class.** Keyboard and mouse can each reach
   everything without needing the other.
4. **Color means something.** Gray is the default, the accent marks the one
   live activity or the active choice, and red is reserved for urgent states.
5. **Motion explains change.** The island grows from what it was into what it
   becomes. It does not jump, and it changes shape once per event.

## Placement

The island is **attached** to the top edge of the screen. Its top corners blend
into the edge with concave "ears", and only the bottom corners are rounded.
Opening a view reads as a drawer coming down from the edge.

A floating variant (detached from the edge, fully rounded) may stay available
as a setting, but attached is the default and the one designs are made for.

### Screen corners

To make the island feel part of the screen rather than placed on top of it,
the four screen corners are rounded with small black concave corners (radius
about 14 px, the same as the island's ears). They are drawn by input-transparent
layer-shell windows, one set per monitor, and can be turned off in settings.
A full frame around the screen is not planned: it costs screen space and
competes with window borders.

## Color

- Surfaces stay black and gray, as today.
- One fixed **accent: amber `#f2b544`**. Amber was chosen because red and green
  already carry meaning (red: low battery, power off; green: charging), and an
  accent in either would be confused with those states. Amber also keeps high
  contrast on black at small sizes.
- The accent is fixed. It is not derived from the wallpaper: a sampled color
  can come out muddy or collide with the alert red, and it makes every view
  harder to keep legible.
- The accent is used for: the live activity at rest, the current workspace,
  the selected tab, selected options (power profile, toggles that are on),
  slider fills, and a faint key line around the island.
- Red (`#ff5a4e`) is used only for urgent states (low battery) and destructive
  actions (power off).

## Presentations

The island has these presentations, from smallest to largest.

### Rest

```
[ state ]  18:42  [ activity ]
```

- The clock is always centered. The two side slots have equal width so it
  does not shift.
- **Left slot, state:** one icon, the highest-priority state that is not
  normal:
  1. Low battery (red)
  2. Audio muted (gray)
  3. Power profile other than Balanced: Power Saver or Performance (gray)
- Keep awake is not shown at rest, only as a coffee cup in the hover bar
  while it is on.
- **Right slot, activity:** one item, highest priority first:
  1. Timer, drawn as a ring that empties, with no text
  2. Media playing, drawn as small animated bars in the accent color
- With nothing to show, the island is the clock alone.
- Clicking the island at rest opens the view of the shown activity, if any.

### Hover bar

Hovering the island expands it, after a short delay, into a bar where each part
opens its own view:

```
[ ● ● ○ ○ ]   [ 18:42  Thu 10 Dec ]   [ ⏱ ♪ 🔊 📶 ᛒ 🔋64% | ⏻ ]
 workspaces      clock and date          status icons    session
```

| Part | Click | Other |
| --- | --- | --- |
| Workspace dots | Switch to that workspace | |
| Clock and date | Open Calendar | |
| Media icon | Open Media | |
| Volume icon | Open Sound & Display | Shows the level (muted, none, low, high); right click toggles mute |
| Network icons | Open Connections | Wi-Fi (or Ethernet) shows signal or disconnected; Bluetooth is always shown as off, on, or connected, like Wi-Fi, so its tab is one click away |
| Battery icon | Open Battery | Shows the percentage, the profile icon when not Balanced, and a keep-awake icon when idle is disabled |
| ⏻ | Open Session | |

Layout and behavior:

- The groups take their natural width with equal gaps, so the bar stays
  balanced however many workspaces there are. The clock is therefore not
  exactly centered while hovered.
- There is one clock. It slides from the center of the resting island to its
  place in the bar with the island's spring, instead of cross-fading.
- The groups stay at their final positions while the island grows, and its
  edges reveal them. They fade with the same progress as the shape.
- Workspace dots show only the workspaces that exist on that monitor; the
  current one is a wider accent pill.
- Opening waits about 90 ms and closing about 260 ms, so passing over the
  island does not flicker.
- Scrolling over the island, at rest or hovered, changes the volume by
  `Settings.volumeStep`.

A running timer adds its ring and the time left before the media bars; it
opens the Timer tab.

### Feedback (transient)

Short-lived notices for volume, brightness, and workspace changes. Mute is shown
in the volume notice (muted icon, empty bar). The workspace notice shows the
same dots as the hover bar: it opens on the previous workspace and the accent
pill slides to the new one.

When a timer ends, the island shows "Time's up" with the ring pulsing and plays
the sound theme's alarm (up to three times). A click, Esc, Enter, or Space
dismisses it.

### Tabbed views

Seven views share a tab row in their header. Each tab has a number:

| Key | Tab | Contents |
| --- | --- | --- |
| 1 | Media | Artwork, title, artist, progress, controls |
| 2 | Calendar | Month grid, today in the accent color |
| 3 | Sound & Display | The current audio output as the hero (name, kind, volume) with a chooser to switch outputs, then output volume, microphone, brightness per monitor; its tab icon is a set of sliders, while the hover bar keeps the volume icon (it shows mute) as the way in |
| 4 | Wi-Fi | Connected network, radio switch, network list with password entry |
| 5 | Bluetooth | Connected device, radio switch, paired device list |
| 6 | Battery | Charge, time remaining, power profile selector, keep awake |
| 7 | Timer | A large ring with the time inside, presets, start / pause and cancel |

Details:

- **Audio output:** outputs get short names (Built-in audio, the monitor's
  name for HDMI, the device name for Bluetooth and USB) and an icon. The
  chooser shows only with more than one output. From the keyboard it is the
  row above the volume, where `h` / `l` switch the output; `o` switches to the
  next one from any row. The sound controls (output, chooser, volume,
  microphone) sit in one card, and Display (brightness) below it, so choosing
  an output reads as a sound setting only.
  The list holds node ids, since Bluetooth outputs disappear on disconnect.
- **Sound:** clicking the speaker or microphone icon next to its slider mutes
  it; the slider dims while muted. There is no separate mute button.
  Volume can go past 100% (`Settings.maximumVolume`): a tick marks 100%, and
  the boosted part fills red, in the tab and in the volume notice.
- **Wi-Fi and Bluetooth** are separate tabs, each opened by its hover-bar
  icon. The connected network or device is the hero with the radio switch;
  the list sits below.
- **Wi-Fi:** saved and open networks connect in one click; a new secured
  network asks for its password in place (Ctrl+H reveals it). A wrong
  password reopens the field and forgets the failed profile. Saved networks
  can be forgotten (asks twice). The hero shows whether there is internet or
  a sign-in page. Scanning runs only while the tab is shown, and the list is
  a snapshot refreshed every few seconds and frozen while typing a password,
  so rows do not move under the pointer. Hidden networks are not supported.
- **Lists of networks and devices** hold names or addresses, never the
  objects: networks and unpaired devices are deleted when scanning stops, and
  a list model holding a deleted object crashes Quickshell. Rows look their
  object up and disappear if it is gone.
- **Timer:** a large ring with the time inside, presets of 1, 5, 10, 15, 25,
  and 30 minutes, and round start / pause and cancel buttons. The time is set
  with the wheel over the minutes or the seconds, or typed like a microwave
  after Enter or a click on it (1 2 0 0 gives 12:00); j/k change it by a
  minute, also while running. The number keys type the time only while
  editing. Over IPC: `timer start 7m` (also `90s`, `1h30m`, or `10` for
  minutes), `pause`, `resume`, `toggle`, `cancel`, `dismiss`, `remaining`.
- **Battery:** the power profile is a three-way segmented control (Power Saver,
  Balanced, Performance), one click to change. Below it, a **Keep awake**
  toggle disables idle (screen dimming, lock, and suspend) until turned off,
  using Quickshell's idle inhibitor. It also gets an IPC target so it can be
  bound to a key.

The panel is a non-modal overlay owned by `TabsService`; a click outside closes
it. Over IPC, `qs ipc call tabs open <tab>` opens a tab, `tabs last` toggles the
panel on the last tab used (bind it to a key), and the existing `media` target
opens the Media tab. The old `powerProfiles` menu commands open the Battery
tab.

### Session

Opened from ⏻ in the hover bar. It is not a tab. It shows Lock, Suspend,
Restart, and Power off, and keeps the existing confirmation behavior.

### Lock screen

`lock.qml` runs as its own Quickshell instance, not inside DIBAR, so a reload
or an error in DIBAR can never leave the session locked or break the lock.
It reuses DIBAR's theme, icons, and island shape.

- Locking (the power menu, `session lock` over IPC) first turns the island
  into a padlock, whose shackle snaps shut; the lock then starts with the
  padlock in the same place, so it reads as one motion. Lock in the power
  menu skips the menu's own confirmation (centered icon, "Locking…") and
  runs the same command, so every way of locking looks the same. A second lock is never started while one runs (the
  lock answers `lock ping` over IPC).
- The wallpaper is blurred and dimmed. The clock and date sit in the middle,
  the password field below them; Caps Lock and a wrong password show as a
  line under the field (a wrong password also turns the border red and
  shakes it).
- The padlock reflects the field: gray at rest, amber while typing, red
  after a wrong password. On unlock it opens, the blur clears, and the
  island widens back into the clock before the lock goes away.
- Along the bottom edge: the music (only with a player; the one playing, or
  the last that played), Suspend / Restart / Power off (the last two ask
  twice), and the battery.
- Before suspend, `session lockNow` locks at once with no padlock morph and
  no entrance fade: the machine would sleep in the middle of the animation
  and finish it on wake. The lock only engages once it knows the wallpaper,
  so its first frame is already final.
- The password is checked with PAM's `login` service. `DIBAR_LOCK_PREVIEW=1`
  shows the lock in a window without locking, with the power buttons inert.

### Notifications

DIBAR is the notification daemon. One notice shows at a time, in the island,
on the focused monitor.

- A notification shows its icon (or the sender's picture), the app, the
  title, and one line of text, then leaves on its own after five seconds (or
  the app's own time, from three to ten). Hovering keeps it; a click opens
  it (its default action, else its app's window); a right click dismisses
  it. Other apps waiting show as `+1`.
- Notifications from one app join the one on screen, or waiting, as a
  single notice ("Zen · 5 new") showing the newest: a chat catching up after
  a while is one notice, not a minute of them. Later ones don't extend its
  time, so a busy chat can't hold the island open; a click or right click
  takes the whole group. Critical ones never join.
- Never over a fullscreen window (a presentation, a video, a game): it
  shows on another monitor, or waits until fullscreen ends. Critical ones
  (low battery) show anyway.
- A volume change or an open view takes the island first; the notice comes
  back after, and its time only runs while it is on screen.
- Do not disturb (Battery tab, or `notifications toggleDnd`) holds them back
  and counts them; the moon shows beside the clock. Critical ones still
  show.
- A window that asks for attention (a sign-in page another app opened)
  shows "needs attention · workspace N" with Go and dismiss, and stays until
  either. Until then a red dot sits beside the clock and its workspace dot
  is red.
- Later (step 2): a history tab, action buttons, and per-app levels (full,
  private, muted).

### Screenshots

Opened with `screenshot open` (Super+Shift+S). Every monitor is captured
before anything changes, so menus, tooltips, and hover states are kept, and
the still image covers each screen, dimmed. The island becomes a strip of
Region, Window, and Screen.

- Region: drag to select; the size shows beside it. The island fades out
  while dragging so it never covers what is chosen, and a click without a
  drag captures nothing.
- Window: the window under the pointer is lit; a click captures it.
- Screen: the screen under the pointer is lit; a click captures it.
- The shot is cut from the frozen image, so neither the island nor the
  dimming is in it, and the island in the picture is the one from the
  moment of the freeze. On the other screens the live island is hidden for
  the same reason.
- It is saved to `screenshotDirectory`, copied to the clipboard, and the
  island shows it for a moment ("Screenshot copied").
- No adjust-then-confirm step: it is one more step every time, and a wrong
  shot over a frozen screen is quick to repeat.

### Existing views

The launcher, clipboard history, wallpaper picker, PolicyKit authentication,
and feedback notices stay, each with its current shortcut. They follow the
same color and motion rules.

## Motion

- Size and corner changes use a **spring**, not fixed-duration easing, so an
  interrupted morph keeps its velocity instead of jumping. Target feel:
  response about 0.45 s, damping ratio about 0.75 (a slight overshoot).
- Content fades in once the shape is about a third of the way to its target,
  and fades out quickly before the shape shrinks.
- **One shape change per event.** Events that arrive close together (within
  about 300 ms) are merged into one change. A notice that replaces another
  swaps content without collapsing and regrowing the island.
- The existing reduced-motion factor still applies: with reduced motion, shapes
  change without overshoot and content cross-fades in place.

## Input

### Mouse

Covered in [Hover bar](#hover-bar): hover to reveal, click a part to open it,
right click the volume icon to mute, scroll to change the volume, click outside
to close.

Inside the views, the wheel works on anything that steps or slides: sliders
(by the same step as their keys; a touchpad moves them smoothly), the month in
Calendar, the power profile, the media player, and the wallpaper carousel. A
mouse wheel moves one step per notch; a touchpad swipe moves one step, and its
momentum is ignored. All of them use `Components/WheelArea.qml`, a MouseArea
over the control that passes clicks through, since `WheelHandler` does not get
the wheel inside some views.

### Keyboard

- One shortcut (for example `Super+Z`) opens the tabbed views on the last tab
  used.
- `1` to `7` jump to a tab; `Ctrl+Tab` and `Ctrl+Shift+Tab` cycle tabs.
- `Tab` moves focus inside the view; arrow keys adjust sliders and move in
  lists; `Enter` activates; `Esc` closes.
- Vim keys work wherever no text field takes them: `h` `j` `k` `l` as the
  arrows, `Shift+H` / `Shift+L` between tabs, and `q` to close. In Media,
  `h` / `l` change track and `j` / `k` change player.
- The focused row is highlighted only after the keyboard is used.
- Media, volume, and brightness keys keep working without the island; the
  island only reflects their state.

## Out of scope for now

- A single control-center "hub" panel. Replaced by the tabbed views.
- CPU, memory, and temperature graphs.
- Game controller input. A bridge reading the controller would need its own
  service, a new IPC to know when the island is open (so keys never reach
  another window), and care not to clash with Steam and games, which read the
  same controller. Existing tools (AntiMicroX, Makima, Steam's desktop
  layout) cannot tell when the island is open. The cost is high for little
  use, since a keyboard is almost always at hand.

## Implementation order

Each step is tested on the running shell and committed on its own.

1. [x] This document.
2. [x] Attached placement, screen corners, and spring motion.
3. [x] Accent token and the rest presentation with one state and one activity
   slot.
4. [x] Hover bar.
5. [x] Tabbed views, starting with those that already have services (Media,
   Sound, Battery), then Calendar and Connections.
   - [x] Tab frame, keyboard, and hover-bar clicks; Media moved into it.
   - [x] Battery: charge and time left, profile segmented control, keep awake
     (`qs ipc call keepAwake toggle`), shown in the hover bar while active.
   - [x] Sound: volume, microphone, and brightness per monitor; sliders fill
     with the accent, also in the feedback notices.
   - [x] Media: larger artwork, accent progress bar with seek, filled controls.
   - [x] Calendar: today as the hero (weekday, large day, ISO week) beside the
     month grid. Dates are in English whatever the system locale.
   - [x] Wi-Fi as its own tab (Connections split into Wi-Fi and Bluetooth).
   - [x] Bluetooth: connected device as the hero with its battery, paired
     devices, and new devices found while the tab is shown (pair, trust, and
     connect in one click). Devices that need a PIN or code confirmation
     must be paired once outside DIBAR, since it has no pairing agent.
6. [x] Mouse access to the launcher, clipboard, and wallpapers: a search
   icon in the hover bar opening the launcher, with Apps / Clipboard /
   Wallpapers inside it; the media bars stay in the hover bar (replacing the
   music icon) and open Media; `/` and `p` from the tabs.
   - [x] Search icon, and the three views restyled like the tabs: a title
     and mode icons as the header, a rounded search field, rounded rows,
     all 480 wide so switching changes only the height.
   - [x] Clipboard entries expand to show one entry in full (all the text,
     or the image as large as fits): the row's expand button, Space with
     an empty field, or Ctrl+P. Inside: j/k scroll, Up/Down move between
     entries, Enter copies, Esc / h / Space go back. The selected entry is
     loaded ahead, and images are decoded off the UI thread at the size
     shown.
   - [x] Media bars in the hover bar, in place of the music icon: amber and
     moving while playing, still and gray while paused, hidden with no player.
   - Dropped: `/` and `p` from the tabs. The global shortcuts (Super+R,
     Super+Shift+V) already work with the tabs open, and the mouse path is
     covered, so two tab-only keys would add little.
7. [x] Timer: its own tab, the ring at rest and in the hover bar, and the
   "Time's up" alert with sound.
   - Dropped: the game controller bridge (step 8). See
     [Out of scope for now](#out-of-scope-for-now).

The interactive prototype these decisions came from is kept outside the
repository.
