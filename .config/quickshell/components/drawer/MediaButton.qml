import QtQuick

import qs.config as Config

Rectangle {
  id: root

  property string symbol: ""
  property bool available: true

  signal activated

  width: 38
  height: 38
  radius: 12

  color: "transparent"
  border.color: Config.Theme.foreground
  border.width: 1

  enabled: root.available
  opacity: enabled ? 1.0 : 0.35

  Text {
    anchors.centerIn: parent

    text: root.symbol
    color: Config.Theme.foreground
    font.family: Config.Theme.fontFamily
  }

  MouseArea {
    anchors.fill: parent

    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

    onClicked: root.activated()
  }
}
