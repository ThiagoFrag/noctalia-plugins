import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Widgets

Rectangle {
  id: root

  property string title: ""
  property string description: ""
  property string command: ""
  property bool ok: false
  property string okLabel: ""
  property string missingLabel: ""

  signal copyClicked()

  Layout.fillWidth: true
  implicitHeight: contentRow.implicitHeight + Style.marginM * 2
  radius: Style.radiusS
  color: ok ? Qt.alpha(Color.mPrimary, 0.07) : Qt.alpha(Color.mError, 0.08)
  border.width: 1
  border.color: ok ? Qt.alpha(Color.mPrimary, 0.25) : Qt.alpha(Color.mError, 0.30)

  Behavior on color {
    ColorAnimation { duration: 200; easing.type: Easing.OutCubic }
  }

  RowLayout {
    id: contentRow
    anchors.fill: parent
    anchors.margins: Style.marginM
    spacing: Style.marginM

    NIcon {
      icon: root.ok ? "circle-check" : "alert-circle"
      pointSize: Style.fontSizeXL
      color: root.ok ? Color.mPrimary : Color.mError
      Layout.alignment: Qt.AlignTop
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      RowLayout {
        spacing: Style.marginS

        NText {
          text: root.title
          pointSize: Style.fontSizeM
          font.weight: Style.fontWeightMedium
          color: Color.mOnSurface
        }

        Rectangle {
          radius: height / 2
          color: root.ok ? Qt.alpha(Color.mPrimary, 0.20) : Qt.alpha(Color.mError, 0.20)
          implicitWidth: statusPill.implicitWidth + Style.marginS * 2
          implicitHeight: statusPill.implicitHeight + Style.marginXXS * 2

          NText {
            id: statusPill
            anchors.centerIn: parent
            text: root.ok ? root.okLabel : root.missingLabel
            pointSize: Style.fontSizeXXS
            font.weight: Style.fontWeightMedium
            color: root.ok ? Color.mPrimary : Color.mError
          }
        }

        Item { Layout.fillWidth: true }
      }

      NText {
        Layout.fillWidth: true
        text: root.description
        pointSize: Style.fontSizeXS
        color: Color.mOnSurfaceVariant
        wrapMode: Text.Wrap
        visible: text !== ""
      }

      Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: Style.marginXS
        visible: !root.ok && root.command !== ""
        radius: Style.radiusXS
        color: Qt.alpha(Color.mOnSurface, 0.06)
        implicitHeight: cmdRow.implicitHeight + Style.marginXS * 2

        RowLayout {
          id: cmdRow
          anchors.fill: parent
          anchors.leftMargin: Style.marginS
          anchors.rightMargin: Style.marginXS
          spacing: Style.marginS

          NText {
            Layout.fillWidth: true
            text: root.command
            pointSize: Style.fontSizeXS
            font.family: Settings.data.ui.fontFixed
            color: Color.mOnSurface
            elide: Text.ElideRight
          }

          NIconButton {
            icon: "clipboard"
            tooltipText: pluginApi?.tr("panel.setup.copy")
            baseSize: Style.baseWidgetSize * 0.65
            onClicked: root.copyClicked()
          }
        }
      }
    }
  }
}
