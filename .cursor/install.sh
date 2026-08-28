#!/usr/bin/env bash
# Idempotent Cloud Agent bootstrap for this Flutter project.
# Installs a pinned Flutter SDK (once) and refreshes project dependencies.
set -euo pipefail

FLUTTER_VERSION="3.47.2"
FLUTTER_HOME="/opt/flutter"
FLUTTER_BIN="${FLUTTER_HOME}/bin/flutter"
ARCHIVE_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"

log() { printf '[install] %s\n' "$*"; }

# Pick a sudo prefix only when we are not already root.
SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
fi

install_flutter() {
  log "Installing Flutter ${FLUTTER_VERSION} to ${FLUTTER_HOME}"
  tmp_archive="$(mktemp /tmp/flutter.XXXXXX.tar.xz)"
  curl -fsSL -o "${tmp_archive}" "${ARCHIVE_URL}"
  ${SUDO} rm -rf "${FLUTTER_HOME}"
  ${SUDO} mkdir -p "$(dirname "${FLUTTER_HOME}")"
  ${SUDO} tar -xf "${tmp_archive}" -C "$(dirname "${FLUTTER_HOME}")"
  ${SUDO} chown -R "$(id -u):$(id -g)" "${FLUTTER_HOME}"
  rm -f "${tmp_archive}"
}

# Install Flutter only if the pinned version is not already present.
if [ -x "${FLUTTER_BIN}" ] && "${FLUTTER_BIN}" --version 2>/dev/null | grep -q "Flutter ${FLUTTER_VERSION}"; then
  log "Flutter ${FLUTTER_VERSION} already present, skipping download"
else
  install_flutter
fi

# Make flutter/dart available on PATH for install, start, terminals, and the agent.
${SUDO} ln -sf "${FLUTTER_HOME}/bin/flutter" /usr/local/bin/flutter
${SUDO} ln -sf "${FLUTTER_HOME}/bin/dart" /usr/local/bin/dart

# git needs to trust the Flutter SDK checkout it manages internally.
git config --global --add safe.directory "${FLUTTER_HOME}" || true

# Non-interactive, deterministic configuration.
flutter --disable-analytics >/dev/null 2>&1 || true
flutter config --enable-web --no-analytics >/dev/null 2>&1 || true

log "Flutter toolchain:"
flutter --version

# Refresh project dependencies.
log "Running flutter pub get"
flutter pub get

log "Done"
