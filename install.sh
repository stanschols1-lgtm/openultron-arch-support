#!/usr/bin/env bash
# install.sh — Self-contained installer for Ultron on Arch Linux / CachyOS (KDE Plasma).
# This repo is self-contained: it does NOT clone the original OpenUltron repo.
# Installs system deps, sets up KDE desktop integration, and asks whether to run
# Ultron as a background service (B) or as an AppImage (A).
#
# Usage:
#   bash install.sh [--yes] [--mode=B|A]
set -euo pipefail

INSTALL_DIR="${HOME}/.openjarvis"

# Parse flags
AUTO_YES=0
MODE=""
for arg in "$@"; do
  case "$arg" in
    --yes|-y) AUTO_YES=1 ;;
    --mode=*) MODE="${arg#--mode=}" ;;
  esac
done

echo "=== Ultron one-shot installer (Arch / CachyOS KDE Plasma) ==="
echo "Install directory: $INSTALL_DIR"

# ---------- 1. System packages ----------
echo ""
echo "[1/7] Installing system packages via pacman..."
if [[ "$AUTO_YES" -eq 1 ]] || [[ ! -t 0 ]]; then
  ans="y"
else
  read -rp "Install system packages now? (y/N) " ans
fi
if [[ "$ans" =~ ^[Yy]$ ]]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    SUDO=""
    echo "WARNING: sudo not found; you may need to run pacman as root."
  fi

  packages=(
    git curl python nodejs npm
    portaudio libnotify espeak-ng
    libayatana-appindicator
    xorg-xwayland
    kde-cli-tools
    python-pip
  )

  for pkg in "${packages[@]}"; do
    if ! pacman -Qi "$pkg" &>/dev/null; then
      echo "  → installing $pkg ..."
      if [[ -n "$SUDO" ]]; then
        $SUDO pacman -S --noconfirm "$pkg"
      else
        pacman -S --noconfirm "$pkg"
      fi
    else
      echo "  → $pkg already installed, skipping."
    fi
  done

  if ! command -v uv >/dev/null 2>&1; then
    echo "  → installing uv via pip ..."
    pip install --break-system-packages uv 2>/dev/null || \
    pip3 install --break-system-packages uv 2>/dev/null || \
    echo "WARNING: uv could not be installed via pip"
  fi
else
  echo "  Skipping system package installation."
  echo "  Minimum: git curl python nodejs npm portaudio libnotify espeak-ng"
  exit 1
fi

# ---------- 2. PATH ----------
echo ""
echo "[2/7] Ensuring PATH and local bin..."
mkdir -p "$HOME/.local/bin"
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
  echo "  → added PATH to ~/.bashrc"
fi
export PATH="$HOME/.local/bin:$PATH"

# ---------- 3. Note about Ultron source ----------
echo ""
echo "[3/7] Ultron source..."
echo "  → This repo is self-contained. No external repo clone needed."
echo "  → Ultron source should be installed separately or already present at ~/.openjarvis/OpenUltron"
if [[ ! -d "$INSTALL_DIR/OpenUltron/.git" ]]; then
  echo "  → NOTE: ~/.openjarvis/OpenUltron not found. You may need to clone it manually:"
  echo "    git clone https://github.com/codeWithNitish01/OpenUltron.git ~/.openjarvis/OpenUltron"
fi

# ---------- 4 (new). API key configuration ----------
echo ""
echo "[4/7] API key configuration (optional)..."
KEYS_FILE="$INSTALL_DIR/cloud-keys.env"
mkdir -p "$INSTALL_DIR"
if [[ "$AUTO_YES" -eq 1 ]] || [[ ! -t 0 ]]; then
  echo "  → non-interactive: skipping API key prompts."
  echo "  → You can add keys later to $KEYS_FILE"
