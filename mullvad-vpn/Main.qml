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
  readonly property bool showNetworkManagerVpns: pluginSettings.showNetworkManagerVpns ?? defaultSettings.showNetworkManagerVpns ?? true
  readonly property string preferredProtocol: pluginSettings.preferredProtocol ?? defaultSettings.preferredProtocol ?? "wireguard"
  readonly property bool disableToastNotifications: pluginSettings.disableToastNotifications ?? defaultSettings.disableToastNotifications ?? false

  readonly property var toast: disableToastNotifications ? null : ToastService

  // ── Mullvad daemon state ────────────────────────────────────────────────
  property string status: "unknown"
  property bool installed: false
  property bool daemonRunning: false
  property bool accountLoggedIn: false
  property string accountNumber: ""
  property string accountExpiry: ""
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
  property bool isLoggingIn: false

  property var relayTree: []
  property var flatRelays: []
  property bool relaysLoaded: false

  readonly property bool isConnected: status === "connected"
  readonly property bool isBusy: status === "connecting" || status === "disconnecting"
  readonly property bool isBlocked: status === "blocked"

  // ── NetworkManager VPN state ────────────────────────────────────────────
  property var nmVpnList: []
  property bool nmCliAvailable: false
  property bool nmEditorAvailable: false
  property var _nmPending: ({})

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

  function copyToClipboard(text) {
    // wl-copy works on Hyprland / Niri / Sway / Labwc; an xclip fallback covers X11 sessions.
    var safe = String(text).replace(/'/g, "'\\''")
    Quickshell.execDetached(["sh", "-c", "printf %s '" + safe + "' | wl-copy 2>/dev/null || printf %s '" + safe + "' | xclip -selection clipboard 2>/dev/null"])
    var preview = text.length > 40 ? text.substring(0, 37) + "…" : text
    toast?.showNotice(t("toast.title"), t("toast.copied", { text: preview }), "clipboard")
  }

  function flagEmoji(code) {
    if (!code || code.length !== 2) return ""
    var base = 0x1F1E6
    var c = code.toLowerCase()
    return String.fromCodePoint(base + c.charCodeAt(0) - 97)
         + String.fromCodePoint(base + c.charCodeAt(1) - 97)
  }

  // ──────────────────────────────────────────────────────────────────────
  // Mullvad CLI processes
  // ──────────────────────────────────────────────────────────────────────

  // `which` runs only once per session; once the binary is found, every poll
  // skips straight to `mullvad status`.
  property bool _binariesProbed: false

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
        root.daemonRunning = false
      }
      if (root.showNetworkManagerVpns && !root._binariesProbed) {
        nmWhichProc.command = ["which", "nmcli"]
        nmWhichProc.running = true
        nmEditorWhichProc.command = ["which", "nm-connection-editor"]
        nmEditorWhichProc.running = true
        root._binariesProbed = true
      } else if (root.showNetworkManagerVpns && root.nmCliAvailable) {
        nmListProc.running = true
      }
    }
  }

  Process {
    id: nmWhichProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      root.nmCliAvailable = (code === 0)
      if (root.nmCliAvailable) {
        nmListProc.running = true
      }
    }
  }

  Process {
    id: nmEditorWhichProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      root.nmEditorAvailable = (code === 0)
    }
  }

  Process {
    id: statusProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      root.parseStatus(String(statusProc.stdout.text || ""), String(statusProc.stderr.text || ""))
      root.isRefreshing = false
      accountProc.command = ["mullvad", "account", "get"]
      accountProc.running = true
    }
  }

  Process {
    id: accountProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      root.parseAccount(String(accountProc.stdout.text || "") + "\n" + String(accountProc.stderr.text || ""), code)
      if (root.accountLoggedIn && !root.relaysLoaded) {
        relayListProc.command = ["mullvad", "relay", "list"]
        relayListProc.running = true
      }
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
      } else {
        Logger.w("MullvadVPN", "relay list failed: " + String(relayListProc.stderr.text || "").trim())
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
      refreshSoon.restart()
    }
  }

  Process {
    id: loginProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      root.isLoggingIn = false
      if (code === 0) {
        toast?.showNotice(root.t("toast.title"), root.t("toast.logged-in"), "shield-check")
        root.accountLoggedIn = true
        root.relaysLoaded = false
        refreshSoon.restart()
      } else {
        var err = String(loginProc.stderr.text || "").trim() || root.t("toast.login-failed")
        toast?.showError(root.t("toast.title"), err, "alert-circle")
      }
    }
  }

  Process {
    id: logoutProc
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      if (code === 0) {
        root.accountLoggedIn = false
        root.accountNumber = ""
        root.accountExpiry = ""
        toast?.showNotice(root.t("toast.title"), root.t("toast.logged-out"), "shield-off")
      }
      refreshSoon.restart()
    }
  }

  // ──────────────────────────────────────────────────────────────────────
  // NetworkManager processes — same approach as the network-manager-vpn plugin
  // ──────────────────────────────────────────────────────────────────────

  Process {
    id: nmListProc
    command: ["nmcli", "-t", "-f", "NAME,TYPE,STATE,UUID", "connection", "show"]
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      if (code !== 0) return
      var raw = String(nmListProc.stdout.text || "")
      var lines = raw.split("\n")
      var parsed = []
      var pending = Object.assign({}, root._nmPending)
      for (var i = 0; i < lines.length; i++) {
        var line = lines[i]
        if (!line || line.trim() === "") continue
        var parts = line.split(":")
        if (parts.length < 4) continue
        var type = parts[1]
        if (type !== "vpn" && type !== "wireguard") continue
        var uuid = parts[3]
        if (pending[uuid]) {
          var wasConnecting = pending[uuid] === "connect"
          var nowConnected = parts[2] === "activated"
          if ((wasConnecting && nowConnected) || (!wasConnecting && !nowConnected)) {
            delete pending[uuid]
          }
        }
        parsed.push({
          name: parts[0],
          type: type,
          connected: parts[2] === "activated",
          isLoading: !!pending[uuid],
          uuid: uuid
        })
      }
      root._nmPending = pending
      root.nmVpnList = parsed
    }
  }

  Process {
    id: nmActionProc
    property string targetUuid: ""
    property string targetName: ""
    property string verb: ""
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      if (code === 0) {
        var key = verb === "up" ? "toast.vpn-connected" : "toast.vpn-disconnected"
        toast?.showNotice(root.t("toast.title"), root.t(key, { name: targetName }), verb === "up" ? "shield-check" : "shield-off")
      } else {
        root._clearNmPending(targetUuid)
        var msg = String(nmActionProc.stderr.text || "").trim() || root.t("toast.vpn-error")
        toast?.showError(root.t("toast.title"), msg, "alert-circle")
      }
      nmListProc.running = true
    }
  }

  Process {
    id: nmEditorProc
    property string mode: "edit"
    property string uuid: ""
    property string typeArg: "vpn"
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: () => {
      nmListProc.running = true
    }
  }

  Process {
    id: nmDeleteProc
    property string targetUuid: ""
    property string targetName: ""
    stdout: StdioCollector {}
    stderr: StdioCollector {}
    onExited: (code) => {
      if (code === 0) {
        toast?.showNotice(root.t("toast.title"), root.t("toast.vpn-disconnected", { name: targetName }), "trash-x")
      } else {
        toast?.showError(root.t("toast.title"), root.t("toast.vpn-error"), "alert-circle")
      }
      nmListProc.running = true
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

  // ──────────────────────────────────────────────────────────────────────
  // Public API
  // ──────────────────────────────────────────────────────────────────────

  function refresh() {
    if (isRefreshing) return
    isRefreshing = true
    whichProc.command = ["which", "mullvad"]
    whichProc.running = true
  }

  // All Mullvad actions share `actionProc`. Queue is single-slot — if a command
  // is already in flight we drop the new one rather than letting properties race.
  function _runAction(cmd, label, toastKey) {
    if (actionProc.running) {
      Logger.d("MullvadVPN", "Action skipped, another one is in flight: " + cmd.join(" "))
      return false
    }
    actionProc.label = label
    actionProc.toastKey = toastKey
    actionProc.command = cmd
    actionProc.running = true
    return true
  }

  function connectMullvad() {
    if (!installed) {
      toast?.showError(t("toast.title"), t("toast.not-installed"), "alert-circle")
      return
    }
    if (_runAction(["mullvad", "connect"], relayLabel(), "connected")) {
      status = "connecting"
    }
  }

  function disconnectMullvad() {
    if (!installed) return
    if (_runAction(["mullvad", "disconnect"], "", "disconnected")) {
      status = "disconnecting"
    }
  }

  function reconnectMullvad() {
    if (!installed) return
    _runAction(["mullvad", "reconnect"], relayLabel(), "connected")
  }

  function setRelayAny() {
    if (!installed) return
    _runAction(["mullvad", "relay", "set", "location", "any"], t("panel.any-location"), "relay")
  }

  function setRelayLocation(countryCode, cityCode, hostname) {
    if (!installed || !countryCode) return
    var cmd = ["mullvad", "relay", "set", "location", countryCode]
    var label = countryCode.toUpperCase()
    if (cityCode) { cmd.push(cityCode); label = cityCode + ", " + countryCode.toUpperCase() }
    if (hostname) { cmd.push(hostname); label = hostname }
    _runAction(cmd, label, "relay")
  }

  function setKillSwitch(enabled) {
    if (!installed) return
    _runAction(["mullvad", "lockdown-mode", "set", enabled ? "on" : "off"], "", enabled ? "killswitch-on" : "killswitch-off")
  }

  function setLanSharing(enabled) {
    if (!installed) return
    _runAction(["mullvad", "lan", "set", enabled ? "allow" : "block"], "", "")
  }

  function loginMullvad(accountNumber) {
    if (!installed) {
      toast?.showError(t("toast.title"), t("toast.not-installed"), "alert-circle")
      return
    }
    var digits = (accountNumber || "").replace(/\s+/g, "")
    if (digits.length !== 16) {
      toast?.showError(t("toast.title"), t("panel.login.invalid"), "alert-circle")
      return
    }
    isLoggingIn = true
    loginProc.command = ["mullvad", "account", "login", digits]
    loginProc.running = true
  }

  function logoutMullvad() {
    if (!installed) return
    logoutProc.command = ["mullvad", "account", "logout"]
    logoutProc.running = true
  }

  // ── NetworkManager actions (compatible with the network-manager-vpn plugin)

  function _markNmPending(uuid, verb) {
    var p = Object.assign({}, _nmPending)
    p[uuid] = verb
    _nmPending = p
    nmVpnList = nmVpnList.map(v => v.uuid === uuid ? Object.assign({}, v, { isLoading: true }) : v)
  }

  function _clearNmPending(uuid) {
    if (!uuid) return
    var p = Object.assign({}, _nmPending)
    delete p[uuid]
    _nmPending = p
    nmVpnList = nmVpnList.map(v => v.uuid === uuid ? Object.assign({}, v, { isLoading: false }) : v)
  }

  function nmConnect(uuid, name) {
    if (!uuid || nmActionProc.running) return
    _markNmPending(uuid, "connect")
    nmActionProc.targetUuid = uuid
    nmActionProc.targetName = name || uuid
    nmActionProc.verb = "up"
    nmActionProc.command = ["nmcli", "connection", "up", "uuid", uuid]
    nmActionProc.running = true
  }

  function nmDisconnect(uuid, name) {
    if (!uuid || nmActionProc.running) return
    _markNmPending(uuid, "disconnect")
    nmActionProc.targetUuid = uuid
    nmActionProc.targetName = name || uuid
    nmActionProc.verb = "down"
    nmActionProc.command = ["nmcli", "connection", "down", "uuid", uuid]
    nmActionProc.running = true
  }

  function nmAdd(type) {
    if (!nmEditorAvailable) {
      toast?.showError(t("toast.title"), t("toast.editor-missing"), "alert-circle")
      return
    }
    nmEditorProc.command = ["nm-connection-editor", "--create", "--type", type || "vpn"]
    nmEditorProc.running = true
  }

  function nmEdit(uuid) {
    if (!uuid) return
    if (!nmEditorAvailable) {
      toast?.showError(t("toast.title"), t("toast.editor-missing"), "alert-circle")
      return
    }
    nmEditorProc.command = ["nm-connection-editor", "--edit", uuid]
    nmEditorProc.running = true
  }

  function nmRemove(uuid, name) {
    if (!uuid) return
    nmDeleteProc.targetUuid = uuid
    nmDeleteProc.targetName = name || uuid
    nmDeleteProc.command = ["nmcli", "connection", "delete", "uuid", uuid]
    nmDeleteProc.running = true
  }

  // ──────────────────────────────────────────────────────────────────────
  // Parsers
  // ──────────────────────────────────────────────────────────────────────

  function parseStatus(stdout, stderr) {
    var text = (stdout + "\n" + stderr).trim()
    if (text.length === 0) {
      status = "unknown"
      daemonRunning = false
      return
    }

    var lower = text.toLowerCase()
    // The CLI returns these phrases when the systemd unit isn't running yet.
    if (lower.indexOf("daemon is down") !== -1 || lower.indexOf("could not connect") !== -1) {
      status = "unknown"
      daemonRunning = false
      return
    }

    if (lower.indexOf("connecting") === 0) status = "connecting"
    else if (lower.indexOf("disconnecting") === 0) status = "disconnecting"
    else if (lower.indexOf("connected") === 0) status = "connected"
    else if (lower.indexOf("blocked") === 0) status = "blocked"
    else if (lower.indexOf("disconnected") === 0) status = "disconnected"
    else status = "unknown"

    daemonRunning = status !== "unknown"

    relay = ""; relayHostname = ""; country = ""; countryCode = ""
    city = ""; visibleIp = ""; tunnelProtocol = ""
    killSwitch = false; lanSharing = false

    var lines = text.split("\n")
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim()
      if (line.length === 0) continue

      var relayMatch = line.match(/^(?:WireGuard\s+)?(?:OpenVPN\s+)?relay:\s*(.+)$/i)
      if (relayMatch) { relayHostname = relayMatch[1].trim(); relay = relayHostname; continue }

      var proto = line.match(/^tunnel protocol:\s*(.+)$/i)
      if (proto) { tunnelProtocol = proto[1].trim(); continue }

      var loc = line.match(/^visible location:\s*(.+)$/i)
      if (loc) {
        var bits = loc[1].split(",").map(s => s.trim())
        if (bits.length >= 2) { city = bits[0]; country = bits[bits.length - 1] }
        else { country = bits[0] }
        continue
      }

      var ip = line.match(/(?:your connection|public ip|visible ip).*?:\s*([0-9a-f:.]+)/i)
      if (ip) { visibleIp = ip[1]; continue }

      var hostCountry = line.match(/\(([^,]+),\s*([^)]+)\)$/)
      if (hostCountry && !city) {
        city = hostCountry[1].trim()
        country = hostCountry[2].trim()
      }

      if (/^lockdown mode:\s*on/i.test(line) || /^block when disconnected:\s*on/i.test(line)) killSwitch = true
      if (/^local network sharing:\s*allow/i.test(line) || /^lan sharing:\s*allow/i.test(line)) lanSharing = true
    }

    if (relayHostname && !countryCode) {
      var parts = relayHostname.split("-")
      if (parts.length >= 2) countryCode = parts[0]
    }
  }

  function parseAccount(text, exitCode) {
    var lower = text.toLowerCase()
    if (exitCode !== 0 || lower.indexOf("not logged in") !== -1 || lower.indexOf("no account") !== -1) {
      accountLoggedIn = false
      accountNumber = ""
      accountExpiry = ""
      return
    }
    accountLoggedIn = true
    var lines = text.split("\n")
    for (var i = 0; i < lines.length; i++) {
      var line = lines[i].trim()
      var num = line.match(/(?:mullvad\s+)?account(?:\s+number)?:\s*([0-9 ]+)/i)
      if (num) { accountNumber = num[1].replace(/\s+/g, ""); continue }
      var exp = line.match(/expires(?:\s+at)?:\s*(.+)$/i)
      if (exp) accountExpiry = exp[1].trim()
    }
  }

  function parseRelays(text) {
    // `mullvad relay list` is a 3-level indented tree:
    //   Country (cc)
    //     City (cty)
    //       hostname (ip) - protocol, hosted by ...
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

      // The CLI indents with TABs (1 per level); older versions used 2 spaces.
      // Count tabs first; fall back to spaces / 2 so both layouts work.
      var tabs = raw.match(/^\t+/)
      var depth
      if (tabs) {
        depth = tabs[0].length
      } else {
        var spaces = raw.match(/^( +)/)
        depth = spaces ? Math.floor(spaces[1].length / 2) : 0
      }
      if (depth > 2) depth = 2

      if (depth === 0) {
        // Country: "Albania (al)" — no trailing data on modern CLI but tolerate.
        var m = trimmed.match(/^(.+?)\s+\(([a-z]{2,3})\)(?:\s|$)/i)
        if (m) {
          currentCountry = { name: m[1].trim(), code: m[2].trim().toLowerCase(), cities: [] }
          tree.push(currentCountry)
          currentCity = null
        }
        continue
      }
      if (depth === 1 && currentCountry) {
        // City: "Tirana (tia) @ 41.32°N, 19.81°W" — coordinates come after `)`.
        var c = trimmed.match(/^(.+?)\s+\(([a-z0-9]{2,5})\)(?:\s|$)/i)
        if (c) {
          currentCity = { name: c[1].trim(), code: c[2].trim().toLowerCase(), servers: [] }
          currentCountry.cities.push(currentCity)
        }
        continue
      }
      if (depth === 2 && currentCountry && currentCity) {
        var s = trimmed.match(/^([a-z0-9-]+)\s*\(/i)
        if (s) {
          var protoType = /wireguard|wg/i.test(trimmed) ? "wireguard"
                        : /openvpn|ovpn/i.test(trimmed) ? "openvpn"
                        : "unknown"
          var server = {
            hostname: s[1],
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

  Component.onCompleted: Logger.i("MullvadVPN", "Plugin started")

  IpcHandler {
    target: "plugin:mullvad"

    function toggle() {
      if (root.isConnected) root.disconnectMullvad()
      else root.connectMullvad()
    }

    function getStatus() {
      return {
        installed: root.installed,
        loggedIn: root.accountLoggedIn,
        status: root.status,
        relay: root.relayHostname,
        country: root.country,
        ip: root.visibleIp,
        killSwitch: root.killSwitch,
        nmVpns: root.nmVpnList.length
      }
    }

    function refresh() { root.refresh() }
    function reconnect() { root.reconnectMullvad() }
    function togglePanel() {
      if (pluginApi) pluginApi.withCurrentScreen(s => pluginApi.togglePanel(s))
    }
  }
}
