pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

import qs.config as Config
import qs.components

Pill {
  id: root
  property bool showTime: true

  Text {
    id: clockText

    color: Config.Theme.clockColor

    font.family: Config.Theme.fontFamily
    font.pixelSize: Config.Theme.fontSize
    font.bold: true

    SystemClock {
      id: clock
      precision: SystemClock.Minutes
    }

    text: root.showTime ? Qt.formatDateTime(clock.date, "hh:mm AP") : Qt.formatDateTime(clock.date, "dddd MMM d")

    Behavior on color {
      ColorAnimation {
        duration: Config.Theme.animationNormal
      }
    }
  }
  overlay: MouseArea {
    anchors.fill: parent

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onClicked: {
      root.showTime = !root.showTime;
    }
  }
}