else
  echo "  → Configure API keys for cloud AI providers (press Enter to skip any)."
  echo ""
  declare -A KEYS
  KEYS[NVIDIA_API_KEY]="NVIDIA (NIM) API key"
  KEYS[OPENAI_API_KEY]="OpenAI API key"
  KEYS[ANTHROPIC_API_KEY]="Anthropic API key"
  KEYS[GEMINI_API_KEY]="Google Gemini API key"
  KEYS[OPENROUTER_API_KEY]="OpenRouter API key"
  KEYS[MINIMAX_API_KEY]="MiniMax API key"
  KEYS[ATLASCLOUD_API_KEY]="Atlas Cloud API key"

  # Load existing keys if file exists
  if [[ -f "$KEYS_FILE" ]]; then
    source "$KEYS_FILE" 2>/dev/null || true
  fi

  for key in "${!KEYS[@]}"; do
    desc="${KEYS[$key]}"
    current="${!key:-}"
    if [[ -n "$current" ]]; then
      echo "  $desc: [already set]"
    else
      read -rp "  $desc (or Enter to skip): " val
      if [[ -n "$val" ]]; then
        KEYS[$key]="$val"
      else
        unset KEYS[$key]
      fi
    fi
  done

  # Write keys to file
  echo "# Ultron cloud API keys" > "$KEYS_FILE"
  for key in "${!KEYS[@]}"; do
    if [[ -n "${KEYS[$key]:-}" ]] && [[ "${KEYS[$key]}" != "${KEYS[$key]//=/}" ]]; then
      : # skip if value contains = (shouldn't happen)
    fi
    if [[ -n "${KEYS[$key]:-}" ]]; then
      echo "$key=${KEYS[$key]}" >> "$KEYS_FILE"
    fi
  done
  echo "  → API keys saved to $KEYS_FILE"
fi

# ---------- 5. KDE integration ----------
echo ""
echo "[5/7] Setting up KDE Plasma desktop integration..."

mkdir -p "$HOME/.local/share/applications"
cat > "$HOME/.local/share/applications/ultron.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Ultron
Comment=Personal AI assistant (tray, orb, voice)
Icon=ultron
Exec=ultron
Terminal=false
Categories=Utility;AudioVideo;
StartupNotify=false
X-KDE-autostart-after=panel
DESKTOP
chmod +x "$HOME/.local/share/applications/ultron.desktop"

mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/ultron.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Ultron
Comment=Personal AI assistant (tray, orb, voice)
Icon=ultron
Categories=Utility;
Exec=${HOME}/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Terminal=false
X-KDE-autostart-after=panel
X-KDE-StartupNotify=false
DESKTOP
chmod +x "$HOME/.config/autostart/ultron.desktop"

# Icon (optional - skip if not available)
ICON_DIR="$HOME/.local/share/icons/hicolor/512x512/apps"
mkdir -p "$ICON_DIR"
if [[ -f "assets/ultron-logo.png" ]]; then
  cp "assets/ultron-logo.png" "$ICON_DIR/ultron.png"
  echo "  → icon installed."
elif [[ -f "$INSTALL_DIR/OpenUltron/assets/ultron-logo.png" ]]; then
  cp "$INSTALL_DIR/OpenUltron/assets/ultron-logo.png" "$ICON_DIR/ultron.png"
  echo "  → icon installed."
fi

echo "  → KDE integration done."

# ---------- 6. Choose mode: Background service (B) or AppImage (A) ----------
echo ""
echo "[6/7] Choose how to run Ultron:"
echo "  B) Background service (systemd user service)"
echo "  A) AppImage (portable executable)"
echo ""

if [[ -n "$MODE" ]]; then
  choice="$MODE"
elif [[ "$AUTO_YES" -eq 1 ]] || [[ ! -t 0 ]]; then
  choice="B"
  echo "  → non-interactive: defaulting to Background service (B)."
else
  read -rp "Enter B or A: " choice
fi

choice=$(echo "$choice" | tr '[:lower:]' '[:upper:]')

if [[ "$choice" == "B" ]]; then
  echo ""
  echo "  → Setting up background service (systemd)..."
  SERVICE_DIR="$HOME/.config/systemd/user"
  mkdir -p "$SERVICE_DIR"
  cat > "$SERVICE_DIR/ultron.service" <<'SERVICE'
[Unit]
Description=Ultron personal AI assistant
After=graphical-session.target

[Service]
Type=simple
ExecStart=%h/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Restart=on-failure
RestartSec=5
Environment=DISPLAY=:0
Environment=GDK_BACKEND=x11

[Install]
WantedBy=default.target
SERVICE

  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload 2>/dev/null || true
    systemctl --user enable ultron.service 2>/dev/null || true
    echo "  → systemd user service 'ultron' created and enabled."
  else
    echo "  → systemctl not found; skipping service registration."
  fi

  echo ""
  echo "  To start the service now, run:"
  echo "    systemctl --user start ultron"
  echo ""
  echo "  Or reboot your system and it will start automatically."

