import QtQuick

import qs.config as Config

Rectangle {
  id: root

  // ========================================
  // CONTENT AND OVERLAY
  // ========================================

  default property alias content: contentArea.data

  // Optional mouse interaction layer
  property Component overlay: null

  // ========================================
  // AUTOMATIC SIZE
  // ========================================

  implicitWidth: contentArea.implicitWidth + Config.Theme.pillHorizontalPadding * 2

  implicitHeight: contentArea.implicitHeight + Config.Theme.pillVerticalPadding * 2

  width: implicitWidth
  height: implicitHeight

  radius: Config.Theme.pillRadius
  color: Config.Theme.pillBackground

  // ========================================
  // VISIBLE CONTENT
  // ========================================

  Item {
    id: contentArea

    anchors.centerIn: parent

    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height

    width: implicitWidth
    height: implicitHeight
  }

  // ========================================
  // MOUSE INTERACTION OVERLAY
  // ========================================

  Loader {
    id: overlayLoader

    anchors.fill: parent
    z: 10

    active: root.overlay !== null
    sourceComponent: root.overlay
  }

  // ========================================
  // ANIMATIONS
  // ========================================

  Behavior on width {
    NumberAnimation {
      duration: Config.Theme.animationNormal
      easing.type: Easing.InOutCubic
    }
  }

  Behavior on height {
    NumberAnimation {
      duration: Config.Theme.animationNormal
      easing.type: Easing.InOutCubic
    }
  }

  Behavior on color {
    ColorAnimation {
      duration: Config.Theme.animationNormal
      easing.type: Easing.InOutQuad
    }
  }
}
