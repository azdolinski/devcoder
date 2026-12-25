# Devcoder

A containerized development desktop based on [lscr.io/linuxserver/baseimage-debian:trixie](https://github.com/linuxserver/docker-baseimage-debian), bundling VSCodium, Terminator, Chromium, Thunar and an Openbox + tint2 + rofi desktop session.

> **v0.9.0 access change:** the previous web-browser / Selkies web desktop has been **removed entirely** (intentional). The desktop is now reachable **only via RDP** through the `linrdp` greeter on port **3390**. SSH on `SSHD_PORT` remains a terminal-only alternative.

## Technology Stack

| Component | Role |
| --- | --- |
| Xvfb | in-memory X server (`DISPLAY`) |
| Openbox | window manager |
| tint2 | panel |
| rofi | application launcher |
| VSCodium | desktop IDE |
| linrdp | RDP greeter and TLS listener |
| OpenBot | optional AI coding agent (opt-in) |
| appimage-helper | FUSE-less AppImage install: double-click in Thunar extracts to `~/Applications/` and adds a menu entry |

## Quick Start

```bash
# Clone / build
docker compose up -d --build
```

1. Start the container with `docker compose up -d`.
2. Connect with an RDP client (e.g. Windows **mstsc**, Remmina, FreeRDP) to `host:3390`.
3. Accept the self-signed TLS certificate shown by the linrdp greeter.
4. Log in with the username `DESKTOP_USER` (default `user`) and the password from `DESKTOP_PASSWORD` (falling back to `PASSWORD`).

> **WARNING:** If neither `DESKTOP_PASSWORD` nor `PASSWORD` is set, the init scripts generate a random password for the desktop user. **RDP login will not be possible until you set `DESKTOP_PASSWORD` (or `PASSWORD`) and recreate the container.**

## Architecture Notes

- **amd64 only for RDP:** `linrdp` is only published for amd64. arm64 images build fine, but contain **no RDP listener**. Use `SSHD_PORT` on arm64 if you need terminal access.
- **Desktop user:** created by `init-devcoder-desktop-user`. `/config` is the persistent home directory of the desktop user (`DESKTOP_USER`). Keep the volume to preserve settings, projects and installed extensions.
- **VSCodium:** runs as a desktop application inside the RDP session, not inside a browser.
- **No web access:** ports 3000/3001/3002 are intentionally gone in v0.9.0.

## OpenBot (opt-in)

Set `OPENBOT_INSTALL=true` to install [OpenBot](https://github.com/openbot-hub/openbot).

- Installed **per desktop user** by `init-devcoder-openbot` through `appimage-helper`: the official AppImage is extracted once to `~/Applications/openbot/` (on the `/config` volume, so it survives container recreation and is **not re-downloaded** on restart) with a menu entry in `~/.local/share/applications/openbot.desktop`; `/usr/bin/openbot` is a small shim that starts `~/Applications/openbot/AppRun`. **No `/dev/fuse` or privileged mode is needed.**
- `OPENBOT_VERSION` defaults to `latest`: at every container start the newest GitHub release is resolved (`releases/latest` redirect, no API call); a new release is downloaded and installed in place, the same release is skipped. Set an explicit tag (e.g. `v0.96.3`) to pin.
- OpenBot's **in-app updater does not work here**: upstream only enables it when running as a FUSE-mounted AppImage (`APPIMAGE` env). Updates come from `OPENBOT_VERSION` at container start — or from double-clicking a newer `OpenBot-*.AppImage` in Thunar, which updates the same `~/Applications/openbot/` in place (same id `openbot`).

> OpenBot is released under the **PolyForm Noncommercial 1.0.0** license. Enabling `OPENBOT_INSTALL=true` means you accept that third-party license.

## AppImages (double-click install, no FUSE)

Enabled by default for every user — nothing to configure. Devcoder runs without `/dev/fuse` and without `--privileged`, so the AppImage runtime cannot mount its squashfs. Instead, `.AppImage` files are registered (`application/vnd.appimage`) with `appimage-helper`, which takes the same extract route as OpenBot:

1. **Double-click** an `.AppImage` in Thunar (downloaded files work as they are — no `chmod +x`, no "Open with" dialog).
2. The AppImage is **extracted once** to `~/Applications/<id>/` (`/config` volume, survives container recreation) behind a progress dialog.
3. A **menu entry with icon** is created in `~/.local/share/applications/<id>.desktop` — name, comment and categories come from the `.desktop` bundled in the AppImage. It shows up in rofi (*Search*) and in launchers.
4. The app is **launched immediately**. Double-clicking the same file again launches the installed copy instantly (no re-extraction); a changed file (new version) is re-extracted in place.

The `.AppImage` file itself is not needed after installation and can be deleted. Installed apps live in `~/Applications/`, so `rm -rf` of that directory plus the matching `.desktop` file is a complete uninstall — or use the CLI:

```bash
appimage-helper install  FILE.AppImage   # extract + menu entry + launch (what the double-click runs)
appimage-helper run      FILE.AppImage   # run once from a cache, nothing installed
appimage-helper list                     # installed apps
appimage-helper uninstall <id>
```

Notes:

- `Terminal=true` apps (CLI tools) keep that flag from their bundled `.desktop`; everything else runs detached with `Terminal=false`.
- Electron/Chromium-based AppImages: a non-setuid `chrome-sandbox` is removed at install time so the renderer uses the user-namespace sandbox instead. Verified inside the devcoder container with MarkText 0.17.1 (`seccomp:unconfined` is what makes this work — no `--no-sandbox` needed).
- A user-level `~/.config/mimeapps.list` default for `application/vnd.appimage` set *before* this feature keeps precedence; `init-devcoder-appimage` only fills in a missing default at boot.
- Files that carry the executable bit are the one case the handler cannot intercept: Thunar executes them directly and the AppImage runtime fails without FUSE. Downloads never have that bit and the helper removes it again after every install/update, so this only happens after a manual `chmod +x` — run `chmod -x FILE.AppImage` and double-click once more.

## Environment Variables

Variables are documented with their defaults as read from the init/service scripts in `src/etc/s6-overlay/s6-rc.d/`.

| Variable | Default | Description | Script evidence |
| --- | --- | --- | --- |
| `DESKTOP_USER` | `user` | Desktop/RDP login username. | `init-devcoder-desktop-user/run:12`, `init-devcoder-openbot/run:19` |
| `DESKTOP_PASSWORD` | `${PASSWORD:-}` | Desktop/RDP login password. Falls back to `PASSWORD`; random if neither is set. | `init-devcoder-desktop-user/run:64` |
| `PASSWORD` | *(empty)* | Legacy fallback password used when `DESKTOP_PASSWORD` is not set. | `init-devcoder-desktop-user/run:64` |
| `LINRDP_INSTALL` | `false` | Install and start the linrdp RDP greeter. | `init-devcoder-linrdp/run:11`, `svc-devcoder-linrdp/run:9` |
| `LINRDP_PORT` | `3390` | Port the linrdp greeter listens on. | `init-devcoder-linrdp/run:26`, `etc/linrdp/config.yaml:4` |
| `OPENBOT_INSTALL` | `false` | Install the OpenBot desktop app (per user, into `~/Applications/openbot/`). | `init-devcoder-openbot/run:17` |
| `OPENBOT_VERSION` | `latest` | OpenBot release to install: `latest` (re-checked at every start) or an explicit tag. | `init-devcoder-openbot/run:24` |
| `PUID` | `911` | User ID for file ownership. | `init-chown-config/run:12`, `init-devcoder-desktop-user/run:13` |
| `PGID` | `911` | Group ID for file ownership. | `init-chown-config/run:13`, `init-devcoder-desktop-user/run:14` |
| `DOCKER_MODS` | *(empty)* | Space/newline separated list of [linuxserver mods](https://mods.linuxserver.io/) to install. | Base-image `init-mods` convention (not a `src/` script) |
| `INSTALL_APT_PACKAGES` | *(empty)* | Extra APT packages to install. | `init-devcoder-mods-apt-installer/run:74` |
| `INSTALL_NPM_PACKAGES` | *(empty)* | Extra npm packages to install globally. | `init-devcoder-nodejs/run:126` |
| `INSTALL_PIP3_PACKAGES` | *(empty)* | Extra Python packages to install. | `init-devcoder-pip3/run:56` |
| `INSTALL_CODIUM_EXTENSIONS` | *(empty)* | VSCodium extensions to pre-install (space/newline separated). | `init-devcoder-codium-extensions/run:18` |
| `INSTALL_CODIUM_EXTENSIONS_FORCE` | `false` | Re-install extensions even if already present. | `init-devcoder-codium-extensions/run:56` |
| `INSTALL_OPENCLAW` | `false` | Install the OpenClaw AI gateway. | `init-devcoder-openclaw/run:9`, `init-devcoder-nodejs/run:156` |
| `OPENCLAW_PORT` | `18789` | OpenClaw gateway port. | `svc-devcoder-openclaw/run:63` |
| `OPENCLAW_BIND` | `loopback` | Bind address (`loopback`, `lan`, `tailnet`, `auto`). | `svc-devcoder-openclaw/run:64` |
| `OPENCLAW_TOKEN` | *(empty)* | Optional authentication token. | `svc-devcoder-openclaw/run:70` |
| `OPENCLAW_PASSWORD` | *(empty)* | Optional authentication password. | `svc-devcoder-openclaw/run:73` |
| `OPENCLAW_ALLOW_UNCONFIGURED` | `true` | Allow OpenClaw to start before `openclaw onboard`. | `svc-devcoder-openclaw/run:79` |
| `OPENCLAW_VERBOSE` | `false` | Verbose OpenClaw logging. | `svc-devcoder-openclaw/run:84` |
| `INSTALL_HOMEBREW` | `false` | Install Homebrew to `$HOME/.linuxbrew`. | `init-devcoder-homebrew/run:11` |
| `SSHD_PORT` | *(empty)* | SSH server port (1-65535). Empty = disabled. | `init-devcoder-sshd/run:7` |
| `DEBUG_DEVCODER` | `false` | Verbose logging for devcoder init scripts. | `echo_module.sh:11` |
| `DEVCODER_LOG_DIR` | *(empty)* | Directory for devcoder init logs. | `echo_module.sh:12` |
| `CUSTOM_USER` | follows `DESKTOP_USER` when set via compose; falls back to `abc` (internal) when unset | Legacy internal username used by nodejs/pip3/openclaw/homebrew init. | `docker-compose.yaml:42`, `init-config-bashrc/run:15`, `init-devcoder-nodejs/run:132` |
| `ABC_PASSWORD` | *(empty)* | Legacy password for the `abc` user. | `init-chown-config/run:45` |
| `RUSTDESK_INSTALL` | `false` | Install RustDesk (`false`/`proot`/`system`). | `init-devcoder-rustdesk/run:12` |
| `NGROK_AUTHTOKEN` | *(empty)* | ngrok authentication token. | `init-devcoder-ngrok/run:16` |
| `NGROK_PORT` | `3000` | Local port for ngrok to tunnel (default matches the removed web port; set explicitly if you still use ngrok). | `svc-devcoder-ngrok/run:13` |
| `NGROK_BIN` | `/usr/local/bin/ngrok` | Path to the ngrok binary. | `svc-devcoder-ngrok/run:11` |

## Docker Mods Mapping

`DOCKER_MODS` is the standard linuxserver mechanism. The table below maps devcoder variables to the original LinuxServer.io mod names where one exists; for everything else, add the mod directly to `DOCKER_MODS`.

| Devcoder ENV | Default | Matching LinuxServer mod |
| --- | --- | --- |
| `INSTALL_NPM_PACKAGES` | *(empty)* | `linuxserver/mods:code-server-nodejs` |
| `INSTALL_PIP3_PACKAGES` | *(empty)* | `linuxserver/mods:code-server-python3` |
| `INSTALL_CODIUM_EXTENSIONS`<br>`INSTALL_CODIUM_EXTENSIONS_FORCE` | *(empty)* / `false` | `linuxserver/mods:code-server-extension-arguments` |
| `INSTALL_APT_PACKAGES` | *(empty)* | `linuxserver/mods:universal-package-install` |
| *none yet* | `false` | `linuxserver/mods:universal-docker-in-docker` |
| *none yet* | `false` | `linuxserver/mods:code-server-awscli` |
| *none yet* | `false` | `linuxserver/mods:code-server-dotnet` |
| *none yet* | `false` | `linuxserver/mods:code-server-flutter` |
| *none yet* | `false` | `linuxserver/mods:code-server-golang` |
| *none yet* | `false` | `linuxserver/mods:code-server-java11` |
| *none yet* | `false` | `linuxserver/mods:code-server-julia` |
| *none yet* | `false` | `linuxserver/mods:code-server-nodejs` |
| *none yet* | `false` | `linuxserver/mods:code-server-npmglobal` |
| *none yet* | `false` | `linuxserver/mods:code-server-nvm` |
| *none yet* | `false` | `linuxserver/mods:code-server-php` |
| *none yet* | `false` | `linuxserver/mods:code-server-php8` |
| *none yet* | `false` | `linuxserver/mods:code-server-php-cli` |
| *none yet* | `false` | `linuxserver/mods:code-server-pnpm` |
| *none yet* | `false` | `linuxserver/mods:code-server-powershell` |
| *none yet* | `false` | `linuxserver/mods:code-server-prolog` |
| *none yet* | `false` | `linuxserver/mods:code-server-python3-poetry` |
| *none yet* | `false` | `linuxserver/mods:code-server-r` |
| *none yet* | `false` | `linuxserver/mods:code-server-ros2` |
| *none yet* | `false` | `linuxserver/mods:code-server-rust` |
| *none yet* | `false` | `linuxserver/mods:code-server-scikit-learn` |
| *none yet* | `false` | `linuxserver/mods:code-server-shellcheck` |
| *none yet* | `false` | `linuxserver/mods:code-server-svn` |
| *none yet* | `false` | `linuxserver/mods:code-server-terraform` |
| *none yet* | `false` | `linuxserver/mods:code-server-zsh` |

## Credits

- Base image: [linuxserver/baseimage-debian](https://github.com/linuxserver/docker-baseimage-debian)
- IDE: [VSCodium](https://github.com/VSCodium/vscodium)
- RDP greeter: [linrdp](https://github.com/azdolinski/linrdp)
- AI agent: [OpenBot](https://github.com/nightly-labs/openbot)