elif [[ "$choice" == "A" ]]; then
  echo ""
  echo "  → Building AppImage..."
  APPIMAGE_DIR="$INSTALL_DIR/AppImage"
  mkdir -p "$APPIMAGE_DIR"

  if ! command -v appimagetool >/dev/null 2>&1; then
    echo "  → appimagetool not found. Downloading..."
    curl -fsSL -o /tmp/appimagetool "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage" 2>/dev/null || true
    if [[ -f /tmp/appimagetool ]]; then
      chmod +x /tmp/appimagetool
      APPIMAGETOOL="/tmp/appimagetool"
    else
      echo "  → WARNING: could not download appimagetool. Skipping AppImage build."
      APPIMAGETOOL=""
    fi
  else
    APPIMAGETOOL="appimagetool"
  fi

  if [[ -n "$APPIMAGETOOL" ]]; then
    APPDIR="$APPIMAGE_DIR/Ultron.AppDir"
    rm -rf "$APPDIR"
    mkdir -p "$APPDIR/usr/bin"
    mkdir -p "$APPDIR/usr/share/applications"
    mkdir -p "$APPDIR/usr/share/icons/hicolor/512x512/apps"

    if [[ -d "$INSTALL_DIR/.venv" ]]; then
      cp -r "$INSTALL_DIR/.venv" "$APPDIR/usr/venv" 2>/dev/null || true
    fi

    cat > "$APPDIR/AppRun" <<'APPRUN'
#!/usr/bin/env bash
HERE="$(dirname "$(readlink -f "${0}")")"
export PATH="$HERE/usr/venv/bin:$PATH"
exec "$HERE/usr/venv/bin/python" -m ultron.ultron_desktop "$@"
APPRUN
    chmod +x "$APPDIR/AppRun"

    cp "$HOME/.local/share/applications/ultron.desktop" "$APPDIR/ultron.desktop" 2>/dev/null || true
    if [[ -f "assets/ultron-logo.png" ]]; then
      cp "assets/ultron-logo.png" "$APPDIR/ultron.png"
      cp "assets/ultron-logo.png" "$APPDIR/usr/share/icons/hicolor/512x512/apps/ultron.png"
    elif [[ -f "$INSTALL_DIR/OpenUltron/assets/ultron-logo.png" ]]; then
      cp "$INSTALL_DIR/OpenUltron/assets/ultron-logo.png" "$APPDIR/ultron.png"
      cp "$INSTALL_DIR/OpenUltron/assets/ultron-logo.png" "$APPDIR/usr/share/icons/hicolor/512x512/apps/ultron.png"
    fi

    cd "$APPIMAGE_DIR"
    ARCH=x86_64 $APPIMAGETOOL "$APPDIR" "$APPIMAGE_DIR/Ultron-x86_64.AppImage" 2>/dev/null || \
      echo "  → AppImage build failed (appimagetool may need FUSE)."

    if [[ -f "$APPIMAGE_DIR/Ultron-x86_64.AppImage" ]]; then
      chmod +x "$APPIMAGE_DIR/Ultron-x86_64.AppImage"
      echo "  → AppImage created at: $APPIMAGE_DIR/Ultron-x86_64.AppImage"
      echo ""
      echo "  To run: $APPIMAGE_DIR/Ultron-x86_64.AppImage"
    else
      echo "  → AppImage could not be created. You can run Ultron directly:"
      echo "    $INSTALL_DIR/.venv/bin/python -m ultron.ultron_desktop"
    fi
  fi
else
  echo "  → Invalid choice '$choice'. Defaulting to background service."
  SERVICE_DIR="$HOME/.config/systemd/user"
  mkdir -p "$SERVICE_DIR"
  cat > "$SERVICE_DIR/ultron.service" <<'SERVICE'
[Unit]
Description=Ultron personal AI assistant
After=graphical-session.target

[Service]
Type=simple
ExecStart=%h/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Restart=on-failure
RestartSec=5
Environment=DISPLAY=:0
Environment=GDK_BACKEND=x11

[Install]
WantedBy=default.target
SERVICE
  if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload 2>/dev/null || true
    systemctl --user enable ultron.service 2>/dev/null || true
  fi
fi

# ---------- 7. Done ----------
echo ""
echo "[7/7] All done!"
echo ""
echo "KDE-specific notes:"
echo "  - Tray icon uses AppIndicator (libayatana-appindicator)."
echo "  - Notifications fall back to notify-send."
echo "  - If the orb is a dark square, ensure xorg-xwayland is installed."
echo ""
echo "Enjoy Ultron on Arch / CachyOS KDE Plasma!"
