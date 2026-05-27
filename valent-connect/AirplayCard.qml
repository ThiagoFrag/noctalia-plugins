import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Services.UI
import qs.Widgets

NBox {
  id: root

  required property var main
  required property var pluginApi

  Layout.fillWidth: true
  implicitHeight: row.implicitHeight + Style.marginXL

  readonly property bool   available: main?.airplayAvailable ?? false
  readonly property bool   running:   main?.airplayRunning   ?? false
  readonly property bool   connected: main?.airplayConnected ?? false
  readonly property string lastError: main?.airplayError     ?? ""

  function _tr(key, fallback) {
    return pluginApi?.tr(key) ?? fallback
  }

  RowLayout {
    id: row
    anchors { fill: parent; margins: Style.marginM }
    spacing: Style.marginM

    NIcon {
      id: statusIcon
      icon: "broadcast"
      pointSize: Style.fontSizeXL
      color: root.connected ? Color.mPrimary
           : root.running   ? Color.mSecondary
           : Color.mOnSurfaceVariant

      // Pulse while waiting for the iPhone to connect.
      SequentialAnimation on opacity {
        running: root.running && !root.connected
        loops: Animation.Infinite
        NumberAnimation { to: 0.35; duration: 800; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0;  duration: 800; easing.type: Easing.InOutSine }
      }
      Binding on opacity {
        when: !root.running || root.connected
        value: root.available ? 1.0 : 0.4
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      NText {
        text: root._tr("airplay.title", "AirPlay Receiver")
        pointSize: Style.fontSizeM
        font.weight: Style.fontWeightBold
        color: Color.mOnSurface
      }

      NText {
        text: !root.available  ? root._tr("airplay.not-installed", "uxplay is not installed")
            : root.lastError !== "" ? root.lastError
            : root.connected   ? root._tr("airplay.connected", "Connected — mirroring active")
            : root.running     ? root._tr("airplay.running",   "Waiting — open Control Center on iPhone")
            :                    root._tr("airplay.idle",      "Start to mirror your iPhone screen")
        pointSize: Style.fontSizeXS
        color: root.lastError !== "" ? Color.mError : Color.mOnSurfaceVariant
        wrapMode: Text.WordWrap
        Layout.fillWidth: true
        elide: Text.ElideRight
        maximumLineCount: 2
      }
    }

    // Quick-action: fullscreen the mirror window via niri.
    // Only shown when actively mirroring.
    NIconButton {
      visible: root.connected
      icon: "maximize"
      tooltipText: root._tr("airplay.maximize", "Maximize mirror window")
      baseSize: Style.baseWidgetSize * 0.8
      onClicked: { if (main?.fullscreenAirplayWindow) main.fullscreenAirplayWindow() }
    }

    NButton {
      text: root.running
            ? root._tr("airplay.stop",  "Stop")
            : root._tr("airplay.start", "Start")
      backgroundColor: root.running ? Color.mError : Color.mPrimary
      enabled: root.available
      opacity: enabled ? 1.0 : 0.5
      onClicked: { if (main?.toggleAirplay) main.toggleAirplay() }
    }
  }
}
