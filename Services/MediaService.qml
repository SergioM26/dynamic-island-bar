pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../Config"

Singleton {
    id: root

    // Media is a tab of the tabbed views; it is visible while that tab shows.
    readonly property bool visible: TabsService.visible && TabsService.currentTab === "media"
    readonly property string hostMonitorName: TabsService.hostMonitorName
    property int selectedIndex: 0
    readonly property var players: Mpris.players.values
    readonly property int playerCount: players.length
    readonly property var player: playerCount > 0
        ? players[Math.max(0, Math.min(selectedIndex, playerCount - 1))]
        : null

    function selectPreferredPlayer(): void {
        if (root.playerCount === 0) {
            root.selectedIndex = 0
            return
        }

        for (let index = 0; index < root.playerCount; ++index) {
            if (root.players[index].isPlaying) {
                root.selectedIndex = index
                return
            }
        }

        root.selectedIndex = Math.min(root.selectedIndex, root.playerCount - 1)
    }

    function show(): void {
        if (!Settings.enableMediaPlayer)
            return

        root.selectPreferredPlayer()
        TabsService.show("media")
    }

    function close(): void {
        if (root.visible)
            TabsService.close()
    }

    function toggle(): void {
        if (root.visible)
            root.close()
        else
            root.show()
    }

    function selectOffset(offset: int): void {
        if (root.playerCount < 2)
            return

        root.selectedIndex = (root.selectedIndex + offset + root.playerCount)
            % root.playerCount
    }

    function playPause(): void {
        if (root.player?.canTogglePlaying)
            root.player.togglePlaying()
    }

    function previous(): void {
        if (root.player?.canGoPrevious)
            root.player.previous()
    }

    function next(): void {
        if (root.player?.canGoNext)
            root.player.next()
    }

    onPlayersChanged: {
        if (root.playerCount === 0)
            root.selectedIndex = 0
        else if (root.selectedIndex >= root.playerCount)
            root.selectedIndex = root.playerCount - 1
    }

    IpcHandler {
        target: "media"

        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function close(): void { root.close() }
        function playPause(): void { root.playPause() }
        function next(): void { root.next() }
        function previous(): void { root.previous() }
    }
}
