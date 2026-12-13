import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pam
import "../Config"

// State shared by the lock surfaces of every monitor: the password being
// typed, the PAM check, Caps Lock, the wallpaper of each monitor, and the
// power actions.
Scope {
    id: root

    // Emitted once the unlock animation has played: release the lock.
    signal unlocked()

    property string password: ""
    property bool busy: false
    property bool failed: false
    property int failures: 0
    property bool capsLock: false
    property bool unlocking: false
    // Monitor name → wallpaper path, from awww.
    property var wallpapers: ({})
    property bool ready: false
    // Set when running as a preview: the power buttons only log.
    property bool preview: false
    // Set before suspend: no entrance animation, since nobody sees it, and
    // the screen must be final before the machine sleeps.
    property bool instant: false
    // True once the wallpapers are known, so the first locked frame is the
    // final one. A timer locks anyway if awww does not answer.
    // The player shown: the one playing, else the last one that played, so
    // pausing Spotify does not switch to a paused browser tab.
    property var player: null

    function pickPlayer(): void {
        const players = Mpris.players.values
        const playing = players.find(player => player.isPlaying)
        if (playing)
            root.player = playing
        else if (!players.includes(root.player))
            root.player = players[0] ?? null
    }

    function submit(): void {
        if (root.busy || root.unlocking || root.password.length === 0)
            return
        root.busy = true
        root.failed = false
        pam.start()
    }

    function edit(text: string): void {
        root.password = text
        root.failed = false
    }

    function clear(): void {
        root.password = ""
        root.failed = false
    }

    function wallpaperFor(screenName: string): string {
        return root.wallpapers[screenName] ?? Object.values(root.wallpapers)[0] ?? ""
    }

    function refreshCapsLock(): void {
        if (!capsProcess.running)
            capsProcess.running = true
    }

    // Takes any list: a command from a model arrives as a list-like object,
    // which a typed list<string> parameter turned into an empty command.
    function run(command: var): void {
        const args = Array.from(command, part => String(part))
        if (root.preview) {
            console.log("Lock preview: would run", args.join(" "))
            return
        }
        Quickshell.execDetached(args)
    }

    Connections {
        target: Mpris.players
        function onValuesChanged() { root.pickPlayer() }
    }

    Instantiator {
        model: Mpris.players

        Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { root.pickPlayer() }
        }
    }

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (this.responseRequired)
                this.respond(root.password)
        }

        onCompleted: result => {
            root.busy = false
            root.password = ""
            if (result === PamResult.Success) {
                root.unlocking = true
                unlockTimer.start()
            } else {
                root.failed = true
                root.failures++
            }
        }

        onError: error => {
            root.busy = false
            root.password = ""
            root.failed = true
            root.failures++
            console.warn("Lock: PAM error", PamError.toString(error))
        }
    }

    // Lets the padlock open and the blur clear before the lock goes away.
    Timer {
        id: unlockTimer
        interval: Theme.lockFadeDuration + 280
        onTriggered: root.unlocked()
    }

    // Caps Lock is not in Qt's key modifiers; Hyprland reports it per keyboard.
    Process {
        id: capsProcess
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(this.text).keyboards ?? []
                    const main = keyboards.filter(keyboard => keyboard.main)
                    root.capsLock = (main.length > 0 ? main : keyboards)
                        .some(keyboard => keyboard.capsLock)
                } catch (error) {
                    root.capsLock = false
                }
            }
        }
    }

    // "eDP-1: 1920x1200, scale: 1, currently displaying: image: /path"
    Process {
        id: wallpaperProcess
        command: ["awww", "query"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const found = {}
                for (const line of this.text.split("\n")) {
                    const match = line.match(/^\s*:?\s*([^:\s]+):.*image:\s*(.+)$/)
                    if (match)
                        found[match[1]] = match[2].trim()
                }
                root.wallpapers = found
                root.ready = true
            }
        }
        onExited: root.ready = true
    }

    Timer {
        interval: 800
        running: !root.ready
        onTriggered: root.ready = true
    }

    Component.onCompleted: {
        root.refreshCapsLock()
        root.pickPlayer()
    }
}
