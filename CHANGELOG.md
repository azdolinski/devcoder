# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added 🆕
- 📦 **AppImage double-click install without FUSE** (`appimage-helper`, on by default for every user)
  - `.AppImage` files are registered with `appimage-installer.desktop` (`/etc/xdg/mimeapps.list`, user default filled in by the new `init-devcoder-appimage` oneshot)
  - Double-click in Thunar extracts the AppImage once to `~/Applications/<id>/`, writes a menu entry with icon to `~/.local/share/applications/` and launches it; re-running an unchanged file launches the installed copy, a changed file is updated in place
  - CLI: `appimage-helper install|run|list|uninstall`
  - New packages: `zenity` (progress/error dialogs), `squashfs-tools` (extraction fallback)

### Changed 🔄
- 🤖 **OpenBot installs per user through `appimage-helper`** instead of `/opt/OpenBot` (which is outside the volumes and was re-downloaded after every container recreation)
  - Extracted once to `~/Applications/openbot/` on the `/config` volume with a menu entry in `~/.local/share/applications/`; `/usr/bin/openbot` is a shim that starts `~/Applications/openbot/AppRun`
  - `OPENBOT_VERSION` now defaults to `latest`: the newest GitHub release is resolved at every container start (no API call), downloaded and installed in place only when it differs from the installed one; an explicit tag still pins
  - Removed `OPENBOT_MODE` (`appimage` mode needed FUSE and never worked in devcoder); OpenBot's in-app updater stays unsupported upstream without a FUSE-mounted AppImage — `OPENBOT_VERSION` or double-clicking a newer AppImage is the update path

### Fixed 🐛
- 🖥️ **Openbox menu**: the "File Manager" entry launched `/usr/bin/caja`, which is not in the image — now launches `/usr/bin/thunar`

---

## [0.9.1] - 2026-12-12

### Fixed 🐛
- 🐳 **Docker build**: the post-install `sed` on `/usr/share/applications/codium.desktop` failed the v0.9.0 image build (exit 2), because VSCodium 1.143.17232 no longer ships that file — the .deb installs `com.visualstudio.CodeOSS.desktop` and `com.visualstudio.CodeOSS.UrlHandler.desktop` instead
  - The desktop-entry `Exec` patch (`/usr/share/codium/codium` → `/usr/bin/codium`) now guards on file existence and covers all three candidate `.desktop` names

---

## [0.9.0] - 2026-12-12

### Added 🆕
- 🖥️ **LinRDP RDP server integration (v0.1.2)**: RDP-only desktop access (amd64 images)
  - New `init-devcoder-linrdp` and `svc-devcoder-linrdp` services
  - Per-session Xvfb display + Openbox window manager
  - Port 3390 greeter for the initial connection
  - Added `LINRDP_INSTALL` ENV to enable the RDP server
  - Added `LINRDP_PORT` ENV to configure the RDP port
- 👤 **Configurable desktop user**:
  - Added `DESKTOP_USER` ENV (default `user`) for the desktop session
  - Password via `DESKTOP_PASSWORD` or `PASSWORD`
- 🤖 **OpenBot v0.88.0 auto-install & desktop autostart**:
  - Added `OPENBOT_INSTALL`, `OPENBOT_MODE` and `OPENBOT_VERSION` ENVs
  - SHA256 checksum verification of the downloaded release
  - Extract mode is the default installation mode
  - OpenBot autostarts in the desktop session
  - Note: OpenBot is distributed under the PolyForm Noncommercial 1.0.0 license

### Changed 🔄
- 🏗️ **Base image**: migrated from `linuxserver/vscodium` (Selkies web desktop) to `lscr.io/linuxserver/baseimage-debian:trixie`
  - RDP-only desktop: web ports 3000/3001/3002 and Selkies/Pixelflux envs removed
- 📦 **Node.js via pinned nodejs.org tarball** (v24.24.0 + SHA256 verification) instead of NodeSource, which dropped Debian Trixie support
  - Yarn Classic now installed via npm
  - NVM bumped to v0.42.0
