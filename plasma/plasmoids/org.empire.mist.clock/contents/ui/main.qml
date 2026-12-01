/*
    Empire Clock — centered on the screen in the top bar, day in English:

        Tue Dec 1 · 1:38

    Click for the KDE calendar.

    Why not the native Digital Clock:
      1. Centering. A panel lays widgets out in a row, so a clock between two
         flexible spacers is centered between the left and right groups, not
         on the screen: whenever the groups differ in width (an app opens, a
         tray icon shows up), the clock drifts. Here the applet fills the
         whole middle of the bar and places the text at the panel window's
         center, so side modules never move it.
      2. Format. In 12-hour mode the Digital Clock always appends the locale's
         AM/PM suffix ("1:38 PM"), which is not the requested look.
    The calendar is KDE's own MonthView (the one inside the Digital Clock
    popup), opened in a Plasma dialog under the text. If the bar is moved to a
    side edge, the clock shows time over day instead (1:38 / Tue 1).
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Window

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property var now: timeSource.item ? timeSource.item.dateTime : new Date()
    // English by default ("Tue Dec 1"), whatever the system language is.
    readonly property var locale: Qt.locale(Plasmoid.configuration.localeName || Qt.locale().name)
    readonly property string timeText: formatTime(now)
    readonly property string dateText: Plasmoid.configuration.showDate
        ? now.toLocaleDateString(locale, vertical ? "ddd d" : Plasmoid.configuration.dateFormat) : ""
    readonly property string lineText: dateText.length > 0 ? dateText + "  ·  " + timeText : timeText

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    // Take the full bar thickness like the native task manager does (no panel
    // margins), so the hover highlight lines up with the app icons'.
    Plasmoid.constraintHints: Plasmoid.CanFillArea

    toolTipMainText: now.toLocaleDateString(locale, "dddd, MMMM d, yyyy")

    // Plasma >= 6.6 ships org.kde.plasma.clock; older releases use the time
    // data engine. Try the modern one, fall back if the module is missing.
    Loader {
        id: timeSource
        source: "ClockSourceModern.qml"
        onStatusChanged: {
            if (status === Loader.Error && source.toString().indexOf("Modern") !== -1) {
                source = "ClockSourceLegacy.qml";
            }
        }
    }

    function pad(n: int): string {
        return n < 10 ? "0" + n : String(n);
    }

    function formatTime(d): string {
        const minutes = pad(d.getMinutes());
        if (Plasmoid.configuration.twentyFourHour) {
            return pad(d.getHours()) + ":" + minutes;
        }
        const time = (d.getHours() % 12 || 12) + ":" + minutes;
        return Plasmoid.configuration.showAmPm ? time + " " + (d.getHours() < 12 ? "AM" : "PM") : time;
    }

    fullRepresentation: Item {
        id: band

        // Full bar thickness: height in the top bar, width in a side bar.
        readonly property int thickness: Math.max(16, Math.round(root.vertical ? root.width : root.height))
        // 26px top bar → 12px text. In a side bar the text is capped at 0.34
        // of the width and shrinks if the longer line would not fit
        // (3% safety margin: glyph widths do not scale perfectly with the size).
        readonly property int wantedSize: Math.round(thickness * (root.vertical
            ? Math.min(0.34, Plasmoid.configuration.fontScale) : Plasmoid.configuration.fontScale))
        readonly property int textSize: root.vertical && widest.width > thickness - 4
            ? Math.max(8, Math.floor(wantedSize * (thickness - 4) / widest.width * 0.97))
            : wantedSize

        property real textX: 0
        property var watched: []

        // Top bar: take all the free width between the left and right groups.
        // Side bar: just the two lines.
        Layout.fillWidth: !root.vertical
        Layout.fillHeight: !root.vertical
        Layout.minimumWidth: root.vertical ? 0 : clockArea.width
        Layout.preferredWidth: root.vertical ? -1 : clockArea.width
        Layout.minimumHeight: root.vertical ? clockArea.height : 0
        Layout.preferredHeight: root.vertical ? clockArea.height : -1
        Layout.maximumHeight: root.vertical ? clockArea.height : Infinity

        TextMetrics {
            id: widest
            font.family: Plasmoid.configuration.fontFamily || Kirigami.Theme.defaultFont.family
            font.pixelSize: band.wantedSize
            text: root.timeText.length > root.dateText.length ? root.timeText : root.dateText
        }

        // Put the text at the panel window's horizontal center (the panel
        // spans the whole screen, so that is the screen center), clamped so
        // it never overlaps the neighbouring widgets.
        function recenter(): void {
            const win = band.Window.window;
            if (root.vertical || !win || band.width <= 0) {
                band.textX = 0;
                return;
            }
            const origin = band.mapToItem(null, 0, 0);
            const wanted = win.width / 2 - origin.x - clockArea.width / 2;
            band.textX = Math.round(Math.max(0, Math.min(band.width - clockArea.width, wanted)));
        }

        function queueRecenter(): void {
            Qt.callLater(band.recenter);
        }

        // Our x inside the panel changes whenever a widget on the left grows
        // or shrinks (an app opens or closes); those changes arrive as x/width
        // changes on our ancestors, so listen to them (no timers, no polling).
        function watchAncestors(): void {
            unwatchAncestors();
            for (let p = band.parent; p; p = p.parent) {
                p.xChanged.connect(band.queueRecenter);
                p.widthChanged.connect(band.queueRecenter);
                band.watched.push(p);
            }
        }

        function unwatchAncestors(): void {
            for (const p of band.watched) {
                p.xChanged.disconnect(band.queueRecenter);
                p.widthChanged.disconnect(band.queueRecenter);
            }
            band.watched = [];
        }

        onWidthChanged: queueRecenter()
        onXChanged: queueRecenter()
        onParentChanged: {
            watchAncestors();
            queueRecenter();
        }
        Component.onCompleted: {
            watchAncestors();
            queueRecenter();
        }
        Component.onDestruction: unwatchAncestors()

        Connections {
            target: band.Window.window
            function onWidthChanged() {
                band.queueRecenter();
            }
        }
        Connections {
            target: root
            function onVerticalChanged() {
                band.queueRecenter();
            }
        }

        MouseArea {
            id: clockArea

            x: band.textX
            width: root.vertical ? band.width : content.implicitWidth + 16
            height: root.vertical ? content.implicitHeight + 10 : band.height
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onWidthChanged: band.queueRecenter()
            onClicked: calendar.toggle()

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: 5
                visible: clockArea.containsMouse || calendar.shown
                color: calendar.shown ? Kirigami.Theme.highlightColor
                                      : Qt.tint(Kirigami.Theme.backgroundColor, Qt.alpha(Kirigami.Theme.highlightColor, 0.55))
            }

            // Top bar: "Tue Dec 1 · 1:38" on one line. Side bar: time over day.
            Column {
                id: content
                anchors.centerIn: parent

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.vertical ? root.timeText : root.lineText
                    color: Kirigami.Theme.textColor
                    font.family: Plasmoid.configuration.fontFamily || Kirigami.Theme.defaultFont.family
                    font.pixelSize: band.textSize
                    font.weight: Font.Medium
                    renderType: Text.NativeRendering
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.vertical && root.dateText.length > 0
                    text: root.dateText
                    color: Kirigami.Theme.textColor
                    font.family: Plasmoid.configuration.fontFamily || Kirigami.Theme.defaultFont.family
                    font.pixelSize: band.textSize
                    renderType: Text.NativeRendering
                }
            }
        }

        CalendarPopup {
            id: calendar
            anchorItem: clockArea
            today: root.now
        }
    }
}
