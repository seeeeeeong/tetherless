# How Tetherless works

This is the design behind Tetherless and the dead ends that shaped it. The goal: a Mac on an Android phone's hotspot should use the phone's mobile data the way an app on the phone does, without root on either side.

## Tethered traffic and app traffic

When a laptop joins an Android hotspot, its packets reach the phone's kernel and are forwarded straight out to the carrier, often by a hardware offload engine. Android never opens a socket for them. It accounts for them as tethering, and depending on the carrier they may also leave through a separate tethering APN or be recognised by other means. On the plan that started this project, tethering had a small allowance, and once it ran out every forwarded packet was dropped, including DNS queries the phone's own hotspot resolver forwarded.

Traffic an app sends is different. The app opens a socket, the phone's TCP/IP stack builds the packets with the phone's own TTL and options, and Android books the bytes to that app. How a carrier bills either kind is up to the carrier, but on the phone side the two are clearly separate.

So the plan is to make the hotspot carry only local traffic between the Mac and the phone, and to have an app on the phone open every outbound connection itself.

```
Mac apps ─▶ sing-box TUN ─▶ hotspot (local only) ─▶ Tetherless app (SOCKS5) ─▶ cellular ─▶ internet
```

## What did not work

**An Android VPN app.** `VpnService` captures traffic from apps on the phone. Hotspot clients bypass it.

**A Tailscale exit node on the phone.** The phone's Tailscale client did not advertise its hotspot interface address, so the Mac reached the phone through the phone's public cellular address. The traffic went out as tethering and came back in as app traffic, which is the worst of both.

**A proxy app that runs sing-box or a similar binary as a child process.** Android's phantom process killer stops child processes of apps in the background. The proxy has to live inside the app process.