- ⬆️ **Syncthing**: apt component updated to `stable-v2`
- 🔧 **GitHub Actions**: updated to current majors (checkout/setup-node/upload-artifact v7, docker actions v4–v7, anchore/scan-action v7, codeql v4, dockle 0.4.15)
- 📝 **Documentation**: README rewritten in English

### Fixed 🐛
- 🔧 **ENV naming**: `APT_PACKAGES` → `INSTALL_APT_PACKAGES` alignment across apt-installer and docs
- 🧩 **echo_module.sh**: implemented the missing `parse_config_file` helper
- 🐛 **init-devcoder-nodejs**: no longer skips Node install when `INSTALL_OPENCLAW=true` without `INSTALL_NPM_PACKAGES`
- 🗑️ **Workflows**: removed dead `version.json` references

### Removed 🗑️
- 🌐 **Selkies web desktop stack**: services, ports and healthcheck removed
- 📄 **Unused root `package.json` and `package-lock.json`**

---

## [0.8.0] - 2026-02-19

### Added 🆕
- 🍺 **Homebrew package manager integration**: New init service for Homebrew installation
  - Added `INSTALL_HOMEBREW` ENV to enable Homebrew installation (non-root, per-user)
  - Installs Homebrew to `$HOME/.linuxbrew/` with automatic PATH setup in `.bashrc`
  - Requires dependencies: build-essential, procps, curl, file, git
  - Non-interactive installation using official Homebrew install script
- 🤖 **OpenClaw AI Gateway integration**: New dedicated init and svc components
  - Added `INSTALL_OPENCLAW` ENV to enable OpenClaw installation via npm
  - Added `OPENCLAW_PORT`, `OPENCLAW_BIND`, `OPENCLAW_TOKEN`, `OPENCLAW_PASSWORD`, `OPENCLAW_VERBOSE` configuration options
  - Added `init-devcoder-openclaw` service for installing openclaw@latest globally
  - Added `svc-devcoder-openclaw` service for running the OpenClaw gateway
  - OpenClaw automatically detects NVM Node.js installations across versions
  - Automatic cleanup of broken OpenClaw installations before reinstall
  - `openclaw@latest` is now filtered from `INSTALL_NPM_PACKAGES` to prevent conflicts

### Fixed 🐛
- 🔧 **NVM PATH detection**: Fixed openclaw binary not found issue
  - Services now dynamically detect NVM Node.js version directories
  - Falls back to `/config/.nvm` when user home .nvm doesn't exist
  - Uses PUID/PGID to correctly identify target user instead of CUSTOM_USER

### Changed 🔄
- 📝 **Documentation**: Updated CLAUDE.md and README.md with OpenClaw configuration

## [0.7.0] - 2026-02-07

### Added 🆕
- 📚 **Documentation**: Complete ENV variable reference in README.md
  - Added "Other ENV Defaults" section with all system and service variables
  - Documented PUID/PGID, ROOT_PASSWORD, ABC_PASSWORD, S6_MERMAID
  - Added service-specific sections for SSHD, NGROK, SYNCTHING, RustDesk
  - Clarified all timeout and configuration values

### Fixed 🐛
- 🔧 **RustDesk installation**: Fixed dpkg skip-if-same-version issue
  - Added `-E` flag to `dpkg -i` command to skip reinstallation of same version
  - Reduces "dpkg installation failed" errors during container restarts
- 📦 **Node.js dependencies**: Updated NodeSource repository setup for improved key management

### Changed 🔄
- ⬆️ **Node.js default version**: Bumped NODEJS_MOD_VERSION from 16 to 24
  - Fixes deprecated SHA1 signing key issues with Node.js 16.x
  - Uses new NodeSource GPG key format
  - Maintains compatibility with current npm packages
- 🔐 **SSHD initialization**: Improved SSH key handling with ABC_PASSWORD support
- 📝 **Logging consistency**: Standardized logging output across all init scripts
  - Added emoji indicators for better log readability (▶️, ◾, 📦, ⚠️)
  - Improved start/skip messaging for all installer modules
