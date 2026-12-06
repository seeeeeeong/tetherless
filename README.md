# Tetherless

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/seeeeeeong/tetherless)](https://github.com/seeeeeeong/tetherless/releases)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

Use your Android phone's mobile data on your Mac as the phone's own app traffic, not as tethering. No root on either side.

Tetherless may be useful if:

- your plan has unlimited data but a small or exhausted hotspot allowance,
- your carrier throttles or blocks tethered traffic,
- you want every app on the Mac, including the terminal, games and HTTP/3, to work through the phone, not only a browser with a proxy setting.

## How it works

A device on an Android hotspot normally sends packets to the phone's kernel, which forwards them to the carrier and books them as tethering. Tetherless keeps the hotspot only as a local link:

```
Mac apps ─▶ sing-box TUN ─▶ hotspot (local only) ─▶ Tetherless app (SOCKS5) ─▶ cellular ─▶ internet
```

- The Android app runs a SOCKS5 server (TCP and UDP) inside its own process. Every outbound connection is opened by the app, bound to the cellular network, so Android counts it as the app's data.
- On the Mac, the `tetherless` command starts [sing-box](https://sing-box.sagernet.org) with a TUN interface that captures all traffic and sends it to the app. DNS is answered inside the tunnel with fake IPs, and the phone resolves the real names over cellular, because the hotspot's own DNS forwarder is tethering traffic.

## Requirements

- Android 12 or later
- macOS with [sing-box](https://sing-box.sagernet.org) 1.12 or later (`brew install sing-box`) and administrator rights (the TUN and DNS settings need `sudo`; `tetherless setup` can turn on Touch ID for it)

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

## Quick start

Once:

1. Install both parts, open the app and allow notifications and the battery optimization exemption (the **Battery** chip).
2. In the phone's hotspot settings, let the hotspot turn off when no devices are connected.
3. On the Mac, run `tetherless setup`. It saves the hotspot name, keeps the password in the login keychain and offers Touch ID for `sudo`.

Every time:

1. **Open Tetherless on the phone.** The proxy starts by itself. If the hotspot is off, tap **Turn on hotspot**.
2. **Run `tetherless on` on the Mac.** It joins the hotspot, waits up to 20 seconds for the app and routes all traffic through it.
3. **Run `tetherless off` when you are done.** It restores routing and DNS, stops the app on the phone and leaves the hotspot, so the Mac goes back to its usual Wi-Fi. The hotspot then turns itself off.

If you forget step 3 on the Mac, the app stops five minutes after the hotspot goes off. `tetherless status` shows the tunnel and the app. sing-box logs go to `~/.config/tetherless/run/sing-box.log`.

## Configuration

The app has one setting, the port (default 1080). On the Mac, `tetherless setup` writes `~/.config/tetherless/config`; see [`mac/config.example`](mac/config.example). Every key is optional:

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

**Who can use the proxy?** It has no password, so it listens on IPv4 only and accepts clients from the phone's local subnets, which means the hotspot. Cellular and Tailscale peers are refused. The control port (proxy port + 1) follows the same rule and only reports status or stops the app.

**Why does `tetherless off` leave the hotspot?** The carrier blocks tethered traffic, so a Mac that stays on the hotspot without the tunnel has no internet. `off` removes the hotspot from the Mac's preferred networks and turns Wi-Fi off and on, so macOS joins its usual network. `on` adds it back.

**Battery?** The app holds a partial wake lock and keeps a cellular network request while it runs. Keep the phone charging for long sessions.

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
