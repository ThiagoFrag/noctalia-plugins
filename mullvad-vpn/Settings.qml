import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Widgets

ColumnLayout {
  id: root

  property var pluginApi: null
  readonly property var pluginSettings: pluginApi?.pluginSettings ?? pluginApi?.manifest?.metadata?.defaultSettings ?? ({})

  property int editRefreshInterval: pluginSettings.refreshInterval ?? 4000
  property bool editCompactMode: pluginSettings.compactMode ?? false
  property bool editShowRelay: pluginSettings.showRelay ?? true
  property bool editShowCountry: pluginSettings.showCountry ?? true
  property bool editGroupRelays: pluginSettings.groupRelaysByCountry ?? true
  property bool editShowNm: pluginSettings.showNetworkManagerVpns ?? true
  property string editPreferredProtocol: pluginSettings.preferredProtocol ?? "wireguard"
  property bool editDisableToasts: pluginSettings.disableToastNotifications ?? false

  readonly property var protocolModel: [
    { key: "wireguard", name: I18n.tr("protocol.wireguard") },
    { key: "openvpn", name: I18n.tr("protocol.openvpn") },
    { key: "any", name: I18n.tr("protocol.any") }
  ]

  function saveSettings() {
    pluginApi.pluginSettings.refreshInterval = editRefreshInterval
    pluginApi.pluginSettings.compactMode = editCompactMode
    pluginApi.pluginSettings.showRelay = editShowRelay
    pluginApi.pluginSettings.showCountry = editShowCountry
    pluginApi.pluginSettings.groupRelaysByCountry = editGroupRelays
    pluginApi.pluginSettings.showNetworkManagerVpns = editShowNm
    pluginApi.pluginSettings.preferredProtocol = editPreferredProtocol
    pluginApi.pluginSettings.disableToastNotifications = editDisableToasts
    pluginApi.saveSettings()
    Logger.i("MullvadVPN", "Settings saved")
  }

  NSpinBox {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.refresh-interval")
    description: pluginApi?.tr("settings.refresh-interval-desc")
    minValue: 1000
    maxValue: 30000
    stepSize: 500
    value: root.editRefreshInterval
    onValueChanged: root.editRefreshInterval = value
  }

  NToggle {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.compact-mode")
    description: pluginApi?.tr("settings.compact-mode-desc")
    checked: root.editCompactMode
    onToggled: checked => root.editCompactMode = checked
  }

  NToggle {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.show-relay")
    description: pluginApi?.tr("settings.show-relay-desc")
    checked: root.editShowRelay
    onToggled: checked => root.editShowRelay = checked
  }

  NToggle {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.show-country")
    description: pluginApi?.tr("settings.show-country-desc")
    checked: root.editShowCountry
    onToggled: checked => root.editShowCountry = checked
  }

  NToggle {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.group-relays")
    description: pluginApi?.tr("settings.group-relays-desc")
    checked: root.editGroupRelays
    onToggled: checked => root.editGroupRelays = checked
  }

  NToggle {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.show-network-manager")
    description: pluginApi?.tr("settings.show-network-manager-desc")
    checked: root.editShowNm
    onToggled: checked => root.editShowNm = checked
  }

  NComboBox {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.preferred-protocol")
    description: pluginApi?.tr("settings.preferred-protocol-desc")
    minimumWidth: 200
    model: root.protocolModel
    currentKey: root.editPreferredProtocol
    onSelected: key => root.editPreferredProtocol = key
  }

  NToggle {
    Layout.fillWidth: true
    label: pluginApi?.tr("settings.disable-toasts")
    description: pluginApi?.tr("settings.disable-toasts-desc")
    checked: root.editDisableToasts
    onToggled: checked => root.editDisableToasts = checked
  }
}
