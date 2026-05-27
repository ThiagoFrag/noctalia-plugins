import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs.Commons
import qs.Widgets

Rectangle {
  id: phoneRoot

  property string backgroundImage: ""
  property int    batteryCharge:    -1
  property bool   batteryCharging:  false
  property int    networkStrength:  -1
  property string networkType:      ""
  property int    notificationCount: 0

  height: parent ? parent.height : 235
  width: (height / 235) * 115

  readonly property real sf: Math.min(width / 115, height / 235)

  radius: 20 * sf
  color: "#1c1c1e"

  RectangularShadow {
    anchors.fill: phoneRect
    radius: phoneRoot.radius
    blur: 15
    spread: 1
  }

  // Outer bezel
  Rectangle {
    id: phoneRect
    anchors { fill: parent; margins: 2 * phoneRoot.sf }
    radius: 18 * phoneRoot.sf
    color: "black"

    // Screen
    Rectangle {
      id: screen
      anchors { fill: parent; margins: 1 * phoneRoot.sf }
      radius: 17 * phoneRoot.sf
      color: "black"
      clip: true

      // Wallpaper or fallback gradient
      Image {
        anchors.fill: parent
        source: phoneRoot.backgroundImage
        fillMode: Image.PreserveAspectCrop
        visible: phoneRoot.backgroundImage !== ""
      }
      Rectangle {
        anchors.fill: parent
        visible: phoneRoot.backgroundImage === ""
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#0f0c29" }
          GradientStop { position: 0.5; color: "#1a1a2e" }
          GradientStop { position: 1.0; color: "#16213e" }
        }
      }

      // Dynamic Island
      Rectangle {
        id: dynamicIsland
        anchors {
          top: parent.top
          horizontalCenter: parent.horizontalCenter
          topMargin: 6 * phoneRoot.sf
        }
        width: 48 * phoneRoot.sf
        height: 10 * phoneRoot.sf
        radius: 5 * phoneRoot.sf
        color: "black"
        z: 10
      }

      // Status bar
      Item {
        id: statusBar
        anchors {
          top: dynamicIsland.bottom
          left: parent.left
          right: parent.right
          topMargin: 3 * phoneRoot.sf
          leftMargin: 7 * phoneRoot.sf
          rightMargin: 7 * phoneRoot.sf
        }
        height: 10 * phoneRoot.sf

        // Signal bars (left)
        Row {
          anchors { left: parent.left; verticalCenter: parent.verticalCenter }
          spacing: 1.5 * phoneRoot.sf

          Repeater {
            model: 4
            Rectangle {
              required property int index
              width: 2 * phoneRoot.sf
              height: (3 + index * 2) * phoneRoot.sf
              anchors.bottom: parent ? parent.bottom : undefined
              radius: 0.8 * phoneRoot.sf
              color: "white"
              opacity: {
                if (phoneRoot.networkStrength < 0) return 0.25
                return index < phoneRoot.networkStrength ? 1.0 : 0.25
              }
            }
          }
        }

        // Clock (center)
        Text {
          anchors.centerIn: parent
          text: clockTimer.currentTime
          color: "white"
          font.pixelSize: 7 * phoneRoot.sf
          font.weight: Font.Medium
          font.family: "SF Pro Display, Inter, sans-serif"
        }

        // Battery indicator (right)
        Row {
          anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          spacing: 1 * phoneRoot.sf

          // Charging bolt
          Text {
            visible: phoneRoot.batteryCharging
            text: "⚡"
            color: "#30d158"
            font.pixelSize: 5 * phoneRoot.sf
            anchors.verticalCenter: parent.verticalCenter
          }

          // Battery body
          Rectangle {
            id: battBody
            width: 14 * phoneRoot.sf
            height: 7 * phoneRoot.sf
            radius: 1.5 * phoneRoot.sf
            color: "transparent"
            border.color: Qt.rgba(1, 1, 1, 0.8)
            border.width: 0.8 * phoneRoot.sf
            anchors.verticalCenter: parent.verticalCenter

            // Fill level
            Rectangle {
              anchors {
                left: parent.left
                top: parent.top
                bottom: parent.bottom
                margins: 1.2 * phoneRoot.sf
              }
              width: {
                var inner = parent.width - 2.4 * phoneRoot.sf
                var pct   = phoneRoot.batteryCharge >= 0 ? phoneRoot.batteryCharge / 100 : 0
                return Math.max(0, inner * pct)
              }
              radius: 0.5 * phoneRoot.sf
              color: {
                if (phoneRoot.batteryCharging)      return "#30d158"
                if (phoneRoot.batteryCharge < 20)   return "#ff3b30"
                return "white"
              }
            }
          }

          // Battery tip nub
          Rectangle {
            width: 1.5 * phoneRoot.sf
            height: 3.5 * phoneRoot.sf
            radius: 0.8 * phoneRoot.sf
            color: Qt.rgba(1, 1, 1, 0.8)
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      // Lock screen content
      Column {
        anchors {
          horizontalCenter: parent.horizontalCenter
          top: statusBar.bottom
          topMargin: 14 * phoneRoot.sf
        }
        spacing: 2 * phoneRoot.sf

        // Big time
        Text {
          text: clockTimer.currentTime
          color: "white"
          font.pixelSize: 26 * phoneRoot.sf
          font.weight: Font.Light
          anchors.horizontalCenter: parent.horizontalCenter
          style: Text.Raised
          styleColor: Qt.rgba(0, 0, 0, 0.4)
        }

        // Date
        Text {
          text: clockTimer.currentDate
          color: Qt.rgba(1, 1, 1, 0.75)
          font.pixelSize: 6 * phoneRoot.sf
          font.weight: Font.Normal
          anchors.horizontalCenter: parent.horizontalCenter
        }

        // Network type badge
        Rectangle {
          visible: phoneRoot.networkType !== ""
          anchors.horizontalCenter: parent.horizontalCenter
          width: netTypeLabel.implicitWidth + 6 * phoneRoot.sf
          height: 9 * phoneRoot.sf
          radius: 4.5 * phoneRoot.sf
          color: Qt.rgba(1, 1, 1, 0.12)

          Text {
            id: netTypeLabel
            anchors.centerIn: parent
            text: phoneRoot.networkType
            color: Qt.rgba(1, 1, 1, 0.85)
            font.pixelSize: 5 * phoneRoot.sf
            font.weight: Font.Medium
            font.letterSpacing: 0.5
          }
        }
      }

      // Notification pill (bottom area)
      Rectangle {
        visible: phoneRoot.notificationCount > 0
        anchors {
          horizontalCenter: parent.horizontalCenter
          bottom: homeIndicator.top
          bottomMargin: 10 * phoneRoot.sf
        }
        width: notifContent.implicitWidth + 10 * phoneRoot.sf
        height: 14 * phoneRoot.sf
        radius: 7 * phoneRoot.sf
        color: Qt.rgba(1, 1, 1, 0.13)

        Row {
          id: notifContent
          anchors.centerIn: parent
          spacing: 3 * phoneRoot.sf

          Rectangle {
            width: 5 * phoneRoot.sf
            height: 5 * phoneRoot.sf
            radius: 2.5 * phoneRoot.sf
            color: "#007aff"
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            text: phoneRoot.notificationCount + (phoneRoot.notificationCount === 1 ? " notif" : " notifs")
            color: "white"
            font.pixelSize: 5.5 * phoneRoot.sf
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
          }
        }
      }

      // Home indicator
      Rectangle {
        id: homeIndicator
        anchors {
          bottom: parent.bottom
          horizontalCenter: parent.horizontalCenter
          bottomMargin: 6 * phoneRoot.sf
        }
        width: 40 * phoneRoot.sf
        height: 4 * phoneRoot.sf
        radius: 2 * phoneRoot.sf
        color: "white"
        opacity: 0.35
      }
    }
  }

  Timer {
    id: clockTimer
    property string currentTime: Qt.formatDateTime(new Date(), "hh:mm")
    property string currentDate: Qt.formatDateTime(new Date(), "ddd, MMM d")
    interval: 30000
    running: true
    repeat: true
    onTriggered: {
      currentTime = Qt.formatDateTime(new Date(), "hh:mm")
      currentDate = Qt.formatDateTime(new Date(), "ddd, MMM d")
    }
  }
}
