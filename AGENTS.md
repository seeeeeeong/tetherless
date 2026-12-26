# AGENTS.md

Tetherless lets a Mac on an Android phone's hotspot (Windows is a beta, Linux experimental) use the phone's mobile data as app traffic instead of tethering. The phone runs a SOCKS5 proxy inside an app; the computer routes all traffic into it with a sing-box TUN. See `README.md` for the user flow and `docs/how-it-works.md` for the design.

## Map

| Path     | Responsibility                                                                                                                                       |
| -------- | ---------------------------------------------------------------------------------------------------------------------------------------------------- |
| `socks`  | Pure Kotlin/JVM SOCKS5 server (RFC 1928, optional RFC 1929): `domain` (with the `OutboundNetwork` port), `protocol` codecs, `server` relays, `ClientPolicy`, `Timeouts`. No Android code |
| `app`    | Android app: `MainActivity` starts the proxy when opened; foreground `ProxyService` owns a `ProxySession` (`Socks5Server`, `ControlServer` on port + 1, `CellularNetwork` as the `OutboundNetwork` adapter, `HotspotMonitor` with an `AbsenceTimer` that stops the service after the hotspot is gone for five minutes); `HotspotClientPolicy`, `ProxySettings` (port), Compose screen (design A: power ring, status chips, settings sheet) |
| `cli`    | `tetherless` (setup, on, off, auto, pause, resume, manual, status, doctor, version): `setup` saves the hotspot SSID (password in the keychain or keyring) and offers Touch ID for sudo on macOS; `on` joins the hotspot, waits for the app, renders a sing-box TUN config and points DNS into the tunnel; `off` undoes it, sends `stop` to the app and leaves the hotspot. `auto` installs a macOS launchd daemon that runs the internal `watch` command from root-owned copies in `/Library/Application Support/tetherless` and starts the menu bar app at login, and `manual` removes both. `watch` reports what it sees as one word in `run/state` and stays off while `control/paused` exists. Platform specifics live in `darwin_*` and `linux_*` functions called through `platform` |
| `macos`  | Menu bar app (Swift package, macOS 14+). `TetherlessCore` reads `run/state`, creates `control/paused` and counts the tunnel's bytes; `TetherlessMenu` is the SwiftUI panel and icon; `package.sh` builds the universal, ad-hoc signed `Tetherless.app`. It runs without privileges and never contacts the phone. It speaks English only, with the texts in `Resources/en.lproj`; `AppIcon.icns` is rendered from `AppIcon.svg` with `rsvg-convert` and `iconutil` |
| `windows` | `tetherless.ps1` (auto, pause, resume, manual, status, doctor, version and the internal `watch`), the notification area icon `tray.ps1`, the installer `install.ps1` that people pipe into `iex`, and `bin/tetherless.cmd`. Runs on Windows PowerShell 5.1. `tray.ps1` must stay UTF-8 with BOM, or PowerShell misreads the Korean texts |
| `packaging/homebrew` | Formula template (on Intel Macs it brings the official sing-box build, because Homebrew would compile its own there), `render.sh`, which fills it in, and `publish.sh`, which the release workflow runs to update `seeeeeeong/homebrew-tap` through the `TAP_DEPLOY_KEY` deploy key |
| `docs`   | Design write-up |
| `config` | detekt rules shared by both Gradle modules                                                                                                           |

Dependencies point inward: `app` depends on `socks`, and inside `socks` the `server` package depends on `protocol`, which depends on `domain`. `socks` must stay free of Android APIs so it runs under plain JUnit and on the Mac for interop checks.

The control protocol is one line per connection: the computer sends `status` (reply `running <port> <open sessions>`), `id` (reply is a random identifier of the app installation) or `stop` (reply `stopping`, then the service stops).

One TCP request: `Socks5Server` accepts if the `ClientPolicy` allows the client address, `ClientSession` negotiates the configured `Authentication`, reads the request and hands CONNECT to `TcpRelay`, which dials the target through `OutboundNetwork` (bound socket and resolver) and pumps both directions on worker threads; a shared `IdleClock` closes the pair only when neither direction moved for `Timeouts.idleMillis`. UDP ASSOCIATE goes to `UdpAssociation`, which opens a client-facing datagram socket and a remote-facing one bound through `OutboundNetwork`, replies with the client-facing address, and runs `UdpUpstream` and `UdpDownstream` until the control connection closes. Binding a single socket to cellular would send replies to the hotspot client over cellular, so the two sides stay separate. Both cache per association (resolved destinations, reply headers) and reuse packet buffers, because Android caches DNS for only a few seconds.

## Commands

```bash
make check                        # ./gradlew check (tests, detekt, Android lint), shellcheck, the CLI tests and the menu bar app's tests
./gradlew :app:assembleRelease    # app/build/outputs/apk/release/tetherless-release.apk
make menu                         # macos/build/Tetherless.app
make install PREFIX=$HOME/.local  # installs cli/tetherless and the menu bar app if it is built
PANEL_IMAGES=/some/folder swift test --package-path macos            # writes a picture of every panel state
open macos/build/Tetherless.app --args -service /some/folder         # runs the app against run/state in that folder
```

## Rules

- No comments in code. Let names and structure carry the intent; put explanations here or in the PR.
- `config/detekt.yml` enforces clean code: cyclomatic complexity 8, cognitive complexity 10, functions up to 40 lines, fewer than 4 parameters per function, nesting depth 3, no magic numbers outside tests. Change the code instead of suppressing a rule.
- The proxy runs in the app process on purpose. Do not spawn a child process for it: Android's phantom process killer stops child processes of background apps.
- Do not set `SO_RCVBUF`/`SO_SNDBUF` on TCP sockets; it turns off Linux buffer autotuning.
- Release signing comes only from `TETHERLESS_KEYSTORE*` environment variables (GitHub secrets in `release.yml`). Never commit keystores.
- Tests live in `socks/src/test` and `app/src/test` (plain JVM code only) and mirror the source packages. Server behaviour is tested end to end over loopback sockets. `cli/tests` runs the watcher, the doctor and the automatic mode setup against stubbed system commands (`sandbox.sh`) and never touches the real network. `cli/tests/e2e` does: on a CI machine it installs the last release with Homebrew, updates it to this version, plays the phone with `fake_phone.py` and sends real traffic through a real tunnel, so it refuses to run outside CI. `windows/tests` has Pester tests, `pictures.ps1` draws the icon and every menu, and `e2e.ps1` is the Windows counterpart of `cli/tests/e2e`; they run in CI on `windows-latest`. `app/e2e/emulator.sh` runs the release APK on an Android emulator in CI: it opens the app, sends a request through it over the emulator's mobile data, stops it from outside and opens it again. Use documentation or private address ranges in tests, never real addresses.
- Commit messages follow Conventional Commits. Work on a branch and open a PR; squash-merge with the noreply author email.