- 🗑️ **Removed .env.example**: Deleted obsolete example file in favor of inline documentation

### Security 🔒
- 🔑 **NodeSource keys**: Updated to new GPG key format after 2026-02-01 deprecation

---

## [0.6.15] - 2026-01-22

### Fixed 🐛
- 🔑 **SSHD key generation**: Fixed incorrect logic in SSH host key generation
  - Removed unnecessary `rm -f /etc/ssh/ssh_host_*` that was deleting existing keys
  - Now properly preserves existing SSH keys between container restarts
  - `ssh-keygen -A` only generates missing keys, no interactive prompts
  - Fixes "Overwrite (y/n)?" prompt that blocked container startup
- 🔒 **Security scan workflow**: Fixed Trivy/Grype scanning wrong image tag
  - Added `VERSION_NO_V` output to strip 'v' prefix from Git tags
  - Scanners now use correct Docker tags (e.g., `0.6.15` instead of `v0.6.15`)
  - Fixes "MANIFEST_UNKNOWN" error in security scans

---

## [0.6.14] - 2026-01-22

### Added 🆕
- 📚 **Documentation**: Complete guide for Docker tagging and versioning best practices
  - Added comprehensive "Version Prefix (v) Best Practices" section
  - Documented Git tags (with `v`) vs Docker tags (without `v`) conventions
  - Updated workflow examples to match current implementation

### Fixed 🐛
-

### Changed 🔄
- 🔧 **Workflows**: Updated documentation to reflect actual workflow implementation
  - Added `workflow_dispatch` trigger documentation
  - Documented `environment: prod` usage
  - Clarified `value` parameter requirement for `docker/metadata-action`

### Security 🔒
-

---

## [0.6.13] - 2026-01-22

### Added 🆕
- 🔐 **SSHD PermitRootLogin**: New `SSHD_PERMITROOTLOGIN` env var to allow root SSH login
  - Default: `false` (root login disabled)
  - Set to `true` to enable `PermitRootLogin yes` in sshd_config
  - Works together with `SSHD_PORT` and `ROOT_PASSWORD` configuration
- 🔑 **ROOT_PASSWORD support**: New `ROOT_PASSWORD` env var to set root user password
  - Only sets password when variable is defined and not empty
  - Useful in combination with `SSHD_PERMITROOTLOGIN=true`

### Fixed 🐛
-

### Changed 🔄
-

### Security 🔒
-

---

## [0.6.12] - 2026-01-22

### Added 🆕
- 🖥️ **RustDesk support**: New s6-overlay service for RustDesk remote desktop application
  - Configurable via `RUSTDESK_INSTALL` env var (default: false)
  - Two installation methods:
    - `proot`: PRoot-based installation (isolated environment)
    - `system` or `true`: System package installation via .deb file
  - Supports x86_64, aarch64 (ARM64), and armv7 architectures
  - Automatic dependency installation via gstreamer1.0-pipewire
  - Downloads latest version from GitHub releases

### Changed 🔄
- 📝 **docker-compose.yaml**: Improved volume mount comments with clearer SUGGEST/EXAMPLE prefixes
- 📂 **Projects directory**: Added `/mnt/data:/projects` volume mapping as example for project workspace

### Documentation 📚
- 📋 **workflow-analysis.txt**: Added GitHub Actions workflow analysis document with trigger and job information

---

## [0.6.11] - 2026-01-22

### Added 🆕
- 🔄 **workflow_run trigger**: Added `workflow_run` trigger to `build-and-push.yml` to properly chain workflows
- 🏷️ **Dynamic tag detection**: Added `get_tag` step that determines tag from both `workflow_run` and `push: tags` events
- 📚 **Complete guide**: Updated `/tmp/complete-guide-en.md` with comprehensive documentation of the new workflow architecture

