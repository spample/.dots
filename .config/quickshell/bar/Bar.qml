import Quickshell
import QtQuick

import qs.config as Config
import qs.bar.widgets
import qs.drawers

// qmllint disable uncreatable-type missing-property
PanelWindow {
  id: bar
  property bool drawerOpen: false

  anchors {
    top: true
    left: true
    right: true
  }
  margins {
    left: 5
    right: 5
  }

  implicitHeight: Config.Theme.barHeight
  color: "transparent"

  // Left Items
  Row {
    id: leftSection

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: Config.Theme.barMargin

    spacing: Config.Theme.pillSpacing

    Workspaces {}

    ActiveWindow {}
  }

  //Center Items
  Logo {
    id: logo
    anchors.centerIn: parent

    onClicked: {
      bar.drawerOpen = !bar.drawerOpen;
    }
  }

  CenterDrawer {
    id: drawer

    hostWindow: bar
    visible: bar.drawerOpen
  }

  // Right Items
  Row {
    id: rightSection
    anchors {
      right: parent.right
      verticalCenter: parent.verticalCenter
      rightMargin: Config.Theme.barMargin
    }
    spacing: Config.Theme.pillSpacing
    SystemTray {}
    BluetoothStatus {}
    Wifi {}
    Brightness {}
    Volume {}
    Battery {}
    Clock {}
  }
}
