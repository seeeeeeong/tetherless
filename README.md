# Tetherless

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/seeeeeeong/tetherless)](https://github.com/seeeeeeong/tetherless/releases)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

**Three steps to put your Mac on your phone's mobile data, without using tethering.**

| | Where | What happens |
| --- | --- | --- |
| 1 | Phone: open Tetherless | The proxy starts. Turn on the hotspot from the app if it is off |
| 2 | Mac: `tetherless on` | Joins the hotspot, waits for the app, routes all traffic through it |
| 3 | Mac: `tetherless off` | Restores routing and DNS, stops the app, returns to your usual Wi-Fi |

Behind the scenes, the phone opens every connection inside the app, so Android books it as the app's data rather than tethering. Every app on the Mac works, including the terminal, games and HTTP/3. No root on either side.

## How it works

A device on an Android hotspot normally sends packets to the phone's kernel, which forwards them to the carrier and books them as tethering. Tetherless keeps the hotspot only as a local link:

```
Mac apps ─▶ sing-box TUN ─▶ hotspot (local only) ─▶ Tetherless app (SOCKS5) ─▶ cellular ─▶ internet
```

- The Android app runs a SOCKS5 server (TCP and UDP) inside its own process. Every outbound connection is opened by the app and bound to the cellular network, so Android counts it as the app's data.
- On the Mac, `tetherless` starts [sing-box](https://sing-box.sagernet.org) with a TUN interface that captures all traffic and sends it to the app. DNS is answered inside the tunnel with fake IPs and the phone resolves the real names over cellular, because the hotspot's own DNS forwarder is tethering traffic.
- A small control port next to the proxy lets `tetherless off` stop the app, and the app stops by itself five minutes after the hotspot goes off.

## Requirements

- Android 12 or later
- macOS with [sing-box](https://sing-box.sagernet.org) 1.12 or later (`brew install sing-box`) and an administrator account. The tunnel and DNS changes need `sudo`; `tetherless setup` can switch that prompt to Touch ID.

## Install

**Phone:** download `tetherless-vX.Y.Z.apk` from [Releases](https://github.com/seeeeeeong/tetherless/releases) and install it. Android asks you to allow installs from the browser or file manager you used. `SHA256SUMS` in the release lists the checksums.

**Mac:**

```bash
brew install sing-box
mkdir -p ~/.local/bin
curl -fsSLo ~/.local/bin/tetherless https://github.com/seeeeeeong/tetherless/releases/latest/download/tetherless
chmod +x ~/.local/bin/tetherless
```

Or from a clone: `make install` (installs to `~/.local/bin`, change it with `PREFIX=`).

## First-time setup

1. Open the app and allow notifications. Tap the **Battery** chip to exempt the app from battery optimization, so the proxy keeps running with the screen off.
2. In the phone's hotspot settings, let the hotspot turn off when no devices are connected.
3. On the Mac, run:

   ```bash
   tetherless setup
   ```

   It saves the hotspot name, keeps the password in the login keychain and offers Touch ID for `sudo`.

## Commands

| Command | What it does |
| --- | --- |
| `tetherless setup` | Saves the hotspot name and password, offers Touch ID for `sudo`. Run it once |
| `tetherless on` | Joins the hotspot, waits for the app, starts the tunnel and points DNS into it |
| `tetherless off` | Restores DNS and routing, stops the app, leaves the hotspot |
| `tetherless status` | Shows the tunnel and the app on the phone |
| `tetherless version` | Prints the version |

## Configuration

The app has one setting, the port (default 1080), in the settings sheet. On the Mac, `tetherless setup` writes `~/.config/tetherless/config`; see [`mac/config.example`](mac/config.example). Every key is optional:

| Key | Default | Meaning |
| --- | --- | --- |
| `HOTSPOT_SSID` | empty | Hotspot that `on` joins and `off` leaves. Empty means you join it yourself |
| `PROXY_PORT` | `1080` | Port shown in the app. The app answers `status` and `stop` on the next port |
| `PROXY_HOST` | Wi-Fi gateway | Address of the phone, if it is not the gateway |
| `REMOTE_DNS` | `1.1.1.1` | Resolver for queries that do not get a fake IP |
| `BYPASS_ROUTES` | Tailscale ranges | Space separated ranges that skip the tunnel |

## What works and what does not

| Works | Does not work |
| --- | --- |
| TCP and UDP, including QUIC/HTTP/3, games and STUN | IPv6 (the tunnel resolves IPv4 only) |
| Every app on the Mac, terminal included | SOCKS BIND, so no inbound connections or open NAT |
| Tailscale on the Mac, through `BYPASS_ROUTES` | Clients other than macOS have not been tested |
| Phone on Wi-Fi at the same time (traffic still uses cellular) | Fragmented UDP |

## Performance

Measured in December 2026 with a Galaxy Z Fold8 on a Korean 5G network, a 5 GHz hotspot and a MacBook Pro (M5 Pro), downloading from Cloudflare. Your numbers depend mostly on signal.

| Path | TLS ready | First byte | 1 stream | 4 streams |
| --- | --- | --- | --- | --- |
| Through the TUN (`tetherless on`) | ~126 ms | ~183 ms | 76–209 Mbps | 116–334 Mbps |
| SOCKS straight to the app | ~124 ms | ~181 ms | 100–138 Mbps | 196–345 Mbps |

The tunnel adds no measurable latency. Bulk throughput varies with the cellular link from one run to the next more than between the two paths.

## FAQ

**Will my carrier count this as regular data?** Android books the traffic to the Tetherless app, and the packets leave the phone with the phone's own TTL and TCP stack. How a carrier bills it is up to the carrier, so check your usage page after a short test.

**Why not a VPN app or root?** An Android VPN only captures the phone's own traffic, not hotspot clients. Root tools such as [VPN Hotspot](https://github.com/Mygod/VPNHotspot) can reroute tethered traffic, but most phones cannot be rooted without losing features.

**Who can use the proxy?** It has no password, so it listens on IPv4 only and accepts clients from the phone's local subnets, which means the hotspot. Cellular and Tailscale peers are refused. The control port (proxy port + 1) follows the same rule and can only report status or stop the app.

**Why does `tetherless off` leave the hotspot?** If the carrier blocks tethered traffic, a Mac that stays on the hotspot without the tunnel has no internet. `off` removes the hotspot from the Mac's preferred networks and turns Wi-Fi off and on, so macOS joins its usual network. `on` adds it back.

**What if I forget `tetherless off`?** Once the hotspot turns itself off, the app stops five minutes later. Run `tetherless off` on the Mac afterwards to restore its DNS.

**Battery?** The app holds a partial wake lock and keeps a cellular network request while it runs. Keep the phone charging for long sessions.

## Troubleshooting

| Message or symptom | Fix |
| --- | --- |
| `no proxy at ...` | Open the app on the phone and check that the hotspot is on. Without `HOTSPOT_SSID`, join the hotspot yourself first |
| `another sing-box is running` | Stop the other sing-box, then turn Wi-Fi off and on to clear its routes |
| No internet after a crash or a reboot | Run `tetherless off`; it restores DNS even when the tunnel is already gone |
| Touch ID does not appear | It falls back to the password over SSH or with the lid closed. Inside tmux, install `pam_reattach` |
| Anything else | Read `~/.config/tetherless/run/sing-box.log` |

## Disclaimer

Using your phone's data this way may be against your carrier's terms. You are responsible for how you use it.

## Build from source

```bash
./gradlew check                 # unit and integration tests, detekt, Android lint
./gradlew :app:assembleRelease  # app/build/outputs/apk/release/tetherless-release.apk
shellcheck mac/tetherless
```

Without signing variables, the release build is signed with your local debug key. Releases are built by `.github/workflows/release.yml` when a `v*` tag is pushed. See [AGENTS.md](AGENTS.md) for the code layout.

## License

[Apache License 2.0](LICENSE)
