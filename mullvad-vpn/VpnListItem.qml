import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Widgets

NBox {
  id: root

  property string name: ""
  property string type: ""
  property bool isConnected: false
  property bool isLoading: false
  property bool confirmingDelete: false
  property bool canEdit: true

  signal connectClicked()
  signal disconnectClicked()
  signal editClicked()
  signal removeClicked()
  signal confirmRemoveClicked()
  signal cancelRemoveClicked()

  Layout.fillWidth: true
  implicitHeight: Math.round(rowContent.implicitHeight + Style.marginM * 2)

  color: confirmingDelete ? Qt.alpha(Color.mError, 0.12)
       : isConnected ? Qt.alpha(Color.mPrimary, 0.12)
       : Color.mSurface

  Behavior on color {
    ColorAnimation { duration: 200; easing.type: Easing.OutCubic }
  }

  RowLayout {
    id: rowContent
    anchors.fill: parent
    anchors.margins: Style.marginM
    spacing: Style.marginS

    NIcon {
      icon: root.type === "wireguard" ? "shield" : "router"
      pointSize: Style.fontSizeXL
      color: root.isConnected ? Color.mPrimary : Color.mOnSurfaceVariant
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      NText {
        Layout.fillWidth: true
        text: root.name
        pointSize: Style.fontSizeM
        font.weight: Style.fontWeightMedium
        color: Color.mOnSurface
        elide: Text.ElideRight
      }

      RowLayout {
        spacing: Style.marginXS

        NText {
          text: root.type
          pointSize: Style.fontSizeXXS
          color: Color.mOnSurfaceVariant
        }

        Rectangle {
          visible: root.isConnected
          color: Color.mPrimary
          radius: height / 2
          implicitWidth: connectedPill.implicitWidth + Style.marginS * 2
          implicitHeight: connectedPill.implicitHeight + Style.marginXXS * 2

          NText {
            id: connectedPill
            anchors.centerIn: parent
            text: pluginApi?.tr("panel.status.connected")
            pointSize: Style.fontSizeXXS
            color: Color.mOnPrimary
            font.weight: Style.fontWeightMedium
          }
        }
      }
    }

    NBusyIndicator {
      visible: root.isLoading
      running: visible
      color: Color.mPrimary
      size: Style.baseWidgetSize * 0.45
    }

    // Normal mode: edit/remove + connect/disconnect
    NIconButton {
      visible: !root.confirmingDelete
      icon: "edit"
      tooltipText: pluginApi?.tr("actions.edit")
      baseSize: Style.baseWidgetSize * 0.7
      enabled: root.canEdit
      onClicked: root.editClicked()
    }

    NIconButton {
      visible: !root.confirmingDelete
      icon: "trash-x"
      tooltipText: pluginApi?.tr("actions.remove")
      baseSize: Style.baseWidgetSize * 0.7
      onClicked: root.removeClicked()
    }

    NButton {
      visible: !root.confirmingDelete
      text: root.isConnected ? pluginApi?.tr("actions.disconnect") : pluginApi?.tr("actions.connect")
      fontSize: Style.fontSizeXS
      outlined: !root.isConnected
      backgroundColor: root.isConnected ? Color.mError : Color.mPrimary
      enabled: !root.isLoading
      onClicked: {
        if (root.isConnected) root.disconnectClicked()
        else root.connectClicked()
      }
    }

    // Confirm-delete mode
    NText {
      visible: root.confirmingDelete
      text: pluginApi?.tr("panel.confirm-delete")
      pointSize: Style.fontSizeXS
      color: Color.mError
      Layout.alignment: Qt.AlignVCenter
    }

    NButton {
      visible: root.confirmingDelete
      text: pluginApi?.tr("actions.remove")
      fontSize: Style.fontSizeXS
      backgroundColor: Color.mError
      onClicked: root.confirmRemoveClicked()
    }

    NButton {
      visible: root.confirmingDelete
      text: pluginApi?.tr("actions.cancel")
      fontSize: Style.fontSizeXS
      outlined: true
      onClicked: root.cancelRemoveClicked()
    }
  }
}
