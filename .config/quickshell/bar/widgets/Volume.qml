import QtQuick
import Quickshell.Services.Pipewire

import qs.config as Config
import qs.components

Pill {
  id: root

  // ========================================
  // PIPEWIRE
  // ========================================

  readonly property var sink: Pipewire.defaultAudioSink

  PwObjectTracker {
    objects: [root.sink]
  }

  readonly property bool available: root.sink !== null && root.sink.ready

  readonly property int volume: available && root.sink.audio ? Math.round(root.sink.audio.volume * 100) : 0

  readonly property bool muted: available && root.sink.audio ? root.sink.audio.muted : false

  readonly property string volumeIcon: !available ? "󰖁" : muted ? "󰝟" : volume === 0 ? "󰕿" : volume < 50 ? "󰖀" : "󰕾"

  // ========================================
  // DISPLAY
  // ========================================

  Row {
    spacing: 6

    Text {
      text: root.volumeIcon

      color: Config.Theme.volumeColor

      font.family: Config.Theme.fontFamily
      font.pixelSize: 16
    }

    Text {
      text: root.available ? root.volume + "%" : "--"

      color: Config.Theme.volumeColor

      font.family: Config.Theme.fontFamily
      font.pixelSize: Config.Theme.fontSize
    }
  }

  // ========================================
  // MOUSE CONTROLS
  // ========================================

  overlay: MouseArea {
    anchors.fill: parent

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    // Left click: mute / unmute
    onClicked: {
      if (!root.available || !root.sink.audio)
        return;
      root.sink.audio.muted = !root.sink.audio.muted;
    }

    // Scroll: volume +/- 5%
    onWheel: wheel => {
      if (!root.available || !root.sink.audio)
        return;
      const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;

      const newVolume = Math.max(0, Math.min(1, root.sink.audio.volume + delta));

      root.sink.audio.volume = newVolume;
    }
  }
}
