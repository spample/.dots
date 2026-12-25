import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Widgets

import qs.config as Config
import qs.components.drawer

Item {
  id: root

  readonly property MprisPlayer player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

  property var pendingSeekPlayer: null
  property real pendingSeekPosition: -1

  readonly property real progress: {
    if (!root.hasDuration)
      return 0;
    return Math.max(0, Math.min(1, root.player.position / root.player.length));
  }

  readonly property bool hasDuration: root.player !== null && root.player.positionSupported && root.player.lengthSupported && root.player.length > 0

  function formatTime(seconds) {
    const minutes = Math.floor(seconds / 60);
    const remainingSeconds = Math.floor(seconds % 60);

    return minutes + ":" + String(remainingSeconds).padStart(2, "0");
  }

  Timer {
    interval: 1000
    repeat: true

    running: root.player !== null && root.player.isPlaying

    onTriggered: {
      if (root.player)
        root.player.positionChanged();
    }
  }

  Connections {
    target: root.pendingSeekPlayer

    function onIsPlayingChanged() {
      const player = root.pendingSeekPlayer;

      if (!player)
        return;

      console.log("[Seek] State changed:", player.isPlaying);
      console.log("[Seek] Can play:", player.canPlay);

      if (root.pendingSeekPosition < 0 || player.isPlaying)
        return;

      if (!player.canSeek || !player.positionSupported) {
        console.warn("[Seek] Player cannot seek");
        resumeTimer.start();
        return;
      }

      console.log("[Seek] Seeking to:", root.pendingSeekPosition);

      player.position = root.pendingSeekPosition;

      // Schedule resume instead of calling play immediately.
      resumeTimer.start();
    }
  }
  Timer {
    id: resumeTimer

    interval: 50
    repeat: false

    onTriggered: {
      const player = root.pendingSeekPlayer;

      if (player) {
        console.log("[Seek] Resume requested");
        console.log("[Seek] Can play:", player.canPlay);

        if (player.canPlay) {
          player.play();
        } else {
          console.warn("[Seek] Cannot resume playback");
        }
      }

      root.pendingSeekPlayer = null;
      root.pendingSeekPosition = -1;
    }
  }

  Row {
    id: mediaLayout
    anchors.centerIn: parent
    spacing: 12

    width: parent.width - 28
    ClippingRectangle {
      id: albumContainer

      width: 120
      height: 120
      radius: 14

      color: Config.Theme.background

      Image {
        id: albumArt
        anchors.fill: parent

        source: root.player ? root.player.trackArtUrl : ""
        fillMode: Image.PreserveAspectCrop

        Text {
          anchors.centerIn: parent

          text: ""

          visible: albumArt.status !== Image.Ready

          color: Config.Theme.foreground
          font.pixelSize: 32
          font.family: Config.Theme.fontFamily
        }
      }
    }

    Column {
      spacing: 8
      width: mediaLayout.width - albumContainer.width - mediaLayout.spacing

      // Track Text
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight

        text: root.player ? root.player.trackTitle || "Unknown Track" : "No Media Player Found"

        color: Config.Theme.foreground
      }

      // Artist Text
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight

        text: root.player ? root.player.trackArtist || "Unknown artist" : "Play something to get started"

        color: Config.Theme.foreground
      }

      // Application Text
      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight

        text: root.player ? root.player.identity || "Unknown Application" : "Play something to get started"

        color: Config.Theme.foreground
      }

      // Media Controls
      Row {
        id: mediaRow

        spacing: 5
        anchors.horizontalCenter: parent.horizontalCenter

        // Previous Button
        MediaButton {
          symbol: "󰒮"
          available: root.player != null && root.player.canGoPrevious
          onActivated: root.player.previous()
        }

        // Play/Pause
        MediaButton {
          symbol: (root.player && root.player.isPlaying) ? "" : ""
          available: root.player != null && root.player.canTogglePlaying
          onActivated: root.player.togglePlaying()
          width: 70
        }

        // Next Button
        MediaButton {
          symbol: "󰒭"
          available: root.player != null && root.player.canGoNext
          onActivated: root.player.next()
        }
      }
      // Progress Bar
      Rectangle {
        id: progressTrack

        width: parent.width
        height: 8
        radius: height / 2

        color: Config.Theme.background
        border.color: Config.Theme.foreground
        border.width: 1
        clip: true

        Rectangle {
          id: progressFill

          width: parent.width * root.progress
          height: parent.height
          radius: parent.radius

          color: Config.Theme.foreground
        }

        MouseArea {
          id: seekArea

          anchors.fill: parent

          enabled: root.hasDuration && root.player !== null && root.player.canSeek

          cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

          onClicked: mouse => {
            if (root.pendingSeekPosition >= 0)
              return;

            const fraction = Math.max(0, Math.min(1, mouse.x / seekArea.width));

            const targetSeconds = fraction * root.player.length;

            if (root.player.identity === "Mozilla zen" && root.player.isPlaying && root.player.canPause && root.player.canPlay) {
              root.pendingSeekPlayer = root.player;
              root.pendingSeekPosition = targetSeconds;

              console.log("Pausing Zen before seeking");
              root.player.pause();
            } else {
              root.player.position = targetSeconds;
            }
          }
        }
      }

      // Timestamps
      Item {
        width: parent.width
        height: elapsedText.implicitHeight

        Text {
          id: elapsedText
          anchors.left: parent.left

          text: root.player && root.player.positionSupported ? root.formatTime(root.player.position) : "--:--"

          color: Config.Theme.foreground
        }

        Text {
          anchors.right: parent.right

          text: root.hasDuration ? root.formatTime(root.player.length) : "--:--"

          color: Config.Theme.foreground
        }
      }
    }
  }
}
