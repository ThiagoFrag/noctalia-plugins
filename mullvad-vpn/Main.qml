import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Services.UI

Item {
  id: root

  property var pluginApi: null

  readonly property var pluginSettings: pluginApi?.pluginSettings ?? ({})
  readonly property var defaultSettings: pluginApi?.manifest?.metadata?.defaultSettings ?? ({})

  readonly property int refreshInterval: pluginSettings.refreshInterval ?? defaultSettings.refreshInterval ?? 4000
  readonly property bool compactMode: pluginSettings.compactMode ?? defaultSettings.compactMode ?? false
  readonly property bool showRelay: pluginSettings.showRelay ?? defaultSettings.showRelay ?? true
  readonly property bool showCountry: pluginSettings.showCountry ?? defaultSettings.showCountry ?? true
  readonly property bool groupRelaysByCountry: pluginSettings.groupRelaysByCountry ?? defaultSettings.groupRelaysByCountry ?? true
  readonly property string preferredProtocol: pluginSettings.preferredProtocol ?? defaultSettings.preferredProtocol ?? "wireguard"
  readonly property bool disableToastNotifications: pluginSettings.disableToastNotifications ?? defaultSettings.disableToastNotifications ?? false

  readonly property var toast: disableToastNotifications ? null : ToastService

  // Daemon state. Possible status: "connected", "connecting", "disconnecting",
  // "disconnected", "blocked", "unknown". The "blocked" state is reported when
  // lockdown mode kicks in while the tunnel is down.
  property string status: "unknown"
  property bool installed: false
  property bool accountLoggedIn: true
  property string relay: ""
  property string relayHostname: ""
  property string country: ""
  property string countryCode: ""
  property string city: ""
  property string visibleIp: ""
  property string tunnelProtocol: ""
  property bool killSwitch: false
  property bool lanSharing: false
  property bool isRefreshing: false

  // Relays: [{country, code, cities: [{name, code, servers: [{hostname, type}]}]}]
  property var relayTree: []
  property var flatRelays: []
  property bool relaysLoaded: false

  readonly property bool isConnected: status === "connected"
  readonly property bool isBusy: status === "connecting" || status === "disconnecting"
  readonly property bool isBlocked: status === "blocked"

  signal stateChanged()

  function t(key, data) {
    if (!pluginApi) return key
    return pluginApi.tr(key, data)
  }

  function relayLabel() {
    if (relayHostname) return relayHostname
    if (city && countryCode) return city + ", " + countryCode.toUpperCase()
    if (country) return country
    return ""
  }

  function flagEmoji(code) {
    if (!code || code.length !== 2) return ""
    var base = 0x1F1E6
    var c = code.toLowerCase()
    return String.fromCodePoint(base + c.charCodeAt(0) - 97)
         + String.fromCodePoint(base + c.charCodeAt(1) - 97)
  }

  Process {
    id: whichProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      root.installed = (code === 0)
      if (root.installed) {
        statusProc.command = ["mullvad", "status", "-v"]
        statusProc.running = true
      } else {
        root.isRefreshing = false
        root.status = "unknown"
        root.stateChanged()
      }
    }
  }

  Process {
    id: statusProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      var out = String(statusProc.stdout.text || "")
      var err = String(statusProc.stderr.text || "")
      root.parseStatus(out, err)
      root.isRefreshing = false
      root.stateChanged()
      if (!root.relaysLoaded && root.installed) {
        root.fetchRelays()
      }
    }
  }

  Process {
    id: actionProc
    property string label: ""
    property string toastKey: ""
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      if (code === 0) {
        if (toastKey === "connected") {
          toast?.showNotice(root.t("toast.title"), root.t("toast.connected", { relay: label || root.relayLabel() }), "shield-check")
        } else if (toastKey === "disconnected") {
          toast?.showNotice(root.t("toast.title"), root.t("toast.disconnected"), "shield-off")
        } else if (toastKey === "relay") {
          toast?.showNotice(root.t("toast.title"), root.t("toast.relay-set", { relay: label }), "world")
        } else if (toastKey === "killswitch-on") {
          toast?.showNotice(root.t("toast.title"), root.t("toast.kill-switch-on"), "lock")
        } else if (toastKey === "killswitch-off") {
          toast?.showNotice(root.t("toast.title"), root.t("toast.kill-switch-off"), "lock-open")
        }
      } else {
        var msg = String(actionProc.stderr.text || "").trim() || root.t("toast.error-generic")
        toast?.showError(root.t("toast.title"), msg, "alert-circle")
      }
      // Status polls catch up quickly after any action.
      refreshSoon.restart()
    }
  }

  Process {
    id: relayListProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      if (code === 0) {
        root.parseRelays(String(relayListProc.stdout.text || ""))
        root.relaysLoaded = true
      }
    }
  }

  Process {
    id: accountProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      var out = (String(accountProc.stdout.text || "") + String(accountProc.stderr.text || "")).toLowerCase()
      root.accountLoggedIn = !(out.indexOf("not logged in") !== -1 || out.indexOf("no account") !== -1)
    }
  }

  Timer {
    id: pollTimer
    interval: refreshInterval
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: refresh()
  }

  Timer {
    id: refreshSoon
    interval: 400
    repeat: false
    onTriggered: refresh()
  }

  function refresh() {
    if (isRefreshing) return
    isRefreshing = true
    whichProc.command = ["which", "mullvad"]
    whichProc.running = true
  }

  function fetchRelays() {
    relayListProc.command = ["mullvad", "relay", "list"]
    relayListProc.running = true
    accountProc.command = ["mullvad", "account", "get"]
    accountProc.running = true
  }

  function connect() {
    if (!installed) {
      toast?.showError(t("toast.title"), t("toast.not-installed"), "alert-circle")
      return
    }
    status = "connecting"
    stateChanged()
    actionProc.label = relayLabel()
    actionProc.toastKey = "connected"
    actionProc.command = ["mullvad", "connect"]
    actionProc.running = true
  }

  function disconnect() {
    if (!installed) return
    status = "disconnecting"
    stateChanged()
    actionProc.label = ""
    actionProc.toastKey = "disconnected"
    actionProc.command = ["mullvad", "disconnect"]
    actionProc.running = true
  }

  function reconnect() {
    if (!installed) return
    actionProc.label = relayLabel()
    actionProc.toastKey = "connected"
    actionProc.command = ["mullvad", "reconnect"]
    actionProc.running = true
  }

  function setRelayAny() {
    if (!installed) return
    actionProc.label = t("panel.any-location")
    actionProc.toastKey = "relay"
    actionProc.command = ["mullvad", "relay", "set", "location", "any"]
    actionProc.running = true
  }

  function setRelayLocation(countryCode, cityCode, hostname) {
    if (!installed || !countryCode) return
    var cmd = ["mullvad", "relay", "set", "location", countryCode]
    var label = countryCode.toUpperCase()
    if (cityCode) {
      cmd.push(cityCode)
      label = cityCode + ", " + countryCode.toUpperCase()
    }
    if (hostname) {
      cmd.push(hostname)
      label = hostname
    }
    actionProc.label = label
    actionProc.toastKey = "relay"
    actionProc.command = cmd
    actionProc.running = true
  }

  function setKillSwitch(enabled) {
    if (!installed) return
    actionProc.label = ""
    actionProc.toastKey = enabled ? "killswitch-on" : "killswitch-off"
    actionProc.command = ["mullvad", "lockdown-mode", "set", enabled ? "on" : "off"]
    actionProc.running = true
  }

  function setLanSharing(enabled) {
    if (!installed) return
    actionProc.label = ""
    actionProc.toastKey = ""
    actionProc.command = ["mullvad", "lan", "set", enabled ? "allow" : "block"]
    actionProc.running = true
  }

  // ── parsers ──────────────────────────────────────────────────────────────

  function parseStatus(stdout, stderr) {
    var text = (stdout + "\n" + stderr).trim()
    if (text.length === 0) {
      status = "unknown"
      return
    }

    var lower = text.toLowerCase()
    if (lower.indexOf("connecting") === 0) status = "connecting"
    else if (lower.indexOf("disconnecting") === 0) status = "disconnecting"
    else if (lower.indexOf("connected") === 0) status = "connected"
    else if (lower.indexOf("blocked") === 0) status = "blocked"
    else if (lower.indexOf("disconnected") === 0) status = "disconnected"
    else status = "unknown"

    relay = ""
    relayHostname = ""
    country = ""
    countryCode = ""
    city = ""
    visibleIp = ""
    tunnelProtocol = ""
    killSwitch = false
    lanSharing = false

    var lines = text.split("\n")
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim()
      if (line.length === 0) continue

      // "Relay: se-got-wg-101" or "WireGuard relay: ..."
      var relayMatch = line.match(/^(?:WireGuard\s+)?(?:OpenVPN\s+)?relay:\s*(.+)$/i)
      if (relayMatch) {
        relayHostname = relayMatch[1].trim()
        relay = relayHostname
        continue
      }

      // "Tunnel protocol: WireGuard"
      var proto = line.match(/^tunnel protocol:\s*(.+)$/i)
      if (proto) { tunnelProtocol = proto[1].trim(); continue }

      // "Visible location: Gothenburg, Sweden" or longer variations
      var loc = line.match(/^visible location:\s*(.+)$/i)
      if (loc) {
        var bits = loc[1].split(",").map(function (s) { return s.trim() })
        if (bits.length >= 2) {
          city = bits[0]
          country = bits[bits.length - 1]
        } else {
          country = bits[0]
        }
        continue
      }

      // "Your connection appears to be from: 1.2.3.4"
      var ip = line.match(/(?:your connection|public ip|visible ip).*?:\s*([0-9a-f:.]+)/i)
      if (ip) { visibleIp = ip[1]; continue }

      // Country code in parens at end of relay line: "se-got-wg-101 (Gothenburg, Sweden)"
      var hostCountry = line.match(/\(([^,]+),\s*([^)]+)\)$/)
      if (hostCountry && !city) {
        city = hostCountry[1].trim()
        country = hostCountry[2].trim()
      }

      if (/^lockdown mode:\s*on/i.test(line) || /^block when disconnected:\s*on/i.test(line)) {
        killSwitch = true
      }
      if (/^local network sharing:\s*allow/i.test(line) || /^lan sharing:\s*allow/i.test(line)) {
        lanSharing = true
      }
    }

    // Hostnames follow the convention "<country>-<city>-<proto>-<n>".
    if (relayHostname && !countryCode) {
      var parts = relayHostname.split("-")
      if (parts.length >= 2) {
        countryCode = parts[0]
      }
    }
  }

  function parseRelays(text) {
    // `mullvad relay list` produces a 3-level indented tree:
    //   Country (cc)
    //     City (cty)
    //       hostname (ip) - protocol, hosted by ...
    // Indentation uses either tabs or spaces, so we classify by depth.
    var lines = text.split("\n")
    var tree = []
    var flat = []
    var currentCountry = null
    var currentCity = null

    for (var i = 0; i < lines.length; i++) {
      var raw = lines[i]
      if (raw.length === 0) continue
      var trimmed = raw.trim()
      if (trimmed.length === 0) continue

      var leading = raw.length - raw.replace(/^[\t ]+/, "").length
      var depth = leading === 0 ? 0 : (leading <= 4 ? 1 : 2)

      if (depth === 0) {
        var countryMatch = trimmed.match(/^(.+)\s+\(([a-z]{2,3})\)$/i)
        if (countryMatch) {
          currentCountry = {
            name: countryMatch[1].trim(),
            code: countryMatch[2].trim().toLowerCase(),
            cities: []
          }
          tree.push(currentCountry)
          currentCity = null
        }
        continue
      }

      if (depth === 1 && currentCountry) {
        var cityMatch = trimmed.match(/^(.+?)\s+\(([a-z0-9]{2,5})\)$/i)
        if (cityMatch) {
          currentCity = {
            name: cityMatch[1].trim(),
            code: cityMatch[2].trim().toLowerCase(),
            servers: []
          }
          currentCountry.cities.push(currentCity)
        }
        continue
      }

      if (depth === 2 && currentCountry && currentCity) {
        var serverMatch = trimmed.match(/^([a-z0-9-]+)\s*\(/i)
        if (serverMatch) {
          var protoType = /wireguard|wg/i.test(trimmed) ? "wireguard"
                        : /openvpn|ovpn/i.test(trimmed) ? "openvpn"
                        : "unknown"
          var server = {
            hostname: serverMatch[1],
            type: protoType,
            country: currentCountry.code,
            city: currentCity.code,
            countryName: currentCountry.name,
            cityName: currentCity.name
          }
          currentCity.servers.push(server)
          flat.push(server)
        }
      }
    }

    relayTree = tree
    flatRelays = flat
  }

  Component.onCompleted: {
    Logger.i("MullvadVPN", "Plugin started")
  }

  IpcHandler {
    target: "plugin:mullvad"

    function toggle() {
      if (root.isConnected) root.disconnect()
      else root.connect()
    }

    function getStatus() {
      return {
        installed: root.installed,
        status: root.status,
        relay: root.relayHostname,
        country: root.country,
        ip: root.visibleIp,
        killSwitch: root.killSwitch
      }
    }

    function refresh() {
      root.refresh()
    }

    function reconnect() {
      root.reconnect()
    }
  }
}