**Root tools.** [VPN Hotspot](https://github.com/Mygod/VPNHotspot) can reroute tethered traffic properly, but it needs root, and most phones cannot be rooted without losing features.

## The phone: a SOCKS5 server in an app

The app runs a foreground service with a SOCKS5 server written in plain Kotlin (the `socks` module has no Android dependencies and is tested over loopback sockets). It supports CONNECT for TCP and UDP ASSOCIATE for UDP, which is what QUIC, games and STUN need.

- **Bind to cellular.** The service requests the cellular network with `ConnectivityManager.requestNetwork` and binds every outbound socket to it with `Network.bindSocket`, and resolves names with `Network.getByName`. If the phone is also on Wi-Fi, traffic still leaves over cellular.
- **Two UDP sockets per association.** One faces the hotspot client and one is bound to cellular. A single socket bound to cellular would send replies to the client over cellular.
- **Who may connect.** The proxy has no password, so it listens on IPv4 only and accepts clients from the phone's local subnets. Cellular and Tailscale peers are refused.
- **Staying alive.** The service holds a partial wake lock and runs its relay threads at foreground priority. Users are asked to exempt the app from battery optimization.
- **Control port.** The port after the proxy port answers one-line commands: `status`, `id` (a random identifier for this installation) and `stop`, so the Mac can stop the app when it is done. The app also stops itself five minutes after the hotspot goes away.

## The Mac: capture everything with a TUN

A browser with a proxy setting covers one app. To cover the terminal, package managers and games, the `tetherless` command starts [sing-box](https://sing-box.sagernet.org) with a TUN interface that takes the default route and sends everything to the phone's SOCKS server. Private ranges go direct, and Tailscale ranges are excluded so Tailscale keeps working.

**DNS was the first wall.** With the tunnel up, the Mac still asked the hotspot gateway for names, because that is what DHCP handed it. Those queries reached the phone's resolver, which forwards them as tethering, and they timed out. Routing the gateway into the tunnel does not help either, because it is on the local subnet. The fix has two parts:

1. sing-box answers A and AAAA queries with fake IPs from `198.18.0.0/15`, then recovers the domain from the fake IP and asks the SOCKS server to connect by name. The phone resolves the real address over cellular.
2. `tetherless on` points the Wi-Fi DNS setting at an address inside the tunnel (`172.19.0.2`), and `tetherless off` restores the original servers. On Linux the same is done for the TUN link with `resolvectl`.

**Automatic mode.** `tetherless auto` installs a launchd daemon that checks the Wi-Fi gateway every three seconds and starts or stops the tunnel. The daemon runs as root, so it uses root-owned copies of the script, sing-box and the settings in `/Library/Application Support/tetherless`, not the Homebrew files, which any program of the user could replace. macOS hides the hotspot name from background programs, so the daemon recognizes the phone in two steps: the DHCP lease must carry the `ANDROID_METERED` marker that Android puts on hotspot leases, and the app must answer `id` on the control port with the identifier saved during setup. Ordinary Wi-Fi networks therefore never see a request. If the app stops while the tunnel is up, traffic is blocked rather than tethered and the daemon shows a notification. The tunnel comes down once the hotspot has been gone for three checks.

**The menu bar icon** has no privileges and never talks to the phone. The daemon writes what it sees into a world-readable file, `run/state`, as one word: `on`, `blocked`, `paused`, `no-wifi`, `other-network`, `app-closed`, `other-phone` or `other-tunnel`. The icon reads that word and shows which hop between the Mac, the phone and the internet is missing. Its switch creates or removes `control/paused`, the one place in the daemon's folder that the user who installed it can write to. The daemon only checks whether that file exists, so it cannot be used to run anything as root. macOS asks before an ordinary app may reach devices on the local network; leaving that to the daemon avoids the question.

**MTU was the second wall.** The first working version was several times slower than plain tethering. A benchmark of TUN settings found the cause: an MTU of 65535 cut throughput to roughly a fifth of what MTU 1500 gave on the same link. The tunnel now uses MTU 1500 and leaves the choice of the network stack to sing-box.

**Tailscale was the third wall.** Excluding the Tailscale ranges keeps tailnet traffic out of the tunnel, but the Tailscale app binds its own sockets (control server, DERP, bootstrap DNS) to the Wi-Fi interface. On a hotspot that blocks tethering, those connections fail and Tailscale logs out. Tailscale has a knob, `TS_BIND_TO_INTERFACE_BY_ROUTE`, that binds each socket to the interface the route table picks instead, and `tetherless setup` offers to set it in the network extension's `tailscaled-env.txt`. Tailscale resolves the gateway of a route one more step, and sing-box points its macOS routes at the TUN's own address, which has no gateway of its own, so Tailscale fell back to Wi-Fi. `tetherless on` therefore changes the sing-box routes to point at the TUN interface directly. Tailscale then reaches its servers through the phone as app traffic. WireGuard's listening socket still binds to Wi-Fi, so peers connect through DERP relays rather than directly. If rejoining the hotspot leaves the Mac without a default route, macOS reports no network and Tailscale waits, so `tetherless on` adds it back through the hotspot gateway.

**Per-connection latency** came down in the SOCKS server itself: replies are built in memory and written once instead of byte by byte, `TCP_NODELAY` is set on accepted sockets, and the authentication round trip was dropped. TLS setup time through the proxy fell from about 175 ms to about 128 ms, and time to first byte from about 250 ms to about 183 ms. TCP sockets keep Linux buffer autotuning; setting `SO_RCVBUF` or `SO_SNDBUF` turns it off.

## Windows

`windows/tetherless.ps1` is the same idea with the tools Windows brings along, and it only has the automatic mode. `tetherless auto` asks for permission once and copies the script, sing-box and the settings to `C:\Program Files\Tetherless`, where ordinary programs cannot change them. A scheduled task runs the watcher as the system account from startup, and a second one starts the icon when somebody signs in. While a laptop saves its battery, Windows holds back tasks of the system account but not the icon, so the icon starts the watcher when it does not run; users may start that task but not change it. The state file and its words are the same as on a Mac.

- **Recognizing the phone.** Windows does not show the marker that Android puts on hotspot leases, and reading the Wi-Fi name needs the location permission. The name of the network profile needs neither, so the watcher only talks to the gateway of the network that had this name during setup. Windows appends a number when it sees the phone again as a new network, so a trailing number is ignored. After that the app must answer `id` with the saved identifier.
- **DNS and IPv6.** sing-box runs with `strict_route`, which makes the Windows firewall block DNS queries and IPv6 traffic that would leave outside the tunnel. No DNS setting has to be changed, so there is nothing to restore after a crash. The price is that the DNS server of a company VPN cannot be reached while the tunnel is on. The two names Windows uses to find out whether there is internet get real addresses instead of fake ones, because Windows compares them with the expected address.
- **Pausing.** Everybody on the PC may change the content of one file, `paused`, and nothing else in that folder; the watcher only looks whether it is empty. A writable folder like on the Mac would not be safe here: Windows lets a user turn an empty folder they can write to into a link to any other folder, and the next update would then open that one.
- **Script policy.** Windows does not run scripts by default. The command on the `PATH` is `bin\tetherless.cmd`, which starts the script with its own policy, and the script is kept out of that folder because PowerShell would prefer it.

## Measurements

Measured in December 2026 with a Galaxy Z Fold8 on a Korean 5G network, a 5 GHz hotspot and a MacBook Pro (M5 Pro), downloading from Cloudflare. Numbers depend mostly on signal and vary from run to run.

| Path | TLS ready | First byte | 1 stream | 4 streams |
| --- | --- | --- | --- | --- |
| Through the TUN (`tetherless on`) | ~126 ms | ~183 ms | 76–209 Mbps | 116–334 Mbps |
| SOCKS straight to the app | ~124 ms | ~181 ms | 100–138 Mbps | 196–345 Mbps |

The tunnel adds no measurable latency. Bulk throughput varies with the cellular link more than between the two paths.

## Limits

- IPv4 only. The tunnel asks for IPv4 fake IPs.
- No inbound connections. SOCKS BIND is not implemented, so there is no open NAT.
- Fragmented UDP is not relayed.
- Windows support has been tested on a Windows Server 2025 machine with a stand-in for the phone rather than on a laptop with Wi-Fi.
- Linux support needs NetworkManager and systemd-resolved, and has been tested in a container rather than on a laptop with Wi-Fi.
