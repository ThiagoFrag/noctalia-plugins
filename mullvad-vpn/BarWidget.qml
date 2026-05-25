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
  readonly property bool connected: main?.isConnected ?? false
  readonly property bool busy: main?.isBusy ?? false
  readonly property bool blocked: main?.isBlocked ?? false
  readonly property bool installed: main?.installed ?? false

  readonly property bool showLabel: !(main?.compactMode ?? false) && (main?.showRelay ?? false) && connected
  readonly property string flag: (main?.showCountry && main?.countryCode) ? main.flagEmoji(main.countryCode) : ""
  readonly property string label: {
    if (!main || !connected) return ""
    var name = main.relayHostname || main.relayLabel()
    return (flag ? flag + "  " : "") + name
  }

  readonly property real contentWidth: showLabel
    ? contentRow.implicitWidth + Style.marginM * 2
    : Style.capsuleHeight
  readonly property real contentHeight: Style.capsuleHeight

  implicitWidth: contentWidth
  implicitHeight: contentHeight

  Rectangle {
    id: capsule
    x: Style.pixelAlignCenter(parent.width, width)
    y: Style.pixelAlignCenter(parent.height, height)
    width: root.contentWidth
    height: root.contentHeight
    color: mouseArea.containsMouse ? Color.mHover : Style.capsuleColor
    radius: Style.radiusL

    Behavior on width {
      NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    RowLayout {
      id: contentRow
      anchors.centerIn: parent
      spacing: Style.marginS

      MullvadIcon {
        pointSize: Style.fontSizeL
        applyUiScale: false
        connected: root.connected
        connecting: root.busy
        blocked: root.blocked
        hovered: mouseArea.containsMouse
      }

      NText {
        visible: root.showLabel
        text: root.label
        pointSize: Style.fontSizeXS
        color: mouseArea.containsMouse ? Color.mOnHover : Color.mOnSurface
        font.family: Settings.data.ui.fontFixed
        Layout.rightMargin: Style.marginXS
      }
    }
  }

  NPopupContextMenu {
    id: contextMenu

    model: [
      {
        label: root.connected ? pluginApi?.tr("actions.disconnect") : pluginApi?.tr("actions.connect"),
        action: "toggle",
        icon: root.connected ? "shield-off" : "shield-check",
        enabled: root.installed
      },
      {
        label: pluginApi?.tr("actions.reconnect"),
        action: "reconnect",
        icon: "refresh",
        enabled: root.installed && root.connected
      },
      {
        label: pluginApi?.tr("actions.refresh"),
        action: "refresh",
        icon: "refresh"
      },
      {
        label: pluginApi?.tr("actions.settings"),
        action: "settings",
        icon: "settings"
      }
    ]

    onTriggered: action => {
      contextMenu.close()
      PanelService.closeContextMenu(screen)

      if (action === "toggle") {
        if (root.connected) main?.disconnectMullvad()
        else main?.connectMullvad()
      } else if (action === "reconnect") {
        main?.reconnectMullvad()
      } else if (action === "refresh") {
        main?.refresh()
      } else if (action === "settings") {
        BarService.openPluginSettings(screen, pluginApi.manifest)
      }
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    onClicked: mouse => {
      if (mouse.button === Qt.LeftButton) {
        pluginApi?.openPanel(root.screen, root)
      } else if (mouse.button === Qt.RightButton) {
        PanelService.showContextMenu(contextMenu, root, screen)
      }
    }
  }

}
