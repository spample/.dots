import QtQuick
import Quickshell.Services.Mpris
import Quickshell.Widgets

import qs.config as Config
import qs.components.drawer

Item {
  id: root

  //
  // Properties
  //

  // MPRIS last selected player
  property MprisPlayer lastSelectedPlayer: null

  //MPRIS player chooser
  readonly property MprisPlayer player: {
    const players = Mpris.players.values;

    // Never switch during an active seek
    if (root.pendingSeekPlayer && Mpris.players.indexOf(root.pendingSeekPlayer) !== -1)
      return root.pendingSeekPlayer;

    // Honor manual selection
    if (root.manualPlayer && Mpris.players.indexOf(root.manualPlayer) !== -1)
      return root.manualPlayer;

    // Automatically choose a playing application
    const playing = players.find(p => p.isPlaying);

    if (playing)
      return playing;

    // Remember the last selected player
    if (root.lastSelectedPlayer && Mpris.players.indexOf(root.lastSelectedPlayer) !== -1)
      return root.lastSelectedPlayer;

    return players.length > 0 ? players[0] : null;
  }
  property MprisPlayer manualPlayer: null

  property var pendingSeekPlayer: null
  property real pendingSeekPosition: -1

  readonly property real progress: {
    if (!root.hasDuration)
      return 0;
    return Math.max(0, Math.min(1, root.player.position / root.effectiveDuration));
  }

  // hasDuration Property
  readonly property bool hasDuration: root.player !== null && root.player.positionSupported && root.effectiveDuration > 0

  function formatTime(seconds) {
    const minutes = Math.floor(seconds / 60);
    const remainingSeconds = Math.floor(seconds % 60);

    return minutes + ":" + String(remainingSeconds).padStart(2, "0");
  }
  property var cachedPlayer: null
  property int cachedTrackId: -1
  property real cachedDuration: 0
  readonly property real effectiveDuration: {
    if (!root.player)
      return 0;

    if (root.player.lengthSupported && root.player.length > 0)
      return root.player.length;

    if (root.cachedPlayer === root.player && root.cachedTrackId === root.player.uniqueId)
      return root.cachedDuration;

    return 0;
  }

  // Media Player cycling function
  function cyclePlayer() {
    // Don't switch players during a seek
    if (root.pendingSeekPlayer)
      return;

    const players = Mpris.players.values;

    if (players.length === 0) {
      root.manualPlayer = null;
      return;
    }

    // Automatic -> First player
    if (root.manualPlayer === null) {
      root.manualPlayer = players[0];
      return;
    }

    const currentIndex = players.indexOf(root.manualPlayer);

    // Last player -> Automatic
    // Also handles a player that disappeared
    if (currentIndex === -1 || currentIndex === players.length - 1) {
      root.manualPlayer = null;
      return;
    }

    // Move to the next player
    root.manualPlayer = players[currentIndex + 1];
  }
  // cache last known duration to avoid unnecessary updates
  function updateDurationCache() {
    const p = root.player;

    if (p !== root.cachedPlayer || (p && p.uniqueId !== root.cachedTrackId)) {
      root.cachedPlayer = p;
      root.cachedTrackId = p ? p.uniqueId : -1;
      root.cachedDuration = 0;
    }

    if (p && p.lengthSupported && p.length > 0) {
      root.cachedDuration = p.length;
    }
  }

  // Media Player changer
  onPlayerChanged: {
    root.lastSelectedPlayer = root.player;
    root.updateDurationCache();

    console.log("[Media] Selected player:", root.player ? root.player.identity : "None");
  }
  Component.onCompleted: root.updateDurationCache()

  Connections {
    target: root.player

    function onLengthChanged() {
      root.updateDurationCache();
    }

    function onLengthSupportedChanged() {
      root.updateDurationCache();
    }

    function onPostTrackChanged() {
      root.updateDurationCache();
      console.log("[Duration Changed]");
      console.log("Supported:", root.player.lengthSupported);
      console.log("Cached:", root.cachedDuration);
      console.log("Effective:", root.effectiveDuration);
      console.log("Track ID:", root.player.uniqueId);
    }
  }

  // Update interval for the progress bar and timestamps
  Timer {
    interval: 1000
    repeat: true

    running: root.player !== null && root.player.isPlaying

    onTriggered: {
      if (!root.player)
        return;

      root.player.positionChanged();

      console.log("----- MPRIS DEBUG -----");
      console.log("Live duration supported:", root.player.lengthSupported);
      console.log("Cached duration:", root.cachedDuration);
      console.log("Effective duration:", root.effectiveDuration);
      console.log("Track ID:", root.player.uniqueId);
      console.log("Position:", root.player.position);
      console.log("Progress:", root.progress);
      console.log("-----------------------");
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

      pauseTimeout.stop();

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

  // Timeout timer
  Timer {
    id: pauseTimeout

    interval: 1500
    repeat: false

    onTriggered: {
      console.warn("[Seek] Pause confirmation timed out");

      const player = root.pendingSeekPlayer;

      root.pendingSeekPlayer = null;
      root.pendingSeekPosition = -1;

      // Restore playback only if the player was
      // paused by our seek operation.
      if (player && !player.isPlaying && player.canPlay) {
        player.play();
      }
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

            const targetSeconds = fraction * root.effectiveDuration;

            if (root.player.identity === "Mozilla zen" && root.player.isPlaying && root.player.canPause && root.player.canPlay) {
              root.pendingSeekPlayer = root.player;
              root.pendingSeekPosition = targetSeconds;

              pauseTimeout.start();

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

          text: root.hasDuration ? root.formatTime(root.effectiveDuration) : "--:--"

          color: Config.Theme.foreground
        }
      }
    }
  }
}