### Fixed 🐛
- 🔧 **GitHub Actions automation**: Fixed critical issue where `build-and-push.yml` wasn't triggering when tags were created by `detect-release.yml`
  - **Root cause**: GitHub Actions doesn't trigger `on: push: tags:` when tags are created by other workflows (security feature to prevent infinite loops)
  - **Solution**: Implemented `workflow_run` trigger that reacts to completion of `detect-release.yml` workflow
  - **Fallback**: Kept `push: tags` trigger for manual tag creation workflows

### Changed 🔄
- 🔄 **build-and-push.yml**: Updated all references from `${{ github.ref_name }}` to `${{ steps.get_tag.outputs.REF_NAME }}`
- 📖 **Documentation**: Enhanced troubleshooting section with workflow_run-specific issues and solutions

### Technical Details 🛠️
- **Dual trigger system**: Workflow now supports both automated (via detect-release) and manual tag creation
- **Tag fetching logic**: When triggered by `workflow_run`, workflow fetches the most recent tag using `git ls-remote`
- **Backward compatible**: Manual tag pushes still work via fallback `push: tags` trigger

---

## [0.6.10] - 2026-01-22

### Added 🆕
- 🔗 **code-server symlink**: Added `/usr/bin/code-server` symlink pointing to `/usr/bin/codium` for compatibility
- 📁 **Chrome directory**: Created `/opt/google/chrome` directory structure for compatibility
- 🔗 **Chrome symlink**: Added symlink from `/usr/bin/chromium` to `/opt/google/chrome/chrome` for tools expecting Google Chrome

### Changed 🔄
- 🐟 **Core dumps**: Added `core.*` pattern to `.gitignore` to exclude core dump files
- 🔧 **VSCodium wrapper**: Simplified codium launcher - removed duplicate root/user logic, added automatic `$HOME` directory change when launched without arguments
- 🖥️ **Openbox menu**: Removed `--password-store="gnome-libsecret"` flag from VSCodium menu entry (moved to wrapper)
- 🔐 **SSHD service**: Changed from oneshot to longrunning service - now properly keeps SSHD running in foreground
- ⚙️ **Syncthing default**: Changed `SYNCTHING_ENABLED` default from `true` to `false` (users must explicitly enable)
- 🔧 **Dockerfile**: Added symlinks for code-server and Chrome during build

### Removed 🗑️
- 📄 **code-server wrapper**: Removed duplicate `/usr/bin/code-server` script (now symlinked to codium wrapper)

### Fixed 🐛
- 🐛 **SSHD startup**: Fixed SSHD service to properly run as longrunning process instead of oneshot initialization

---

## [0.6.9] - 2026-01-21

### Added 🆕
- 📊 **S6_MERMAID**: New environment variable to enable Mermaid dependency diagram generation (default: false)

### Changed 🔄
- 📝 **.env.example**: Added missing environment variables (SYNCTHING_ENABLED, S6_MERMAID)

### Fixed 🐛
- 🐛 **svc-s6-tree**: Service now respects S6_MERMAID environment variable (previously always ran)

---

## [0.6.8] - 2026-01-21

### Added 🆕
- 🔧 **init-chown-config**: New s6-overlay service for proper ownership management of /config directory based on PUID/PGID environment variables
- 📋 **Syncthing dependency tracking**: Added `up` file to ensure proper initialization order for Syncthing service

### Fixed 🐛
- 🐛 **VSCodium desktop entry**: Fixed incorrect Exec path in `/usr/share/applications/codium.desktop` from `/usr/share/codium/codium` to `/usr/bin/codium` for proper application launching

### Changed 🔄
- ⚙️ **Syncthing default**: Changed `SYNCTHING_ENABLED` default from `true` to `false` - users must explicitly enable Syncthing

### Security 🔒
-

---

## [0.6.7]  - 2026-01-21

### Added 🆕
- 🔄 **Syncthing**: Full file synchronization service with s6-overlay integration
  - Configurable via `SYNCTHING_ENABLED` env var (default: true)
  - GUI password protection via `SYNCTHING_PASSWORD`
  - Configurable home/data directories via `SYNCTHING_HOME`/`SYNCTHING_DATA`
  - GUI accessible on port 8384
  - Automatic setup with official Syncthing repository
