pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // ========================================
  // PYWAL INTEGRATION
  // ========================================

  FileView {
    id: pywalFile

    path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/wal/colors.json"

    blockLoading: true
    watchChanges: true

    onFileChanged: reload()

    onLoadFailed: error => {
      console.warn("Failed to load Pywal colors:", error);
    }
  }

  readonly property var palette: {
    try {
      return JSON.parse(pywalFile.text());
    } catch (error) {
      return {};
    }
  }

  // ========================================
  // PYWAL SPECIAL COLORS
  // ========================================

  readonly property color background: palette.special?.background ?? "#1e1e2e"

  readonly property color foreground: palette.special?.foreground ?? "#cdd6f4"

  readonly property color cursor: palette.special?.cursor ?? "#cdd6f4"

  // ========================================
  // COMPLETE PYWAL PALETTE
  // ========================================

  readonly property color color0: palette.colors?.color0 ?? "#1e1e2e"

  readonly property color color1: palette.colors?.color1 ?? "#f38ba8"

  readonly property color color2: palette.colors?.color2 ?? "#a6e3a1"

  readonly property color color3: palette.colors?.color3 ?? "#f9e2af"

  readonly property color color4: palette.colors?.color4 ?? "#89b4fa"

  readonly property color color5: palette.colors?.color5 ?? "#cba6f7"

  readonly property color color6: palette.colors?.color6 ?? "#94e2d5"

  readonly property color color7: palette.colors?.color7 ?? "#cdd6f4"

  readonly property color color8: palette.colors?.color8 ?? "#45475a"

  readonly property color color9: palette.colors?.color9 ?? "#f38ba8"

  readonly property color color10: palette.colors?.color10 ?? "#a6e3a1"

  readonly property color color11: palette.colors?.color11 ?? "#f9e2af"

  readonly property color color12: palette.colors?.color12 ?? "#89b4fa"

  readonly property color color13: palette.colors?.color13 ?? "#cba6f7"

  readonly property color color14: palette.colors?.color14 ?? "#94e2d5"

  readonly property color color15: palette.colors?.color15 ?? "#ffffff"

  // ========================================
  // GENERAL COLORS
  // ========================================

  readonly property color accent: color4
  readonly property color secondary: color8

  readonly property color red: color1
  readonly property color green: color2
  readonly property color yellow: color3
  readonly property color blue: color4
  readonly property color magenta: color5
  readonly property color cyan: color6

  // ========================================
  // FLOATING PILLS
  // ========================================

  readonly property color pillBackground: color0
  readonly property color pillForeground: color15

  readonly property int pillRadius: 16
  readonly property int pillHorizontalPadding: 14
  readonly property int pillVerticalPadding: 4
  readonly property int pillSpacing: 8

  // ========================================
  // WORKSPACES
  // ========================================

  readonly property color workspaceForeground: color7
  readonly property color workspaceActive: color4
  readonly property color workspaceHover: color2
  readonly property color workspaceHoverForeground: color0

  readonly property int workspaceWidth: 20
  readonly property int workspaceHeight: 20
  readonly property int workspaceRadius: 16
  readonly property int workspaceSpacing: 4

  // ========================================
  // WIDGET COLORS
  // ========================================

  readonly property color clockColor: color4

  readonly property color batteryColor: color2
  readonly property color batteryCharging: color2
  readonly property color batteryWarning: color3
  readonly property color batteryCritical: color1

  readonly property color brightnessColor: color3
  readonly property color volumeColor: color6
  readonly property color networkColor: color5
  readonly property color bluetoothColor: color4
  readonly property color notificationColor: color6
  readonly property color powerColor: color1

  // ========================================
  // TYPOGRAPHY
  // ========================================

  readonly property string fontFamily: "FiraCode Nerd Font"

  readonly property string alternativeFont: "JetBrains Mono"

  readonly property int fontSize: 15
  readonly property int fontWeight: Font.Medium

  // ========================================
  // BAR DIMENSIONS
  // ========================================

  readonly property int barHeight: 44
  readonly property int barMargin: 4

  // ========================================
  // ANIMATION SETTINGS
  // ========================================

  readonly property int animationFast: 100
  readonly property int animationNormal: 200
  readonly property int animationSlow: 350

  readonly property int animationEasing: Easing.InOutQuad

  readonly property int batteryBlinkInterval: 500
}
