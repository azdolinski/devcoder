# syntax=docker/dockerfile:1

# v0.9.0: Selkies/web-desktop base dropped entirely (user decision).
# Desktop access is linrdp RDP only (port 3390); no ports 3000/3001/3002,
# no SELKIES_/PIXELFLUX_/TITLE envs.
FROM lscr.io/linuxserver/baseimage-debian:trixie

# Pinned versions (verified 2026-12-12, see .plans/v0.9.0-prep-facts.md)
ARG VSCODIUM_VERSION=1.143.17232
# sha256 of the pinned VSCodium .deb per arch (from the release's *.deb.sha256 assets)
ARG VSCODIUM_SHA256_AMD64=988330df203f4d2dbfb9ee0052a0356a27af7c0a2a7ff606424c531ae4a7b538
ARG VSCODIUM_SHA256_ARM64=7b0c60ea1592287d44669a63ac09092790f05bbd119e3bccc3f94d7722dcef79
ARG LINRDP_VERSION=0.1.2
ARG LINRDP_SHA256_AMD64=9036831c030a44f58dd69fbc0c3cef7129038913d965498859a8e2efe5a0602f

# libpulse0: linrdp .deb runtime dep; libxkbfile1: codium .deb dep
# (comment must stay OUTSIDE the backslash-continuation list: bash treats a
# mid-list comment line as end-of-command, so the next package name would be
# executed as a command under set -eux — verified by test)
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      xvfb \
      x11-xserver-utils \
      xauth \
      dbus-x11 \
      openbox \
      tint2 \
      rofi \
      thunar \
      chromium \
      chromium-l10n \
      xdg-utils \
      gnome-keyring \
      libsecret-1-0 \
      terminator \
      mc \
      nano \
      htop \
      git \
      gh \
      wget \
      curl \
      ca-certificates \
      gnupg \
      jq \
      dnsutils \
      net-tools \
      iputils-ping \
      xz-utils \
      unzip \
      fuse3 \
      squashfs-tools \
      zenity \
      python-is-python3 \
      python3-pip \
      gdb \
      libpulse0 \
      libxkbfile1 \
      scite; \
    rm -rf /var/lib/apt/lists/*

# VSCodium: pinned .deb from GitHub releases, arch-mapped (amd64/arm64), sha256-verified.
# apt-get update is required here: the previous layer wiped /var/lib/apt/lists and
# `dpkg -i || apt-get -f install` needs working package lists to resolve deps.
RUN set -eux; \
    apt-get update; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in \
      amd64) codium_sha="${VSCODIUM_SHA256_AMD64}" ;; \
      arm64) codium_sha="${VSCODIUM_SHA256_ARM64}" ;; \
      *) echo "Unsupported architecture for VSCodium: $arch" >&2; exit 1 ;; \
    esac; \
    curl -fsSLo /tmp/codium.deb \
      "https://github.com/VSCodium/vscodium/releases/download/${VSCODIUM_VERSION}/codium_${VSCODIUM_VERSION}_${arch}.deb"; \
    echo "${codium_sha}  /tmp/codium.deb" | sha256sum -c -; \
    dpkg -i /tmp/codium.deb || apt-get install -y --no-install-recommends -f; \
    rm -f /tmp/codium.deb; \
    rm -rf /var/lib/apt/lists/*

# linrdp: amd64-only upstream release (no arm64 build exists).
# sha256-verified before install; skipped with a log line on other architectures.
RUN set -eux; \
    if [ "$(dpkg --print-architecture)" = "amd64" ]; then \
      apt-get update; \
      curl -fsSLo /tmp/linrdp.deb \
        "https://github.com/azdolinski/linrdp/releases/download/v${LINRDP_VERSION}/linrdp_${LINRDP_VERSION}_amd64.deb"; \
      echo "${LINRDP_SHA256_AMD64}  /tmp/linrdp.deb" | sha256sum -c -; \
      dpkg -i /tmp/linrdp.deb || apt-get install -y --no-install-recommends -f; \
      rm -f /tmp/linrdp.deb; \
      rm -rf /var/lib/apt/lists/*; \
      linrdp --version || true; \
    else \
      echo "linrdp: not amd64 ($(dpkg --print-architecture)) — skipping install, no RDP in this image"; \
    fi

# Session determinism: linrdp's x11 backend runs the first X11 .desktop in ASCII order
# and '-' (0x2D) sorts before '.' (0x2E), so openbox-gnome.desktop would win over
# openbox.desktop if present. Remove them so only openbox.desktop (Exec=openbox-session) remains.
RUN rm -f /usr/share/xsessions/openbox-gnome.desktop /usr/share/xsessions/openbox-kde.desktop

COPY ./src /

# Post-install wiring (same blocks as v0.8.0; chmod extended to s6 "finish" scripts).
# Openbox session autostart: system-wide path is read before per-user one.
RUN chmod +x /usr/bin/codium && \
    ln -s /usr/bin/codium /usr/bin/code-server && \
    chmod +x /defaults/rofi/run && \
    chmod +x /usr/bin/openbot && \
    chmod +x /usr/bin/appimage-helper && \
    mkdir -p /opt/google/chrome /etc/xdg/openbox /usr/share/pixmaps && \
    ln -s /usr/bin/chromium /opt/google/chrome/chrome && \
    for f in /usr/share/applications/codium.desktop \
             /usr/share/applications/com.visualstudio.CodeOSS.desktop \
             /usr/share/applications/com.visualstudio.CodeOSS.UrlHandler.desktop; do \
      if [ -f "$f" ]; then \
        /usr/bin/sed -i 's|Exec=/usr/share/codium/codium|Exec=/usr/bin/codium|g' "$f"; \
      fi; \
    done && \
    cp /defaults/autostart /etc/xdg/openbox/autostart && \
    find /etc/s6-overlay/s6-rc.d/ -name "run" -type f -exec chmod +x {} \; && \
    find /etc/s6-overlay/s6-rc.d/ -name "finish" -type f -exec chmod +x {} \;
