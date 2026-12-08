# Selkies for Nix

Nix packaging for the official Selkies **2.3.0** Linux release bundles (x86_64 and ARM64). The Rust server includes the streaming codecs and web client. The package preserves its bundled helpers and libraries and patches the executables to use the Nix dynamic loader.

## Build

With Nix flakes enabled:

```sh
nix build .#
./result/bin/selkies --version
./result/bin/selkies --help
```

You can also run it directly:

```sh
nix run .# -- --help
```

`default` and `selkies` install the server; `interposers` exposes its preload libraries. `stream` and `stream-app` are the X11 launchers described below. There are no separate Python codec or web packages in this version.

## Quick test: stream the current X11 desktop

From a terminal inside your X11 desktop session:

```sh
nix build .#stream
./result/bin/stream
```

Or run it directly with `nix run .#stream`. Open **http://localhost:8080**.
Stop the stream with Ctrl+C.

The launcher inherits `DISPLAY`, `XAUTHORITY`, and your audio-session environment.
It uses X11 capture, binds to `127.0.0.1:8080`, disables login and HTTPS for this
local test, and disables automatic desktop resizing. It exits with an explanation
if `DISPLAY` is unset. Use it from an X.Org session; a Wayland session's Xwayland
display is not the full Wayland desktop.

Additional Selkies arguments override its defaults, for example:

```sh
nix run .#stream -- --port=8081 --use-cpu=true --audio-enabled=false
```

For a password-protected session, use the example below or pass
`--enable-basic-auth=true` with your credentials in the corresponding environment
variables.

## Stream a single application in Xvfb

This creates a new virtual desktop; it does not need an existing graphical session:

```sh
nix build .#stream-app
./result/bin/stream-app xterm
```

Or run directly, choosing an app from this flake's **pinned nixpkgs**:

```sh
nix run .#stream-app -- xterm
nix run .#stream-app -- --port 8081 --size 1920x1080 firefox --no-remote
```

Open **http://localhost:8080** (or the selected port). Launcher options go before
the package attribute; everything after it is passed to the application. Both
`xterm` and `nixpkgs#xterm` are accepted, and both use the pinned source rather
than the machine's flake registry. Nested attributes such as
`kdePackages.konsole` work too.

The launcher builds the requested package, chooses its `meta.mainProgram`, and
starts Xvfb on an automatically allocated display with Xauthority authentication.
Openbox maximizes the app's windows, and a private D-Bus session keeps it separate
from the host desktop. Closing the app, Ctrl+C, or SIGTERM stops the streaming
server, window manager, D-Bus daemon, X server, and application process groups.
Use application-specific options such as Firefox's `--no-remote` when an app
would otherwise hand off to an already-running instance.

Defaults are a **1280×720** desktop, localhost-only HTTP without a login, CPU
video encoding, and disabled audio/microphone/webcam/gamepad forwarding. The app
retains your home directory and filesystem access: this is display/session
isolation, not an application security sandbox.

For packages with multiple executables, select one explicitly, or use an
already-built executable:

```sh
nix run .#stream-app -- --exe xterm xterm -T 'My streamed terminal'
nix run .#stream-app -- --exec /absolute/path/to/application -- app-argument
nix run .#stream-app -- --help
```

## Run against an existing X11 desktop

Run as the user owning the graphical session, with its `DISPLAY`, `XAUTHORITY`
(if used), and `XDG_RUNTIME_DIR` environment. Audio uses the user's running
PulseAudio or PipeWire-Pulse server.

```bash
export SELKIES_BASIC_AUTH_USER="$USER"
read -rs -p 'Selkies password: ' SELKIES_BASIC_AUTH_PASSWORD; echo
export SELKIES_BASIC_AUTH_PASSWORD

nix run .# -- \
  --addr=127.0.0.1 \
  --port=8080 \
  --enable-https=false \
  --enable-resize=false
```

Open **http://localhost:8080**. This example disables resizing for an existing
physical display. Use `--use-cpu=true` to force software video encoding or
`--audio-enabled=false` when no audio server is available.

For remote access, use an SSH tunnel or configure HTTPS/a TLS reverse proxy.
For a separate headless Wayland session, upstream provides `--wayland=true`;
applications must connect to that compositor's socket. See the
[native installation guide](https://docs.selkies.io/native) and
[settings reference](https://docs.selkies.io/settings) for session setup.

Hardware encoding requires the host's graphics drivers and access to the relevant devices. The bundled preload libraries are under `lib/selkies/preload` in the server output, or `lib` in the `interposers` output.

## Updating and checking the package

Set the release version and the SHA-256 for each GNU/Linux bundle in `nix/selkies.nix` from the upstream release. Run `nix flake check` to exercise the two X11 launchers, including HTTP delivery of the embedded dashboard and cleanup of an isolated application session. `nix flake check --all-systems --no-build` evaluates both architectures.
