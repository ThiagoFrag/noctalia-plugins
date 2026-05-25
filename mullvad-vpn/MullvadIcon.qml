import QtQuick
import QtQuick.Effects
import qs.Commons

Item {
  id: root

  property real pointSize: Style.fontSizeL
  property bool applyUiScale: true
  property bool connected: false
  property bool connecting: false
  property bool blocked: false
  property bool hovered: false
  property color litColor: Color.mPrimary
  property color dimColor: Color.mOnSurface
  property color errorColor: Color.mError

  readonly property real iconSize: Math.max(1, applyUiScale ? root.pointSize * Style.uiScaleRatio : root.pointSize)

  implicitWidth: iconSize
  implicitHeight: iconSize

  readonly property color resolvedColor: blocked ? errorColor
                                       : connected || connecting ? litColor
                                       : dimColor

  readonly property real baseOpacity: blocked ? 1.0
                                     : connected ? 1.0
                                     : hovered ? 0.85
                                     : 0.5

  // Pulse ring beneath the icon — only visible when actively connecting,
  // so we don't pay for the offscreen blur unless we need to.
  Rectangle {
    id: pulseRing
    anchors.centerIn: parent
    width: iconSize * 1.05
    height: iconSize * 1.05
    radius: width / 2
    color: "transparent"
    border.width: Math.max(1, iconSize * 0.06)
    border.color: root.litColor
    opacity: 0
    visible: opacity > 0
    scale: 1.0

    SequentialAnimation on opacity {
      running: root.connecting
      loops: Animation.Infinite
      alwaysRunToEnd: false
      NumberAnimation { from: 0.55; to: 0.0; duration: 900; easing.type: Easing.OutCubic }
      PauseAnimation { duration: 80 }
    }

    SequentialAnimation on scale {
      running: root.connecting
      loops: Animation.Infinite
      alwaysRunToEnd: false
      NumberAnimation { from: 0.85; to: 1.35; duration: 900; easing.type: Easing.OutCubic }
    }
  }

  // Soft glow behind the icon when the tunnel is up.
  MultiEffect {
    anchors.fill: iconImage
    source: iconImage
    visible: root.connected
    blurEnabled: true
    blurMax: 32
    blur: 1.0
    brightness: 0.2
    saturation: -1
    colorization: 1.0
    colorizationColor: root.litColor
    opacity: 0.55
    scale: 1.18
  }

  Image {
    id: iconImage
    anchors.fill: parent
    source: Qt.resolvedUrl("icons/mullvad.svg")
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true
    opacity: root.baseOpacity
    scale: root.connected ? 1.0 : (root.connecting ? 1.0 : 0.96)

    layer.enabled: true
    layer.effect: MultiEffect {
      colorization: 1.0
      colorizationColor: root.resolvedColor
    }

    Behavior on opacity {
      NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
      NumberAnimation { duration: 220; easing.type: Easing.OutBack }
    }

    // Soft breathing while connecting — keeps the icon alive without being noisy.
    SequentialAnimation on opacity {
      running: root.connecting && !root.connected
      loops: Animation.Infinite
      NumberAnimation { from: 0.55; to: 1.0; duration: 700; easing.type: Easing.InOutSine }
      NumberAnimation { from: 1.0; to: 0.55; duration: 700; easing.type: Easing.InOutSine }
    }
  }

  // Diagonal slash overlay for the blocked state.
  Rectangle {
    visible: root.blocked
    anchors.centerIn: parent
    width: iconSize * 1.2
    height: Math.max(2, iconSize * 0.12)
    radius: height / 2
    color: root.errorColor
    rotation: -40
  }
}
