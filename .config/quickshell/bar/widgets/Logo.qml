pragma ComponentBehavior: Bound
import QtQuick

import qs.config as Config
import qs.components

Pill {
  id: archLogo
  anchors.centerIn: parent
  signal clicked

  radius: 7
  topLeftRadius: 20
  topRightRadius: 20

  Text {
    text: "󰣇"
    color: "#1578AA"
    font.family: Config.Theme.fontFamily
    font.pixelSize: 23

    // Text Outline styling
    // style: Text.Raised
    // styleColor: Config.Theme.pillForeground
  }

  overlay: MouseArea {
    anchors.fill: parent

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onClicked: {
      console.log("Arch Logo Clicked\n");
      archLogo.clicked();
    }
  }
}
