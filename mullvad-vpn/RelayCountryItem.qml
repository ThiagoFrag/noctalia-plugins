import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import qs.Commons
import qs.Widgets

Rectangle {
  id: root

  property var country: ({})
  property string currentCountryCode: ""
  property string currentCityCode: ""
  property bool expanded: false
  property var flagFn: null

  signal pickLocation(string countryCode, string cityCode, string hostname)
  signal clicked()

  readonly property bool isCurrent: country?.code === currentCountryCode
  readonly property string flag: flagFn ? flagFn(country?.code || "") : ""

  Layout.fillWidth: true
  implicitHeight: contentColumn.implicitHeight + Style.marginS * 2
  radius: Style.radiusM
  color: hoverArea.containsMouse ? Qt.alpha(Color.mPrimary, 0.08)
       : isCurrent ? Qt.alpha(Color.mPrimary, 0.10)
       : "transparent"
  border.width: isCurrent ? 1 : 0
  border.color: Qt.alpha(Color.mPrimary, 0.35)

  Behavior on color {
    ColorAnimation { duration: 180; easing.type: Easing.OutCubic }
  }

  ColumnLayout {
    id: contentColumn
    width: parent.width
    spacing: 0

    RowLayout {
      Layout.fillWidth: true
      Layout.margins: Style.marginS
      spacing: Style.marginS

      NText {
        text: root.flag
        pointSize: Style.fontSizeL
        visible: root.flag !== ""
      }

      NText {
        Layout.fillWidth: true
        text: country?.name ?? ""
        pointSize: Style.fontSizeM
        font.weight: Style.fontWeightMedium
        color: Color.mOnSurface
        elide: Text.ElideRight
      }

      NText {
        text: (country?.cities?.length ?? 0) + ""
        pointSize: Style.fontSizeXS
        color: Color.mOnSurfaceVariant
      }

      NIcon {
        icon: root.expanded ? "chevron-up" : "chevron-down"
        pointSize: Style.fontSizeM
        color: Color.mOnSurfaceVariant

        Behavior on rotation {
          NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
      }
    }

    // Cities expand smoothly via clipped container.
    Item {
      id: expandedArea
      Layout.fillWidth: true
      Layout.preferredHeight: root.expanded ? citiesColumn.implicitHeight + Style.marginS : 0
      clip: true
      opacity: root.expanded ? 1.0 : 0.0

      Behavior on Layout.preferredHeight {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
      }
      Behavior on opacity {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
      }

      ColumnLayout {
        id: citiesColumn
        width: parent.width
        spacing: 2

        Repeater {
          model: country?.cities ?? []

          Rectangle {
            id: cityRow
            readonly property var city: modelData
            readonly property bool selectedCity: root.isCurrent && city.code === root.currentCityCode

            Layout.fillWidth: true
            Layout.leftMargin: Style.marginL
            Layout.rightMargin: Style.marginS
            implicitHeight: cityLabel.implicitHeight + Style.marginS
            radius: Style.radiusS
            color: cityMouse.containsMouse ? Qt.alpha(Color.mPrimary, 0.15)
                 : selectedCity ? Qt.alpha(Color.mPrimary, 0.20)
                 : "transparent"

            Behavior on color {
              ColorAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: Style.marginS
              anchors.rightMargin: Style.marginS
              spacing: Style.marginS

              Rectangle {
                width: 6
                height: 6
                radius: 3
                color: cityRow.selectedCity ? Color.mPrimary : Qt.alpha(Color.mOnSurface, 0.30)
                Behavior on color { ColorAnimation { duration: 160 } }
              }

              NText {
                id: cityLabel
                Layout.fillWidth: true
                text: cityRow.city.name + " (" + cityRow.city.code + ")"
                pointSize: Style.fontSizeS
                color: cityRow.selectedCity ? Color.mPrimary : Color.mOnSurface
                elide: Text.ElideRight
              }

              NText {
                text: (cityRow.city.servers?.length ?? 0) + ""
                pointSize: Style.fontSizeXXS
                color: Color.mOnSurfaceVariant
              }
            }

            MouseArea {
              id: cityMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.pickLocation(country.code, cityRow.city.code, "")
            }
          }
        }
      }
    }
  }

  MouseArea {
    id: hoverArea
    anchors.fill: parent
    anchors.bottomMargin: expandedArea.height
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
