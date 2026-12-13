import QtQuick
import "../Config"
import "../Lock"
import "../Services"

// The island as a padlock, just before the lock screen takes over. The
// shackle starts open and snaps shut once the island has its shape.
Item {
    Padlock {
        anchors.centerIn: parent
        width: Theme.lockPadlockSize
        height: width
        open: !LockService.shut
        color: "#d0d0d0"
    }
}
