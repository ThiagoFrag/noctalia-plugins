import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Modules.Bar.Extras
import qs.Modules.Panels.Settings
import qs.Services.UI
import qs.Widgets

Item {
  id: root

  property var pluginApi: null
  property ShellScreen screen
  property string widgetId: ""
  property string section: ""
  property int sectionWidgetIndex: -1
  property int sectionWidgetsCount: 0

  readonly property string screenName: screen ? screen.name : ""
  readonly property var main: pluginApi?.mainInstance ?? null
  readonly property bool airplaying: main?.airplayRunning ?? false
  readonly property bool airplayConnected: main?.airplayConnected ?? false

  implicitWidth:  layout.implicitWidth
  implicitHeight: pill.height

  Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

  RowLayout {
    id: layout
    anchors.fill: parent
    spacing: Style.marginXS

    BarPill {
      id: pill
      Layout.alignment: Qt.AlignVCenter
      screen: root.screen
      oppositeDirection: BarService.getPillDirection(root)
      icon: root.main?.getConnectionStateIcon(root.main?.mainDevice ?? null, root.main?.daemonAvailable ?? false) ?? "exclamation-circle"
      autoHide: false
      text: {
        var m = root.main
        if (!m || !m.daemonAvailable || !m.mainDevice) return ""
        if (m.mainDevice.batteryCharge === -1) return ""
        return m.mainDevice.batteryCharge + "%"
      }
      tooltipText: pluginApi?.tr("bar.tooltip")
      onClicked: {
        if (pluginApi) {
          pluginApi.openPanel(root.screen, this)
        }
      }
    }

    // AirPlay activity indicator — stacked broadcast bars next to the pill.
    Item {
      Layout.alignment: Qt.AlignVCenter
      Layout.preferredWidth:  root.airplaying ? 10 : 0
      Layout.preferredHeight: 12
      opacity: root.airplaying ? 1 : 0
      visible: opacity > 0

      Behavior on Layout.preferredWidth { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
      Behavior on opacity               { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

      Repeater {
        model: 3
        Rectangle {
          required property int index
          width: parent.width
          height: 1.6
          radius: 0.8
          color: root.airplayConnected ? Color.mPrimary : Color.mSecondary
          y: index * 3.6

          Behavior on color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }

          SequentialAnimation on opacity {
            running: root.airplaying
            loops: Animation.Infinite
            PauseAnimation  { duration: index * 180 }
            NumberAnimation { to: 1.0; duration: 350; easing.type: Easing.OutCubic }
            NumberAnimation { to: 0.2; duration: 350; easing.type: Easing.InCubic }
            PauseAnimation  { duration: (2 - index) * 180 + 200 }
          }
        }
      }
    }
  }
}
