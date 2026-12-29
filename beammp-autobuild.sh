#!/usr/bin/env bash
set -uo pipefail

DIR="${BEAMMP_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/beammp-launcher}"   # built launcher
SRC="${BEAMMP_SRC:-${XDG_CACHE_HOME:-$HOME/.cache}/beammp-build}"          # sources and vcpkg
BIN="$DIR/BeamMP-Launcher"
VER_FILE="$DIR/.launcher-version"
REPO="$SRC/BeamMP-Launcher"

export VCPKG_ROOT="$SRC/vcpkg"
export VCPKG_DISABLE_METRICS=1

configure() {
  cmake -DCMAKE_BUILD_TYPE=Release . -B bin \
    -DCMAKE_TOOLCHAIN_FILE="$VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake" \
    -DVCPKG_TARGET_TRIPLET=x64-linux
}

build() {
  local tag="$1"
  echo "[update] Building $tag (the first build takes long, later ones are faster)..."
  cd "$REPO" || return 1
  git checkout -q "$tag" && git submodule update --init --recursive || return 1

  # incremental rebuild; if configure fails, retry once from scratch
  if ! configure; then
    echo "[update] Configure failed, cleaning bin and retrying..."
    rm -rf bin
    configure || return 1
  fi

  cmake --build bin --parallel --config Release || return 1
  [[ -f bin/BeamMP-Launcher ]] || return 1

  [[ -f "$BIN" ]] && cp "$BIN" "$BIN.old"
  cp bin/BeamMP-Launcher "$BIN.new" && chmod +x "$BIN.new" && mv "$BIN.new" "$BIN" || return 1
  echo "$tag" > "$VER_FILE"
  echo "[update] Updated to $tag."
}

# adds a shortcut to the application menu and to the desktop
shortcuts() {
  local self source target apps desk entry file icon="$DIR/beammp-icon.png"

  # install a copy in ~/.local/bin so the downloaded file can be deleted
  source="$(readlink -f "${BASH_SOURCE[0]}")"
  target="$HOME/.local/bin/beammp-autobuild"
  self="$target"
  if [[ "$source" != "$(readlink -f "$target")" ]]; then
    mkdir -p "$HOME/.local/bin" && install -m 755 "$source" "$target" || self="$source"
  fi
  apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
  desk="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"

  # download the BeamMP logo (the project's GitHub avatar) once
  if [[ ! -s "$icon" ]]; then
    mkdir -p "$DIR"
    curl -fsSL --max-time 15 -o "$icon.tmp" "https://avatars.githubusercontent.com/u/76395149?s=256&v=4" \
      && mv "$icon.tmp" "$icon"
    rm -f "$icon.tmp"
  fi
  # generic icon if the download failed
  [[ -s "$icon" ]] || icon="applications-games"

  # the current paths are saved in the shortcut; "%" must be doubled in Exec
  entry="[Desktop Entry]
Type=Application
Name=BeamMP
Comment=BeamMP Launcher for BeamNG.drive
Exec=env \"BEAMMP_DIR=${DIR//%/%%}\" \"BEAMMP_SRC=${SRC//%/%%}\" bash \"${self//%/%%}\"
Icon=$icon
Terminal=true
Categories=Game;"

  mkdir -p "$apps" && printf '%s\n' "$entry" > "$apps/beammp.desktop"

  if [[ -d "$desk" && "${desk%/}" != "${HOME%/}" ]]; then
    file="$desk/beammp.desktop"
    printf '%s\n' "$entry" > "$file" && chmod +x "$file"
    # GNOME: mark the desktop shortcut as trusted
    gio set "$file" metadata::trusted true 2>/dev/null || true
  fi
}

update() {
  mkdir -p "$DIR" "$SRC"

  if [[ ! -x "$VCPKG_ROOT/vcpkg" ]]; then
    echo "[update] Setting up vcpkg..."
    [[ -d "$VCPKG_ROOT/.git" ]] || git clone https://github.com/microsoft/vcpkg.git "$VCPKG_ROOT" \
      || { echo "[update] Failed to download vcpkg."; return 0; }
    "$VCPKG_ROOT/bootstrap-vcpkg.sh" -disableMetrics \
      || { echo "[update] vcpkg bootstrap failed."; return 0; }
  fi

  if [[ ! -d "$REPO/.git" ]]; then
    echo "[update] Downloading launcher sources..."
    git clone --recurse-submodules https://github.com/BeamMP/BeamMP-Launcher.git "$REPO" \
      || { echo "[update] Failed to download sources."; return 0; }
  fi

  cd "$REPO" || return 0
  git fetch --tags -q || { echo "[update] Cannot reach GitHub, skipping."; return 0; }

  local tag
  tag=$(git tag -l | grep -E '^v?[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
  [[ -z "$tag" ]] && return 0

  if [[ -x "$BIN" && -f "$VER_FILE" && "$(cat "$VER_FILE")" == "$tag" ]]; then
    echo "[update] Launcher is up to date ($tag)."
    return 0
  fi

  build "$tag" || echo "[update] Build failed."
}

shortcuts
update

if [[ ! -x "$BIN" ]]; then
  echo "No working launcher. Check the errors above."
  read -rp "Press Enter to close..." _
  exit 1
fi
cd "$DIR" && exec "$BIN"
