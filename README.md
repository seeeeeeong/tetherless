# Tetherless

Share a phone's mobile data with a Mac on the phone's hotspot, so the traffic is counted as the phone's own app data instead of tethering.

A device on an Android hotspot normally sends its packets to the phone's kernel, which forwards them to the cellular network and books them as tethering. Tetherless keeps the hotspot only as a local link. The Mac sends all of its traffic to a SOCKS5 proxy inside the Tetherless app, and the app opens every outbound TCP connection and UDP flow itself. Outbound sockets and DNS lookups are bound to the cellular network, which the app keeps requested while it runs, so traffic stays on mobile data even if the phone joins Wi-Fi.

```
Mac apps ─▶ sing-box TUN ─▶ hotspot (local) ─▶ Tetherless app (SOCKS5) ─▶ cellular network ─▶ internet
```

Whether a carrier bills this as regular data depends on how it classifies traffic. Check the phone's per-app data usage and the carrier's own usage page after a short test, and read your plan's terms.

## Setup

1. Copy `tetherless.properties.example` to `tetherless.properties` and set the port. The file is ignored by git; the app and the Mac script both read it.
2. Build the app and install it on the phone (sideload, signed with the local debug key):

   ```bash
   ./gradlew :app:assembleRelease
   tailscale file cp app/build/outputs/apk/release/app-release.apk <phone>:
   ```

3. On the Mac, install sing-box and the `fold` command:

   ```bash
   brew install sing-box
   mac/install.sh
   ```

## Use

1. On the phone, turn Wi-Fi off, turn the hotspot on, open Tetherless and tap Start. Allow the battery optimization exemption the first time.
2. Join the hotspot from the Mac and run `fold on`. Everything except the hotspot gateway and the Tailscale ranges now goes through the phone app.
3. Run `fold off` before leaving the hotspot, then tap Stop in the app.

`fold status` shows whether the tunnel is running. sing-box logs go to `~/.config/tetherless/run/sing-box.log`.

## Limits

- `fold on` points the Wi-Fi DNS at 172.19.0.2 inside the TUN, where sing-box answers with fakeip and the phone resolves the real name. Left alone, macOS asks the hotspot's resolver, which is tethering traffic: on a plan without tethering data every new lookup waits seconds for a timeout. `fold off` restores the previous DNS servers.
- UDP, including QUIC (HTTP/3), goes through the proxy. The relay resolves each destination once per association and reuses its buffers.
- Private addresses, including the hotspot gateway, bypass the proxy.
- The TUN uses MTU 1500. sing-box's default of 65535 cut bulk downloads to about a fifth of the proxy's speed on macOS, and stalled some of them.
- The SOCKS5 server supports CONNECT and UDP ASSOCIATE. BIND and fragmented UDP are not supported. The library can require a username and password, but the app runs without one: each new connection saves a round trip over the hotspot.
- Without authentication, the app listens on IPv4 only and accepts clients from the subnets of the phone's local interfaces (the hotspot), so mobile and Tailscale peers are refused and only devices that know the hotspot password can use it. If Android hides the interface list, it falls back to any private IPv4 client, which still refuses Tailscale and IPv6.
