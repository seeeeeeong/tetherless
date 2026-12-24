# Tetherless

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

**`git push` over your phone's data, without touching your hotspot allowance.**

Terminals, package managers, SSH, games and HTTP/3: the whole Mac goes through a SOCKS5 server inside an Android app, and Android counts it as the app's data. No root. Linux works too (experimental).

```bash
tetherless on    # after opening the app on the phone
tetherless off   # back to normal
```

On a Mac, `tetherless auto` makes both automatic: open the app, join the hotspot, and that is it. See [Automatic mode](#automatic-mode-macos).

## How it works

```
Mac ─▶ sing-box TUN ─▶ hotspot (local only) ─▶ Tetherless app (SOCKS5) ─▶ cellular
```

The app opens every connection itself, bound to cellular, so Android counts it as the app's data. On the Mac, `tetherless` captures all traffic with a [sing-box](https://sing-box.sagernet.org) TUN and resolves DNS on the phone. The full story, including what did not work, is in [docs/how-it-works.md](docs/how-it-works.md).

## Install

Phone: install the APK from [Releases](https://github.com/seeeeeeong/tetherless/releases).

Mac (Homebrew also installs sing-box):

```bash
brew install seeeeeeong/tap/tetherless
tetherless setup
```

`setup` saves the hotspot name (password in the keychain), offers Touch ID for `sudo` and, if the Tailscale app is installed, offers to let Tailscale reach its servers through the phone. In the app, allow notifications and the battery exemption once.

### Automatic mode (macOS)

While connected to the phone with the app open (0.7.0 or later), run once:

```bash
tetherless auto
```

It installs a small background service that turns the tunnel on when this Mac is on your phone's hotspot and the app is running, and off when you leave the hotspot. It asks for your password or Touch ID only during this setup. If the app stops while you are still on the hotspot, the Mac loses internet instead of quietly falling back to tethering; a notification tells you, and opening the app again continues.

The icon in the menu bar shows whether this Mac goes through the phone, what is missing when it does not, and how much data went through. Its switch turns automatic mode off and on without a password, like `tetherless pause` and `tetherless resume`. The icon needs macOS 14 or later.

Run `tetherless auto` again after updating tetherless or changing its settings; this works on any network. `tetherless manual` removes the service and the icon; run it before uninstalling.

### Windows (beta)

Needs Windows 10 (1803) or later. Open PowerShell and run:

```powershell
irm https://github.com/seeeeeeong/tetherless/releases/latest/download/install.ps1 | iex
```

It puts Tetherless and [sing-box](https://github.com/SagerNet/sing-box/releases) into your user folder. Then join the phone's hotspot with the app open and run once:

```powershell
tetherless auto
```

Windows asks for permission this one time. From then on the PC goes through the phone whenever it is on the hotspot and the app is open, and an icon next to the clock shows the state. `tetherless pause`, `resume`, `status` and `doctor` work like on a Mac.

To update, run both commands again. To remove it:

```powershell
tetherless manual
Remove-Item -Recurse "$env:LOCALAPPDATA\Programs\Tetherless", "$env:APPDATA\Tetherless"
```

Beta means that every change is tested on a Windows Server 2025 machine with a stand-in for the phone, but not yet on many laptops with real Wi-Fi. Please [open an issue](https://github.com/seeeeeeong/tetherless/issues) with the output of `tetherless doctor` if something does not work.

### Linux (experimental)

Needs NetworkManager and systemd-resolved. Install sing-box, then


```bash
curl -fsSL --create-dirs -o ~/.local/bin/tetherless https://github.com/seeeeeeong/tetherless/releases/latest/download/tetherless
chmod +x ~/.local/bin/tetherless
tetherless setup
```

## No internet?

```bash
tetherless doctor
```

It checks the hotspot, the app, mobile data and the tunnel in order, and says how to fix the first problem it finds.

## Limits

IPv4 only, no inbound connections. Requires Android 12+ and sing-box 1.12+. Windows support is a beta. Linux support has been tested in a container, not yet on a laptop with Wi-Fi.

## FAQ

**Does my carrier bill it as regular data?** Android books it to the app. Billing is up to the carrier, so check your usage after a short test.

**Who can connect?** Only devices on the phone's hotspot. The proxy has no password and refuses cellular and Tailscale peers.

## License

[Apache 2.0](LICENSE). Using your phone's data this way may be against your carrier's terms. Build instructions and code layout are in [AGENTS.md](AGENTS.md).
