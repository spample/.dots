import QtQuick
import Quickshell.Io

import qs.config as Config
import qs.components

Pill {
  id: root

  // ========================================
  // WIFI STATE
  // ========================================

  property bool enabled: false
  property bool connected: false
  property string networkName: ""

  readonly property string wifiIcon: !enabled ? "󰤭" : connected ? "󰤨" : "󰤯"

  function refresh() {
    if (!wifiReader.running)
      wifiReader.running = true;

    if (!connectionReader.running)
      connectionReader.running = true;
  }

  // ========================================
  // WIFI RADIO STATUS
  // ========================================

  Process {
    id: wifiReader

    command: ["nmcli", "radio", "wifi"]

    stdout: StdioCollector {
      onStreamFinished: {
        root.enabled = this.text.trim() === "enabled";
      }
    }
  }

  // ========================================
  // CONNECTION STATUS
  // ========================================

  Process {
    id: connectionReader

    command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device", "status"]

    stdout: StdioCollector {
      onStreamFinished: {
        root.connected = false;
        root.networkName = "";

        const lines = this.text.trim().split("\n");

        for (const line of lines) {
          const fields = line.split(":");

          if (fields[0] === "wifi" && fields[1] === "connected") {
            root.connected = true;
            root.networkName = fields.slice(2).join(":");

            break;
          }
        }
      }
    }
  }

  // ========================================
  // WIFI TOGGLE
  // ========================================

  Process {
    id: wifiToggle

    onRunningChanged: {
      if (!running)
        refreshDelay.restart();
    }
  }

  Timer {
    id: refreshDelay

    interval: 500
    repeat: false

    onTriggered: root.refresh()
  }

  // ========================================
  // AUTO REFRESH
  // ========================================

  Timer {
    interval: 3000
    running: true
    repeat: true
    triggeredOnStart: true

    onTriggered: root.refresh()
  }

  // ========================================
  // DISPLAY
  // ========================================

  Row {
    spacing: 6

    Text {
      text: root.wifiIcon

      color: Config.Theme.networkColor

      font.family: Config.Theme.fontFamily
      font.pixelSize: 16
    }

    Text {
      text: !root.enabled ? "Wi-Fi Off" : root.connected ? root.networkName : "Disconnected"

      color: Config.Theme.networkColor

      font.family: Config.Theme.fontFamily
      font.pixelSize: Config.Theme.fontSize

      width: Math.min(implicitWidth, 120)
      elide: Text.ElideRight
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
      if (wifiToggle.running)
        return;
      wifiToggle.command = ["nmcli", "radio", "wifi", root.enabled ? "off" : "on"];

      wifiToggle.running = true;
    }
  }
}
