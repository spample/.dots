import QtQuick
import Quickshell.Io

import qs.config as Config
import qs.components

Pill {
  id: root

  property int brightness: 0

  // ========================================
  // READ CURRENT BRIGHTNESS
  // ========================================

  Process {
    id: brightnessReader

    command: ["brightnessctl", "-m"]

    stdout: StdioCollector {
      onStreamFinished: {
        const output = this.text.trim();

        // Find the percentage in brightnessctl output
        const match = output.match(/(\d+)%/);

        if (match) {
          root.brightness = parseInt(match[1]);
        } else {
          console.warn("Brightness parse failed:", output);
        }
      }
    }
  }

  // ========================================
  // CHANGE BRIGHTNESS
  // ========================================

  Process {
    id: brightnessWriter

    onRunningChanged: {
      // Refresh the displayed percentage
      // when the brightness command finishes
      if (!running) {
        brightnessReader.running = true;
      }
    }
  }

  // ========================================
  // PERIODIC REFRESH
  // ========================================

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true

    onTriggered: {
      if (!brightnessReader.running)
        brightnessReader.running = true;
    }
  }

  // ========================================
  // DISPLAY
  // ========================================

  Row {
    spacing: 6

    Text {
      text: "󰃠"

      color: Config.Theme.brightnessColor
      font.family: Config.Theme.fontFamily
      font.pixelSize: 16
    }

    Text {
      text: root.brightness + "%"

      color: Config.Theme.brightnessColor
      font.family: Config.Theme.fontFamily
      font.pixelSize: Config.Theme.fontSize
    }
  }

  // ========================================
  // MOUSE CONTROLS
  // ========================================

  MouseArea {
    anchors.fill: parent

    onWheel: wheel => {
      if (brightnessWriter.running)
        return;
      brightnessWriter.command = ["brightnessctl", "set", wheel.angleDelta.y > 0 ? "+5%" : "5%-"];

      brightnessWriter.running = true;
    }
  }
}
