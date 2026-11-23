import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

import qs.config as Config
import qs.components

Pill {
  id: root

  visible: SystemTray.items.values.length > 0

  // ========================================
  // SYSTEM TRAY ICONS
  // ========================================

  Row {
    spacing: 8

    Repeater {
      model: SystemTray.items

      Item {
        id: trayButton

        required property var modelData

        readonly property var trayItem: modelData

        width: 24
        height: 24

        // ========================================
        // ICON
        // ========================================

        Image {
          anchors.centerIn: parent

          width: 20
          height: 20

          source: trayButton.trayItem.icon
          fillMode: Image.PreserveAspectFit
          smooth: true
        }

        // ========================================
        // CONTEXT MENU
        // ========================================

        QsMenuAnchor {
          id: trayMenu

          menu: trayButton.trayItem.menu
          anchor.item: trayButton
        }

        // ========================================
        // MOUSE INTERACTION
        // ========================================

        MouseArea {
          anchors.fill: parent

          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor

          onClicked: mouse => {
            if (mouse.button === Qt.RightButton || trayButton.trayItem.onlyMenu) {
              if (trayButton.trayItem.hasMenu)
                trayMenu.open();
            } else if (mouse.button === Qt.MiddleButton) {
              trayButton.trayItem.secondaryActivate();
            } else {
              trayButton.trayItem.activate();
            }
          }

          onWheel: wheel => {
            trayButton.trayItem.scroll(wheel.angleDelta.y, false);
          }
        }
      }
    }
  }
}
