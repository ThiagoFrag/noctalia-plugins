import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Widgets
import qs.Services.UI

Item {
  id: root

  property var pluginApi: null
  property ShellScreen screen
  property string widgetId: ""
  property string section: ""
  property int sectionWidgetIndex: -1
  property int sectionWidgetsCount: 0

  readonly property var main: pluginApi?.mainInstance ?? null

  readonly property bool airplaying: main?.airplayRunning ?? false
  readonly property bool daemonUp:   main?.daemonAvailable ?? false
  readonly property bool connected:  daemonUp && (main?.mainDevice?.isReachable ?? false) && (main?.mainDevice?.isPaired ?? false)
  readonly property int  battery:    main?.mainDevice?.batteryCharge ?? -1
  readonly property bool charging:   main?.mainDevice?.batteryCharging ?? false
  readonly property int  sigStrength: main?.mainDevice?.networkStrength ?? -1

  // iPhone dimensions — fixo, proporcional ao aspecto real
  readonly property real phoneH: 32
  readonly property real phoneW: 16

  readonly property real contentHeight: Style.capsuleHeight
  readonly property real contentWidth:  phoneW + (connected && battery >= 0 ? label.implicitWidth + 5 : 0) + (airplaying ? 8 : 0) + 4

  implicitWidth:  contentWidth
  implicitHeight: contentHeight

  Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

  // ── Mini iPhone ──────────────────────────────────────────────────────────
  Item {
    id: phoneItem
    width:  root.phoneW
    height: root.phoneH
    anchors.verticalCenter: parent.verticalCenter
    x: 2
    scale: mouseArea.pressed ? 0.93 : mouseArea.containsMouse ? 1.06 : 1.0
    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

    // Subtle pulsing glow when AirPlay is active.
    Rectangle {
      id: glow
      anchors.fill: parent
      anchors.margins: -2
      radius: 6.5
      color: "transparent"
      border.width: 1.5
      border.color: Color.mPrimary
      opacity: 0
      visible: opacity > 0

      SequentialAnimation on opacity {
        running: root.airplaying
        loops: Animation.Infinite
        NumberAnimation { to: 0.25; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.65; duration: 900; easing.type: Easing.InOutSine }
      }
    }

    // Outer body
    Rectangle {
      anchors.fill: parent
      radius: 4.5
      color: root.connected ? "#1c1c1e" : "#3a3a3c"
      border.color: root.airplaying ? Color.mPrimary
                  : root.connected  ? "#48484a"
                  :                   "#2c2c2e"
      border.width: 0.5

      Behavior on color        { ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
      Behavior on border.color { ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }

      // Screen area
      Rectangle {
        anchors { fill: parent; margins: 1.5 }
        radius: 3
        color: root.connected ? "#0a0a1a" : "#1c1c1e"
        clip: true

        Behavior on color { ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }

        // Dynamic Island
        Rectangle {
          anchors {
            top: parent.top
            horizontalCenter: parent.horizontalCenter
            topMargin: 2
          }
          width: 7
          height: 2.5
          radius: 1.25
          color: "black"
        }

        // Status bar row (signal + battery mini)
        Row {
          anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: 6
            leftMargin: 2
            rightMargin: 2
          }
          height: 3
          spacing: 1

          // Signal bars
          Repeater {
            model: 4
            Rectangle {
              required property int index
              width:  2
              height: parent.height
              anchors.bottom: parent ? parent.bottom : undefined
              radius: 0.5
              color: "white"
              opacity: root.connected
                       ? (index < Math.max(1, root.sigStrength) ? 0.9 : 0.2)
                       : 0.15
              Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
            }
          }

          Item { width: 1 }

          // Tiny battery
          Rectangle {
            width: 6
            height: 3
            anchors.verticalCenter: parent.verticalCenter
            radius: 0.8
            color: "transparent"
            border.color: root.connected ? Qt.rgba(1,1,1,0.7) : Qt.rgba(1,1,1,0.2)
            border.width: 0.6

            Rectangle {
              anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 0.8 }
              width: {
                var inner = parent.width - 1.6
                var pct   = root.battery >= 0 ? root.battery / 100 : 0
                return Math.max(0, inner * pct)
              }
              radius: 0.3
              color: root.charging     ? "#30d158"
                   : root.battery < 20 ? "#ff3b30"
                   : "white"
              Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
              Behavior on color { ColorAnimation  { duration: 280; easing.type: Easing.OutCubic } }
            }
          }
        }

        // Center content
        Column {
          anchors.centerIn: parent
          anchors.verticalCenterOffset: 2
          spacing: 2

          // Time (tiny)
          Text {
            opacity: root.connected ? 1 : 0
            visible: opacity > 0
            anchors.horizontalCenter: parent.horizontalCenter
            text: clockTick.timeStr
            color: "white"
            font.pixelSize: 5
            font.weight: Font.Light
            Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
          }

          // Signal dots
          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 1.5
            Repeater {
              model: 4
              Rectangle {
                required property int index
                width:  2
                height: 2
                radius: 1
                color: "white"
                opacity: root.connected
                         ? (index < Math.max(1, root.sigStrength) ? 0.85 : 0.18)
                         : 0.12
                Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
              }
            }
          }
        }

        // No-signal icon when daemon off
        Text {
          opacity: root.daemonUp ? 0 : 1
          visible: opacity > 0
          anchors.centerIn: parent
          text: "!"
          color: "#ff3b30"
          font.pixelSize: 8
          font.weight: Font.Bold
          Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        }
      }

      // Home bar
      Rectangle {
        anchors {
          bottom: parent.bottom
          horizontalCenter: parent.horizontalCenter
          bottomMargin: 1.5
        }
        width:  parent.width * 0.38
        height: 1.5
        radius: 0.75
        color:  "white"
        opacity: root.connected ? 0.4 : 0.15
        Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
      }
    }
  }

  // ── AirPlay indicator: stacked broadcast bars ────────────────────────────
  Item {
    id: airplayBars
    width:  6
    height: 10
    opacity: root.airplaying ? 1 : 0
    visible: opacity > 0
    anchors {
      left:           phoneItem.right
      leftMargin:     2
      verticalCenter: parent.verticalCenter
      verticalCenterOffset: -4
    }
    Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

    Repeater {
      model: 3
      Rectangle {
        required property int index
        width:  parent.width
        height: 1.4
        radius: 0.7
        color:  Color.mPrimary
        anchors.horizontalCenter: parent.horizontalCenter
        y: index * 3.2

        SequentialAnimation on opacity {
          running: root.airplaying
          loops:   Animation.Infinite
          PauseAnimation    { duration: index * 180 }
          NumberAnimation   { to: 1.0; duration: 350; easing.type: Easing.OutCubic }
          NumberAnimation   { to: 0.2; duration: 350; easing.type: Easing.InCubic }
          PauseAnimation    { duration: (2 - index) * 180 + 200 }
        }
      }
    }
  }

  // ── Battery label ─────────────────────────────────────────────────────────
  Text {
    id: label
    opacity: (root.connected && root.battery >= 0) ? 1 : 0
    visible: opacity > 0
    anchors {
      left:           airplayBars.visible ? airplayBars.right : phoneItem.right
      leftMargin:     3
      verticalCenter: parent.verticalCenter
    }
    text: root.battery + "%"
    font.pixelSize: Style.fontSizeXS * Style.uiScaleRatio
    color: mouseArea.containsMouse ? Color.mOnHover
         : root.charging           ? "#30d158"
         : root.battery < 20       ? "#ff3b30"
         : Color.mOnSurface
    Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on color   { ColorAnimation  { duration: 200; easing.type: Easing.OutCubic } }
  }

  // ── Click ─────────────────────────────────────────────────────────────────
  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape:  Qt.PointingHandCursor
    onClicked: pluginApi?.openPanel(root.screen, root)
  }

  Timer {
    id: clockTick
    property string timeStr: Qt.formatDateTime(new Date(), "HH:mm")
    interval: 30000
    running:  true
    repeat:   true
    onTriggered: timeStr = Qt.formatDateTime(new Date(), "HH:mm")
  }
}
