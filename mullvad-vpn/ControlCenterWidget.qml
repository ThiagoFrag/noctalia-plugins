import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Widgets

Rectangle {
  id: root

  property var pluginApi: null
  property ShellScreen screen
  property string widgetId: ""

  readonly property var main: pluginApi?.mainInstance ?? null
  readonly property bool connected: main?.isConnected ?? false
  readonly property bool busy: main?.isBusy ?? false
  readonly property bool blocked: main?.isBlocked ?? false
  readonly property bool installed: main?.installed ?? false

  Layout.fillWidth: true
  implicitHeight: contentRow.implicitHeight + Style.marginM * 2
  radius: Style.radiusM
  color: hoverArea.containsMouse ? Color.mHover : Color.mSurface

  Behavior on color {
    ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
  }

  RowLayout {
    id: contentRow
    anchors.fill: parent
    anchors.margins: Style.marginM
    spacing: Style.marginM

    MullvadIcon {
      pointSize: Style.fontSizeXXL
      connected: root.connected
      connecting: root.busy
      blocked: root.blocked
      hovered: hoverArea.containsMouse
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      NText {
        text: pluginApi?.tr("panel.title")
        pointSize: Style.fontSizeM
        font.weight: Style.fontWeightMedium
        color: Color.mOnSurface
      }

      NText {
        text: {
          if (!installed) return pluginApi?.tr("bar.tooltip.not-installed")
          if (connected) return main?.relayHostname || pluginApi?.tr("panel.status.connected")
          if (busy) return pluginApi?.tr("panel.status.connecting")
          if (blocked) return pluginApi?.tr("panel.status.blocked")
          return pluginApi?.tr("panel.status.disconnected")
        }
        pointSize: Style.fontSizeS
        color: Color.mOnSurfaceVariant
        elide: Text.ElideRight
        Layout.fillWidth: true
      }
    }

    NIconButton {
      icon: root.connected ? "shield-off" : "shield-check"
      tooltipText: root.connected ? pluginApi?.tr("actions.disconnect") : pluginApi?.tr("actions.connect")
      enabled: root.installed && !root.busy
      baseSize: Style.baseWidgetSize * 0.8
      onClicked: {
        if (root.connected) main?.disconnectMullvad()
        else main?.connectMullvad()
      }
    }
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton
    onClicked: pluginApi?.openPanel(root.screen, root)
  }
}
