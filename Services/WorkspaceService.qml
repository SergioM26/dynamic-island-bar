pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root

    property string label: ""
    property string monitorName: ""
    property bool initialized: false

    signal workspaceActivated()

    // Workspaces on the focused workspace's monitor, for the notice's width.
    readonly property int monitorWorkspaceCount: Hyprland.workspaces.values
        .filter(workspace => workspace.id > 0
            && (workspace.monitor?.name ?? "") === root.monitorName).length

    function updateWorkspace(notify: bool): void {
        const workspace = Hyprland.focusedWorkspace
        if (!workspace)
            return

        root.label = workspace.id > 0
            ? workspace.id.toString()
            : workspace.name.replace(/^special:/, "")
        root.monitorName = workspace.monitor?.name
            ?? Hyprland.focusedMonitor?.name
            ?? ""

        if (notify)
            root.workspaceActivated()
    }

    // Hyprland configured in Lua only accepts Lua dispatchers, while classic
    // configs only accept the legacy form. The format is detected once from
    // which config file Hyprland would load.
    property bool luaConfig: false

    Process {
        running: true
        command: ["sh", "-c",
            "test -f \"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland.lua\""]
        onExited: exitCode => root.luaConfig = exitCode === 0
    }

    function focus(id: int): void {
        Hyprland.dispatch(root.luaConfig
            ? "hl.dsp.focus({ workspace = " + id + " })"
            : "workspace " + id)
    }

    Component.onCompleted: {
        updateWorkspace(false)
        initialized = true
    }

    Connections {
        target: Hyprland

        function onFocusedWorkspaceChanged() {
            root.updateWorkspace(root.initialized)
        }
    }
}
