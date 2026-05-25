# Mullvad VPN

Control the [Mullvad VPN](https://mullvad.net) daemon directly from Noctalia's bar, panel and control center. The plugin talks to the official `mullvad` CLI — no NetworkManager profiles, no copy-pasting WireGuard configs.

![Preview](preview.png)

> **Disclaimer:** This is a community plugin built on top of the official Mullvad CLI. It is not affiliated with, endorsed by, or officially connected to Mullvad VPN AB.

## Features

- **Status indicator** — animated shield icon in the bar that pulses while connecting and glows when the tunnel is up
- **Quick toggle** — left-click the panel to connect or disconnect, right-click the bar widget for the context menu
- **Relay browser** — countries and cities laid out as an expandable list with an inline search field
- **Closest available** — one-tap fallback to `mullvad relay set location any`
- **Kill switch & LAN sharing** — toggles for `lockdown-mode` and `lan` directly in the panel
- **Live connection card** — current relay, tunnel protocol, exit IP, visible location
- **Toast notifications** — connect / disconnect / relay-switch events (optional)
- **IPC control** — drive the plugin from a keybinding or script

## Requirements

- The official **[Mullvad VPN app](https://mullvad.net/download/app/linux)**, which ships the `mullvad` CLI
- The `mullvad-daemon` service running (`systemctl status mullvad-daemon`)
- A logged-in Mullvad account (`mullvad account login <number>`)

The plugin auto-detects whether the CLI is installed and shows an install hint inside the panel when it isn't.

## Settings

| Setting | Default | Description |
|---|---|---|
| `refreshInterval` | `4000` ms | Daemon polling interval (1000–30000 ms) |
| `compactMode` | `false` | Show only the shield icon in the bar |
| `showRelay` | `true` | Display the relay hostname next to the icon when connected |
| `showCountry` | `true` | Prefix the relay name with the country flag emoji |
| `groupRelaysByCountry` | `true` | Collapse the server list into expandable country groups |
| `preferredProtocol` | `wireguard` | `wireguard`, `openvpn`, or `any` |
| `disableToastNotifications` | `false` | Suppress connect / disconnect popups |

## IPC commands

```bash
qs -c noctalia-shell ipc call plugin:mullvad <command>
```

| Command | Description |
|---|---|
| `toggle` | Connect if disconnected, disconnect otherwise |
| `reconnect` | Drop and reopen the tunnel |
| `refresh` | Force a status poll |
| `getStatus` | Return JSON with installed/status/relay/country/ip/killSwitch |

## Notes

- The plugin assumes the same `mullvad` binary the daemon was installed with. If you have the CLI but the daemon is stopped, the status will be reported as `disconnected` even though commands won't work — start `mullvad-daemon.service`.
- Relay selection uses `mullvad relay set location <country> [city]`. To pin a specific host, use the CLI directly (`mullvad relay set location se got se-got-wg-001`) — host pinning will be added when there's demand.
- Lockdown mode (kill switch) is global, so toggling it from the panel affects every Mullvad client on this machine.
