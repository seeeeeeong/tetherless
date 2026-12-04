# AGENTS.md

Tetherless lets a Mac on an Android phone's hotspot use the phone's mobile data as app traffic instead of tethering. The phone runs a SOCKS5 proxy inside an app; the Mac routes all traffic into it with a sing-box TUN. See `README.md` for the user flow.

## Map

| Path    | Responsibility                                                                                                   |
| ------- | ---------------------------------------------------------------------------------------------------------------- |
| `socks` | Pure Kotlin/JVM SOCKS5 server (RFC 1928, RFC 1929): `domain`, `protocol` codecs, `server` relays. No Android code |
| `app`   | Android app: foreground `ProxyService` that owns a `Socks5Server`, state store, Compose screen, battery helper     |
| `mac`   | `fold` (on, off, status) renders a sing-box TUN config for the hotspot gateway; `install.sh` links it to `~/bin`  |
| `config`| detekt rules shared by both Gradle modules                                                                        |

Dependencies point inward: `app` depends on `socks`, and inside `socks` the `server` package depends on `protocol`, which depends on `domain`. `socks` must stay free of Android APIs so it runs under plain JUnit and on the Mac for interop checks.

One TCP request: `Socks5Server` accepts, `ClientSession` negotiates username and password, reads the request and hands CONNECT to `TcpRelay`, which dials the target and pumps both directions on worker threads. UDP ASSOCIATE goes to `UdpAssociation`, which binds one datagram socket, replies with its address, and lets `UdpRelay` move datagrams until the control connection closes.

## Commands

```bash
cp tetherless.properties.example tetherless.properties   # once
./gradlew check                    # unit and server tests, detekt, Android lint
./gradlew :app:assembleRelease     # app/build/outputs/apk/release/app-release.apk
shellcheck mac/fold mac/install.sh
```

## Rules

- No comments in code. Let names and structure carry the intent; put explanations here or in the PR.
- `config/detekt.yml` enforces clean code: cyclomatic complexity 8, cognitive complexity 10, functions up to 40 lines, fewer than 4 parameters per function, nesting depth 3, no magic numbers outside tests. Change the code instead of suppressing a rule.
- Never commit `tetherless.properties`; it holds the proxy credentials that are baked into the APK.
- The proxy runs in the app process on purpose. Do not spawn a child process for it: Android's phantom process killer stops child processes of background apps.
- Tests live in `socks/src/test` and mirror the source packages. Server behaviour is tested end to end over loopback sockets.
- Commit messages follow Conventional Commits. Work on a branch and open a PR once `main` exists on GitHub.
