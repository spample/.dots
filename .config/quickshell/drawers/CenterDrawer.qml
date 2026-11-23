import QtQuick
import Quickshell

import qs.drawers.widgets
import qs.config as Config

PopupWindow {
  id: root

  required property var hostWindow

  anchor.window: root.hostWindow

  anchor.rect.x: (root.hostWindow.width - root.width) / 2
  anchor.rect.y: root.hostWindow.height + 8

  implicitWidth: 320
  implicitHeight: 180

  color: "transparent"

  Rectangle {
    anchors.fill: parent
    radius: 16
    color: Config.Theme.background

    MediaPlayer {
      anchors.fill: parent
    }
  }
}