- 📝 **SciTE**: Lightweight text editor added to base image
- 📦 **xz-utils**: Compression utilities added to base image

### Fixed 🐛
- 🐛 **Trivy/Grype scanners**: Corrected scanner configuration with proper `scan-type: 'image'` for Trivy and string format for `severity-cutoff` in Grype
- 🐛 **VSCodium data directory**: Changed user data directory from `/config` to `$HOME/.codium` for better compatibility

### Changed 🔄
- ✅ **GitHub Actions**: Added `prod` environment to all deployment workflows for proper environment variables/secrets access and deployment tracking
- 📁 Added `.claude` to `.gitignore`

### Security 🔒
-

---

## [0.6.6] - 2026-01-21

### Added 🆕
- 🔒 **Security scanning**: Trivy + Grype vulnerability scanners before image publishing
- 📊 **SARIF reports**: Security findings automatically uploaded to GitHub Security tab
- 🏗️ **Multi-platform support**: Now builds for both linux/amd64 AND linux/arm64 (Apple Silicon, AWS Graviton, Azure ARM)
- 📜 **SBOM generation**: Software Bill of Materials included in every image
- 🔐 **Provenance attestation**: Image provenance metadata for supply chain security
- ⏱️ **Timeout protection**: All jobs now have proper timeouts (2h for build, 15m for scans)

### Changed 🔄
- 🔨 Improved Docker Buildx setup (removed silent error handling)
- ✅ Enhanced job summaries with platform info and security scan results
- 📦 Added `security-events: write` permission for vulnerability reporting

### Fixed 🐛
- 🐛 Removed `continue-on-error: true` from Buildx setup (errors now properly fail the build)

---

## [0.6.5] - 2026-01-21

### Added 🆕
- ✨ Initial DevCoder container setup with full VSCodium IDE
- 🐳 LinuxServer.io base image with s6-overlay for reliable service management
- 🐍 Python 3 environment with pandas for data science
- 🛠️ Essential development tools pre-installed: git, gdb, htop, mc, nano, terminator, tint2, rofi
- 🔧 VSCode extensions bundled out-of-the-box:
  - vscode-icons-team.vscode-icons (File icons 🎨)
  - ms-azuretools.vscode-docker (Docker support 🐳)
  - ms-python.python + ms-python.vscode-pylance (Python IntelliSense 🐍)
  - ms-python.flake8 + ms-python.pylint (Python linting 📏)
  - ms-pyright.pyright (Type checking 🔍)
  - redhat.vscode-yaml (YAML support 📄)
  - ms-azuretools.vscode-containers (Container support 📦)
  - kilocode.kilo-code (AI coding assistant 🤖)
  - anthropic.claude-code (Claude Code integration 🧠)
  - mermaidchart.vscode-mermaid-chart (Diagram support 📊)
- 🐋 Docker-in-Docker support via LinuxServer mods (for containerized development)
- 🔑 SSH server support (optional, configurable via SSHD_PORT)
- 💾 Persistent volumes for /config and /root directories
- 🔒 Keyring support with IPC_LOCK capability
- 🌐 Web-based IDE accessible via HTTPS on port 3001
- 📦 NPM global package support with @anthropic-ai/claude-code
- 🏥 Health check endpoint for container monitoring

### Changed 🔄
- 🔨 Refactored Docker image structure with proper s6-overlay services
- ⚙️ Improved build process with conditional chmod operations
- 📝 Added comprehensive environment variable configuration via .env
- 🎛️ Enhanced docker-compose with extensive documentation of available mods

### Fixed 🐛
- ✅ Fixed 'run' files being ignored in src/ directory (now properly tracked)
- ✅ Added conditional checks before chmod operations in Dockerfile to prevent build failures
- ✅ Corrected permissions for s6-overlay service scripts

---

## [0.0.1] - 2025-01-01

### Added 🆕
- 🎉 Initial project commit
- 📋 Basic docker-compose configuration skeleton


