
import QtQuick
import Quickshell.Hyprland

import qs.config as Config
import qs.components

Pill {
  id: workspacePill

  Row {
    spacing: Config.Theme.workspaceSpacing

    Repeater {
      model: Hyprland.workspaces

      Rectangle {
        id: workspaceButton

        required property var modelData

        readonly property var workspace: modelData

        // Hide special workspaces
        visible: workspace.id > 0

        width: Config.Theme.workspaceWidth
        height: Config.Theme.workspaceHeight

        radius: Config.Theme.workspaceRadius

        // Hover background
        color: mouseArea.containsMouse
          ? Config.Theme.workspaceHover
          : "transparent"

        Text {
          anchors.centerIn: parent

          text: workspaceButton.workspace.name

          font.family: Config.Theme.fontFamily
          font.pixelSize: Config.Theme.fontSize
          font.weight: Config.Theme.fontWeight

          color: mouseArea.containsMouse
            ? Config.Theme.workspaceHoverForeground
            : workspaceButton.workspace.focused
              ? Config.Theme.workspaceActive
              : Config.Theme.workspaceForeground

          Behavior on color {
            ColorAnimation {
              duration: Config.Theme.animationNormal
            }
          }
        }

        MouseArea {
          id: mouseArea

          anchors.fill: parent

          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor

          onClicked: {
            workspaceButton.workspace.activate()
          }
        }

        Behavior on color {
          ColorAnimation {
            duration: Config.Theme.animationNormal
            easing.type: Config.Theme.animationEasing
          }
        }
      }
    }
  }
}

