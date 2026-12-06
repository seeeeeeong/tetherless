# Tetherless

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

**`git push` over your phone's data, without touching your hotspot allowance.**

Terminals, package managers, SSH, games and HTTP/3: the whole Mac goes through a SOCKS5 server inside an Android app, and Android counts it as the app's data. No root.

```bash
tetherless on    # after opening the app on the phone
tetherless off   # back to normal
```

## How it works

```
Mac ─▶ sing-box TUN ─▶ hotspot (local only) ─▶ Tetherless app (SOCKS5) ─▶ cellular
```

The app opens every connection itself, bound to cellular, so Android counts it as the app's data. On the Mac, `tetherless` captures all traffic with a [sing-box](https://sing-box.sagernet.org) TUN and resolves DNS on the phone.

## Install

Phone: install the APK from [Releases](https://github.com/seeeeeeong/tetherless/releases).

Mac:

```bash
brew install sing-box
curl -fsSL --create-dirs -o ~/.local/bin/tetherless https://github.com/seeeeeeong/tetherless/releases/latest/download/tetherless
chmod +x ~/.local/bin/tetherless
tetherless setup
```

`setup` saves the hotspot name (password in the keychain) and offers Touch ID for `sudo`. In the app, allow notifications and the battery exemption once.

## Limits

IPv4 only, no inbound connections, macOS clients only. Requires Android 12+ and macOS with sing-box 1.12+.

## FAQ

**Does my carrier bill it as regular data?** Android books it to the app. Billing is up to the carrier, so check your usage after a short test.

**Who can connect?** Only devices on the phone's hotspot. The proxy has no password and refuses cellular and Tailscale peers.

## License

[Apache 2.0](LICENSE). Using your phone's data this way may be against your carrier's terms. Build instructions and code layout are in [AGENTS.md](AGENTS.md).
