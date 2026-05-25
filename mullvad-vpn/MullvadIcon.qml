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

  // Drives the breathing animation only while connecting; otherwise the
  // `opacity` binding below takes over and `Behavior` smooths the transition.
  property real pulseOpacity: 1.0

  SequentialAnimation on pulseOpacity {
    running: root.connecting && !root.connected
    loops: Animation.Infinite
    NumberAnimation { from: 0.55; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
    NumberAnimation { from: 1.0; to: 0.55; duration: 750; easing.type: Easing.InOutSine }
  }

  // Expanding ring behind the icon during connection negotiation.
  Rectangle {
    id: pulseRing
    anchors.centerIn: parent
    width: iconSize
    height: iconSize
    radius: width / 2
    color: "transparent"
    border.width: Math.max(1.5, iconSize * 0.07)
    border.color: root.litColor
    opacity: 0
    visible: opacity > 0.02
    transformOrigin: Item.Center

    SequentialAnimation {
      running: root.connecting && !root.connected
      loops: Animation.Infinite
      ParallelAnimation {
        NumberAnimation { target: pulseRing; property: "opacity"; from: 0.55; to: 0; duration: 1100; easing.type: Easing.OutCubic }
        NumberAnimation { target: pulseRing; property: "scale"; from: 0.6; to: 1.5; duration: 1100; easing.type: Easing.OutCubic }
      }
    }
  }

  // Soft halo around the icon while the tunnel is up.
  Loader {
    anchors.fill: iconImage
    active: root.connected
    sourceComponent: MultiEffect {
      source: iconImage
      blurEnabled: true
      blurMax: 24
      blur: 1.0
      saturation: -1
      colorization: 1.0
      colorizationColor: root.litColor
      opacity: 0.55
      scale: 1.18
    }
  }

  Image {
    id: iconImage
    anchors.fill: parent
    anchors.margins: Math.max(1, iconSize * 0.08)
    source: Qt.resolvedUrl("icons/mullvad.svg")
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true

    opacity: root.connecting && !root.connected ? root.pulseOpacity
           : root.connected ? 1.0
           : root.hovered ? 0.95
           : 0.72

    scale: (root.connected || root.connecting) ? 1.0 : 0.94

    layer.enabled: true
    layer.effect: MultiEffect {
      colorization: 1.0
      colorizationColor: root.resolvedColor
    }

    Behavior on opacity {
      enabled: !(root.connecting && !root.connected)
      NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
      NumberAnimation { duration: 220; easing.type: Easing.OutBack }
    }
  }
}
