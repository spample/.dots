
import QtQuick
import Quickshell.Hyprland

import qs.config as Config
import qs.components

Pill {
    id: root

    // ========================================
    // DISPLAY STATE
    // ========================================

    property string displayedName: "Desktop"
    property string pendingName: "Desktop"

    // ========================================
    // ACTIVE APPLICATION
    // ========================================

    readonly property var activeWindow:
        Hyprland.activeToplevel

    readonly property string appName: {
        if (!activeWindow)
            return "Desktop"

        const windowClass =
            activeWindow.lastIpcObject["class"]

        if (!windowClass)
            return "Unknown"

        return windowClass
            .split(".")
            .pop()
            .replace(/-/g, " ")
    }

    // ========================================
    // APPLICATION NAME CHANGES
    // ========================================

    onAppNameChanged: {
        // Ignore incomplete window information
        if (appName === "Unknown" || appName === "")
            return

        // Avoid animating unchanged names
        if (appName === pendingName)
            return

        pendingName = appName

        // Start the transition
        nameFade.restart()
    }

    // ========================================
    // REFRESH WINDOW INFORMATION
    // ========================================

    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            refreshTimer.restart()
        }
    }

    Timer {
        id: refreshTimer

        interval: 100
        repeat: false

        onTriggered: {
            Hyprland.refreshToplevels()
        }
    }

    // ========================================
    // TEXT TRANSITION ANIMATION
    // ========================================

    SequentialAnimation {
        id: nameFade

        // Fade out
        NumberAnimation {
            target: appText
            property: "opacity"

            to: 0
            duration: 100

            easing.type: Easing.InOutQuad
        }

        // Change text while invisible
        ScriptAction {
            script: {
                root.displayedName = root.pendingName
            }
        }

        // Fade in
        NumberAnimation {
            target: appText
            property: "opacity"

            to: 1
            duration: 100

            easing.type: Easing.InOutQuad
        }
    }

    // ========================================
    // APPLICATION NAME DISPLAY
    // ========================================

    Text {
        id: appText

        text: root.displayedName

        color: Config.Theme.pillForeground

        font.family: Config.Theme.fontFamily
        font.pixelSize: Config.Theme.fontSize
        font.weight: Config.Theme.fontWeight

        width: Math.min(implicitWidth, 220)
        elide: Text.ElideRight

        Behavior on color {
            ColorAnimation {
                duration: Config.Theme.animationNormal
            }
        }
    }
}

