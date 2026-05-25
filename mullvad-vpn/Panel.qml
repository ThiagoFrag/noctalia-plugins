import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Widgets
import qs.Services.UI

Item {
  id: root

  property var pluginApi: null
  property ShellScreen screen
  readonly property var geometryPlaceholder: panelContainer
  readonly property bool allowAttach: true
  readonly property var main: pluginApi?.mainInstance ?? null
  readonly property var relayTree: main?.relayTree ?? []
  readonly property string statusKey: main ? "panel.status." + main.status : "panel.status.unknown"

  property string searchQuery: ""
  property string expandedCountry: ""

  readonly property var filteredRelayTree: {
    var q = (searchQuery || "").trim().toLowerCase()
    if (q === "") return relayTree
    return relayTree.filter(function (c) {
      if ((c.name || "").toLowerCase().indexOf(q) !== -1) return true
      if ((c.code || "").toLowerCase().indexOf(q) !== -1) return true
      var hit = (c.cities || []).some(function (city) {
        return (city.name || "").toLowerCase().indexOf(q) !== -1
            || (city.code || "").toLowerCase().indexOf(q) !== -1
      })
      return hit
    })
  }

  property real contentPreferredWidth: Math.round(440 * Style.uiScaleRatio)
  property real contentPreferredHeight: Math.min(620, mainColumn.implicitHeight + Style.marginL * 2)

  Component.onCompleted: if (main) main.refresh()

  Rectangle {
    id: panelContainer
    anchors.fill: parent
    color: "transparent"

    ColumnLayout {
      id: mainColumn
      anchors.fill: parent
      anchors.margins: Style.marginL
      spacing: Style.marginM

      // ── Header ────────────────────────────────────────────────────────────
      NBox {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(headerColumn.implicitHeight + Style.marginM * 2)

        ColumnLayout {
          id: headerColumn
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginS

          RowLayout {
            Layout.fillWidth: true
            spacing: Style.marginM

            MullvadIcon {
              pointSize: Style.fontSizeXXL
              connected: main?.isConnected ?? false
              connecting: main?.isBusy ?? false
              blocked: main?.isBlocked ?? false
            }

            ColumnLayout {
              Layout.fillWidth: true
              spacing: 2

              NText {
                text: pluginApi?.tr("panel.title")
                pointSize: Style.fontSizeL
                font.weight: Style.fontWeightBold
                color: Color.mOnSurface
              }

              RowLayout {
                spacing: Style.marginXS

                Rectangle {
                  width: 8
                  height: 8
                  radius: 4
                  color: (main?.isConnected) ? Color.mPrimary
                       : (main?.isBlocked) ? Color.mError
                       : (main?.isBusy) ? Color.mPrimary
                       : Color.mOnSurfaceVariant
                  opacity: (main?.isBusy) ? 0.5 : 1.0

                  SequentialAnimation on opacity {
                    running: main?.isBusy ?? false
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.3; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                    NumberAnimation { from: 1.0; to: 0.3; duration: 600; easing.type: Easing.InOutSine }
                  }
                }

                NText {
                  text: pluginApi?.tr(statusKey)
                  pointSize: Style.fontSizeS
                  color: Color.mOnSurfaceVariant
                }
              }
            }

            NIconButton {
              icon: "refresh"
              tooltipText: pluginApi?.tr("actions.refresh")
              baseSize: Style.baseWidgetSize * 0.8
              onClicked: main?.refresh()
            }

            NIconButton {
              icon: "close"
              baseSize: Style.baseWidgetSize * 0.8
              onClicked: pluginApi?.closePanel(pluginApi.panelOpenScreen)
            }
          }
        }
      }

      // ── Installation guard ────────────────────────────────────────────────
      NBox {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(notInstalledColumn.implicitHeight + Style.marginM * 2)
        visible: main && !main.installed

        ColumnLayout {
          id: notInstalledColumn
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginS

          NText {
            text: pluginApi?.tr("panel.not-installed-title")
            pointSize: Style.fontSizeM
            font.weight: Style.fontWeightMedium
            color: Color.mError
          }

          NText {
            Layout.fillWidth: true
            text: pluginApi?.tr("panel.not-installed-body")
            pointSize: Style.fontSizeS
            color: Color.mOnSurfaceVariant
            wrapMode: Text.Wrap
          }

          NButton {
            text: pluginApi?.tr("panel.install-help")
            icon: "external-link"
            outlined: true
            onClicked: Qt.openUrlExternally("https://mullvad.net/help/install-mullvad-app-linux")
          }
        }
      }

      // ── Current connection card ───────────────────────────────────────────
      NBox {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(currentColumn.implicitHeight + Style.marginM * 2)
        visible: main && main.installed
        color: main?.isConnected ? Qt.alpha(Color.mPrimary, 0.10) : Color.mSurface

        Behavior on color {
          ColorAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        ColumnLayout {
          id: currentColumn
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginXS

          RowLayout {
            Layout.fillWidth: true
            spacing: Style.marginS

            NText {
              text: pluginApi?.tr("panel.current-relay")
              pointSize: Style.fontSizeXS
              color: Color.mOnSurfaceVariant
            }

            Item { Layout.fillWidth: true }

            NText {
              text: main?.tunnelProtocol || ""
              pointSize: Style.fontSizeXXS
              color: Color.mOnSurfaceVariant
              visible: text !== ""
            }
          }

          NText {
            Layout.fillWidth: true
            text: main?.relayHostname || pluginApi?.tr("panel.no-relay")
            pointSize: Style.fontSizeL
            font.weight: Style.fontWeightMedium
            font.family: Settings.data.ui.fontFixed
            color: Color.mOnSurface
            elide: Text.ElideRight
          }

          NText {
            Layout.fillWidth: true
            text: {
              var parts = []
              if (main?.city) parts.push(main.city)
              if (main?.country) parts.push(main.country)
              return parts.join(", ")
            }
            pointSize: Style.fontSizeS
            color: Color.mOnSurfaceVariant
            visible: text !== ""
          }

          NText {
            Layout.fillWidth: true
            text: main?.visibleIp ? (pluginApi?.tr("panel.ip-address") + ": " + main.visibleIp) : ""
            pointSize: Style.fontSizeXS
            color: Color.mOnSurfaceVariant
            font.family: Settings.data.ui.fontFixed
            visible: text !== ""
          }
        }
      }

      // ── Server picker ─────────────────────────────────────────────────────
      NBox {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: main && main.installed

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginS

          RowLayout {
            Layout.fillWidth: true
            spacing: Style.marginS

            NLabel {
              label: pluginApi?.tr("panel.select-relay")
              Layout.fillWidth: true
            }

            NButton {
              text: pluginApi?.tr("panel.any-location")
              icon: "world"
              fontSize: Style.fontSizeXS
              outlined: true
              onClicked: main?.setRelayAny()
            }
          }

          NTextInput {
            Layout.fillWidth: true
            placeholderText: pluginApi?.tr("panel.search-placeholder")
            inputIconName: "search"
            text: root.searchQuery
            onTextChanged: root.searchQuery = text
          }

          NScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            horizontalPolicy: ScrollBar.AlwaysOff
            verticalPolicy: ScrollBar.AsNeeded
            reserveScrollbarSpace: false

            ColumnLayout {
              width: parent.width
              spacing: Style.marginXS

              Repeater {
                model: root.filteredRelayTree

                RelayCountryItem {
                  country: modelData
                  currentCountryCode: main?.countryCode ?? ""
                  expanded: root.expandedCountry === modelData.code
                  flagFn: main ? main.flagEmoji : null
                  onClicked: root.expandedCountry = root.expandedCountry === modelData.code ? "" : modelData.code
                  onPickLocation: (cc, cy, host) => {
                    main?.setRelayLocation(cc, cy, host)
                    pluginApi?.closePanel(pluginApi.panelOpenScreen)
                  }
                }
              }

              NBusyIndicator {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Style.marginL
                visible: root.relayTree.length === 0
                running: visible
                color: Color.mPrimary
                size: Style.baseWidgetSize * 0.5
              }
            }
          }
        }
      }

      // ── Toggles ───────────────────────────────────────────────────────────
      NBox {
        Layout.fillWidth: true
        visible: main && main.installed
        Layout.preferredHeight: Math.round(togglesColumn.implicitHeight + Style.marginM * 2)

        ColumnLayout {
          id: togglesColumn
          anchors.fill: parent
          anchors.margins: Style.marginM
          spacing: Style.marginXS

          NToggle {
            Layout.fillWidth: true
            label: pluginApi?.tr("panel.kill-switch")
            checked: main?.killSwitch ?? false
            onToggled: checked => main?.setKillSwitch(checked)
          }

          NToggle {
            Layout.fillWidth: true
            label: pluginApi?.tr("panel.lan-sharing")
            checked: main?.lanSharing ?? false
            onToggled: checked => main?.setLanSharing(checked)
          }
        }
      }

      // ── Primary action ────────────────────────────────────────────────────
      NButton {
        Layout.fillWidth: true
        visible: main && main.installed
        text: main?.isConnected ? pluginApi?.tr("actions.disconnect") : pluginApi?.tr("actions.connect")
        icon: main?.isConnected ? "shield-off" : "shield-check"
        backgroundColor: main?.isConnected ? Color.mError : Color.mPrimary
        textColor: main?.isConnected ? Color.mOnError : Color.mOnPrimary
        enabled: !(main?.isBusy ?? false)
        onClicked: {
          if (main?.isConnected) main.disconnect()
          else main?.connect()
        }
      }
    }
  }
}
