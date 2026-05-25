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
  readonly property var nmVpnList: main?.nmVpnList ?? []
  readonly property string statusKey: main ? "panel.status." + main.status : "panel.status.unknown"

  property string searchQuery: ""
  property string expandedCountry: ""
  property string pendingDeleteUuid: ""
  property string loginInput: ""

  readonly property var filteredRelayTree: {
    var q = (searchQuery || "").trim().toLowerCase()
    if (q === "") return relayTree
    return relayTree.filter(function (c) {
      if ((c.name || "").toLowerCase().indexOf(q) !== -1) return true
      if ((c.code || "").toLowerCase().indexOf(q) !== -1) return true
      return (c.cities || []).some(function (city) {
        return (city.name || "").toLowerCase().indexOf(q) !== -1
            || (city.code || "").toLowerCase().indexOf(q) !== -1
      })
    })
  }

  property real contentPreferredWidth: Math.round(460 * Style.uiScaleRatio)
  property real contentPreferredHeight: Math.min(720, mainColumn.implicitHeight + Style.marginL * 2)

  Component.onCompleted: if (main) main.refresh()

  Rectangle {
    id: panelContainer
    anchors.fill: parent
    color: "transparent"

    NScrollView {
      anchors.fill: parent
      horizontalPolicy: ScrollBar.AlwaysOff
      verticalPolicy: ScrollBar.AsNeeded
      reserveScrollbarSpace: false

      ColumnLayout {
        id: mainColumn
        width: parent.width
        anchors.margins: Style.marginL
        spacing: Style.marginM

        // ── Header ────────────────────────────────────────────────────────
        NBox {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(headerColumn.implicitHeight + Style.marginM * 2)

          RowLayout {
            id: headerColumn
            anchors.fill: parent
            anchors.margins: Style.marginM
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

        // ── Setup checklist ───────────────────────────────────────────────
        // Shows up whenever something is missing so the user knows exactly
        // what to install and can copy the commands directly.
        NBox {
          id: setupBox
          readonly property bool everythingReady: main
            && main.installed
            && main.daemonRunning
            && main.nmCliAvailable
            && main.nmEditorAvailable

          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(setupColumn.implicitHeight + Style.marginL * 2)
          visible: main && !everythingReady

          ColumnLayout {
            id: setupColumn
            anchors.fill: parent
            anchors.margins: Style.marginL
            spacing: Style.marginM

            RowLayout {
              spacing: Style.marginS

              NIcon { icon: "tool"; pointSize: Style.fontSizeL; color: Color.mPrimary }
              ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                NText {
                  text: pluginApi?.tr("panel.setup.title")
                  pointSize: Style.fontSizeM
                  font.weight: Style.fontWeightBold
                  color: Color.mOnSurface
                }

                NText {
                  Layout.fillWidth: true
                  text: pluginApi?.tr("panel.setup.subtitle")
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                  wrapMode: Text.Wrap
                }
              }
            }

            SetupRow {
              title: pluginApi?.tr("panel.setup.mullvad-cli")
              description: pluginApi?.tr("panel.setup.mullvad-cli-desc")
              ok: main?.installed ?? false
              okLabel: pluginApi?.tr("panel.setup.installed")
              missingLabel: pluginApi?.tr("panel.setup.missing")
              command: "yay -S mullvad-vpn-bin"
              onCopyClicked: main?.copyToClipboard(command)
            }

            SetupRow {
              title: pluginApi?.tr("panel.setup.mullvad-daemon")
              description: pluginApi?.tr("panel.setup.mullvad-daemon-desc")
              ok: main?.daemonRunning ?? false
              okLabel: pluginApi?.tr("panel.setup.running")
              missingLabel: pluginApi?.tr("panel.setup.stopped")
              command: "sudo systemctl enable --now mullvad-daemon"
              visible: main?.installed ?? false
              onCopyClicked: main?.copyToClipboard(command)
            }

            SetupRow {
              title: pluginApi?.tr("panel.setup.nmcli")
              description: pluginApi?.tr("panel.setup.nmcli-desc")
              ok: main?.nmCliAvailable ?? false
              okLabel: pluginApi?.tr("panel.setup.installed")
              missingLabel: pluginApi?.tr("panel.setup.missing")
              command: "sudo pacman -S networkmanager && sudo systemctl enable --now NetworkManager"
              onCopyClicked: main?.copyToClipboard(command)
            }

            SetupRow {
              title: pluginApi?.tr("panel.setup.nm-editor")
              description: pluginApi?.tr("panel.setup.nm-editor-desc")
              ok: main?.nmEditorAvailable ?? false
              okLabel: pluginApi?.tr("panel.setup.installed")
              missingLabel: pluginApi?.tr("panel.setup.missing")
              command: "sudo pacman -S nm-connection-editor"
              onCopyClicked: main?.copyToClipboard(command)
            }

            NButton {
              Layout.alignment: Qt.AlignRight
              text: pluginApi?.tr("panel.install-help")
              icon: "external-link"
              outlined: true
              fontSize: Style.fontSizeXS
              visible: !(main?.installed ?? false)
              onClicked: Qt.openUrlExternally("https://mullvad.net/help/install-mullvad-app-linux")
            }
          }
        }

        // ── Mullvad login card ────────────────────────────────────────────
        NBox {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(loginColumn.implicitHeight + Style.marginL * 2)
          visible: main && main.installed && !main.accountLoggedIn

          ColumnLayout {
            id: loginColumn
            anchors.fill: parent
            anchors.margins: Style.marginL
            spacing: Style.marginM

            RowLayout {
              spacing: Style.marginS
              NIcon { icon: "key"; pointSize: Style.fontSizeL; color: Color.mPrimary }
              NText {
                text: pluginApi?.tr("panel.login.title")
                pointSize: Style.fontSizeM
                font.weight: Style.fontWeightMedium
                color: Color.mOnSurface
                Layout.fillWidth: true
              }
            }

            NText {
              Layout.fillWidth: true
              text: pluginApi?.tr("panel.login.subtitle")
              pointSize: Style.fontSizeS
              color: Color.mOnSurfaceVariant
              wrapMode: Text.Wrap
            }

            NTextInput {
              id: accountInput
              Layout.fillWidth: true
              placeholderText: pluginApi?.tr("panel.login.placeholder")
              text: root.loginInput
              inputIconName: "user"
              onTextChanged: root.loginInput = text
              Keys.onReturnPressed: main?.loginMullvad(root.loginInput)
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.marginS

              NButton {
                text: pluginApi?.tr("panel.login.create-account")
                icon: "external-link"
                outlined: true
                fontSize: Style.fontSizeS
                onClicked: Qt.openUrlExternally("https://mullvad.net/account/create")
              }

              Item { Layout.fillWidth: true }

              NButton {
                text: main?.isLoggingIn ? pluginApi?.tr("panel.login.submitting") : pluginApi?.tr("panel.login.submit")
                icon: "login"
                fontSize: Style.fontSizeS
                backgroundColor: Color.mPrimary
                textColor: Color.mOnPrimary
                enabled: !(main?.isLoggingIn ?? false) && root.loginInput.replace(/\s+/g, "").length === 16
                onClicked: main?.loginMullvad(root.loginInput)
              }
            }
          }
        }

        // ── Current connection card ───────────────────────────────────────
        NBox {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(currentColumn.implicitHeight + Style.marginL * 2)
          visible: main && main.installed && main.accountLoggedIn
          color: main?.isConnected ? Qt.alpha(Color.mPrimary, 0.12) : Color.mSurface
          border.width: main?.isConnected ? 1 : 0
          border.color: Qt.alpha(Color.mPrimary, 0.35)

          Behavior on color {
            ColorAnimation { duration: 240; easing.type: Easing.OutCubic }
          }

          RowLayout {
            id: currentColumn
            anchors.fill: parent
            anchors.margins: Style.marginL
            spacing: Style.marginM

            NText {
              text: main && main.countryCode ? main.flagEmoji(main.countryCode) : "·"
              pointSize: Style.fontSizeXXL * 1.5
              color: Color.mOnSurface
              opacity: main?.isConnected ? 1.0 : 0.45
              Layout.alignment: Qt.AlignVCenter

              Behavior on opacity {
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
              }
            }

            ColumnLayout {
              Layout.fillWidth: true
              spacing: 2

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.marginS

                NText {
                  text: pluginApi?.tr("panel.current-relay")
                  pointSize: Style.fontSizeXXS
                  color: Color.mOnSurfaceVariant
                  font.weight: Style.fontWeightMedium
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                  visible: main?.tunnelProtocol
                  color: Qt.alpha(Color.mPrimary, 0.18)
                  radius: height / 2
                  implicitWidth: protoText.implicitWidth + Style.marginS * 2
                  implicitHeight: protoText.implicitHeight + Style.marginXXS * 2

                  NText {
                    id: protoText
                    anchors.centerIn: parent
                    text: main?.tunnelProtocol || ""
                    pointSize: Style.fontSizeXXS
                    color: Color.mPrimary
                    font.weight: Style.fontWeightMedium
                  }
                }
              }

              NText {
                Layout.fillWidth: true
                text: main?.relayHostname || pluginApi?.tr("panel.no-relay")
                pointSize: Style.fontSizeL
                font.weight: Style.fontWeightBold
                font.family: Settings.data.ui.fontFixed
                color: main?.isConnected ? Color.mOnSurface : Color.mOnSurfaceVariant
                elide: Text.ElideRight
              }

              NText {
                Layout.fillWidth: true
                text: {
                  var parts = []
                  if (main?.city) parts.push(main.city)
                  if (main?.country) parts.push(main.country)
                  return parts.join(" · ")
                }
                pointSize: Style.fontSizeS
                color: Color.mOnSurfaceVariant
                visible: text !== ""
              }

              NText {
                Layout.fillWidth: true
                text: main?.visibleIp ? (pluginApi?.tr("panel.ip-address") + " · " + main.visibleIp) : ""
                pointSize: Style.fontSizeXS
                color: Color.mOnSurfaceVariant
                font.family: Settings.data.ui.fontFixed
                visible: text !== ""
              }
            }
          }
        }

        // ── Server picker ─────────────────────────────────────────────────
        NBox {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.round(serverColumn.implicitHeight + Style.marginM * 2)
          visible: main && main.installed && main.accountLoggedIn

          ColumnLayout {
            id: serverColumn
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

            Item {
              Layout.fillWidth: true
              Layout.preferredHeight: Math.min(260, relayColumn.implicitHeight)
              clip: true

              NScrollView {
                anchors.fill: parent
                horizontalPolicy: ScrollBar.AlwaysOff
                verticalPolicy: ScrollBar.AsNeeded
                reserveScrollbarSpace: false

                ColumnLayout {
                  id: relayColumn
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

            // Kill switch + LAN toggles live with the server picker so they're
            // visually grouped with what they protect.
            RowLayout {
              Layout.fillWidth: true
              Layout.topMargin: Style.marginXS
              spacing: Style.marginM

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
        }

        // ── Mullvad primary action ────────────────────────────────────────
        RowLayout {
          Layout.fillWidth: true
          visible: main && main.installed && main.accountLoggedIn
          spacing: Style.marginS

          NButton {
            Layout.fillWidth: true
            text: main?.isConnected ? pluginApi?.tr("actions.disconnect") : pluginApi?.tr("actions.connect")
            icon: main?.isConnected ? "shield-off" : "shield-check"
            backgroundColor: main?.isConnected ? Color.mError : Color.mPrimary
            textColor: main?.isConnected ? Color.mOnError : Color.mOnPrimary
            enabled: !(main?.isBusy ?? false)
            onClicked: {
              if (main?.isConnected) main.disconnectMullvad()
              else main?.connectMullvad()
            }
          }

          NIconButton {
            icon: "logout"
            tooltipText: pluginApi?.tr("panel.login.logout")
            baseSize: Style.baseWidgetSize
            onClicked: main?.logoutMullvad()
          }
        }

        // ── NetworkManager VPNs section ───────────────────────────────────
        NBox {
          Layout.fillWidth: true
          Layout.topMargin: Style.marginS
          Layout.preferredHeight: Math.round(nmColumn.implicitHeight + Style.marginM * 2)
          visible: main && main.showNetworkManagerVpns

          ColumnLayout {
            id: nmColumn
            anchors.fill: parent
            anchors.margins: Style.marginM
            spacing: Style.marginS

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.marginS

              NIcon { icon: "router"; pointSize: Style.fontSizeL; color: Color.mPrimary }
              NLabel {
                label: pluginApi?.tr("panel.section.other")
                Layout.fillWidth: true
              }

              NButton {
                text: pluginApi?.tr("panel.add-vpn")
                icon: "plus"
                outlined: true
                fontSize: Style.fontSizeXS
                enabled: main?.nmEditorAvailable ?? false
                tooltipText: !(main?.nmEditorAvailable ?? false) ? pluginApi?.tr("panel.section.editor-hint") : ""
                onClicked: main?.nmAdd("vpn")
              }

              NButton {
                text: pluginApi?.tr("panel.add-wireguard")
                icon: "plus"
                outlined: true
                fontSize: Style.fontSizeXS
                enabled: main?.nmEditorAvailable ?? false
                tooltipText: !(main?.nmEditorAvailable ?? false) ? pluginApi?.tr("panel.section.editor-hint") : ""
                onClicked: main?.nmAdd("wireguard")
              }
            }

            NText {
              visible: nmVpnList.length === 0 && (main?.nmCliAvailable ?? false)
              Layout.fillWidth: true
              text: pluginApi?.tr("panel.section.no-other")
              pointSize: Style.fontSizeS
              color: Color.mOnSurfaceVariant
              Layout.topMargin: Style.marginXS
            }

            // Editor-missing hint card — only when nmcli is around but
            // nm-connection-editor isn't, so add/edit silently failing makes sense to call out.
            Rectangle {
              visible: (main?.nmCliAvailable ?? false) && !(main?.nmEditorAvailable ?? false)
              Layout.fillWidth: true
              Layout.preferredHeight: editorHintRow.implicitHeight + Style.marginM
              radius: Style.radiusS
              color: Qt.alpha(Color.mOnSurfaceVariant, 0.08)
              border.width: 1
              border.color: Qt.alpha(Color.mOnSurfaceVariant, 0.20)

              RowLayout {
                id: editorHintRow
                anchors.fill: parent
                anchors.leftMargin: Style.marginS
                anchors.rightMargin: Style.marginS
                spacing: Style.marginS

                NIcon { icon: "info-circle"; pointSize: Style.fontSizeM; color: Color.mOnSurfaceVariant }
                NText {
                  Layout.fillWidth: true
                  text: pluginApi?.tr("panel.section.editor-hint")
                  pointSize: Style.fontSizeXS
                  color: Color.mOnSurfaceVariant
                  wrapMode: Text.Wrap
                }
              }
            }

            Repeater {
              model: nmVpnList

              VpnListItem {
                name: modelData.name
                type: modelData.type
                isConnected: modelData.connected
                isLoading: modelData.isLoading
                confirmingDelete: root.pendingDeleteUuid === modelData.uuid
                canEdit: main?.nmEditorAvailable ?? false

                onConnectClicked: main?.nmConnect(modelData.uuid, modelData.name)
                onDisconnectClicked: main?.nmDisconnect(modelData.uuid, modelData.name)
                onEditClicked: main?.nmEdit(modelData.uuid)
                onRemoveClicked: root.pendingDeleteUuid = modelData.uuid
                onCancelRemoveClicked: root.pendingDeleteUuid = ""
                onConfirmRemoveClicked: {
                  main?.nmRemove(modelData.uuid, modelData.name)
                  root.pendingDeleteUuid = ""
                }
              }
            }
          }
        }
      }
    }
  }
}
