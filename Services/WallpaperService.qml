pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../Config"

Singleton {
    id: root

    property bool visible: false
    property bool loading: false
    property bool applyToAll: true
    property string hostMonitorName: ""
    property string currentWallpaperPath: ""
    property var wallpapers: []
    property string errorMessage: ""
    property string pendingPath: ""
    property string pendingMonitorName: ""
    property bool pendingApplyToAll: false

    function expandedDirectories(): var {
        const home = Quickshell.env("HOME") ?? ""
        return Settings.wallpaperDirectories.map(directory => {
            if (directory === "~")
                return home
            if (directory.startsWith("~/"))
                return home + directory.slice(1)
            return directory
        }).filter(directory => directory.length > 0)
    }

    function show(): void {
        if (!Settings.enableWallpaperSwitcher)
            return
        FocusService.capture()
        root.hostMonitorName = Hyprland.focusedMonitor?.name ?? ""
        root.visible = true
        FocusService.hold()
        root.refresh()
        queryProcess.exec(["awww", "query", "--json"])
    }

    function close(): void {
        root.visible = false
        FocusService.restoreDelayed()
    }

    function toggle(): void {
        if (root.visible)
            root.close()
        else
            root.show()
    }

    function refresh(): void {
        const directories = root.expandedDirectories()
        root.errorMessage = ""

        if (directories.length === 0) {
            root.wallpapers = []
            root.errorMessage = "No wallpaper directories configured"
            return
        }

        root.loading = true
        const command = [
            "sh", "-c",
            "for directory do "
                + "[ -d \"$directory\" ] || continue; "
                + "find \"$directory\" -type f \\( "
                + "-iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' "
                + "-o -iname '*.webp' -o -iname '*.avif' -o -iname '*.gif' "
                + "\\) -print; done",
            "wallpaper-scan"
        ].concat(directories)
        scanProcess.exec(command)
    }

    function parseWallpapers(output: string): void {
        const seen = ({})
        const parsed = []

        for (const rawLine of output.split("\n")) {
            const path = rawLine.trim()
            if (path.length === 0 || seen[path])
                continue
            seen[path] = true
            const fileName = path.slice(path.lastIndexOf("/") + 1)
            const dot = fileName.lastIndexOf(".")
            parsed.push({
                path: path,
                name: dot > 0 ? fileName.slice(0, dot) : fileName,
                fileName: fileName,
                url: "file://" + path.split("/").map(encodeURIComponent).join("/")
            })
        }

        parsed.sort((left, right) => left.name.localeCompare(right.name))
        root.wallpapers = parsed
        root.loading = false

        if (parsed.length === 0)
            root.errorMessage = "No wallpapers found"
    }

    function screenHeight(monitorName: string): real {
        for (let index = 0; index < Quickshell.screens.length; ++index) {
            const screen = Quickshell.screens[index]
            if (screen.name === monitorName)
                return screen.height
        }
        return 1080
    }

    function transitionPosition(monitorName: string): string {
        // The wallpaper is applied after the closing morph, when DIBAR has
        // returned to its idle geometry. Anchor the circle to that visible
        // island rather than to the carousel that has already disappeared.
        const islandCenter = Theme.islandTopMargin + Theme.idleHeight / 2
        const y = Math.max(0, Math.min(1,
            islandCenter / Math.max(1, root.screenHeight(monitorName))))
        return "0.5," + y.toFixed(6)
    }

    function parseQuery(output: string): void {
        try {
            const namespaces = JSON.parse(output)
            for (const namespace of Object.keys(namespaces)) {
                for (const display of namespaces[namespace]) {
                    if (display.name === root.hostMonitorName) {
                        root.currentWallpaperPath = display.displaying?.image ?? ""
                        return
                    }
                }
            }
        } catch (error) {
            console.warn("Unable to parse awww query:", error)
        }
    }

    function select(path: string): void {
        if (!Settings.enableWallpaperSwitcher || path.length === 0)
            return
        root.pendingPath = path
        root.pendingMonitorName = root.hostMonitorName
        root.pendingApplyToAll = root.applyToAll
        root.visible = false
        FocusService.restoreDelayed()
        applyDelay.restart()
    }

    function applyPending(): void {
        const path = root.pendingPath
        const monitorName = root.pendingMonitorName
        const allDisplays = root.pendingApplyToAll
        root.pendingPath = ""

        if (path.length === 0)
            return
        const command = [
            "awww", "img", path,
            "--resize", Settings.wallpaperResize,
            "--transition-type", Settings.wallpaperTransition,
            "--transition-duration", Settings.wallpaperTransitionDuration.toString(),
            "--transition-fps", Settings.wallpaperTransitionFps.toString(),
            "--transition-step", Settings.wallpaperTransitionStep.toString(),
            "--transition-bezier", Settings.wallpaperTransitionBezier
        ]

        if (!allDisplays && monitorName.length > 0)
            command.push("--outputs", monitorName)

        if (Settings.wallpaperTransition === "grow" || Settings.wallpaperTransition === "outer") {
            command.push("--transition-pos", root.transitionPosition(monitorName))
            command.push("--invert-y")
        }

        applyProcess.exec(command)
    }

    IpcHandler {
        target: "wallpaperSwitcher"

        function toggle(): void {
            root.toggle()
        }
        function open(): void {
            root.show()
        }
        function close(): void {
            root.close()
        }
        function refresh(): void {
            root.refresh()
        }
    }

    Process {
        id: scanProcess
        stdout: StdioCollector {
            onStreamFinished: root.parseWallpapers(text)
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && root.wallpapers.length === 0) {
                root.loading = false
                root.errorMessage = "Unable to scan wallpaper directories"
            }
        }
    }

    Process {
        id: applyProcess
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.errorMessage = "awww could not set the wallpaper"
                console.warn(root.errorMessage)
            }
        }
    }

    Process {
        id: queryProcess
        stdout: StdioCollector {
            onStreamFinished: root.parseQuery(text)
        }
    }

    Timer {
        id: applyDelay
        interval: Theme.contentTransitionDuration + Theme.morphDuration
        onTriggered: root.applyPending()
    }
}
