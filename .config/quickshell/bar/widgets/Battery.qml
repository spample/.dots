import QtQuick
import Quickshell.Services.UPower

import qs.config as Config
import qs.components

Pill {
  id: root

  // ========================================
  // UPOWER
  // ========================================

  readonly property var battery: UPower.displayDevice

  readonly property bool available: battery !== null && battery.ready

  // UPower reports percentage as 0-100
  readonly property int percentage: available ? Math.round(battery.percentage * 100) : 0

  readonly property bool charging: available && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.PendingCharge)

  readonly property bool discharging: available && (battery.state === UPowerDeviceState.Discharging || battery.state === UPowerDeviceState.PendingDischarge)

  readonly property bool warning: discharging && percentage <= 30

  readonly property bool critical: discharging && percentage <= 15

  // ========================================
  // COLORS
  // ========================================

  readonly property color statusColor: critical ? Config.Theme.batteryCritical : warning ? Config.Theme.batteryWarning : Config.Theme.batteryColor

  // ========================================
  // BATTERY ICON
  // ========================================

  readonly property string batteryIcon: charging ? "󰂄" : percentage >= 90 ? "󰁹" : percentage >= 70 ? "󰂀" : percentage >= 50 ? "󰁾" : percentage >= 30 ? "󰁼" : percentage >= 15 ? "󰁺" : "󰂃"

  // ========================================
  // DISPLAY
  // ========================================

  Row {
    id: batteryContent

    spacing: 6

    Text {
      text: root.available ? root.batteryIcon : "󰂑"

      color: root.statusColor

      font.family: Config.Theme.fontFamily
      font.pixelSize: 16
    }

    Text {
      text: root.available ? root.percentage + "%" : "--"

      color: root.statusColor

      font.family: Config.Theme.fontFamily
      font.pixelSize: Config.Theme.fontSize
    }
  }

  // ========================================
  // CRITICAL BATTERY ANIMATION
  // ========================================

  SequentialAnimation {
    id: criticalBlink

    running: root.critical
    loops: Animation.Infinite

    NumberAnimation {
      target: batteryContent
      property: "opacity"

      from: 1
      to: 0.35

      duration: 500
    }

    NumberAnimation {
      target: batteryContent
      property: "opacity"

      from: 0.35
      to: 1

      duration: 500
    }

    onRunningChanged: {
      if (!running)
        batteryContent.opacity = 1;
    }
  }
}
