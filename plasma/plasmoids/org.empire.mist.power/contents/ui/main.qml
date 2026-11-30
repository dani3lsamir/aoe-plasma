/*
    Empire Power — one icon at the very end of the bar, one native menu:
    Lock · Sleep · Log Out · Restart · Shut Down

    Why not the native Lock/Logout widget: it puts one icon per action in the
    panel. The design asks for a single icon with a menu. The actions call
    Plasma's own SessionManagement (the backend of Lock/Logout and Kickoff),
    so the usual confirmation screen and its countdown still apply.
*/
import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.sessions as Sessions

PlasmoidItem {
    id: root

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    // Take the full bar thickness like the native task manager does (no panel
    // margins), so the hover highlight lines up with the app icons'.
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    toolTipMainText: i18n("Power")

    Sessions.SessionManagement {
        id: session
    }

    PlasmaExtras.Menu {
        id: menu

        // Top bar: open below the icon, right-aligned so it stays on screen.
        // (Follows the bar if it is moved to another edge.)
        placement: {
            switch (Plasmoid.location) {
            case PlasmaCore.Types.BottomEdge: return PlasmaExtras.Menu.TopPosedRightAlignedPopup;
            case PlasmaCore.Types.LeftEdge: return PlasmaExtras.Menu.RightPosedBottomAlignedPopup;
            case PlasmaCore.Types.RightEdge: return PlasmaExtras.Menu.LeftPosedBottomAlignedPopup;
            default: return PlasmaExtras.Menu.BottomPosedRightAlignedPopup;
            }
        }

        PlasmaExtras.MenuItem {
            text: i18n("Lock")
            icon: "system-lock-screen"
            visible: session.canLock
            onClicked: session.lock()
        }
        PlasmaExtras.MenuItem {
            text: i18n("Sleep")
            icon: "system-suspend"
            visible: session.canSuspend
            onClicked: session.suspend()
        }
        PlasmaExtras.MenuItem {
            text: i18n("Log Out…")
            icon: "system-log-out"
            visible: session.canLogout
            onClicked: session.requestLogout()
        }
        PlasmaExtras.MenuItem {
            separator: true
        }
        PlasmaExtras.MenuItem {
            text: i18n("Restart…")
            icon: "system-reboot"
            visible: session.canReboot
            onClicked: session.requestReboot()
        }
        PlasmaExtras.MenuItem {
            text: i18n("Shut Down…")
            icon: "system-shutdown"
            visible: session.canShutdown
            onClicked: session.requestShutdown()
        }
    }

    fullRepresentation: MouseArea {
        id: button

        readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        // Full bar thickness (32px bar → 20px icon, like the tray icons).
        readonly property int iconSize: Math.max(14, Math.round((vertical ? root.width : root.height) * 0.62))
        readonly property int length: iconSize + 12

        Layout.minimumWidth: vertical ? 0 : length
        Layout.preferredWidth: vertical ? -1 : length
        Layout.maximumWidth: vertical ? Infinity : length
        Layout.minimumHeight: vertical ? length : 0
        Layout.preferredHeight: vertical ? length : -1
        Layout.maximumHeight: vertical ? length : Infinity
        Layout.fillWidth: vertical
        Layout.fillHeight: !vertical

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            menu.visualParent = button;
            menu.openRelative();
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 5
            visible: button.containsMouse || menu.status === PlasmaExtras.Menu.Open
            color: Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.highlightColor, 0.55))
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: button.iconSize
            height: button.iconSize
            source: "system-shutdown-symbolic"
            color: Kirigami.Theme.textColor
            isMask: true
        }
    }
}
