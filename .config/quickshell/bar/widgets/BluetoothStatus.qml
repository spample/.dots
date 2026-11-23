import QtQuick
import Quickshell.Bluetooth

import qs.config as Config
import qs.components

Pill {
  id: root

  // ========================================
  // BLUETOOTH
  // ========================================

  readonly property var adapter: Bluetooth.defaultAdapter

  readonly property bool available: root.adapter !== null

  readonly property bool enabled: available && root.adapter.enabled

  readonly property string bluetoothIcon: !available ? "󰂲" : enabled ? "󰂯" : "󰂲"

  // ========================================
  // DISPLAY
  // ========================================

  Row {
    spacing: 6

    Text {
      text: root.bluetoothIcon

      color: root.enabled ? Config.Theme.bluetoothColor : Config.Theme.workspaceForeground

      font.family: Config.Theme.fontFamily
      font.pixelSize: 16
    }

    Text {
      text: !root.available ? "N/A" : root.enabled ? "On" : "Off"

      color: root.enabled ? Config.Theme.bluetoothColor : Config.Theme.workspaceForeground

      font.family: Config.Theme.fontFamily
      font.pixelSize: Config.Theme.fontSize
    }
  }

  // ========================================
  // MOUSE CONTROLS
  // ========================================

  overlay: MouseArea {
    anchors.fill: parent

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onClicked: {
      if (!root.available)
        return;
      root.adapter.enabled = !root.adapter.enabled;
    }
  }
}
