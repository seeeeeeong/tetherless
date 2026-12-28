# Tetherless

**English** | [한국어](README.ko.md)

[![ci](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml/badge.svg)](https://github.com/seeeeeeong/tetherless/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/seeeeeeong/tetherless)](https://github.com/seeeeeeong/tetherless/releases)
[![license](https://img.shields.io/github/license/seeeeeeong/tetherless)](LICENSE)

**Use your phone's data on your computer, without touching the hotspot allowance.**

Many plans come with plenty of data for the phone and only a little for the hotspot. Tetherless sends everything your computer does through an app on your Android phone, so Android counts it as that app's data instead of tethering. No root.

<p align="center">
  <img src="docs/images/demo.gif" width="760" alt="The Tetherless app is opened on the phone. The panel in the Mac's menu bar changes from: The phone app isn't open, to: Using your phone's data. Its data count starts to rise.">
  <br>
  <sub>Real app screens put together, not a recording of a live connection.</sub>
</p>

- **Everything goes through**, not only the browser: `git push`, package managers, SSH, games and video calls, over TCP and UDP.
- **It turns on by itself** when the computer joins the phone's hotspot and the app is open.
- **It never falls back in secret.** If the app stops, the computer loses internet instead of using up the hotspot allowance, and a notification tells you why.
- **Nobody sits in between.** Traffic goes from the computer to the phone to the internet, without an account, ads or a server of ours.

## Get started

1. **On the phone** (Android 12 or later), install the APK from [Releases](https://github.com/seeeeeeong/tetherless/releases), open Tetherless and turn on the hotspot. Allow notifications and the battery exemption when it asks.

2. **On the computer**, install the command.

   Mac (Apple silicon or Intel):

   ```bash
   brew install seeeeeeong/tap/tetherless
   ```

   Windows (beta), in PowerShell:

   ```powershell
   irm https://github.com/seeeeeeong/tetherless/releases/latest/download/install.ps1 | iex
   ```

   Linux is [experimental](#linux-experimental).

3. **Join the phone's hotspot** and run this once:

   ```bash
   tetherless auto
   ```

From then on you only open the app and join the hotspot.

## No internet?

```bash
tetherless doctor
```

It checks the hotspot, the app, mobile data and the tunnel in order, and says how to fix the first problem it finds.

## How it compares

| | On the phone | On the computer | What goes through | Works with |
| --- | --- | --- | --- | --- |
| **Tetherless** | the app | a small program | everything, TCP and UDP | Mac, Windows (beta), Linux (experimental) |
| [Shizzi](https://github.com/carlelieser/shizzi) | the app and [Shizuku](https://shizuku.rikka.app/) | nothing | everything | any device |
| [TetherFuseNet](https://github.com/pyamsoft/tetherfusenet) | the app | a proxy setting | programs that follow the proxy setting | any device with a proxy setting |
| [PdaNet+](https://pdanet.co) | the app (not open source, paid for unlimited use) | a program | everything | Windows, macOS [10.15 to 11](https://pdanet.co/help/mac.php) |
| [VPN Hotspot](https://github.com/Mygod/VPNHotspot) | the app and root | nothing | everything | any device |

Taken from each project's own pages in December 2026; corrections are welcome. If you want to share with a tablet, a TV or a console, Shizzi is the better choice, as long as you do not mind setting up Shizuku.

## Automatic mode

`tetherless auto` installs a small background service. It turns the tunnel on when the computer is on your phone's hotspot and the app is running, and off when you leave the hotspot. It asks for your password, Touch ID or permission only during this setup. If you join the hotspot without opening the app, the computer uses ordinary tethering until you open it.

An icon in the menu bar (next to the clock on Windows) shows whether the computer goes through the phone and what is missing when it does not. Its switch turns automatic mode off and on, like `tetherless pause` and `tetherless resume`. The Mac icon needs macOS 14 or later.

<p align="center">
  <img src="docs/images/states.png" width="820" alt="Three states of the Mac panel: Using your phone's data. The phone app isn't open, so this Mac is using tethering data. The phone app stopped, so internet is held back.">
</p>

Run `tetherless auto` again after updating Tetherless or changing its settings; this works on any network. `tetherless manual` removes the service and the icon; run it before uninstalling.

### Turning it on by hand (Mac and Linux)

```bash
tetherless setup   # once: saves the hotspot, offers Touch ID for sudo
tetherless on      # after opening the app on the phone
tetherless off     # back to normal, also stops the app
```

If the Tailscale app is installed on the Mac, `setup` also offers to let Tailscale reach its servers through the phone.

### Windows (beta)

Needs Windows 10 (1809) or later. The installer puts Tetherless and [sing-box](https://github.com/SagerNet/sing-box/releases) into your user folder. Windows hides new icons behind the arrow next to the clock; drag it out to keep it in view. To update, run the install command and `tetherless auto` again. To remove it:

```powershell
tetherless manual
Remove-Item -Recurse "$env:LOCALAPPDATA\Programs\Tetherless", "$env:APPDATA\Tetherless"
```

It cannot be installed while Smart App Control is on, because Windows then blocks scripts like this one. If a company VPN has its own DNS server, its names are not found while the tunnel is on; run `tetherless pause` when you need them.

Beta means: every change is tested on a Windows Server 2025 machine with a stand-in for the phone, but nobody has tried it on a real laptop with Wi-Fi yet. If you have one, [this request](https://github.com/seeeeeeong/tetherless/issues/26) lists what to try. If something does not work, please [open an issue](https://github.com/seeeeeeong/tetherless/issues) with the output of `tetherless doctor`.

### Linux (experimental)

Needs NetworkManager and systemd-resolved, and has no automatic mode. Install sing-box, then

```bash
curl -fsSL --create-dirs -o ~/.local/bin/tetherless https://github.com/seeeeeeong/tetherless/releases/latest/download/tetherless
chmod +x ~/.local/bin/tetherless
tetherless setup
```

## How it works

```
computer ─▶ sing-box TUN ─▶ hotspot (local only) ─▶ Tetherless app (SOCKS5) ─▶ mobile data
```

The app opens every connection itself, bound to mobile data, so Android counts it as the app's data. On the computer, [sing-box](https://sing-box.sagernet.org) captures all traffic and sends it to the app, and names are looked up on the phone. The full story, including what did not work, is in [docs/how-it-works.md](docs/how-it-works.md).

## Limits

IPv4 only, no inbound connections. On Intel Macs, Homebrew warns that it no longer supports them; Tetherless installs and works there anyway. Windows support is a beta. Linux support has been tested in a container, not yet on a laptop with Wi-Fi.

## FAQ

**Does my carrier bill it as regular data?** Android books it to the app. Billing is up to the carrier, so check your usage after a short test.

**Who can connect?** Only devices on the phone's hotspot. The proxy has no password and refuses cellular and Tailscale peers.

**How fast is it?** In our tests on a Korean 5G network, four parallel downloads reached 116 to 334 Mbps. It mostly depends on the signal; details are in [the design notes](docs/how-it-works.md#measurements).

## Also by the author

[skiff](https://github.com/seeeeeeong/skiff) sends files and text between a Mac and a phone's browser, and [Tender](https://github.com/seeeeeeong/tender) uses an Android phone as a second display for a Mac.

## License

[Apache 2.0](LICENSE). Using your phone's data this way may be against your carrier's terms. Build instructions and code layout are in [AGENTS.md](AGENTS.md).
